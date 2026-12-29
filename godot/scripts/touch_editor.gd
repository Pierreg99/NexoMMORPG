extends Control
## Work on a private copy. Preview disks never connect to combat or InputMap.
const Holo = preload("res://scripts/holo_theme.gd")
const Layout = preload("res://scripts/touch_layout.gd")
const Orb = preload("res://scripts/touch_orb.gd")
const HELP := "Ziehen zum Verschieben  ·  Auf eine Taste ziehen zum Tauschen  ·  Durchgestrichen bedeutet ausgeblendet"
const TIPS := {
	"attack": "Antippen für eine Kombo, halten für den schweren Schlag. Weit wegziehen zum Abbrechen.",
	"dodge": "Früh ausweichen, um ein Echo für den nächsten Angriff zu laden.",
	"block": "Für Deckung halten. Im richtigen Moment blocken löst eine Parade aus.",
	"heal": "Verbraucht einen Trank oder Nahrung. Die Zahl zeigt den Vorrat.",
	"jump": "Erneut antippen für einen Doppelsprung. In der Luft halten zum Gleiten.",
	"interact": "In der Nähe von Personen, Ankern und Fahrzeugen ändert sich die Aktion.",
	"lock": "Das nächste Ziel erfassen oder die Zielerfassung lösen.",
	"weapon": "Durch die verfügbaren Waffen wechseln.",
	"sprint": "Zum Sprinten halten. Im Fahrzeug schaltest du damit den Boost ein.",
	"autorun": "Automatisch in Blickrichtung laufen. Zum Stoppen erneut tippen oder den Stick bewegen.",
	"switch": "Antippen zum Wechseln zwischen Reise und Kampf. Gedrückt halten zum Anpassen.",
	"stick": "Den Startpunkt des Sticks im unteren Bewegungsbereich verschieben.",
	"grapple": "Den Enterhaken auf einen erreichbaren Punkt richten.",
	"dragon": "Deinen Drachen rufen.", "vehicle": "Deinen Gleiter rufen.", "aircraft": "Dein Flugzeug rufen."}
var game: Node3D
var layout: Layout
var draft: Dictionary
var selection := "attack"
var finger := -1
var offset := Vector2.ZERO
var start := Vector2.ZERO
var changed := false
var launcher: Button
var tools: PanelContainer
var tabs: Array[Button]
var selector: OptionButton
var spell: Button
var book := preload("res://scripts/touch_spellbook.gd").new()
var detail: Label
var visibility: Button
var labels: Button
var overdrive: Button
var hint: Label
var dimension: Label
var undo: Button
var history: Array[Dictionary] = []
var keys := {}

func setup(owner: Node3D, model: Layout) -> void:
	game = owner
	layout = model
	name = "TouchEditor"
	game.ui.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()
	tools = game._panel()
	add_child(tools)
	# While the editor is hidden, wrapped labels may briefly measure one
	# character per line. Recompute the height when their final width arrives.
	tools.minimum_size_changed.connect(func(): tools.size.y = tools.get_combined_minimum_size().y)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 10)
	tools.add_child(stack)
	var top := HBoxContainer.new()
	stack.add_child(top)
	var title := Holo.title(game._label("TOUCH-LAYOUT", top, 19), 19)
	title.custom_minimum_size.x = 195
	tabs = game.settings_panel.switches(top, Layout.TITLES, select_profile)
	top.get_child(1).size_flags_horizontal = SIZE_EXPAND_FILL
	undo = _button("Rückgängig", top, revert)
	_button("Standard", top, reset_profile)
	_button("Abbrechen", top, close.bind(false))
	_button("Speichern", top, close.bind(true)).add_theme_color_override("font_color", Holo.GOLD)
	var row := HBoxContainer.new()
	stack.add_child(row)
	selector = OptionButton.new()
	selector.custom_minimum_size = Vector2(158, 50)
	for key in Layout.NAMES: selector.add_item(Layout.NAMES[key])
	selector.item_selected.connect(func(i: int): select_key(Layout.NAMES.keys()[i]))
	row.add_child(selector)
	_button("−", row, resize_key.bind(-8))
	dimension = game._label("", row, 16)
	dimension.custom_minimum_size.x = 94
	dimension.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button("+", row, resize_key.bind(8))
	for i in 4:
		_button(["←", "↑", "↓", "→"][i], row, nudge.bind([Vector2.LEFT, Vector2.UP, Vector2.DOWN, Vector2.RIGHT][i]))
	visibility = _button("", row, toggle_key)
	labels = _button("", row, toggle_names)
	var details := HBoxContainer.new()
	details.custom_minimum_size.y = 48
	stack.add_child(details)
	spell = _button("Fähigkeit wählen", details, open_book)
	spell.custom_minimum_size = Vector2(310, 48)
	spell.size_flags_horizontal = SIZE_FILL
	spell.add_theme_color_override("font_color", Holo.GOLD)
	detail = game._label("", details, 17)
	detail.add_theme_color_override("font_color", Holo.GOLD)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.size_flags_horizontal = SIZE_EXPAND_FILL
	detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint = game._label("", stack, 15)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for key in Layout.NAMES:
		var disk := Orb.new(key)
		keys[key] = disk
		add_child(disk)
	overdrive = _button("", self, toggle_bar)
	add_child(book)
	book.setup(game)
	book.chosen.connect(_close_book)

func _button(text: String, row: Control, handler: Callable) -> Button:
	var button: Button = game._button(text, row, handler)
	button.custom_minimum_size = Vector2(54, 50)
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	return button

func open() -> void:
	if not game.menu_open: return
	draft = game.settings.touch_layout.duplicate(true)
	history.clear()
	game.touch_points.clear()
	game.controls.stick.release()
	game.look_pointer = -1
	game.controls.cancel_capture()
	game.menu.hide()
	show()
	reflow()
	select_key("attack")
	selector.grab_focus()

func close(save: bool) -> void:
	if not visible: return
	if book.visible: _close_book(-1)
	if save:
		game.settings.touch_layout = draft
		game._save_progress()
	finger = -1
	hide()
	history.clear()
	game._layout_ui()
	game._refresh_ui()
	if launcher.is_visible_in_tree(): launcher.grab_focus()

func reflow() -> void:
	if not visible: return
	finger = -1
	if book.visible: book.reflow(layout.safe)
	tools.size = Vector2(minf(layout.safe.size.x, 1220), 0)
	tools.position = layout.safe.position + Vector2((layout.safe.size.x - tools.size.x) * .5, 0)
	_sync()

func profile() -> Dictionary:
	return draft.profiles[draft.active]

func _remember() -> void:
	if history.size() >= 24: history.pop_front()
	history.append(draft.duplicate(true))

func revert() -> void:
	if history.is_empty(): return
	draft = history.pop_back()
	_sync()

func reset_profile() -> void:
	_remember()
	draft.profiles[draft.active] = Layout.defaults(draft.active)
	_sync("Standard für %s wiederhergestellt" % Layout.TITLES[draft.active])

func select_profile(index: int) -> void:
	finger = -1
	draft.active = index
	_sync()

func select_key(key: String) -> void:
	selection = key
	_sync()

func toggle_key() -> void:
	if selection in Layout.REQUIRED: return
	_remember()
	var hidden: Array = profile().hidden
	if selection in hidden: hidden.erase(selection)
	else: hidden.append(selection)
	_sync()

func toggle_names() -> void:
	_remember()
	profile().labels = not profile().labels
	_sync()

func toggle_bar() -> void:
	_remember()
	profile().compact = not profile().compact
	_sync("Im Spiel öffnet und schließt ein Tipp auf den Ladering die vier Overdrive-Fähigkeiten.")

func open_book() -> void:
	if selection not in Layout.SPELLS: return
	abort_drag()
	tools.hide()
	overdrive.hide()
	for disk: Control in keys.values(): disk.hide()
	book.present(game, selection, draft)
	queue_redraw()

func _close_book(index: int) -> void:
	book.hide()
	tools.show()
	overdrive.show()
	for disk: Control in keys.values(): disk.show()
	if index >= 0: assign_spell(index)
	spell.grab_focus()
	queue_redraw()

func assign_spell(index: int) -> void:
	if selection not in Layout.SPELLS or index < 0 or index > game.skills.size(): return
	_remember()
	if index == 0: profile().spells.erase(selection)
	else: profile().spells[selection] = game.skills[index - 1].id
	_sync()

func _describe(current: Dictionary) -> void:
	spell.visible = selection in Layout.SPELLS
	if spell.visible:
		var equipped: int = game._slot_spell(selection, current)
		var entry: Dictionary = game._spell_entry(selection, current, game._player_level())
		var source: String = "Nur für " + str(Layout.TITLES[draft.active]) if current.spells.has(selection) else "Standard"
		detail.text = "%s  ·  %.1f s Abklingzeit  ·  %s" % [game.skills[equipped].name, entry.total, source]
	elif selection == "class_skill":
		var skill: Dictionary = game.heroes.current.skill
		detail.text = "%s  ·  %s" % [skill.name, skill.text]
	else:
		detail.text = TIPS.get(selection, "")

func resize_key(step: int) -> void:
	var slots: Dictionary = profile().slots.duplicate(true)
	slots[selection][2] = Layout.clamp_size(selection, int(slots[selection][2]) + step)
	_commit(slots)

func nudge(direction: Vector2) -> void:
	var p := Layout.point(profile().slots[selection])
	if layout.mirrored: direction.x *= -1
	move_key(p + direction * 8)

func move_key(p: Vector2, swap := "") -> void:
	var slots: Dictionary = profile().slots.duplicate(true)
	if not swap.is_empty():
		var temp: Array = slots[selection]
		slots[selection] = slots[swap]
		slots[swap] = temp
	else:
		slots[selection][0] = roundi(p.x)
		slots[selection][1] = roundi(p.y)
	_commit(slots)

func _commit(slots: Dictionary) -> void:
	if not Layout.valid(slots):
		_sync("Kein Platz. Halte Abstand zu anderen Tasten und Anzeigen. Der Stick bleibt auf der Bewegungsseite.", true)
		return
	if slots != profile().slots:
		_remember()
		profile().slots = slots
	_sync()

func _sync(message := HELP, failed := false) -> void:
	finger = -1
	var current := profile()
	game.settings_panel.mark(tabs, draft.active)
	selector.select(Layout.NAMES.keys().find(selection))
	_describe(current)
	undo.disabled = history.is_empty()
	dimension.text = "Größe %d" % int(current.slots[selection][2])
	visibility.disabled = selection in Layout.REQUIRED
	visibility.text = "Fest" if visibility.disabled else ("Einblenden" if selection in current.hidden else "Ausblenden")
	labels.text = "Namen an" if current.labels else "Namen aus"
	overdrive.text = "Overdrive  ·  Kompakt" if current.compact else "Overdrive  ·  Ausgeklappt"
	overdrive.size = Vector2(268, 52)
	overdrive.position = layout.screen(Layout.METER) - overdrive.size * .5
	hint.text = message
	hint.add_theme_color_override("font_color", Holo.DANGER if failed else Holo.TEXT)
	for key in keys:
		var disk: Orb = keys[key]
		if key in Layout.SPELLS:
			var entry: Dictionary = game._spell_entry(key, current, game._player_level())
			entry.wait = 0.0
			disk.ability(entry)
		elif key == "class_skill":
			var skill: Dictionary = game.heroes.current.skill
			disk.ability({"name": skill.name, "mode": skill.fx, "color": game.heroes.current.color, "wait": 0.0, "total": 1.0})
		disk.bright = false
		disk.selected = key == selection
		disk.z_index = 1 if disk.selected else 0
		disk.ghost = key in current.hidden
		disk.modulate = Color(Color.WHITE, .56 if disk.ghost and not disk.selected else 1.0)
		if key == "switch": disk.text = Layout.TITLES[draft.active]
		disk.place(layout.screen(Layout.point(current.slots[key])), layout.diameter(current.slots, key), current.labels or disk.selected or key == "switch")
	queue_redraw()

func abort_drag() -> void:
	if finger != -1: _sync()

func _hit(at: Vector2, ignore := "") -> String:
	for key in keys:
		if key != ignore and keys[key].contains(at): return key
	return ""

func _press(index: int, at: Vector2) -> bool:
	if finger != -1: return true
	var key := _hit(at)
	if key.is_empty(): return false
	select_key(key)
	finger = index
	start = at
	offset = keys[key].get_global_rect().get_center() - at
	changed = false
	return true

func _drag(at: Vector2) -> void:
	if not changed and start.distance_to(at) < 8: return
	changed = true
	var disk: Orb = keys[selection]
	disk.position = at + offset - disk.size * .5
	var target := _swap_target(at)
	for key in keys:
		var candidate: Orb = keys[key]
		if candidate.bright == (key == target): continue
		candidate.bright = key == target
		candidate.queue_redraw()
	var valid := true
	if target.is_empty():
		var p := layout.model(at + offset)
		var slots: Dictionary = profile().slots.duplicate()
		slots[selection] = [roundi(p.x), roundi(p.y), slots[selection][2]]
		valid = Layout.valid(slots)
		hint.text = "Zum Ablegen loslassen" if valid else "Kein Platz  ·  Weiterziehen oder zum Zurücksetzen loslassen"
	else:
		hint.text = "Tauschen mit " + str(Layout.NAMES[target])
	disk.modulate = Color.WHITE if valid else Holo.DANGER
	hint.add_theme_color_override("font_color", Holo.GOLD if valid else Holo.DANGER)

func _swap_target(at: Vector2) -> String:
	var target := _hit(at, selection)
	return "" if selection == "stick" or target == "stick" else target

func _release(at: Vector2, canceled := false) -> void:
	if canceled or not changed: abort_drag()
	else: move_key(layout.model(at + offset), _swap_target(at))

## Only intercept drags that began on a disk. Godot handles native focus,
## scrolling and emulated mouse clicks on the toolbar.
func input(event: InputEvent) -> bool:
	if event.is_action_pressed("menu") or event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B):
		if book.visible: _close_book(-1)
		else: close(false)
		return true
	if book.visible: return false
	if event is InputEventScreenTouch:
		if event.pressed: return _press(event.index, event.position)
		if finger == event.index:
			_release(event.position, event.canceled)
			return true
	elif event is InputEventScreenDrag and event.index == finger:
		_drag(event.position)
		return true
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed: return _press(-2, event.position)
		if finger == -2:
			_release(event.position)
			return true
	elif event is InputEventMouseMotion and finger == -2:
		_drag(event.position)
		return true
	return false

func _draw() -> void:
	if draft.is_empty(): return
	draw_rect(Rect2(Vector2.ZERO, size), Color("#031321ba"))
	if book.visible: return
	var field := Rect2(layout.screen(Vector2.ZERO), Vector2(layout.safe.size.x, Layout.FIELD.y * layout.unit))
	field.position.x = layout.safe.position.x
	for i in 31:
		var x := field.position.x + field.size.x * i / 30
		draw_line(Vector2(x, field.position.y), Vector2(x, field.end.y), Color(Holo.CYAN,.08))
	for i in 11:
		var y := field.position.y + field.size.y * i / 10
		draw_line(Vector2(field.position.x, y), Vector2(field.end.x, y), Color(Holo.CYAN,.08))
	draw_rect(field, Color(Holo.CYAN, .38), false, 1)
	for i in Layout.RESERVED.size():
		var rect: Rect2 = Layout.RESERVED[i]
		var at := layout.screen(rect.get_center())
		var span := rect.size * Vector2(layout.safe.size.x / Layout.FIELD.x, layout.unit)
		draw_rect(Rect2(at - span*.5, span), Color(Holo.CYAN,.09))
		if i == 1: draw_string(Holo.body_font, at + Vector2(-span.x*.5,5), "HINWEIS", HORIZONTAL_ALIGNMENT_CENTER, span.x, 14, Holo.MUTED)

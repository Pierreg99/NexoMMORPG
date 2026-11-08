extends RefCounted
## The traveler's own visual identity: a sigil in the emblem language of the territories (shield, glyph,
## three colours) with a house name and a motto, saved with the progress.
## - The editor (I, the HUD sigil, the identity panel or the menu) shows every choice live on the emblem
##   and on a banner: shield shapes and glyphs drawn in the current colours, curated colour rows, name and
##   motto with suggestions, and a roll of the dice for a harmonious random design.
## - In the world it is the traveler's: a small standard on their back (can be turned off), the sigil in
##   the HUD, and over every territory they have secured their banner beside the territory's own, raised
##   with a flourish the moment it is secured (territories.gd). The map marks those territories.

const Emblem = preload("res://scripts/territory_emblem.gd")
const Holo = preload("res://scripts/holo_theme.gd")
const PLAYER := "@player"
const FIELDS := ["#0f1d2e", "#16301a", "#2a1020", "#33130c", "#1c1838", "#0c3038", "#2a2c33", "#3e2810", "#120f24", "#0a0c18"]
const CHARGES := ["#58f4ec", "#8be37d", "#ff661e", "#f0c86c", "#b6a4ff", "#ff8ad8", "#79eaff", "#ff4a1a", "#e03aff", "#f4fbff"]
const RIMS := ["#e9d9a6", "#ffd27a", "#c0c8d4", "#b87333", "#f4fbff", "#9fddff", "#ff6a9a", "#7aff6a", "#1a1a1a", "#8a7cc8"]
const MOTTOS := ["Jede Grenze ist ein Anfang.", "Wo ich stehe, wächst das Licht.", "Kein Kamm zu hoch, kein Weg zu weit.",
	"Ich trage alle Welten.", "Erst sichern, dann ruhen.", "Durch Glut und Frost.", "Der Nexus kennt meinen Namen.", "Treue dem Land, das mich trägt."]
const HOUSES := ["Haus Nexo", "Haus der Pässe", "Haus Sternenweg", "Haus Grenzlicht", "Haus Ankerstein", "Haus Wolkenkamm"]

var game: Node3D
## The sigil as an emblem spec: shape, glyph, colors [field, charge, rim], motto, epithet (the house name).
var spec: Dictionary = {}
## Bumped on every change, so banner art made from an older design is replaced.
var version := 0
## Whether the traveler wears the small standard on their back.
var standard := true
var editor: Editor
var badge: Control
var back: Node3D

func _init(owner: Node3D) -> void:
	game = owner
	spec = fallback()

## A first sigil in the colours of the traveler's class.
func fallback() -> Dictionary:
	var color: Color = game.heroes.color() if game.heroes != null else Color("#6be4ff")
	return {"shape": "heater", "glyph": "star", "colors": [color.darkened(.78).to_html(false), color.to_html(false), "e9d9a6"],
		"motto": MOTTOS[0], "epithet": HOUSES[0]}

func house() -> String:
	return str(spec.get("epithet", HOUSES[0]))

func to_save() -> Dictionary:
	return {"spec": spec.duplicate(true), "standard": standard}

## Restores a saved sigil, keeping only known shapes, glyphs and colours.
func load_save(data: Variant) -> void:
	if not data is Dictionary: return
	var saved: Variant = (data as Dictionary).get("spec", {})
	if saved is Dictionary:
		var clean := sanitize(saved)
		if not clean.is_empty(): spec = clean
	standard = bool((data as Dictionary).get("standard", true))
	version += 1

static func sanitize(raw: Dictionary) -> Dictionary:
	var colors: Variant = raw.get("colors", [])
	if not (colors is Array and (colors as Array).size() == 3): return {}
	for value in colors:
		if not Color.html_is_valid(str(value)): return {}
	return {"shape": str(raw.get("shape", "")) if str(raw.get("shape", "")) in Emblem.SHAPES else "heater",
		"glyph": str(raw.get("glyph", "")) if str(raw.get("glyph", "")) in Emblem.GLYPHS else "star",
		"colors": [str(colors[0]), str(colors[1]), str(colors[2])],
		"motto": str(raw.get("motto", "")).left(48), "epithet": str(raw.get("epithet", HOUSES[0])).left(28)}

## A harmonious random design: a bright charge on a dark field of the same family, a fitting rim.
static func roll(random: RandomNumberGenerator) -> Dictionary:
	var charge := Color(CHARGES[random.randi_range(0, CHARGES.size() - 1)])
	var field := Color.from_hsv(charge.h, clampf(charge.s * .7, .25, .7), random.randf_range(.1, .2))
	return {"shape": Emblem.SHAPES[random.randi_range(0, Emblem.SHAPES.size() - 1)],
		"glyph": Emblem.GLYPHS[random.randi_range(0, Emblem.GLYPHS.size() - 1)],
		"colors": [field.to_html(false), charge.to_html(false), RIMS[random.randi_range(0, 4)]],
		"motto": MOTTOS[random.randi_range(0, MOTTOS.size() - 1)], "epithet": HOUSES[random.randi_range(0, HOUSES.size() - 1)]}

## Takes a new design: banners, standard and HUD follow, and the progress is saved.
func apply(design: Dictionary) -> void:
	var clean := sanitize(design)
	if clean.is_empty(): return
	spec = clean
	version += 1
	if game.territories != null: game.territories.refresh(PLAYER)
	_dress()
	if badge != null: badge.queue_redraw()
	game.notice = "Dein Wappen: %s · „%s“" % [house(), spec.motto]
	game._save_progress()

func set_standard(on: bool) -> void:
	standard = on
	_dress()
	game._save_progress()

# ---------------------------------------------------------------- in the world

## The small standard on the traveler's back, on whatever avatar they wear.
func _dress() -> void:
	if is_instance_valid(back):
		back.queue_free()
		back = null
	if not standard or game.territories == null or not is_instance_valid(game.visual): return
	back = game.territories.banner(game.visual, Vector3(-.12, .95, -.24), PI, PLAYER, "", 7.0)
	back.name = "BackStandard"
	back.scale = Vector3.ONE * .2

func update() -> void:
	# A new avatar (or a rebuilt one) gets the standard again.
	if standard and (not is_instance_valid(back) or back.get_parent() != game.visual): _dress()

# ---------------------------------------------------------------- interface

func attach(ui: Control, row: Control) -> void:
	var mine := Mark.new()
	mine.custom_minimum_size = Vector2(36, 40)
	mine.tooltip_text = "Dein Wappen · gestalten"
	mine.module = self
	row.add_child(mine)
	badge = mine
	editor = Editor.new()
	editor.visible = false
	editor.set_anchors_preset(Control.PRESET_CENTER)
	editor.offset_left = -470
	editor.offset_right = 470
	editor.offset_top = -296
	editor.offset_bottom = 296
	editor.module = self
	ui.add_child(editor)
	editor.setup()

func editor_open() -> bool:
	return editor != null and editor.visible

func open() -> void:
	if editor == null: return
	if game.territories != null and game.territories.panel_open(): game.territories.panel.visible = false
	editor.begin(spec)
	editor.visible = true
	game.menu_open = true
	game.touch_points.clear()
	game.look_pointer = -1
	game._refresh_ui()

func close() -> void:
	if not editor_open(): return
	editor.visible = false
	game.menu_open = game.world_map.visible or game.menu.visible or game.shop_open or game.territories.panel_open()
	game._refresh_ui()

## The traveler's sigil in the HUD, after the region name; tapping it opens the editor.
class Mark extends Control:
	var module: RefCounted

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _draw() -> void:
		Emblem.draw(self, size * .5, minf(size.x, size.y) * .92, module.spec)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			module.open()

## One choice in the editor: a shield shape, a glyph or a colour, drawn with the current design.
class Tile extends Control:
	var kind := ""
	var value := ""
	var editor: Control

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_mode = Control.FOCUS_ALL
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func chosen() -> bool:
		match kind:
			"shape": return str(editor.draft.shape) == value
			"glyph": return str(editor.draft.glyph) == value
			"field": return str(editor.draft.colors[0]).trim_prefix("#") == value.trim_prefix("#")
			"charge": return str(editor.draft.colors[1]).trim_prefix("#") == value.trim_prefix("#")
			"rim": return str(editor.draft.colors[2]).trim_prefix("#") == value.trim_prefix("#")
		return false

	func _draw() -> void:
		var draft: Dictionary = editor.draft
		var colors: Array = draft.colors
		var on := chosen()
		var box := Rect2(Vector2.ZERO, size)
		draw_rect(box, Color(1, 1, 1, .06) if not on else Color(Holo.GOLD, .18))
		match kind:
			"shape":
				Emblem.draw(self, size * .5, size.y * .82, {"shape": value, "glyph": "", "colors": colors})
			"glyph":
				draw_circle(size * .5, size.y * .42, Color(str(colors[0])))
				Emblem.glyph(self, value, size * .5, size.y * .3, Color(str(colors[1])), Color(str(colors[0])), Color(str(colors[2])))
			_:
				draw_rect(box.grow(-4), Color(value))
		if on: draw_rect(box, Holo.GOLD, false, 2.0)
		elif has_focus(): draw_rect(box, Holo.CYAN, false, 2.0)

	func _gui_input(event: InputEvent) -> void:
		var hit: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		if hit or event.is_action_pressed("ui_accept"):
			accept_event()
			grab_focus()
			editor.pick(kind, value)

## The editor: live emblem and banner on the left, every choice on the right.
class Editor extends Control:
	var module: RefCounted
	var draft: Dictionary = {}
	var changed_at := -10.0
	var tiles: Array = []
	var house_edit: LineEdit
	var motto_edit: LineEdit
	var standard_button: Button
	var preview: Control
	var random := RandomNumberGenerator.new()

	func setup() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		random.randomize()
		var x := 352.0
		var y := 96.0
		for row in [["shape", Emblem.SHAPES, 58.0, 5], ["glyph", Emblem.GLYPHS, 52.0, 10]]:
			var items: Array = row[1]
			for k in range(items.size()):
				var tile := Tile.new()
				tile.kind = row[0]
				tile.value = str(items[k])
				tile.editor = self
				tile.size = Vector2(row[2], row[2]) - Vector2(4, 4)
				tile.position = Vector2(x + (k % int(row[3])) * float(row[2]), y + (k / int(row[3])) * float(row[2]))
				add_child(tile)
				tiles.append(tile)
			y += ceilf(items.size() / float(row[3])) * float(row[2]) + 26.0
		for row in [["field", FIELDS], ["charge", CHARGES], ["rim", RIMS]]:
			var items: Array = row[1]
			for k in range(items.size()):
				var tile := Tile.new()
				tile.kind = row[0]
				tile.value = str(items[k])
				tile.editor = self
				tile.size = Vector2(44, 30)
				tile.position = Vector2(x + 76 + k * 48, y)
				add_child(tile)
				tiles.append(tile)
			y += 36.0
		y += 8.0
		house_edit = _line(Vector2(x + 76, y), 230.0, 28, func(text: String) -> void: _text("epithet", text))
		motto_edit = _line(Vector2(x + 76, y + 44), 330.0, 48, func(text: String) -> void: _text("motto", text))
		_button("Vorschlag", Vector2(x + 414, y + 44), 110.0, func() -> void:
			draft.motto = MOTTOS[(MOTTOS.find(str(draft.motto)) + 1) % MOTTOS.size()]
			motto_edit.text = str(draft.motto)
			_changed())
		_button("Würfeln", Vector2(x + 314, y), 100.0, func() -> void: roll_design())
		standard_button = _button("", Vector2(30, 534), 250.0, func() -> void:
			module.set_standard(not module.standard)
			_label_standard())
		_button("Zurücksetzen", Vector2(x, 534), 150.0, func() -> void: begin(module.spec))
		_button("Übernehmen", Vector2(x + 160, 534), 170.0, func() -> void:
			module.apply(draft)
			queue_redraw())
		_button("Schließen · I", Vector2(x + 340, 534), 150.0, func() -> void: module.close())
		preview = BannerPreview.new()
		preview.editor = self
		preview.position = Vector2(222, 330)
		preview.size = Vector2(96, 144)
		add_child(preview)

	func _line(at: Vector2, width: float, limit: int, changed: Callable) -> LineEdit:
		var edit := LineEdit.new()
		edit.position = at
		edit.size = Vector2(width, 36)
		edit.max_length = limit
		edit.text_changed.connect(changed)
		add_child(edit)
		return edit

	func _button(text: String, at: Vector2, width: float, pressed: Callable) -> Button:
		var button := Button.new()
		button.text = text
		button.position = at
		button.size = Vector2(width, 38)
		button.pressed.connect(pressed)
		add_child(button)
		return button

	func _label_standard() -> void:
		standard_button.text = "Rückenbanner: %s" % ("an" if module.standard else "aus")

	## Starts editing from `design`.
	func begin(design: Dictionary) -> void:
		draft = design.duplicate(true)
		house_edit.text = str(draft.get("epithet", ""))
		motto_edit.text = str(draft.get("motto", ""))
		_label_standard()
		_changed()

	func pick(kind: String, value: String) -> void:
		match kind:
			"shape": draft.shape = value
			"glyph": draft.glyph = value
			"field": draft.colors[0] = value
			"charge": draft.colors[1] = value
			"rim": draft.colors[2] = value
		_changed()

	func roll_design() -> void:
		draft = module.roll(random)
		house_edit.text = str(draft.epithet)
		motto_edit.text = str(draft.motto)
		_changed()

	func _text(key: String, text: String) -> void:
		draft[key] = text
		_changed()

	func _changed() -> void:
		changed_at = float(module.game.clock)
		for tile in tiles: (tile as Control).queue_redraw()
		if preview != null: preview.queue_redraw()
		queue_redraw()

	func dirty() -> bool:
		return JSON.stringify(module.sanitize(draft)) != JSON.stringify(module.spec)

	func _process(_delta: float) -> void:
		if visible: queue_redraw()

	func _draw() -> void:
		if draft.is_empty(): return
		var colors: Array = draft.colors
		var charge := Color(str(colors[1]))
		var font: Font = Holo.body_font if Holo.body_font != null else ThemeDB.fallback_font
		var heading: Font = Holo.title_font if Holo.title_font != null else font
		var w := size.x
		var h := size.y
		var cut := 22.0
		var frame := PackedVector2Array([Vector2(cut, 0), Vector2(w, 0), Vector2(w, h - cut), Vector2(w - cut, h), Vector2(0, h), Vector2(0, cut)])
		draw_colored_polygon(frame, Color(.006, .022, .04, .96))
		draw_circle(Vector2(170, 200), 230, Color(charge, .06))
		frame.append(frame[0])
		draw_polyline(frame, Color(charge, .75), 2.0, true)
		draw_string(heading, Vector2(30, 46), "DEIN WAPPEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
		draw_string(font, Vector2(30, 68), "Es weht über jedem Territorium, das du sicherst.", HORIZONTAL_ALIGNMENT_LEFT, 300, 12, Holo.MUTED)
		# The emblem pops when a choice changes and breathes while it waits.
		var now := float(module.game.clock)
		var pop := 1.0 + .12 * (1.0 - clampf((now - changed_at) / .35, 0.0, 1.0))
		Emblem.draw(self, Vector2(170, 200), 210.0 * pop, draft, true, false, .5 + .5 * sin(now * 2.0))
		draw_multiline_string(heading, Vector2(30, 340), str(draft.get("epithet", "")).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, 182, 15, 2, Color.WHITE)
		draw_multiline_string(font, Vector2(30, 384), "„%s“" % draft.get("motto", ""), HORIZONTAL_ALIGNMENT_LEFT, 182, 13, 4, charge)
		var x := 352.0
		var labels := [["SCHILD", 88.0], ["ZEICHEN", 168.0]]
		for label in labels: draw_string(font, Vector2(x, float(label[1]) - 2.0), label[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Holo.MUTED)
		var y := 96.0 + 58.0 + 26.0 + 2.0 * 52.0 + 26.0
		for k in range(3):
			draw_string(font, Vector2(x, y + 20 + k * 36), ["FELD", "ZEICHEN", "RAND"][k], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Holo.MUTED)
		y += 3 * 36.0 + 8.0
		draw_string(font, Vector2(x, y + 23), "NAME", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Holo.MUTED)
		draw_string(font, Vector2(x, y + 67), "LEITSPRUCH", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Holo.MUTED)
		if dirty(): draw_string(font, Vector2(x, 526), "Geändert · Übernehmen hisst es überall", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Holo.GOLD)

## The design on a banner, as the world will fly it.
class BannerPreview extends Control:
	var editor: Control

	func _draw() -> void:
		var draft: Dictionary = editor.draft
		if draft.is_empty(): return
		var colors: Array = draft.colors
		var field := Color(str(colors[0]))
		var charge := Color(str(colors[1]))
		var rim := Color(str(colors[2]))
		var w := size.x
		var h := size.y
		draw_line(Vector2(-4, -6), Vector2(-4, h + 10), Color("#2a2c33"), 3.0)
		draw_line(Vector2(-8, 0), Vector2(w + 4, 0), rim, 3.0)
		draw_colored_polygon(PackedVector2Array([Vector2(0, 2), Vector2(w, 2), Vector2(w, h), Vector2(w * .5, h * .83), Vector2(0, h)]), field.lerp(charge, .08))
		draw_rect(Rect2(0, 2, w, 8), charge)
		Emblem.draw(self, Vector2(w * .5, h * .4), w * .7, draft)

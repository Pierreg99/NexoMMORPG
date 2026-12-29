extends Control
## A non-interactive readout beside the scrollable settings. All controls also
## work without it on narrow displays. Switching sections never reapplies values.
const Holo = preload("res://scripts/holo_theme.gd")
const Graphics = preload("res://scripts/display.gd")
const Layout = preload("res://scripts/touch_layout.gd")
const Orb = preload("res://scripts/touch_orb.gd")
var game: Node3D
var sections := {}
var selected := {}
var buttons := {}
var device_info: Label
var summary: Label
var cooldown := 0.0
var save_delay := -1.0
var style := ""

func setup(owner: Node3D) -> void:
	game = owner
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()
	game.ui.add_child(self)
	game.menu_tabs.tab_changed.connect(_tab_changed)
	game.menu.visibility_changed.connect(_visibility)

func switches(parent: Control, titles: Array, choose: Callable) -> Array[Button]:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var result: Array[Button] = []
	for index in titles.size():
		var button: Button = game._button(titles[index], row, choose.bind(index))
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 48
		button.add_theme_font_size_override("font_size", 14)
		result.append(button)
	return result

func mark(row: Array[Button], pick: int) -> void:
	for i in row.size():
		var active := i == pick
		row[i].add_theme_color_override("font_color", Holo.GOLD if active else Holo.TEXT)
		row[i].add_theme_stylebox_override("normal", Holo.glass(Holo.GOLD if active else Color(Holo.CYAN, .38), Color("#203536") if active else Color("#081d29"), 8, 4))

func pages(parent: VBoxContainer, titles: Array) -> Array[VBoxContainer]:
	var panels: Array[VBoxContainer] = []
	sections[parent] = panels
	buttons[parent] = switches(parent, titles, choose_page.bind(parent))
	for title in titles:
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation", 7)
		parent.add_child(page)
		panels.append(page)
	choose_page(0, parent)
	return panels

func choose_page(index: int, parent: VBoxContainer) -> void:
	var panels: Array[VBoxContainer] = sections[parent]
	for i in panels.size(): panels[i].visible = i == index
	selected[parent] = index
	mark(buttons[parent], index)
	parent.get_parent().scroll_vertical = 0
	queue_redraw()

func _tab_changed(_tab: int) -> void:
	game.controls.cancel_capture()
	_visibility()

func _visibility() -> void:
	if not game.menu.visible:
		game.controls.cancel_capture()
		flush()
	visible = game.menu.visible and game.menu_tabs.current_tab >= 4 and size.x >= 410
	cooldown = 0.0
	if visible: queue_redraw()

func layout(left: float, bottom: float) -> void:
	size = Vector2(maxf(0, minf(610, game.menu.position.x - left - 22)), 222)
	position = Vector2(left, bottom - size.y)
	_visibility()

func save_later() -> void:
	save_delay = .28

func flush() -> void:
	if save_delay < 0: return
	save_delay = -1
	game._save_progress()

func _process(delta: float) -> void:
	if save_delay >= 0:
		save_delay = maxf(0, save_delay - delta)
		if save_delay == 0: flush()
	if not game.menu.visible or game.menu_tabs.current_tab < 4: return
	cooldown -= delta
	if cooldown > 0: return
	cooldown = .08 if game.menu_tabs.current_tab == 4 else .24
	var id: int = game.controls.active_pad()
	var current: String = game.display.pad_style()
	if current != style:
		style = current
		game.controls.refresh_rows()
	device_info.text = "Kein Gamepad verbunden" if id < 0 else "%s · %s" % [Input.get_joy_name(id), style]
	summary.text = "%s  ·  3D %d %%  ·  %s FPS  ·  MSAA %s" % [Graphics.DETAIL_NAMES[game.quality], roundi(game.settings.render_scale * 100), Graphics.FPS_NAMES[game.settings.fps_limit], Graphics.MSAA_NAMES[game.settings.msaa]]
	# The touch diagram only changes on layout or page changes, which already
	# queue a redraw. Gamepad axes and FPS still update at the live cadence.
	if visible and (game.menu_tabs.current_tab != 4 or selected[game.menu_tabs.get_child(4).get_child(0)] != 1):
		queue_redraw()

func _write(at: Vector2, text: String, color := Holo.TEXT, points := 16, span := -1.0) -> void:
	draw_string(Holo.body_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, span, points, color)

func _touch_preview(width: float) -> void:
	var model: Layout = game.touch_layout
	var profile: Dictionary = game._touch_profile()
	var factor := minf(132 / (Layout.FIELD.y * model.unit), width / model.safe.size.x)
	var bounds := Vector2(model.safe.size.x, Layout.FIELD.y * model.unit)
	var origin := Vector2(24 + (width - bounds.x * factor) * .5, 65)
	var top := Vector2(model.safe.position.x, model.safe.end.y - bounds.y)
	draw_rect(Rect2(origin, bounds * factor), Color(Holo.CYAN, .035))
	draw_rect(Rect2(origin, bounds * factor), Color(Holo.CYAN, .42), false, 1)
	var meter := model.meter_rect()
	draw_rect(Rect2(origin + (meter.position - top) * factor, meter.size * factor), Color(Holo.CYAN, .17))
	for key in Layout.PLACES:
		if key in profile.hidden: continue
		var at := origin + (model.screen(Layout.point(profile.slots[key])) - top) * factor
		var r := model.diameter(profile.slots, key) * factor * .5
		var ink: Color = Orb.COLORS.get(key, Holo.MUTED)
		draw_circle(at, r, Color(ink, .3 * game.settings.touch_opacity), true, -1, true)
		draw_arc(at, r, 0, TAU, 28, ink, 1.3, true)
		if key == "stick": draw_circle(at, r * .34, ink)
		elif key == "switch": draw_line(at - Vector2(r*.55,0), at + Vector2(r*.55,0), ink, 2)

func _draw() -> void:
	if not game.menu.visible: return
	var page: int = game.menu_tabs.current_tab
	var settings: Dictionary = game.settings
	var c: RefCounted = game.controls
	var width := size.x - 48
	var head := "KAMERA UND EINGABE"
	var badge: String = {"touch":"Touch", "pad":game.display.pad_style(), "kbm":"Maus + Tastatur"}[c.device]
	var preview: bool = page == 4 and selected[game.menu_tabs.get_child(4).get_child(0)] == 1
	if preview:
		head = "TOUCH  /  " + str(Layout.TITLES[settings.touch_layout.active]).to_upper()
		badge = "Stick rechts" if settings.left_handed else "Stick links"
	elif page == 6:
		head = "GRAFIK  /  VORSCHAU"
		badge = "%d FPS" % Engine.get_frames_per_second() if game.settings.show_fps else "Live"
	elif page == 5:
		head = "BELEGUNG  /  " + (game.display.pad_style().to_upper() if c.pad_mode else "TASTATUR")
		badge = "Aufnahme" if not c.capturing.is_empty() else "Aktionen"
	draw_style_box(Holo.glass(Holo.CYAN, Color("#071925f5"), 15, 0), Rect2(Vector2.ZERO, size))
	_write(Vector2(24, 34), head, Holo.CYAN, 17)
	_write(Vector2(size.x - 154, 34), badge, Holo.GOLD, 16)
	draw_line(Vector2(24, 48), Vector2(size.x - 24, 48), Color(Holo.CYAN, .34))
	if preview:
		_touch_preview(width)
	elif page == 6:
		var metres := Graphics.view_metres(settings, game.quality)
		var shadow := Graphics.shadow_level(settings, game.quality)
		var fields := [["3D-Auflösung", settings.render_scale, "%d %%" % roundi(settings.render_scale * 100)],
			["Sichtweite", metres / 8000, "%.1f km" % (metres / 1000)], ["Schatten", shadow / 2.0, Graphics.SHADOW_NAMES[shadow+1]]]
		for i in fields.size():
			var y := 79 + i * 40
			_write(Vector2(24, y), fields[i][0])
			var rail := Rect2(155, y - 10, width - 210, 6)
			draw_rect(rail, Color(Holo.CYAN, .15))
			rail.size.x *= fields[i][1]
			draw_rect(rail, Holo.CYAN if i != 1 else Holo.STAMINA)
			_write(Vector2(size.x - 90, y), fields[i][2], Holo.TEXT, 15)
		_write(Vector2(24, 199), "Bei Ruckeln zuerst 3D-Auflösung oder Schatten senken.", Holo.MUTED, 14, width)
	elif page == 5:
		var actions := ["jump","interact","sprint","map","photo","identity"]
		if c.group == 1: actions = ["attack","dodge","block","heal","lock","class_skill"]
		elif c.group == 2: actions = ["dragon","grapple","vehicle","aircraft","eye","ult1"]
		for i in actions.size():
			var action: String = actions[i]
			var key: String = c._pad_label(c.bindings.get(action)).trim_prefix("Steuerkreuz ") if c.pad_mode else "–"
			var keys: Array = c.keys_of(action)
			if not c.pad_mode and not keys.is_empty(): key = c.key_name(keys[0])
			var x := 24.0 + (i % 2) * width * .5
			var y := 82 + int(i / 2.0) * 44
			draw_style_box(Holo.glass(Holo.GOLD if c.capturing == action else Holo.CYAN, Color("#113343"), 6, 0), Rect2(x, y-21, 76, 30))
			_write(Vector2(x + 8, y), key, Holo.TEXT, 14, 64)
			var labels := ["Sprung","Aktion","Sprint","Karte","Foto","Wappen"]
			if c.group == 1: labels = ["Angriff","Ausweichen","Block","Heilen","Ziel","Klasse"]
			elif c.group == 2: labels = ["Drache","Haken","Fahrzeug","Flieger","Auge","Overdrive 1"]
			_write(Vector2(x + 84, y), labels[i], Holo.TEXT, 15, width * .5 - 86)
		_write(Vector2(24, 205), "Esc / Start bleiben für das Menü reserviert.", Holo.MUTED, 14)
	else:
		var index: int = selected[game.menu_tabs.get_child(4).get_child(0)]
		if index == 2:
			var id: int = c.active_pad()
			for i in 2:
				var at := Vector2(24 + (.25 + i * .5) * width, 117)
				var axis := Vector2.ZERO
				if id >= 0:
					axis = Vector2(Input.get_joy_axis(id, JOY_AXIS_LEFT_X), Input.get_joy_axis(id, JOY_AXIS_LEFT_Y)) if i == 0 else c.right_stick()
				draw_arc(at, 49, 0, TAU, 48, Holo.CYAN, 2, true)
				draw_line(at - Vector2(48, 0), at + Vector2(48, 0), Color(Holo.CYAN, .22))
				draw_line(at - Vector2(0, 48), at + Vector2(0, 48), Color(Holo.CYAN, .22))
				draw_circle(at, 49 * settings.pad_deadzone, Color(Holo.GOLD, .38))
				draw_circle(at + axis.limit_length() * 49, 6, Holo.CYAN)
				_write(at + Vector2(-36, 72), "Bewegen" if i == 0 else "Kamera")
			_write(Vector2(24, 212), "Gold markiert die Totzone.", Holo.GOLD, 14)
		else:
			var hints := [
				["Maus · rechte Taste halten und ziehen", "Gamepad · rechter Stick", "Touch · über die freie Fläche wischen"],
				[],
				[], ["Parade oder präzises Ausweichen lädt ein Echo.", "3 s Zeit · Angriff antippen für +50 % Schaden.", "Halten setzt Gegner im Umkreis fest."]]
			for i in 3: _write(Vector2(24, 87 + 45 * i), hints[index][i], Holo.TEXT, 17, width)

extends VBoxContainer
## A collapsible navigator in Reise. All choices are ordinary focusable
## buttons usable by touch, keyboard and controller. Browsing never travels.
const Chronicle = preload("res://scripts/chronicle.gd")
const Portrait = preload("res://shaders/planet_disc.gdshader")
const Holo = preload("res://scripts/holo_theme.gd")

var game: Node3D
var selected := -1
var era := Chronicle.PRESENT
var planets := {}
var eras: Array[Button] = []
var opener: Button
var panel: VBoxContainer
var globe: ShaderMaterial
var preview: Control
var disc: ColorRect
var portrait: ColorRect
var scroll: ScrollContainer
var planet_title: Label
var summary: Label
var mission: Label
var hint: Label
var launch: Button

func setup(owner: Node3D) -> void:
	game = owner
	name = "Zeitreise"
	add_theme_constant_override("separation", 6)
	opener = game._button("", self, _toggle)
	opener.add_theme_color_override("font_color", Holo.GOLD)
	opener.custom_minimum_size.y = 48
	panel = VBoxContainer.new()
	panel.visible = false
	panel.add_theme_constant_override("separation", 6)
	add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	disc = ColorRect.new()
	disc.custom_minimum_size = Vector2(108, 108)
	disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	globe = ShaderMaterial.new()
	globe.shader = Portrait
	disc.material = globe
	row.add_child(disc)
	preview = Control.new()
	preview.name = "Orbit"
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.visible = false
	game.ui.add_child(preview)
	portrait = ColorRect.new()
	portrait.material = globe
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.add_child(portrait)
	preview.draw.connect(_draw_preview)
	scroll = game.menu_tabs.get_child(0) as ScrollContainer
	scroll.get_v_scroll_bar().value_changed.connect(func(_value: float): _show_preview())
	panel.visibility_changed.connect(_show_preview)
	panel.resized.connect(_show_preview)
	var intro := VBoxContainer.new()
	row.add_child(intro)
	intro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	intro.alignment = BoxContainer.ALIGNMENT_CENTER
	planet_title = Holo.title(game._label("", intro, 16), 16)
	summary = game._label("", intro, 14)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	panel.add_child(grid)
	for index in range(game.worlds.size()):
		var world: Dictionary = game.worlds[index]
		if not Chronicle.TALES.has(str(world.id)): continue
		var button := _choice(str(world.name), grid, choose_planet.bind(index))
		planets[index] = button
		if selected == -1: selected = index
	var phases := HBoxContainer.new()
	panel.add_child(phases)
	for i in range(Chronicle.ERAS.size()):
		var era_button := _choice(Chronicle.ERAS[i], phases, choose_era.bind(i))
		var tint := Color(Chronicle.LIGHT[i])
		era_button.add_theme_stylebox_override("pressed", Holo._button(Color(tint, .26), tint, 2))
		era_button.add_theme_stylebox_override("hover_pressed", Holo._button(Color(tint, .31), tint, 2))
		eras.append(era_button)
	mission = game._label("", panel, 14)
	launch = game._button("", panel, _launch)
	launch.custom_minimum_size.y = 48
	launch.add_theme_font_size_override("font_size", 15)
	hint = game._label("", panel, 13)
	hint.add_theme_color_override("font_color", Holo.MUTED)
	visible = selected >= 0
	sync()

func _choice(text: String, parent: Control, handler: Callable) -> Button:
	var button: Button = game._button(text, parent, handler)
	button.custom_minimum_size.y = 48
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.toggle_mode = true
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return button

func _toggle() -> void:
	game.watch_panel.panel.hide()
	game.watch_panel.refresh()
	panel.visible = not panel.visible
	sync()
	if not panel.visible: return
	# Wait for the grid to have real coordinates. Otherwise the first gamepad
	# focus can be clipped and the launch button can fall below the phone screen.
	await get_tree().process_frame
	if not panel.is_visible_in_tree(): return
	scroll.ensure_control_visible(panel)
	_show_preview()
	if game.controls.device == "pad": planets[selected].grab_focus()

func sync() -> void:
	if selected == -1: return
	if planets.has(game.selected_world): selected = game.selected_world
	choose_planet(selected)

func choose_planet(index: int) -> void:
	if not planets.has(index): return
	selected = index
	var step: int = game.chronicle.stage(str(game.worlds[index].id))
	choose_era(step if step < Chronicle.ERAS.size() else Chronicle.PRESENT)

func choose_era(phase: int) -> void:
	if not game.chronicle.supports(selected, phase): return
	era = phase
	var world: Dictionary = game.worlds[selected]
	var planet := str(world.id)
	var tale: Dictionary = Chronicle.TALES[planet]
	var history: Chronicle = game.chronicle
	var step := history.stage(planet)
	var completed := 0
	for index in planets:
		planets[index].set_pressed_no_signal(index == selected)
		var done := history.stage(str(game.worlds[index].id)) == Chronicle.ERAS.size()
		if done: completed += 1
		planets[index].text = ("✓ " if done else "") + str(game.worlds[index].name)
	for i in range(eras.size()):
		eras[i].set_pressed_no_signal(i == era)
		eras[i].text = ("✓ " if i < step else "") + str(Chronicle.ERAS[i])
	opener.text = "Zeitreise   ·   %d/%d Zeitlinien   %s" % [completed, planets.size(), "−" if panel.visible else "+"]
	planet_title.text = str(world.name).to_upper()
	planet_title.add_theme_color_override("font_color", Color(world.accent).lightened(.28))
	summary.text = "%.2f g   ·   Stufe %d\n%s\n%s" % [float(world.gravity), 1 + int(world.difficulty) * 2, tale.title, history.date(planet, era)]
	globe.set_shader_parameter("ocean", Color(world.get("water", world.sky[0])))
	globe.set_shader_parameter("land", Color(world.ground_layer[0]))
	globe.set_shader_parameter("air", Color(world.accent))
	globe.set_shader_parameter("rings", planet in ["borealis", "vespera"])
	globe.set_shader_parameter("planet_seed", float(selected) * 13.42)
	globe.set_shader_parameter("era", float(era))
	globe.set_shader_parameter("ice", planet == "borealis")
	globe.set_shader_parameter("volcanic", planet == "ferrum")
	preview.queue_redraw()
	var here: bool = game.selected_world == selected and history.era == era
	var phase_color := Color(Chronicle.LIGHT[era]).lightened(.28)
	mission.add_theme_color_override("font_color", phase_color)
	var instruction: String = tale.actions[era]
	if step == Chronicle.ERAS.size():
		instruction = tale.end
	elif step != era:
		instruction = "Weiter in der %s · %s" % [Chronicle.ERAS[step], tale.sites[step]]
	mission.text = "Zeitanker · %s   ·   %d/3\n%s" % [tale.sites[era], step, instruction]
	launch.disabled = here and not history.can_guide()
	if here:
		launch.text = "Du bist hier" if launch.disabled else "Kamera zum Zeitanker ausrichten"
	else:
		launch.text = "Sprung nach %s · %s" % [world.name, Chronicle.ERAS[era]]
	hint.text = "Am Zeitanker zu Fuß interagieren. Rucksack und Fortschritt bleiben in jeder Epoche erhalten."

func _launch() -> void:
	if game.selected_world == selected and game.chronicle.era == era:
		game.chronicle.look_at_anchor()
	elif not game.warp.start(selected, era): return
	panel.visible = false
	sync()

# Only draw the full ephemeris beside Reise when it fits inside the safe area.
# The same material stays in the compact portrait for narrower screens.
func layout_preview() -> void:
	preview.position = Vector2(game.hud.position.x, game.menu.position.y)
	preview.size = Vector2(maxf(0, game.menu.position.x - preview.position.x - 16), game.menu.size.y)
	var diameter := maxf(0, minf(preview.size.x, preview.size.y - 148))
	portrait.size = Vector2.ONE * diameter
	portrait.position = (preview.size - portrait.size) * .5 - Vector2(0, 5)
	disc.visible = preview.size.x < 588 or preview.size.y < 500
	_show_preview()
	preview.queue_redraw()

func _show_preview() -> void:
	preview.visible = (not disc.visible and panel.is_visible_in_tree()
		and panel.get_global_rect().intersects(scroll.get_global_rect()))

func _draw_preview() -> void:
	if selected == -1: return
	var world: Dictionary = game.worlds[selected]
	var planet := str(world.id)
	var tale: Dictionary = Chronicle.TALES[planet]
	var step: int = game.chronicle.stage(planet)
	var bounds := Rect2(Vector2.ZERO, preview.size)
	var accent := Color(world.accent).lightened(.28)
	var phase := Color(Chronicle.LIGHT[era])
	preview.draw_style_box(Holo.glass(accent, Color("#04101df7")), bounds)
	var stars := RandomNumberGenerator.new()
	stars.seed = 941 + selected
	for i in 224:
		var point := Vector2(stars.randf(), stars.randf()) * bounds.size
		preview.draw_circle(point, stars.randf_range(.45, 1.5), Color(Holo.TEXT, stars.randf_range(.12, .62)), true, -1.0, true)
	var center := portrait.get_rect().get_center()
	var radius := portrait.size.x * .393
	for arc in 4:
		var start := arc * PI / 2.0
		preview.draw_arc(center, radius, start + .08, start + 1.49, 64, Color(accent, .33), 1.0, true)
		for tick in 9:
			var dir := Vector2.RIGHT.rotated(start + float(tick) * PI / 18.0)
			preview.draw_line(center + dir * (radius + 4), center + dir * (radius + (16 if tick == 0 else 8)), Color(accent, .65), 1.35, true)
	preview.draw_string(Holo.body_font, Vector2(28, 35), "STERNENKARTE   /   %02d" % (planets.keys().find(selected) + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, accent)
	preview.draw_string(Holo.title_font, Vector2(26, 73), str(world.name).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Holo.TEXT)
	preview.draw_string(Holo.body_font, Vector2(0, 38), str(tale.title), HORIZONTAL_ALIGNMENT_RIGHT, bounds.size.x - 28, 20, Holo.GOLD)
	var cell := (bounds.size.x - 36) / 3.0
	var y := bounds.end.y - 74
	preview.draw_line(Vector2(18 + cell * .5, y), Vector2(bounds.end.x - 18 - cell * .5, y), Color(Holo.MUTED, .5), 1.5)
	for i in 3:
		var x := 18 + cell * i
		var point := Vector2(x + cell * .5, y)
		var tint := phase if era == i else Holo.MUTED
		if i == era: preview.draw_circle(point, 11, phase, false, 1.4, true)
		preview.draw_circle(point, 6, Holo.STAMINA if i < step else tint, true, -1, true)
		var date: String = game.chronicle.date(planet, i)
		preview.draw_string(Holo.body_font, Vector2(x, y + 29), date, HORIZONTAL_ALIGNMENT_CENTER, cell, 15, tint)
		var site := ("✓ " if i < step else "") + str(tale.sites[i])
		preview.draw_string(Holo.body_font, Vector2(x, y + 54), site, HORIZONTAL_ALIGNMENT_CENTER, cell, 18, Holo.TEXT if i == era else Holo.MUTED)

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
	var disc := ColorRect.new()
	disc.custom_minimum_size = Vector2(108, 108)
	disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	globe = ShaderMaterial.new()
	globe.shader = Portrait
	disc.material = globe
	row.add_child(disc)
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
	panel.visible = not panel.visible
	sync()
	if not panel.visible: return
	# Wait for the grid to have real coordinates. Otherwise the first gamepad
	# focus can be clipped and the launch button can fall below the phone screen.
	await get_tree().process_frame
	if not panel.is_visible_in_tree(): return
	var scroll := game.menu_tabs.get_current_tab_control() as ScrollContainer
	scroll.ensure_control_visible(panel)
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

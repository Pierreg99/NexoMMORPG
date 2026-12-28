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
var launch: Button

func setup(owner: Node3D) -> void:
	game = owner
	name = "Zeitreise"
	add_theme_constant_override("separation", 6)
	opener = game._button("", self, _toggle)
	opener.add_theme_color_override("font_color", Holo.GOLD)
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
		eras.append(_choice(Chronicle.ERAS[i], phases, choose_era.bind(i)))
	mission = game._label("", panel, 14)
	launch = game._button("", panel, _launch)
	var hint: Label = game._label("Am Zeitanker interagieren. Die Aktion in jeder Epoche verändert die nächste. Rucksack und Kampagne reisen mit.", panel, 13)
	hint.add_theme_color_override("font_color", Holo.MUTED)
	visible = selected >= 0
	sync()

func _choice(text: String, parent: Control, handler: Callable) -> Button:
	var button: Button = game._button(text, parent, handler)
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.toggle_mode = true
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return button

func _toggle() -> void:
	panel.visible = not panel.visible
	sync()
	if panel.visible and game.controls.device == "pad": planets[selected].grab_focus()

func sync() -> void:
	if selected == -1: return
	if planets.has(game.selected_world): selected = game.selected_world
	choose_planet(selected)

func choose_planet(index: int) -> void:
	if not planets.has(index): return
	selected = index
	var step: int = game.chronicle.stage(str(game.worlds[index].id))
	choose_era(step if step < 3 else Chronicle.PRESENT)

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
		if history.stage(str(game.worlds[index].id)) == 3: completed += 1
	for i in range(eras.size()): eras[i].set_pressed_no_signal(i == era)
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
	mission.text = "%s  ·  %d/3\n%s" % [tale.sites[era], step, history.next_action(planet)]
	launch.disabled = game.selected_world == selected and history.era == era
	launch.text = "Du bist hier" if launch.disabled else "Sprung nach %s · %s" % [world.name, Chronicle.ERAS[era]]

func _launch() -> void:
	if game.warp.start(selected, era):
		panel.visible = false
		sync()

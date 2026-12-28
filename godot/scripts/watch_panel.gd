extends VBoxContainer
## The actual mission and camp controls always remain in the scrollable travel
## tab. The optional wide view is a read-only chart of the 24 collected stars.
const Holo = preload("res://scripts/holo_theme.gd")
const Emblem = preload("res://scripts/territory_emblem.gd")
const Watch = preload("res://scripts/star_watch.gd")
var game: Node3D
var watch: Watch
var opener: Button
var panel: VBoxContainer
var title: Label
var story: Label
var goal: Label
var start: Button
var route: Button
var fire_text: Label
var hours: Array[Button] = []
var kitchen: Button
var pause: Button
var skills: Array[Button] = []
var bonus: Label
var chart: Control
var scroll: ScrollContainer
var stamp := ""

func setup(owner: Node3D, sound_tab: VBoxContainer) -> void:
	game = owner
	watch = game.watch
	opener = _button("Sternwacht", self, _toggle)
	opener.add_theme_color_override("font_color", Watch.TINT)
	panel = VBoxContainer.new()
	panel.visible = false
	panel.add_theme_constant_override("separation", 6)
	add_child(panel)
	title = Holo.title(game._label("", panel, 17), 17)
	story = game._label("", panel, 15)
	goal = game._label("", panel, 14)
	goal.add_theme_color_override("font_color", Watch.TINT)
	start = _button("", panel, _begin)
	route = _button("", panel, _path)
	fire_text = game._label("", panel, 14)
	fire_text.add_theme_color_override("font_color", Holo.GOLD)
	var row := HBoxContainer.new()
	panel.add_child(row)
	for hour in [6, 12, 18, 22]:
		hours.append(_button("%02d Uhr" % hour, row, _rest.bind(hour)))
	kitchen = _button("Lagerküche · Zum Inventar", panel, _kitchen)
	pause = _button("", panel, _pause)
	var bar := HBoxContainer.new()
	panel.add_child(bar)
	for i in 3:
		skills.append(_button(Watch.BOONS[i], bar, _choose.bind(i)))
	bonus = game._label("", panel, 14)
	chart = Control.new()
	chart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chart.visible = false
	game.ui.add_child(chart)
	chart.draw.connect(_draw_chart)
	scroll = game.menu_tabs.get_child(0)
	scroll.get_v_scroll_bar().value_changed.connect(func(_value: float): _visible_chart())
	panel.visibility_changed.connect(_visible_chart)
	panel.resized.connect(_visible_chart)
	for key in ["ambience", "effects"]:
		var text := "Umgebung" if key == "ambience" else "Effekte"
		var label: Label = game._label(text, sound_tab, 15)
		var slider := HSlider.new()
		slider.custom_minimum_size.y = 48
		slider.max_value = 100
		slider.step = 5
		slider.value = roundf(float(game.soundscape.get(key)) * 100)
		label.text = "%s · %d %%" % [text, slider.value]
		sound_tab.add_child(slider)
		slider.value_changed.connect(func(value: float):
			game.soundscape.set(key, value / 100.0)
			label.text = "%s · %d %%" % [text, value]
			if key == "effects": game.soundscape.cue("glass", .32)
			game.settings_panel.save_later())
	refresh()

func _button(text: String, parent: Control, handler: Callable) -> Button:
	var button: Button = game._button(text, parent, handler)
	button.custom_minimum_size.y = 48
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 14)
	return button

func _toggle() -> void:
	if panel.visible:
		panel.hide()
		refresh()
	else: _open()

func open_camp() -> void:
	game.menu_tabs.current_tab = 0
	if not game.menu_open: game._toggle_menu()
	_open()

func _open() -> void:
	game.star_chart.panel.hide()
	game.star_chart.sync()
	panel.show()
	refresh()
	for i in 2: await get_tree().process_frame
	if not panel.is_visible_in_tree(): return
	scroll.ensure_control_visible(panel)
	_visible_chart()
	if game.controls.device == "pad":
		if start.visible: start.grab_focus()
		elif not hours[0].disabled: hours[0].grab_focus()
		else: pause.grab_focus()

func _begin() -> void:
	if watch.stage() == Watch.WAITING: watch.accept()
	var at: Variant = watch.target()
	if at != null:
		var offset: Vector3 = at - game.player.position
		game.camera_rig.rotation.y = atan2(-offset.x, -offset.z)
		game.camera_pitch.rotation.x = -.16
		game.looked_at = game.clock
		game.immersion_wake = game.clock
	game._toggle_menu()

func _path() -> void:
	watch.hunt = not watch.hunt
	refresh()
	game._save_progress()

func _kitchen() -> void:
	game.menu_tabs.current_tab = 1
	await get_tree().process_frame
	var gear := game.menu_tabs.get_child(1) as ScrollContainer
	if not gear.is_visible_in_tree(): return
	gear.ensure_control_visible(game.kitchen.buttons[-1])
	if game.controls.device == "pad":
		for button in game.kitchen.buttons:
			if not button.disabled:
				button.grab_focus()
				return
		game.inventory_select.grab_focus()

func _pause() -> void:
	game.solar.running = not game.solar.running
	refresh()
	game._save_progress()

func _choose(i: int) -> void:
	if watch.all_boons or watch.total() < Watch.UNLOCK[i]: return
	watch.boon = -1 if watch.has_boon(i) else i
	game._save_progress()
	refresh()

func _rest(hour: int) -> void:
	if watch.rest(hour): game._toggle_menu()

func refresh() -> void:
	var count := watch.total()
	opener.text = "Sternwacht  ·  %d/24   |   Lagerfeuer  ·  %s   %s" % [count, game.solar.time_text(), "−" if panel.visible else "+"]
	if not panel.visible: return
	var step := watch.stage()
	var notes: Array = Watch.STORIES[watch.id()]
	title.text = notes[0]
	story.text = notes[2 if step == Watch.LIT else 1]
	goal.text = watch.task()
	if step == Watch.WAITING: goal.text = "Spur am Erinnerungsstein finden · 150 Basis-EP"
	if step == Watch.LIT: goal.text = "✓ Signal entzündet · Stern gesichert"
	start.visible = step != Watch.LIT
	start.text = "Auftrag annehmen" if step == Watch.WAITING else "Zum Ziel blicken"
	start.disabled = watch.stones.size() < 2 or game.dungeons.inside()
	route.visible = step == Watch.SEARCH
	route.text = "Andere Spur zeigen · Nachtstein" if watch.hunt else "Andere Spur zeigen · Zwei Patrouillen"
	var safe := watch.safe()
	kitchen.visible = watch.nearby()
	fire_text.text = "Rasten · Leben und Ausdauer auffüllen" if safe else ("Rast erst nach dem Kampf" if watch.nearby() else "Zum Rasten ans Feuer im Expeditionslager gehen")
	for button in hours: button.disabled = not safe
	pause.text = "Tageszeit anhalten" if game.solar.running else "Tageszeit weiterlaufen lassen"
	for i in 3:
		skills[i].disabled = watch.all_boons or count < Watch.UNLOCK[i]
		skills[i].text = ("✓ " if watch.has_boon(i) else "") + Watch.BOONS[i]
	bonus.text = "Segen ab 1 / 3 / 6 Sternen · Einer zugleich"
	if watch.boon >= 0: bonus.text = Watch.BONUS[watch.boon] + " · Erneut wählen zum Ablegen"
	if watch.all_boons: bonus.text = "24 Sterne · Alle drei Segen wirken zusammen"
	var key := "%s %d %d %d %s" % [watch.id(), step, count, watch.boon, game.solar.time_text()]
	if stamp != key:
		stamp = key
		chart.queue_redraw()

func layout_chart() -> void:
	chart.position = game.star_chart.preview.position
	chart.size = game.star_chart.preview.size
	_visible_chart()
	chart.queue_redraw()

func _visible_chart() -> void:
	chart.visible = chart.size.x >= 588 and chart.size.y >= 500 and panel.is_visible_in_tree() and panel.get_global_rect().intersects(scroll.get_global_rect())

func _draw_chart() -> void:
	var size_px := chart.size
	var center := size_px * Vector2(.5, .52)
	var radius := minf(size_px.x * .38, (size_px.y - 190) * .46)
	chart.draw_style_box(Holo.glass(Watch.TINT, Color("#04111ef6")), Rect2(Vector2.ZERO, size_px))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1149
	for i in 320:
		chart.draw_circle(Vector2(rng.randf(), rng.randf()) * size_px, rng.randf_range(.45, 1.65), Color(Holo.TEXT, rng.randf_range(.08, .42)))
	chart.draw_string(Holo.body_font, Vector2(26, 34), "STERNWACHT    /    %02d VON 24" % watch.total(), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Watch.TINT)
	chart.draw_string(Holo.title_font, Vector2(24, 74), str(game.worlds[game.selected_world].name).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Holo.TEXT)
	chart.draw_string(Holo.title_font, Vector2(0, 40), game.solar.time_text(), HORIZONTAL_ALIGNMENT_RIGHT, size_px.x - 26, 21, Holo.GOLD)
	for i in 3:
		var r := radius * (.57 + i * .215)
		var count := 12 if i == 2 else 6
		chart.draw_arc(center, r, 0, TAU, 120, Color(Watch.TINT, .23), 1.5, true)
		for j in count:
			var idx := [18, 12, 0][i] as int
			idx += j
			var key := str(game.worlds[idx].id)
			var pos := center + Vector2.UP.rotated((j + .25 * i) * TAU / count) * r
			var lit: bool = watch.stages.get(key, 0) == Watch.LIT
			var color := Holo.GOLD if idx == game.selected_world else Watch.TINT if lit else Holo.MUTED
			if idx == game.selected_world:
				chart.draw_arc(pos, 18, 0, TAU, 32, color, 1.5, true)
			if lit:
				chart.draw_line(center, pos, Color(color, .32), 1.2, true)
				for k in 6: chart.draw_circle(pos, 14.0 - k * 1.5, Color(color, .1))
			chart.draw_circle(pos, 7, color, lit, -1 if lit else 1.5, true)
			if idx == game.selected_world: chart.draw_circle(pos, 3.0, color)
	Emblem.draw(chart, center, radius * .72, game.territories.spec(watch.id()), watch.stage() == Watch.LIT, false, .65)
	chart.draw_string(Holo.body_font, Vector2(0, size_px.y - 55), "Außen · Kampagne      /      Mitte · Reiche      /      Innen · Planeten", HORIZONTAL_ALIGNMENT_CENTER, size_px.x, 16, Holo.MUTED)
	var next := "Alle Signale entzündet"
	for i in 3:
		if watch.total() < Watch.UNLOCK[i]:
			next = "%s bei %d  ·  %s" % [Watch.BOONS[i], Watch.UNLOCK[i], Watch.BONUS[i]]
			break
	if watch.total() >= 6 and watch.total() < 12: next = "12 Sterne   ·   Mahlzeiten wirken acht Minuten"
	if watch.total() >= 12 and watch.total() < 24: next = "24 Sterne   ·   Alle Segen gleichzeitig"
	chart.draw_string(Holo.body_font, Vector2(0, size_px.y - 23), next, HORIZONTAL_ALIGNMENT_CENTER, size_px.x, 18, Watch.TINT)

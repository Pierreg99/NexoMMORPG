extends SceneTree
## Exercise real planet scenes, era changes, action prompts and isolated disk saves.
const Chronicle = preload("res://scripts/chronicle.gd")
var failures := PackedStringArray()
var rows := []
var game: Node3D
var history: Chronicle
var report_path := ProjectSettings.globalize_path("res://../build/godot/chronicle-report.json")

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--chronicle-report="): report_path = arg.trim_prefix("--chronicle-report=")
	_run.call_deferred()

func _check(condition: bool, message: String) -> bool:
	if not condition:
		failures.append(message)
		push_error(message)
	return condition

func _at_anchor() -> bool:
	if not _check(is_instance_valid(history.beacon), "Missing time anchor on " + history.id()): return false
	var at := history.beacon.global_position
	_check(at.y > game.terrain_field.water_level, "Dry time anchor on " + history.id())
	var stones: Node3D = game.world_root.get_node("RockColliders")
	_check(stones.get_child_count() > 0, "Solid rocks on " + history.id())
	for rock in stones.get_children():
		var offset: Vector3 = rock.global_position - at
		_check(Vector2(offset.x, offset.z).length() > Chronicle.REACH + rock.shape.radius, "Rock clear of the time anchor on " + history.id())
	game.player.position = at + Vector3.UP * .25
	_check(history.guidance().is_empty(), "Prompt replaces guidance in reach")
	_check(game._interaction_prompt().begins_with("E / Y"), "Context action at the time anchor")
	_check(game._extra_markers().any(func(m: Array) -> bool: return str(m[3]).begins_with("Zeitanker")), "Time anchor map marker")
	return true

func _visit(index: int) -> void:
	var planet := str(game.worlds[index].id)
	var material := str(game.worlds[index].material)
	var before := int(game.inventory.get(material, 0))
	var money := int(game.gold)
	var initial_xp := int(game.xp)
	var original: Dictionary = game.worlds[index].duplicate(true)
	var sky := []
	var places := []
	if not _check(game.warp.start(index, Chronicle.FUTURE), "Visit future first on " + planet): return
	_check(not game.camp_kits.door.is_empty(), "Arrival building on " + planet)
	_check(game.world_links.gates.size() == game.world_links.links_of(planet).size(), "All star lifts on " + planet)
	_check(game.terrain_field.id == planet and game.terrain_field.radius >= 900, "Independent heightfield on " + planet)
	_check(game.realm_sets.built.size() >= 2, "Planet landmark on " + planet)
	game._interact()
	_check(history.stage(planet) == 0, "Stay out of range at camp")
	if not _at_anchor(): return
	game._interact()
	_check(history.stage(planet) == 0 and history.era == Chronicle.PAST and game.gold == money, "No out-of-order loot")
	for phase in range(3):
		_check(history.era == phase and game.selected_world == index, "Jump to %s on %s" % [Chronicle.ERAS[phase], planet])
		_check(not game.warp.start(index, phase), "Reject a redundant jump")
		if not _at_anchor(): return
		sky.append(game.env.environment.sky.sky_material.get_shader_parameter("zenith"))
		places.append(str(history.beacon.position))
		_check(history.lens.get_shader_parameter("stage") == float(phase), "Clock displays progress on arrival")
		if phase == Chronicle.FUTURE:
			game.inventory[material] = game.MAX_STACK
			game._interact()
			_check(history.stage(planet) == phase and game.inventory[material] == game.MAX_STACK and game.gold == money and game.xp == initial_xp, "Full stack keeps the reward pending")
			game.inventory[material] = before
			game.gold = game.MAX_GOLD
			game._interact()
			_check(history.stage(planet) == phase and game.inventory[material] == before and game.gold == game.MAX_GOLD and game.xp == initial_xp, "Gold cap keeps the reward pending")
			game.gold = money
		game._interact()
		_check(history.stage(planet) == phase + 1, "Advance exactly one stage on " + planet)
		_check(history.lens.get_shader_parameter("stage") == float(phase + 1), "Clock records the intervention")
		if phase != Chronicle.FUTURE: game._interact()
		await process_frame
	_check(sky[0] != sky[1] and sky[0] != sky[2] and sky[1] != sky[2], "Distinct skies on " + planet)
	_check(places[0] != places[1] and places[1] != places[2], "Distinct destinations on " + planet)
	_check(game.worlds[index] == original, "Base world is unchanged")
	_check(game.inventory.get(material, 0) == before + 1 and game.gold == money + Chronicle.REWARD_GOLD and game.xp > initial_xp, "One relic and reward on " + planet)
	game._interact()
	_check(history.era == Chronicle.PRESENT, "Return to the present")
	_check(game.inventory.get(material, 0) == before + 1 and game.gold == money + Chronicle.REWARD_GOLD, "No repeat loot")
	rows.append({"planet": planet, "eras": 3, "relic": material, "sites": places, "gates": game.world_links.gates.size()})
	print("Checked ", rows[-1])

func _pad(code: JoyButton) -> void:
	for pressed in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = code
		event.pressed = pressed
		root.push_input(event, true)

func _tap(button: Button) -> void:
	# Android turns taps into left button events for the menu. Dispatch them
	# through the viewport so the layout and scroll bounds are exercised too.
	var center := button.get_global_rect().get_center()
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = center
		event.global_position = center
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event, true)

func _chart(planets: Array) -> void:
	var chart = game.star_chart
	var previous := int(game.selected_world)
	_check(chart.planets.keys() == planets and chart.eras.size() == 3, "All destinations in Reise")
	game.test_mode = false
	game.camp_kits.use_door = true
	game.reduced_motion = false
	game.controls.device = "pad"
	game._toggle_menu()
	await process_frame
	chart.opener.grab_focus()
	_pad(JOY_BUTTON_A)
	for i in 3: await process_frame
	_check(chart.panel.visible and root.gui_get_focus_owner() == chart.planets[planets[0]], "Open the planet grid with the controller")
	_check(not game.hud.visible and not game.territories.card.visible, "Arrival and status do not overlap Reise")
	_check(chart.preview.is_visible_in_tree() and not chart.preview.get_global_rect().intersects(game.menu.get_global_rect()), "Timeline sits beside Reise")
	# Simulate safe insets leaving too little room for a second panel.
	var original_menu_position: Vector2 = game.menu.position
	game.menu.position.x = game.hud.position.x + 450
	chart.layout_preview()
	_check(not chart.preview.visible and chart.disc.is_visible_in_tree(), "Fallback portrait on narrow screens")
	game.menu.position = original_menu_position
	chart.layout_preview()
	for i in 2: await process_frame
	for button in chart.planets.values() + chart.eras + [chart.launch]:
		var rect: Rect2 = button.get_global_rect()
		_check(rect.size.y >= 48 and game.menu_tabs.get_child(0).get_global_rect().encloses(rect), "Planet chart fits the scroll area: " + button.text)
	# Navigate across the three-column grid to Vespera and then down
	# to the future, without using mouse focus or emitting signals directly.
	for code in [JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_A, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_A]:
		_pad(code)
	_check(chart.selected == planets[-1] and chart.era == Chronicle.FUTURE and game.selected_world == previous, "Browsing does not jump")
	_pad(JOY_BUTTON_DPAD_DOWN)
	_pad(JOY_BUTTON_A)
	_check(not game.menu_open and not chart.panel.visible and not chart.preview.visible and game.warp.active() and game.warp.overlay.visible, "Animated launch closes Reise")
	_check(not game.warp.start(planets[1]), "Block competing jumps")
	game.warp.phase_start -= game.warp.RISE + .1
	game.warp.update()
	_check(game.selected_world == planets[-1] and history.era == Chronicle.FUTURE and game.warp.arrived, "Warp keeps its destination and era")
	game.warp.phase_start -= game.warp.FADE + .1
	game.warp.update()
	_check(not game.warp.active() and not game.warp.overlay.visible, "Arrival fades out")
	game.controls.device = "touch"
	game.reduced_motion = true
	if not game.menu_open: game._toggle_menu()
	await process_frame
	_tap(chart.opener)
	for i in 3: await process_frame
	_tap(chart.planets[planets[0]])
	_tap(chart.eras[Chronicle.PAST])
	_tap(chart.launch)
	_check(not game.menu_open and game.selected_world == planets[0] and history.era == Chronicle.PAST and not game.warp.active() and not game.warp.overlay.visible, "Tap to jump without a flash in reduced motion")
	var position: Vector3 = game.player.position
	var goal: Dictionary = game._current_objective()
	if not game.menu_open: game._toggle_menu()
	await process_frame
	_tap(chart.opener)
	for i in 3: await process_frame
	_tap(chart.launch)
	_check(not game.menu_open and position == game.player.position and history.guidance().begins_with("↑ Zeitanker"), "Align the camera without moving")
	_check(game.objective_text.text == game._objective_hint(goal) and game.timeline_text.visible, "Time guidance keeps the campaign objective")
	if game.menu_open: game._toggle_menu()
	game.test_mode = true
	game.camp_kits.use_door = false

func _run() -> void:
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	game.save_path = "user://nexo_time_test_%d.json" % OS.get_process_id()
	game.set_process(false)
	game.set_physics_process(false)
	game.display.use_profile(0)
	history = game.chronicle
	_check(game.health == game._max_health(game._player_level()), "First arrival starts at the selected class health cap")
	_check(not game.warp.start(0, Chronicle.PAST) and not game.warp.start(11), "No time jump into campaign or sealed Endworld")
	_check(not game.warp.start(-1) and not game.warp.start(game.worlds.size()), "Invalid world")
	var planets := []
	for i in range(game.worlds.size()):
		if game.worlds[i].get("group", "") == "planet": planets.append(i)
	_check(planets.size() == 6 and planets.size() == Chronicle.TALES.size(), "Six planet stories")
	await _chart(planets)
	for i in planets:
		await _visit(i)
		await process_frame
	_check(rows.size() == planets.size() and game.essence == 0, "No campaign currency from timeline quests")
	_check(not game.warp.start(planets[0], -1) and not game.warp.start(planets[1], 3), "Reject invalid eras")
	game.warp.start(planets[0], Chronicle.FUTURE)
	var state := history.to_save()
	game.test_mode = false
	game._save_progress()
	game.test_mode = true
	history.load_save(null)
	game._load_progress()
	_check(history.to_save() == state, "Restore era and all planet histories from disk")
	if _at_anchor():
		var paid := int(game.gold)
		game._interact()
		_check(game.gold == paid and history.era == Chronicle.PRESENT, "No repeat reward after reload")
	history.load_save({"world": history.id(), "era": "past", "stages": {"selene": 7, "fake": 2, "ferrum": 1.5, "vespera": true, "borealis": "3"}})
	_check(history.era == Chronicle.PRESENT and history.stages.is_empty(), "Malformed save data ignored")
	var legacy := FileAccess.open(game.save_path, FileAccess.WRITE)
	legacy.store_string(JSON.stringify({"version": 1, "world": 19, "gold": 42}))
	legacy.close()
	game._load_progress()
	_check(history.id() == "xeno-prime" and history.era == Chronicle.PRESENT and history.stages.is_empty() and game.gold == 42, "Old world index and save compatibility")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	var report := {"status": "pass" if failures.is_empty() else "fail", "engine": Engine.get_version_info().string, "planets": rows, "failures": Array(failures)}
	DirAccess.make_dir_recursive_absolute(report_path.get_base_dir())
	var out := FileAccess.open(report_path, FileAccess.WRITE)
	if out != null: out.store_string(JSON.stringify(report, "  "))
	_check(out != null, "Chronicle report writable")
	game.queue_free()
	await process_frame
	print("Chronicle: %d planets, %d failures" % [rows.size(), failures.size()])
	quit(0 if failures.is_empty() else 1)

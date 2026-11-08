extends SceneTree
## Script time per physics tick while driving through the Auralis camp, per system (headless, no
## rendering): the game logic that runs every tick and the HUD. Used for docs/qa/VEHICLE_FEEL_2026-11-08.md.
## godot --headless --path godot --script res://tests/frame_profile.gd

var game: Node3D
var totals := {}

func _time(name: String, call: Callable) -> void:
	var start := Time.get_ticks_usec()
	call.call()
	totals[name] = float(totals.get(name, 0.0)) + (Time.get_ticks_usec() - start)

func _initialize() -> void:
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	await process_frame
	game._switch_world(0)
	game.set_process(false)
	game.set_physics_process(false)
	await process_frame
	var dt := 1.0 / 60.0
	var ticks := 600
	game.vehicles.carry(str(game.vehicles.catalog[0].id), Vector3(-6, 0, 30), 0.0, 0.0)
	for tick in range(ticks):
		var steer := sin(tick * .02)
		game.clock += dt
		_time("vehicles", func() -> void: game.vehicles.physics(dt, Vector2(steer, 1.0), false, false))
		_time("enemies", func() -> void: game._update_enemies(dt))
		_time("patrols", func() -> void: game._update_patrols(dt))
		_time("open_world", func() -> void: game.open_world.update(dt))
		_time("dragons", func() -> void: game.dragons.update(dt))
		_time("hud", func() -> void: game._tick_ui())
		if tick % 60 == 0: await process_frame
	var names := totals.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return totals[a] > totals[b])
	var sum := 0.0
	for name in names: sum += totals[name]
	print("PROFILE game logic per physics tick: %.2f ms (%d ticks, driving)" % [sum / ticks / 1000.0, ticks])
	for name in names: print("PROFILE %-12s %.3f ms" % [name, totals[name] / ticks / 1000.0])
	quit(0)

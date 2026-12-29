extends SceneTree
## Run on a GL display with a fixed 60 Hz simulation. No player saves.
var game: Node3D
var out := ProjectSettings.globalize_path("res://../build/watch")

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
	_run.call_deferred()

func _shot(key: String) -> void:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	if frame.is_empty() or frame.save_png(out.path_join(key + ".png")) != OK:
		quit(1)
	print("Shot ", key)

func _look(at: Vector3, dir: Vector3) -> void:
	game.camera_rig.position = at
	game.camera_rig.rotation = Vector3(0, atan2(-dir.x, -dir.z), 0)
	game.camera_pitch.rotation.x = atan2(dir.y, Vector2(dir.x, dir.z).length())
	game.camera_arm.spring_length = 0.0
	game.camera_arm.collision_mask = 0
	game.camera.fov = 62
	game.terrain_stream.complete(at, game.player.position)
	game.wild_flora.complete(at)

func _run() -> void:
	if DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(out) != OK:
		quit(1)
		return
	seed(50021)
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	await RenderingServer.frame_post_draw
	game.display.use_profile(3)
	game.reduced_motion = true
	game.clock = 5.0
	game.visual.visible = false
	game._process(0.0)
	game.ui.hide()
	for actor in game.enemies + game.patrols: actor.label.hide()
	_look(Vector3(-175, game._ground(-175, 140) + 2.3, 140), Vector3(-.72, .025, -.83))
	for hour in [12, 18, 22]:
		game.solar.hour = hour
		game.solar.apply(true)
		await _shot("basin-%02d" % hour)
	var fire: Vector3 = game.solar.hearth()
	var eye := fire + Vector3(3.2, 1.65, 4)
	_look(eye, fire + Vector3.UP * 1.15 - eye)
	await _shot("hearth")
	game.ui.show()
	game.player.position = fire
	# Illustrative mid-campaign save with six completed regions.
	for i in [1, 2, 4, 12, 15, 20]: game.watch.stages[game.worlds[i].id] = game.watch.LIT
	game.watch.boon = 0
	game.watch.accept()
	game.watch.read(game.watch.stones[0])
	game.watch_panel.open_camp()
	for i in 3: await process_frame
	await _shot("watch")
	for item in ["item-food", "item-scroll", "item-potion"]: game.inventory[item] = 2
	game._refresh_ui()
	game.watch_panel.kitchen.pressed.emit()
	for i in 3: await process_frame
	await _shot("kitchen")
	game.queue_free()
	await process_frame
	await process_frame
	quit()

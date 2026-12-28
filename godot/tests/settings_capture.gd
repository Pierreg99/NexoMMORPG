extends SceneTree
## Capture the actual game UI with a private test session and a fixed camera.
var game: Node3D
var out := ProjectSettings.globalize_path("res://../build/settings")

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

func _run() -> void:
	if DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(out) != OK:
		quit(1)
		return
	seed(50021)
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game._select_profile(1)
	game.visual.visible = false
	var eye: Vector3 = game.solar.hearth() + Vector3(3.2, 1.65, 4)
	game.camera_rig.position = eye
	game.camera_rig.rotation.y = atan2(3.2, 4)
	game.camera_pitch.rotation.x = -.08
	game.camera_arm.spring_length = 0
	game.camera_arm.collision_mask = 0
	game.solar.hour = 18.0
	game.solar.apply(true)
	game.terrain_stream.complete(eye, game.player.position)
	game.wild_flora.complete(eye)
	game._toggle_menu()
	game.menu_tabs.current_tab = 6
	game.settings_panel.cooldown = 0
	await _shot("graphics")
	game.menu_tabs.current_tab = 4
	var column: Control = game.menu_tabs.get_child(4).get_child(0)
	game.settings_panel.choose_page(1, column)
	game.controls.device = "touch"
	await _shot("touch")
	game.controls.device = "pad"
	game.settings_panel.choose_page(2, column)
	game._refresh_ui()
	await _shot("sticks")
	game.menu_tabs.current_tab = 5
	game.controls.select_bindings(1)
	game.controls.filter_rows(1)
	await _shot("gamepad")
	game.controls.device = "kbm"
	game.controls.select_bindings(0)
	game.controls._begin_capture("dodge")
	game._refresh_ui()
	await _shot("keyboard")
	game.queue_free()
	await process_frame
	await process_frame
	quit()

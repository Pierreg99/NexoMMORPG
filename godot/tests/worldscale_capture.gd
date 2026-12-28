extends SceneTree
## Actual X11/OpenGL frames of every region from fixed camp and vista cameras.
## --baseline records the scene before the Worldscale pass with the same cameras.

var output := ""
var baseline := false

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/worldscale/after")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--worldscale-dir="): output = arg.trim_prefix("--worldscale-dir=")
		if arg == "--baseline": baseline = true
	_run.call_deferred()

func require(condition: bool, message: String) -> bool:
	if not condition:
		push_error(message)
		quit(1)
	return condition

func _aim(game: Node3D, from: Vector3, target: Vector3, pitch: float, arm: float) -> void:
	var direction := target - from
	game.camera_rig.position = from
	game.camera_rig.rotation = Vector3(0, atan2(-direction.x, -direction.z), 0)
	game.camera_pitch.rotation.x = pitch
	game.camera_arm.spring_length = arm

func _frame(game: Node3D, path: String) -> Image:
	for frame in range(3): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if not image.is_empty(): image.save_png(path)
	return image

func _run() -> void:
	if not require(DisplayServer.get_name() != "headless", "A real display is required."): return
	if not require(DirAccess.make_dir_recursive_absolute(output) == OK, "Cannot create output."): return
	var report_path := output.path_join("worldscale.json")
	if FileAccess.file_exists(report_path): DirAccess.remove_absolute(report_path)
	var game: Node3D = load("res://main.tscn").instantiate()
	if not require(game.get_script() != null, "Game script loads."): return
	game.test_mode = true
	root.add_child(game)
	for id in ["hyper-dimension", "quantum-realms", "devil-haze-sky"]: game.progress[id] = {"anchors": 7, "claimed": true}
	var images: Array = []
	for index in range(game.worlds.size()):
		var id := str(game.worlds[index].id)
		game.set_physics_process(true)
		game.set_process(true)
		game.quality = 1
		game.reduced_motion = false
		if not require(game._switch_world(index), "Region loads: " + id): return
		for frame in range(24): await physics_frame
		if not require(game.player.is_on_floor() and game.health == game._max_health(game._player_level()), "Camp stays safe and grounded: " + id): return
		game.set_physics_process(false)
		game.set_process(false)
		game.clock = 4.0
		game._process(0)
		game.ui.visible = false
		for enemy in game.enemies: enemy.label.visible = false
		if "patrols" in game:
			for patrol in game.patrols: patrol.label.visible = false
		var camp_from: Vector3 = game.player.position + Vector3(0, 1.5, 0)
		_aim(game, camp_from, camp_from + Vector3(1, 0, 0), -.16, 5.4)
		var camp: Image = await _frame(game, output.path_join(id + "-camp.png"))
		if not require(not camp.is_empty(), "Camp frame renders: " + id): return
		var vista_from := Vector3(-21, game._ground(-21, 15) + 7.5, 15)
		_aim(game, vista_from, Vector3(8, game._ground(8, -2) + 1, -2), -.24, 2.0)
		var vista: Image = await _frame(game, output.path_join(id + "-vista.png"))
		if not require(not vista.is_empty(), "Vista frame renders: " + id): return
		images.append({"world": id, "camp": id + "-camp.png", "vista": id + "-vista.png", "width": vista.get_width(), "height": vista.get_height(), "quality": "Balanced", "environmentSeconds": 4.0})
	var report := {"status": "rendered", "baseline": baseline, "engine": Engine.get_version_info().string,
		"renderer": RenderingServer.get_video_adapter_name(), "images": images,
		"scope": "Actual X11/OpenGL Compatibility frames from identical camp and vista cameras in all twelve regions at Balanced quality and environmental game time 4 s. Imported actor animations continue. Software rendering; no Android, FPS or thermal acceptance."}
	var file := FileAccess.open(report_path, FileAccess.WRITE)
	if not require(file != null, "Cannot write report."): return
	file.store_string(JSON.stringify(report, "  "))
	file.close()
	print("PASS worldscale capture: %d regions, %d frames" % [images.size(), images.size() * 2])
	game.queue_free()
	await process_frame
	quit(0)

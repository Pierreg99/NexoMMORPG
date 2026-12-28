extends SceneTree
## Matched Compatibility captures in the game. Use --fixed-fps 60 and an actual GL display.
## -- --out=/absolute/path [--profiles=0,2,3]

const Display = preload("res://scripts/display.gd")
# Region, name, XZ, metres above ground, look direction, vertical FOV.
const VIEWS := [
	[0, "basin", Vector2(-175, 140), 2.3, Vector3(-.72, .025, -.83), 59.0],
	[0, "woodland", Vector2(16, 29), 1.8, Vector3(.65, .025, -.8), 63.0],
	[1, "pass", Vector2(-100, -200), 3.2, Vector3(.36, .16, -1), 58.0],
	[3, "coast", Vector2(46, -185), 2.5, Vector3(.69, -.13, -.8), 58.0],
]
var output := ProjectSettings.globalize_path("res://../build/landscape-profiles")
var profiles := PackedInt32Array([0, 2, 3])
var game: Node3D
var rows := []

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): output = arg.trim_prefix("--out=")
		if arg.begins_with("--profiles="):
			profiles.clear()
			for part in arg.trim_prefix("--profiles=").split(","):
				if not part.is_valid_int() or int(part) < 0 or int(part) >= Display.PROFILES.size() or int(part) in profiles:
					push_error("Expected distinct profile indices 0 to %d." % (Display.PROFILES.size() - 1))
					quit(1)
					return
				profiles.append(int(part))
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(output) != OK:
		push_error("Need a GL display and writable output directory.")
		quit(1)
		return
	seed(50021)
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game.reduced_motion = true
	# Finish the initial sky and banner render before replacing the opening region.
	await RenderingServer.frame_post_draw
	for profile in profiles:
		game.display.use_profile(profile)
		var active := -1
		for view in VIEWS:
			if active != int(view[0]):
				active = int(view[0])
				if not game._switch_world(active):
					quit(1)
					return
				game.clock = 4.0
				game._process(0.0)
				game.ui.visible = false
				game.visual.visible = false
				for actor in game.enemies + game.patrols: actor.label.visible = false
			if not await _capture(view, profile):
				quit(1)
				return
	var file := FileAccess.open(output.path_join("frames.json"), FileAccess.WRITE)
	if file == null or rows.is_empty():
		quit(1)
		return
	file.store_string(JSON.stringify({"engine": Engine.get_version_info().string,
		"adapter": RenderingServer.get_video_adapter_name(), "views": rows}, "  "))
	file.close()
	game.queue_free()
	await process_frame
	await process_frame
	quit()

func _capture(view: Array, profile: int) -> bool:
	var at: Vector2 = view[2]
	var eye := Vector3(at.x, game._ground(at.x, at.y) + float(view[3]), at.y)
	var ray: Vector3 = view[4]
	game.camera_arm.collision_mask = 0
	game.camera_arm.spring_length = 0.0
	game.camera_rig.position = eye
	game.camera_rig.rotation = Vector3(0, atan2(-ray.x, -ray.z), 0)
	game.camera_pitch.rotation.x = atan2(ray.y, Vector2(ray.x, ray.z).length())
	game.camera.fov = view[5]
	game.terrain_stream.complete(eye, game.player.position)
	game.wild_flora.complete(eye)
	for i in range(4): await process_frame
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	var stem := "%d-%s" % [profile, view[1]]
	if frame.is_empty() or frame.save_png(output.path_join(stem + ".png")) != OK: return false
	var row := {"shot": stem, "profile": Display.PROFILES[profile].name, "width": frame.get_width(),
		"height": frame.get_height(), "eye": str(game.camera.global_position),
		"draw_calls": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"primitives": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		"texture_bytes": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)}
	rows.append(row)
	print(row)
	return true

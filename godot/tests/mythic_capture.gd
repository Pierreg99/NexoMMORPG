extends SceneTree
## Actual X11/OpenGL frames of the mythic creatures (mythic.gd) on a meadow: a line-up, and each one
## close up in a characteristic clip.
## godot --path godot --script res://tests/mythic_capture.gd -- --mythic-dir=<dir>

var output := ""
var game: Node3D
var rows: Array = []

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/mythic")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--mythic-dir="): output = arg.trim_prefix("--mythic-dir=")
	_run.call_deferred()

func _shot(name: String) -> void:
	for frame in range(5): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if not image.is_empty():
		image.save_png(output.path_join(name + ".png"))
		rows.append(name)
		print("frame ", name)

func _view(eye: Vector3, target: Vector3, fov: float = 50.0) -> void:
	var to := target - eye
	game.camera_rig.position = eye
	game.camera_rig.rotation = Vector3(0, atan2(-to.x, -to.z), 0)
	game.camera_pitch.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	game.camera_arm.spring_length = 0.0
	game.camera.fov = fov
	game.terrain_stream.complete(eye, game.player.position)
	if game.wild_flora != null: game.wild_flora.complete(eye)

func _at(x: float, z: float) -> Vector3:
	return Vector3(x, game._ground(x, z), z)

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	await process_frame
	game.quality = 2
	game._apply_quality()
	for frame in range(4): await physics_frame
	game.set_physics_process(false)
	game.ui.visible = false
	game.camera_arm.collision_mask = 0
	for patrol in game.patrols: (patrol.body as Node3D).position += Vector3(0, -60, 0)
	# A clear spot on open ground.
	var base := Vector2(game.CAMP.x + 40.0, game.CAMP.y + 26.0)
	for attempt in range(30):
		if game.wild_flora == null or game.wild_flora.woods(base.x, base.y) < .1: break
		base += Vector2(9.0, 5.0)
	if game.wild_flora != null: game.wild_flora.clear_around(Vector3(base.x, 0, base.y), 18.0) if game.wild_flora.has_method("clear_around") else null
	var holder := Node3D.new()
	game.world_root.add_child(holder)
	var kinds := [["mythic-gargoyle", 1.2, "Idle"], ["mythic-vampire", 1.0, "Idle"], ["mythic-chimera", 1.25, "Idle"], ["mythic-hydra", .85, "Idle"]]
	var made: Array = []
	for k in range(kinds.size()):
		var x := base.x + (k - 1.5) * 4.2 + (2.0 if k == 3 else 0.0)
		var node: Node3D = game._model(str(kinds[k][0]), holder, _at(x, base.y), str(kinds[k][2]))
		node.scale = Vector3.ONE * float(kinds[k][1])
		node.rotation.y = .35
		made.append(node)
	await process_frame
	var center := _at(base.x + 1.0, base.y)
	_view(center + Vector3(-1.5, 3.2, 12.0), center + Vector3(0, 1.4, 0), 55.0)
	await _shot("01-lineup")
	# Close-ups.
	var poses := [[0, "Fly", Vector3(-2.5, 1.6, 4.2), 1.8], [1, "Cast", Vector3(-1.2, 1.4, 3.6), 1.4], [2, "Attack_A", Vector3(-3.0, 1.4, 4.0), 1.0], [3, "Cast", Vector3(-6.0, 3.0, 9.0), 2.6]]
	for entry in poses:
		var node: Node3D = made[int(entry[0])]
		node.play_clip(str(entry[1]))
		if int(entry[0]) == 3: node.strike(0)
		if int(entry[0]) == 2: node.tail_strike()
		for frame in range(12): await process_frame
		node.pose_at(str(entry[1]), node.time + (.45 if str(entry[1]) == "Attack_A" else .6))
		if int(entry[0]) == 0: node.position.y += 1.5
		var at: Vector3 = node.global_position
		_view(at + (entry[2] as Vector3).rotated(Vector3.UP, .35), at + Vector3(0, float(entry[3]), 0), 45.0)
		await _shot("%02d-%s" % [int(entry[0]) + 2, str(kinds[int(entry[0])][0]).trim_prefix("mythic-")])
	# The gargoyle as a statue.
	var statue: Node3D = made[0]
	statue.position.y -= 1.5
	statue.set_awake(0.0)
	statue.pose_at("Perch", 0.0)
	var sp: Vector3 = statue.global_position
	_view(sp + Vector3(1.8, 1.4, 2.8), sp + Vector3(0, .9, 0), 45.0)
	await _shot("06-statue")
	print("PASS mythic capture: %d frames -> %s" % [rows.size(), output])
	quit(0)

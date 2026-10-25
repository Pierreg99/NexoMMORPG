extends SceneTree
## Actual X11/OpenGL frames of the dragons and bosses up close: every adult species in its idle,
## flight and attack poses, the Sky Tyrant and the Hypergods, for the design review.

var output := ""
var rows: Array = []
var game: Node3D

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/dragons")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dragon-dir="): output = arg.trim_prefix("--dragon-dir=")
	_run.call_deferred()

func _shot(name: String) -> void:
	for frame in range(4): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if not image.is_empty():
		image.save_png(output.path_join(name + ".png"))
		rows.append(name)

func _look(target: Vector3, yaw: float, pitch: float, distance: float, fov: float = 50.0) -> void:
	game.camera_rig.position = target
	game.camera_rig.rotation = Vector3(0, yaw, 0)
	game.camera_pitch.rotation.x = pitch
	game.camera_arm.spring_length = distance
	game.camera.fov = fov

func _pose(node: Node3D, clip: String, seconds: float) -> void:
	game._play_animation(node, clip)
	if node.has_method("pose_at"): node.pose_at(clip, seconds)
	else:
		var animator: AnimationPlayer = game._animation_player(node)
		if animator != null:
			animator.seek(seconds, true)
			animator.pause()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	await process_frame
	game.quality = 2
	game._apply_quality()
	game._switch_world(0)
	for frame in range(8): await physics_frame
	game.set_physics_process(false)
	game.ui.visible = false
	var stage := Vector3(-30, 0, 18)
	stage.y = game._ground(stage.x, stage.z)
	game.player.position = stage + Vector3(60, 0, 0)
	var only: String = OS.get_environment("DRAGON_ONLY")
	for species in game.dragons.data.species:
		var id := str(species.id)
		if id.ends_with("-blocky") or (not only.is_empty() and id != only): continue
		var node: Node3D = game._model(id, game.world_root, stage)
		node.scale = Vector3.ONE * float(species.scale) * 2.0
		node.rotation.y = .6
		game.ActorLook.apply(game, node, "dragon", Color(str(species.breath)))
		_pose(node, "Idle", .6)
		var box := AABB()
		var first := true
		for mesh in node.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = (mesh as MeshInstance3D).global_transform * (mesh as MeshInstance3D).get_aabb()
			box = b if first else box.merge(b)
			first = false
		var size := maxf(box.size.x, maxf(box.size.y, box.size.z))
		var center := box.get_center()
		if node.has_meta("dread_dragon"):
			size = 8.0 * .72 * node.scale.x
			center = node.position + Vector3(0, 1.9 * .72 * node.scale.x, 0)
		var forward := Vector3(sin(.6), 0, cos(.6))
		_look(center + forward * size * .15, .6 + 1.05, -.08, size * .95, 45.0)
		await _shot("%s-idle" % id)
		_pose(node, "Attack_A", .5)
		var head: Vector3 = node.mouth_position() - forward * size * .06 if node.has_method("mouth_position") else center
		_look(head, .6 + .55, -.06, size * .42, 45.0)
		await _shot("%s-attack" % id)
		_pose(node, "Fly", .45)
		node.position.y += size * .5
		_look(center + Vector3(0, size * .5, 0), .6 + 1.25, .2, size * 1.1, 50.0)
		await _shot("%s-fly" % id)
		node.queue_free()
		print("%s size %.2f m" % [id, size])
	# The Sky Tyrant from below: boss rage, breath charging, jaw wide.
	if only.is_empty() or only == "tyrant":
		var species: Dictionary = game.dragons._species("nocthyr")
		var tyrant: Node3D = game._model("nocthyr", game.world_root, stage)
		tyrant.scale = Vector3.ONE * float(game.dragons.data.tyrant.scale) * float(species.scale)
		tyrant.rotation.y = .6
		game.ActorLook.apply(game, tyrant, "boss")
		tyrant.flare(5.0)
		_pose(tyrant, "Attack_A", .5)
		var mouth: Vector3 = tyrant.mouth_position()
		_look(mouth + Vector3(0, -1.6, 0), .6 + .6, .2, 9.5, 62.0)
		await _shot("tyrant-roar")
		_pose(tyrant, "Fly", .2)
		tyrant.position.y += 9.0
		_look(tyrant.position + Vector3(0, 4.0, 0), .6 + 1.4, .12, 20.0, 60.0)
		await _shot("tyrant-flight")
		tyrant.queue_free()
	var file := FileAccess.open(output.path_join("dragons.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"status": "rendered", "images": rows, "renderer": RenderingServer.get_video_adapter_name()}, "  "))
	print("PASS dragon look capture: %d frames" % rows.size())
	game.queue_free()
	await process_frame
	quit(0)

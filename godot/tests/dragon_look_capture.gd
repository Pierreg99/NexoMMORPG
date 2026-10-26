extends SceneTree
## Actual X11/OpenGL frames of the dragons up close: every adult species stalking, biting and in
## flight, a head portrait for the hide detail, and the elder boss form (Sky Tyrant) roaring fire.
## The dragons look at the camera, as they track the traveler in play.

const DreadDragon = preload("res://scripts/dread_dragon.gd")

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

## Frames the camera and returns where it will stand.
func _look(target: Vector3, yaw: float, pitch: float, distance: float, fov: float = 50.0) -> Vector3:
	game.camera_rig.position = target
	game.camera_rig.rotation = Vector3(0, yaw, 0)
	game.camera_pitch.rotation.x = pitch
	game.camera_arm.spring_length = distance
	game.camera.fov = fov
	return target + Basis(Vector3.UP, yaw) * (Basis(Vector3.RIGHT, pitch) * Vector3(0, 0, distance))

func _pose(node: Node3D, clip: String, seconds: float, eye: Vector3) -> void:
	DreadDragon.watch = eye
	node.pose_at(clip, seconds)

func _dragon(id: String, at: Vector3, size: float, kind: String = "") -> Node3D:
	var node: Node3D = game._dread(id, game.world_root, at, "Idle", kind)
	node.scale = Vector3.ONE * size
	node.rotation.y = .6
	return node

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
	game.visual.visible = false
	var stage := Vector3(-30, 0, 18)
	stage.y = game._ground(stage.x, stage.z)
	game.player.position = stage + Vector3(80, 0, 0)
	var only: String = OS.get_environment("DRAGON_ONLY")
	var forward := Vector3(sin(.6), 0, cos(.6))
	for species in game.dragons.data.species:
		var id := str(species.id)
		if id.ends_with("-blocky") or (not only.is_empty() and id != only): continue
		var node := _dragon(id, stage, float(species.scale) * 2.0)
		var size := 8.0 * DreadDragon.SIZE * node.scale.x
		var center := stage + Vector3(0, 1.6 * DreadDragon.SIZE * node.scale.x, 0)
		var eye := _look(center + forward * size * .18, .6 + 1.0, -.06, size * .95, 45.0)
		_pose(node, "Idle", .6, eye)
		await _shot("%s-idle" % id)
		# Head portrait for the hide, the brow and the teeth.
		_pose(node, "Idle", .6, eye)
		var head: Vector3 = node.mouth_position() - forward * size * .1
		eye = _look(head + Vector3(0, size * .02, 0), .6 + .75, -.05, size * .22, 40.0)
		_pose(node, "Idle", .6, eye)
		await _shot("%s-head" % id)
		eye = _look(head, .6 + .55, -.06, size * .42, 45.0)
		_pose(node, "Attack_A", .5, eye)
		await _shot("%s-attack" % id)
		node.position.y += size * .5
		eye = _look(center + Vector3(0, size * .5, 0), .6 + 1.25, .2, size * 1.1, 50.0)
		_pose(node, "Fly", .45, eye)
		await _shot("%s-fly" % id)
		node.queue_free()
	# The Sky Tyrant in its elder form: horn crown, torn wings, roaring fire.
	if only.is_empty() or only == "tyrant":
		var species: Dictionary = game.dragons._species("nocthyr")
		var tyrant := _dragon("nocthyr", stage, float(game.dragons.data.tyrant.scale) * float(species.scale), "elder")
		game.ActorLook.apply(game, tyrant, "boss")
		_pose(tyrant, "Idle", .5, Vector3.INF)
		var mouth: Vector3 = tyrant.mouth_position()
		var eye := _look(mouth + Vector3(0, -1.6, 0), .6 + .6, .2, 9.5, 62.0)
		_pose(tyrant, "Attack_A", .5, eye)
		await _shot("tyrant-roar")
		_pose(tyrant, "Idle", 1.0, Vector3.INF)
		mouth = tyrant.mouth_position()
		eye = _look(mouth + forward * 6.0 + Vector3(0, -.5, 0), .6 + 1.35, .02, 16.0, 60.0)
		_pose(tyrant, "Idle", 1.0, mouth + forward * 12.0 + Vector3(0, -2, 0))
		tyrant.breathe(5.0)
		await _shot("tyrant-fire")
		tyrant.free()
		tyrant = _dragon("nocthyr", stage, float(game.dragons.data.tyrant.scale) * float(species.scale), "elder")
		game.ActorLook.apply(game, tyrant, "boss")
		tyrant.position.y += 9.0
		eye = _look(tyrant.position + Vector3(0, 4.0, 0), .6 + 1.4, .12, 20.0, 60.0)
		_pose(tyrant, "Fly", .2, eye)
		await _shot("tyrant-flight")
		tyrant.queue_free()
	var file := FileAccess.open(output.path_join("dragons.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"status": "rendered", "images": rows, "renderer": RenderingServer.get_video_adapter_name(),
		"scope": "Actual X11/OpenGL Compatibility frames at Cinematic quality; software rendering; no device or FPS acceptance."}, "  "))
	print("PASS dragon look capture: %d frames" % rows.size())
	game.queue_free()
	await process_frame
	quit(0)

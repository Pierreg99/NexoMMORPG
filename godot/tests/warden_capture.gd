extends SceneTree
## Actual X11/OpenGL frames of the Nexus Wardens: an anchor guardian and the Nexus-Wächter boss at
## rest, mid-slam, walking and kneeling in defeat, plus a helm close-up, and a guardian at its anchor
## in Auralis as the traveler meets it.

const DreadDragon = preload("res://scripts/dread_dragon.gd")

var output := ""
var rows: Array = []
var game: Node3D

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/wardens")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--warden-dir="): output = arg.trim_prefix("--warden-dir=")
	_run.call_deferred()

func _shot(name: String) -> void:
	for frame in range(4): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if not image.is_empty():
		image.save_png(output.path_join(name + ".png"))
		rows.append(name)

func _look(target: Vector3, yaw: float, pitch: float, distance: float, fov: float = 50.0) -> Vector3:
	game.camera_rig.position = target
	game.camera_rig.rotation = Vector3(0, yaw, 0)
	game.camera_pitch.rotation.x = pitch
	game.camera_arm.spring_length = distance
	game.camera.fov = fov
	return target + Basis(Vector3.UP, yaw) * (Basis(Vector3.RIGHT, pitch) * Vector3(0, 0, distance))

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
	for target in game.enemies + game.patrols: target.label.visible = false
	# The guardian at its anchor as the traveler approaches.
	var guardian: Dictionary = game.enemies[0]
	var body: Node3D = guardian.body
	game.player.position = body.position + Vector3(1.2, 0, 3.2)
	game.visual.rotation.y = PI + .3
	var eye := _look(body.position + Vector3(.6, 1.6, 1.6), .35, -.08, 5.4, 55.0)
	DreadDragon.watch = game.player.position + Vector3(0, 1.5, 0)
	(guardian.visual as Node3D).pose_at("Idle", .5)
	await _shot("warden-at-anchor")
	game.visual.visible = false
	var stage := Vector3(-30, 0, 18)
	stage.y = game._ground(stage.x, stage.z)
	game.player.position = stage + Vector3(60, 0, 0)
	for boss in [false, true]:
		var name := "boss" if boss else "guardian"
		var holder := Node3D.new()
		game.world_root.add_child(holder)
		holder.position = stage
		holder.rotation.y = .4
		var warden: Node3D = game._warden(holder, {"boss": boss, "accent": Color("#ff3a4a") if boss else Color(game.worlds[0].accent),
			"metal": Color("#2b2c33") if boss else Color("#7d8691"), "trim": Color("#c9a24e") if boss else Color("#a8874a")})
		warden.scale = Vector3.ONE * (1.4 if boss else 1.0)
		if boss: game.ActorLook.apply(game, warden, "boss")
		var height := 2.7 * warden.scale.x
		var facing := .4
		eye = _look(stage + Vector3(0, height * .55, 0), facing + .35, -.05, height * 1.35, 45.0)
		DreadDragon.watch = eye
		warden.pose_at("Idle", 1.0)
		await _shot("%s-idle" % name)
		eye = _look(stage + Vector3(0, height * .88, 0), facing + .25, -.04, height * .38, 40.0)
		DreadDragon.watch = eye
		warden.pose_at("Idle", 1.0)
		await _shot("%s-helm" % name)
		eye = _look(stage + Vector3(0, height * .5, 0), facing + 1.1, -.04, height * 1.5, 50.0)
		DreadDragon.watch = Vector3.INF
		warden.pose_at("Attack_A", .3)
		await _shot("%s-windup" % name)
		warden.pose_at("Attack_A", .47)
		await _shot("%s-slam" % name)
		warden.pose_at("Walk", .3)
		await _shot("%s-walk" % name)
		warden.pose_at("Death", 1.6)
		await _shot("%s-defeat" % name)
		holder.queue_free()
	var file := FileAccess.open(output.path_join("wardens.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"status": "rendered", "images": rows, "renderer": RenderingServer.get_video_adapter_name(),
		"scope": "Actual X11/OpenGL Compatibility frames at Cinematic quality; software rendering; no device or FPS acceptance."}, "  "))
	print("PASS warden capture: %d frames" % rows.size())
	game.queue_free()
	await process_frame
	quit(0)

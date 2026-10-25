extends SceneTree
## Actual X11/OpenGL frames of the role looks and the graded regions: anchor guardian, Endworld boss,
## camp leader, wild patrol, animal, region dragon, the traveler, and region vistas with bloom.

var output := ""
var rows: Array = []
var game: Node3D

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/actors")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--actors-dir="): output = arg.trim_prefix("--actors-dir=")
	_run.call_deferred()

func _shot(name: String) -> void:
	for frame in range(5): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if not image.is_empty():
		image.save_png(output.path_join(name + ".png"))
		rows.append(name)

func _look(target: Vector3, yaw: float, pitch: float, distance: float) -> void:
	game.camera_rig.position = target
	game.camera_rig.rotation = Vector3(0, yaw, 0)
	game.camera_pitch.rotation.x = pitch
	game.camera_arm.spring_length = distance

func _region(index: int) -> void:
	game._switch_world(index)
	game.set_physics_process(true)
	for frame in range(12): await physics_frame
	game.set_physics_process(false)
	game.ui.visible = false
	for target in game.enemies + game.patrols: target.label.visible = false
	game.player.position = Vector3(-6, game._ground(-6, 0), 30)

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	await process_frame
	game.quality = 2
	game._apply_quality()
	for id in ["hyper-dimension", "quantum-realms", "devil-haze-sky"]: game.progress[id] = {"anchors": 7, "claimed": true, "defeated": 7, "boss_defeated": false}
	await _region(0)
	var guardian: Dictionary = game.enemies[0]
	_look(guardian.body.position + Vector3(0, 1.0, 0), 2.5, -.12, 4.2)
	await _shot("guardian-auralis")
	var leader: Dictionary = {}
	var wild: Dictionary = game.patrols[0]
	for patrol in game.patrols:
		if patrol.get("elite", false): leader = patrol
	if not leader.is_empty():
		_look(leader.body.position + Vector3(0, 1.1, 0), 2.2, -.12, 5.0)
		await _shot("camp-leader")
	_look(wild.body.position + Vector3(0, .8, 0), 1.0, -.15, 4.0)
	await _shot("wild-patrol")
	var animal: Dictionary = game.wildlife[0]
	_look((animal.node as Node3D).position + Vector3(0, .4, 0), .8, -.2, 2.6)
	await _shot("animal")
	_look(game.dragon_perch + Vector3(0, 2.0, 0), 2.0, -.08, 9.0)
	await _shot("dragon")
	game.player.position = Vector3(-6, game._ground(-6, 0), 0)
	game.visual.rotation.y = PI * .25
	_look(game.player.position + Vector3(0, 1.2, 0), PI * .25, -.05, 2.8)
	await _shot("traveler")
	_look(Vector3(-20, game._ground(-20, 15) + 7, 15), atan2(-28.0, 17.0), -.2, 2.0)
	await _shot("vista-auralis")
	await _region(2)
	var sentinel: Dictionary = game.enemies[0]
	_look(sentinel.body.position + Vector3(0, 1.2, 0), 2.5, -.1, 4.6)
	await _shot("guardian-emberforge")
	_look(Vector3(-20, game._ground(-20, 15) + 7, 15), atan2(-28.0, 17.0), -.2, 2.0)
	await _shot("vista-emberforge")
	await _region(9)
	_look(Vector3(-20, game._ground(-20, 15) + 7, 15), atan2(-28.0, 17.0), -.2, 2.0)
	await _shot("vista-quantum")
	await _region(11)
	var boss: Dictionary = {}
	for enemy in game.enemies:
		if enemy.boss: boss = enemy
	if not boss.is_empty():
		_look(boss.body.position + Vector3(0, 2.0, 0), 1.9, -.08, 8.0)
		await _shot("boss-endworld")
	var file := FileAccess.open(output.path_join("actors.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"status": "rendered", "images": rows, "renderer": RenderingServer.get_video_adapter_name(),
		"scope": "Actual X11/OpenGL Compatibility frames at Cinematic quality; software rendering; no device or FPS acceptance."}, "  "))
	print("PASS actor capture: %d frames" % rows.size())
	game.queue_free()
	await process_frame
	quit(0)

extends SceneTree
## Actual X11/OpenGL frames of every cast: the nine abilities and the eighteen hero class skills, each at
## the release of its own cast animation with its own effect. Dummy targets stand around the traveler.
## godot --path godot --fixed-fps 30 --script res://tests/skills_capture.gd -- --skills-dir=<dir>
## (--fixed-fps keeps the effects in step with the hand-advanced clock however slow the renderer is)

var output := ""
var rows: Array = []

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/skills")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--skills-dir="): output = arg.trim_prefix("--skills-dir=")
	_run.call_deferred()

func require(condition: bool, message: String) -> bool:
	if not condition:
		push_error(message)
		quit(1)
	return condition

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image.is_empty(): return
	image.save_png(output.path_join(name + ".png"))
	rows.append(name)

func _run() -> void:
	if not require(DisplayServer.get_name() != "headless", "A real display is required."): return
	DirAccess.make_dir_recursive_absolute(output)
	root.size = Vector2i(640, 480)
	var game: Node3D = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	await process_frame
	game.quality = 1
	game._apply_quality()
	if not require(game._switch_world(0), "Auralis loads"): return
	for frame in range(20): await physics_frame
	game.set_physics_process(false)
	game.title_at = -100.0
	game.ui.visible = false
	var spot := Vector3(-14, 0, 18)
	spot.y = game._ground(spot.x, spot.z) + .02
	game.player.position = spot
	# The camera looks from the traveler's front right; the dummies stand ahead of them, beyond.
	var yaw := .55
	var facing := yaw + 1.15
	game.visual.rotation.y = facing
	var ahead := Vector3(sin(facing), 0, cos(facing))
	var random := RandomNumberGenerator.new()
	random.seed = 5
	for target in game.enemies + game.patrols: target.label.visible = false
	for patrol in game.patrols:
		var at: Vector3 = spot + ahead * random.randf_range(2.5, 5.5) + Vector3(-cos(facing), 0, sin(facing)) * random.randf_range(-2.5, 2.5) - Vector3(sin(yaw), 0, cos(yaw)) * 2.0
		at.y = game._ground(at.x, at.z) + .02
		(patrol.body as Node3D).position = at
	var casts: Array = []
	for mode in range(9): casts.append(["ability", mode])
	for entry in game.class_styles: casts.append(["class", str(entry.id)])
	for cast in casts:
		game.player.position = spot
		game.health = game._max_health(game._player_level())
		game.cooldowns.clear()
		game.heroes.ready_at = 0.0
		game.visual.rotation.y = facing
		var label := ""
		if cast[0] == "ability":
			if not require(game._cast(int(cast[1])), "Ability casts"): return
			label = "ability-%d" % int(cast[1])
		else:
			game._select_class(str(cast[1]))
			if not require(game.heroes.cast(), "Class skill casts: " + str(cast[1])): return
			label = "class-" + str(cast[1]).to_lower()
		var style: String = game.combat.cast_style
		var spec: Dictionary = game.pose.CASTS[style] if game.pose != null else {}
		var release: float = float(spec.t[1]) if not spec.is_empty() else .4
		var started: float = game.combat.cast_at
		# Physics is paused for a steady camera, so advance the game clock and the pose layer by hand.
		while game.clock - started < release + .12:
			game.clock += 1.0 / 30.0
			game.combat.update_pose(game.pose, 1.0 / 30.0)
			game.camera_rig.position = spot + Vector3(0, 1.1, 0) + ahead * 1.2
			game.camera_rig.rotation = Vector3(0, yaw, 0)
			game.camera_pitch.rotation.x = -.3
			game.camera_arm.spring_length = 6.2
			game.camera.fov = 55.0
			await process_frame
		await _shot(label)
		for i in range(2): await process_frame
		for effect in game.fx.effects.duplicate():
			if is_instance_valid(effect.node): effect.node.queue_free()
		game.fx.effects.clear()
	var file := FileAccess.open(output.path_join("skills.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"status": "rendered", "images": rows, "renderer": RenderingServer.get_video_adapter_name()}, "  "))
	print("PASS skills capture: %d frames" % rows.size())
	game.queue_free()
	await process_frame
	quit(0)

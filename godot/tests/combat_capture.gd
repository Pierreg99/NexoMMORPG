extends SceneTree
## Actual X11/OpenGL frames of the procedural action poses on the Scout pilot (Riftblade and Hellglaive).

var output := ""

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/combat/poses")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--combat-dir="): output = arg.trim_prefix("--combat-dir=")
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("A real display is required.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(output)
	var game: Node3D = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	game._switch_world(0)
	for frame in range(20): await physics_frame
	game.set_physics_process(false)
	game.ui.visible = false
	for enemy in game.enemies + game.patrols: enemy.label.visible = false
	var shots := [
		["rest", "item-riftblade", {}], ["slash-windup", "item-riftblade", {"attack": "slash_r", "phase": .29}],
		["slash-strike", "item-riftblade", {"attack": "slash_r", "phase": .5}], ["overhead-windup", "item-riftblade", {"attack": "overhead", "phase": .29}],
		["overhead-strike", "item-riftblade", {"attack": "overhead", "phase": .52}], ["heavy-charge", "item-hellglaive", {"attack": "heavy", "phase": 0.0, "charge": 1.0}],
		["glaive-sweep", "item-hellglaive", {"attack": "sweep", "phase": .5}], ["guard", "item-riftblade", {"guard": 1.0}],
		["cast", "", {"cast": 1.0}], ["dodge", "", {"dodge": 1.0}], ["punch", "", {"attack": "punch_r", "phase": .5}], ["airborne", "", {"air": 1.0}]]
	var images: Array = []
	for shot in shots:
		game.inventory[shot[1]] = 1
		game.equipped = shot[1]
		game._apply_avatar()
		for frame in range(3): await process_frame
		var animator: AnimationPlayer = game._animation_player(game.visual)
		if animator != null:
			animator.play(animator.get_animation_list()[0])
			for name in animator.get_animation_list():
				if str(name).ends_with("Idle"): animator.play(name)
			animator.seek(0.5, true)
			animator.speed_scale = 0.0
		for key in shot[2]: game.pose.set(key, shot[2][key])
		game.pose.windup = .3
		game.pose.strike = .55
		game.visual.position.y = -.32 * float(shot[2].get("dodge", 0.0))
		game.visual.rotation = Vector3.ZERO
		game.camera_rig.position = game.player.position + Vector3(0, 1.1, 0)
		game.camera_rig.rotation = Vector3(0, PI * .78, 0)
		game.camera_pitch.rotation.x = -.08
		game.camera_arm.spring_length = 3.4
		for frame in range(4): await process_frame
		await RenderingServer.frame_post_draw
		var image: Image = root.get_texture().get_image()
		var path: String = output.path_join(str(shot[0]) + ".png")
		image.save_png(path)
		images.append(str(shot[0]))
		for key in ["attack"]: game.pose.set(key, "")
		for key in ["guard", "cast", "dodge", "air", "charge"]: game.pose.set(key, 0.0)
	var file := FileAccess.open(output.path_join("poses.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"status": "rendered", "images": images, "renderer": RenderingServer.get_video_adapter_name(),
		"scope": "Actual X11/OpenGL frames of the pose layer on nexus-scout-full-pilot with the Idle clip paused; software rendering."}, "  "))
	print("PASS combat poses: %d frames" % images.size())
	game.queue_free()
	await process_frame
	quit(0)

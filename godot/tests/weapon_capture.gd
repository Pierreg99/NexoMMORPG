extends SceneTree
## Actual X11/OpenGL frames of every avatar holding the weapons: rest, slash and overhead strike, for an
## imported blade (Rissklinge) and procedural weapons (Plasmaklinge, Sternenlanze, Infernoaxt).
## godot --path godot --script res://tests/weapon_capture.gd -- --weapon-dir=<dir>

var output := ""

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/weapons")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--weapon-dir="): output = arg.trim_prefix("--weapon-dir=")
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	var game: Node3D = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	game._switch_world(0)
	for frame in range(20): await physics_frame
	game.set_physics_process(false)
	game.ui.visible = false
	for enemy in game.enemies + game.patrols: (enemy.body as Node3D).position += Vector3(0, -60, 0)
	var shots := [["rest", "item-riftblade", {}], ["slash", "item-plasmablade", {"attack": "slash_r", "phase": .5}],
		["overhead", "item-infernoaxe", {"attack": "overhead", "phase": .29}], ["thrust", "item-starlance", {"attack": "thrust", "phase": .5}]]
	var count := 0
	for avatar in game.avatars:
		game.selected_avatar = str(avatar.id)
		for shot in shots:
			game.inventory[shot[1]] = 1
			game.equipped = shot[1]
			game._apply_avatar()
			for frame in range(3): await process_frame
			var animator: AnimationPlayer = game._animation_player(game.visual)
			if animator != null:
				for name in animator.get_animation_list():
					if str(name).ends_with("Idle"): animator.play(name)
				animator.seek(0.5, true)
				animator.speed_scale = 0.0
			for key in shot[2]: game.pose.set(key, shot[2][key])
			game.pose.windup = .3
			game.pose.strike = .55
			game.visual.rotation = Vector3.ZERO
			game.camera_rig.position = game.player.position + Vector3(0, 1.1, 0)
			game.camera_rig.rotation = Vector3(0, PI * .72, 0)
			game.camera_pitch.rotation.x = -.08
			game.camera_arm.spring_length = 3.2
			for frame in range(4): await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(output.path_join("%s-%s.png" % [avatar.id, shot[0]]))
			count += 1
			game.pose.set("attack", "")
	print("PASS weapon capture: %d frames -> %s" % [count, output])
	quit(0)

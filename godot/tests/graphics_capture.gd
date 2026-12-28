extends SceneTree
## Actual Compatibility rendering at fixed camera/animation poses; no device FPS claim.

var game: Node3D
var output := ""
var baseline := false

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/godot-voltage/after")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--graphics-dir="): output = arg.trim_prefix("--graphics-dir=")
		if arg == "--baseline": baseline = true
	_capture.call_deferred()

func _require(condition: bool, message: String) -> bool:
	if not condition:
		push_error(message)
		quit(1)
	return condition

func _capture() -> void:
	if not _require(DisplayServer.get_name() != "headless", "A real rendering driver is required."): return
	if not _require(DirAccess.make_dir_recursive_absolute(output) == OK, "Cannot create graphics output."): return
	var report_path := output.path_join("graphics.json")
	if FileAccess.file_exists(report_path): DirAccess.remove_absolute(report_path)
	game = load("res://main.tscn").instantiate()
	if not _require(game.get_script() != null, "The production game script must compile."): return
	game.test_mode = true
	root.add_child(game)
	var rows: Array = []
	for index in [3, 2, 9, 10]:
		game.set_physics_process(true)
		game.set_process(true)
		game.quality = 1
		if not _require(game._switch_world(index), "Capture region must load."): return
		for frame in range(24): await physics_frame
		if not _require(game.player.is_on_floor() and game.health == game._max_health(game._player_level()), "Capture camp must have safe terrain contact."): return
		game.set_physics_process(false)
		game.set_process(false)
		game.clock = 4.0
		game._process(0)
		game.ui.visible = false
		if index == 3:
			game.camera_rig.position = Vector3(0, 5, 28)
			game.camera_rig.rotation.y = PI
			game.camera_pitch.rotation.x = -.28
		elif index == 2:
			game.camera_rig.position = Vector3(25, 6, 0)
			game.camera_rig.rotation.y = -PI / 2
			game.camera_pitch.rotation.x = -.3
		else:
			game.camera_rig.position = game.player.position + Vector3(0, 1.5, 0)
			game.camera_pitch.rotation.x = -.18
		for frame in range(4): await process_frame
		await RenderingServer.frame_post_draw
		var captured: Image = root.get_texture().get_image()
		var path := output.path_join(str(game.worlds[index].id) + ".png")
		if not _require(not captured.is_empty() and captured.save_png(path) == OK, "Actual rendered frame must be saved."): return
		rows.append({"world": game.worlds[index].id, "path": path, "width": captured.get_width(), "height": captured.get_height(), "quality": "Balanced", "animationPoseSeconds": game.clock, "campHealth": game.health})
	var profiles: Array = []
	if not baseline:
		game.selected_palette=0
		game._apply_avatar()
		for index in range(game.worlds.size()):
			# Visual access only; real campaign/gate behavior is tested separately.
			if index == 11:
				for id in ["hyper-dimension", "quantum-realms", "devil-haze-sky"]: game.progress[id] = {"anchors": 7, "claimed": true}
			if not _require(game._switch_world(index), "Every world must render."): return
			for quality in range(3):
				game.quality = quality
				game.reduced_motion = quality == 0
				game._apply_quality()
				game._process(0)
				for frame in range(2): await process_frame
				await RenderingServer.frame_post_draw
				var frame: Image = root.get_texture().get_image()
				if not _require(not frame.is_empty(), "Each world/profile needs an actual rendered frame."): return
				var visible_lights := 0
				for light in game.accent_lights:
					if light.visible: visible_lights += 1
				if not _require(visible_lights == [0, 2, 4][quality], "Mobile light budgets must match quality settings."): return
				if not _require(game.fill_light.visible == (quality > 0), "Fill light must follow the quality profile."): return
				if not _require(game.terrain_material.get_shader_parameter("detail_enabled") == (quality > 0), "The extra terrain sample must follow the quality profile."): return
				if not _require(game.env.environment.sky.sky_material.get_shader_parameter("cloud_detail")== (quality>0),"Cloud detail follows the profile."):return
				for mesh in game.visual.find_children("*","MeshInstance3D",true,false):
					for surface in range(mesh.mesh.get_surface_count()):
						var material: Material = mesh.get_surface_override_material(surface)
						if material is StandardMaterial3D and material.get_meta("nexo_surface_polish",false):
							if not _require(material.rim_enabled==(quality>0),"Palette copies respect mobile rim quality."):return
				for material in game.water_materials:
					if not _require(material.get_shader_parameter("motion_enabled") == not game.reduced_motion, "Reduced motion must freeze water/lava."): return
				profiles.append({"world": game.worlds[index].id, "quality": quality, "accentLights": visible_lights, "reducedMotion": game.reduced_motion})
		# Compare actual coastal pixels at different game times, not just a setting flag.
		game._switch_world(3)
		game.quality = 0
		game.reduced_motion = true
		game._apply_quality()
		game.camera_rig.position = Vector3(0, 5, 28)
		game.camera_rig.rotation.y = PI
		game.camera_pitch.rotation.x = -.28
		game.clock = 6.0
		game._process(0)
		for frame in range(6): await process_frame
		await RenderingServer.frame_post_draw
		var still_before: PackedByteArray = root.get_texture().get_image().get_data()
		game.clock = 123.0
		game._process(0)
		for frame in range(4): await process_frame
		await RenderingServer.frame_post_draw
		if not _require(still_before == root.get_texture().get_image().get_data(), "Reduced-motion coastal frames must remain pixel-identical across game times."): return
	var report := {"status": "rendered", "baseline": baseline, "engine": Engine.get_version_info().string,
		"renderer": RenderingServer.get_video_adapter_name(), "scope": "Actual X11/OpenGL Compatibility frames at fixed cameras and environmental game times. Imported actor animations continue. All twelve worlds and three profile configurations render in the after pass, including clouds and palette rim budgets. Software rendering, not physical Android, FPS or thermal acceptance.",
		"images": rows, "worldProfiles": profiles, "reducedMotionIdenticalFrames": not baseline}
	var file := FileAccess.open(report_path, FileAccess.WRITE)
	if not _require(file != null, "Cannot write graphics evidence."): return
	file.store_string(JSON.stringify(report, "  "))
	print("PASS graphics capture: %d images, %d world/profile frames" % [rows.size(), profiles.size()])
	game.queue_free()
	await process_frame
	quit(0)

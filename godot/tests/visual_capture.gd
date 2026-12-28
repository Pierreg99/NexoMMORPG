extends SceneTree
## Actual X11/OpenGL viewport capture. Refuses the headless dummy renderer.
## DISPLAY=:91 godot --path godot --display-driver x11 --rendering-method gl_compatibility --audio-driver Dummy --script res://tests/visual_capture.gd

func _initialize() -> void:
	_capture.call_deferred()

func _require(condition: bool, message: String) -> bool:
	if not condition:
		push_error(message)
		quit(1)
	return condition

func _capture() -> void:
	var output := ProjectSettings.globalize_path("res://../build/godot")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="): output = arg.trim_prefix("--capture-dir=")
	if not _require(DirAccess.make_dir_recursive_absolute(output) == OK, "Cannot create capture directory."): return
	for name in ["visual-report.json", "godot-auralis.png", "godot-hyper-dimension.png", "godot-quantum-realms.png", "godot-campaign-journal.png"]:
		if FileAccess.file_exists(output.path_join(name)): DirAccess.remove_absolute(output.path_join(name))
	if DisplayServer.get_name().to_lower() == "headless":
		push_error("Visual capture requires a real display/rendering driver, not --headless.")
		quit(2)
		return
	var game: Node3D = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	var rows: Array = []
	for index in [0, 8, 9]:
		if not _require(game._switch_world(index), "Cannot select the capture world."): return
		for frame in range(35):
			await process_frame
			if not _require(game.health == game._max_health(game._player_level()), "The expedition camp must remain safe while viewing or loading."): return
		if not _require(game.player.is_on_floor(), "Player must contact the actual terrain collision."): return
		# The large regions stream their terrain as patches; the first patch stands for all of them.
		var terrain: MeshInstance3D = null
		if game.terrain_stream != null:
			for child in game.terrain_stream.get_children():
				if child is MeshInstance3D:
					terrain = child
					break
		else: terrain = game.world_root.get_child(0)
		var normal: Vector3 = terrain.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL][0]
		if not _require(normal.y > 0, "Terrain normals must face above the surface."): return
		var ray := PhysicsRayQueryParameters3D.create(game.player.global_position + Vector3.UP * 4, game.player.global_position + Vector3.DOWN * 8, 1)
		var hit: Dictionary = game.player.get_world_3d().direct_space_state.intersect_ray(ray)
		if not _require(not hit.is_empty() and hit.normal.y > .5, "Terrain must receive a downward floor ray."): return
		if not _require(game.hud.size.y < root.size.y * .6, "HUD must shrink to its text content."): return
		if not _require(not game.hud.get_global_rect().intersects(game.movement_pad.get_global_rect()), "HUD must not cover movement controls."): return
		if not _require(not game.objective_text.text.is_empty() and game.objective_marker.visible, "An unfinished expedition needs visible objective guidance."): return
		await RenderingServer.frame_post_draw
		var image: Image = root.get_texture().get_image()
		if not _require(not image.is_empty(), "Viewport capture is empty."): return
		if not _require(image.get_width() >= 1000 and image.get_height() >= 600, "Capture viewport is too small."): return
		var path: String = output.path_join("godot-" + str(game.worlds[index].id) + ".png")
		if not _require(image.save_png(path) == OK, "Could not write captured PNG."): return
		rows.append({"world": game.worlds[index].id, "path": path, "width": image.get_width(), "height": image.get_height(), "playerOnFloor": game.player.is_on_floor(), "terrainNormalY": normal.y, "hudHeight": game.hud.size.y, "campHealth": game.health})
	game._toggle_photo()
	if not _require(not game.objective_marker.visible and not game.objective_caption.visible, "Photo mode must hide objective markers."): return
	game._toggle_photo()
	root.size = Vector2i(960, 540)
	game._toggle_menu()
	for frame in range(5): await process_frame
	if not _require(not game.journal_text.text.is_empty() and game.world_select.is_item_disabled(11), "The journal must show campaign progress and the locked Endworld."): return
	var menu_rect: Rect2 = game.menu.get_global_rect()
	if not _require(Rect2(Vector2.ZERO, root.get_visible_rect().size).encloses(menu_rect), "Campaign menu must fit a small landscape viewport."): return
	await RenderingServer.frame_post_draw
	var journal_image: Image = root.get_texture().get_image()
	var journal_path: String = output.path_join("godot-campaign-journal.png")
	if not _require(journal_image.save_png(journal_path) == OK, "Could not capture the campaign journal."): return
	rows.append({"view": "campaign-journal", "path": journal_path, "width": journal_image.get_width(), "height": journal_image.get_height(), "endworldLocked": game.world_select.is_item_disabled(11), "menuFitsViewport": true})
	var report := {"status": "rendered", "engine": Engine.get_version_info().string,
		"display": DisplayServer.get_name(), "renderer": RenderingServer.get_video_adapter_name(),
		"scope": "Actual desktop Godot X11/OpenGL viewport frames. Software renderer, not physical Android hardware or FPS acceptance.", "images": rows}
	var file := FileAccess.open(output.path_join("visual-report.json"), FileAccess.WRITE)
	if not _require(file != null, "Could not write visual evidence report."): return
	file.store_string(JSON.stringify(report, "  "))
	print("PASS Godot actual viewport capture: " + JSON.stringify(report))
	game.queue_free()
	await process_frame
	await process_frame
	quit(0)

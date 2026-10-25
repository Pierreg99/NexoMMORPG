extends SceneTree
## Real HUD frames in desktop, landscape and portrait viewports.
func _initialize() -> void:
	_run.call_deferred()

func require(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
		quit(1)
	return ok

func _run() -> void:
	if not require(DisplayServer.get_name()!="headless","Real display required."):return
	var output := ProjectSettings.globalize_path("res://../build/navigation")
	DirAccess.make_dir_recursive_absolute(output)
	var path := output.path_join("visual.json")
	if FileAccess.file_exists(path):DirAccess.remove_absolute(path)
	var game: Node3D = load("res://main.tscn").instantiate()
	game.test_mode=true
	root.add_child(game)
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	for frame in range(24):await physics_frame
	game.set_physics_process(false)
	game.set_process(false)
	var rows: Array = []
	for resolution in [Vector2i(1280,800),Vector2i(640,360),Vector2i(360,640)]:
		root.size=resolution
		game._layout_ui()
		game._refresh_ui()
		for frame in range(6):await process_frame
		var map_rect: Rect2 = game.minimap.get_global_rect()
		var viewport := Rect2(Vector2.ZERO,Vector2(resolution))
		if not require(viewport.encloses(map_rect),"Minimap fits the viewport."):return
		if not require(not map_rect.intersects(game.hud.get_global_rect()),"Map does not overlap the status HUD: %s / %s"%[map_rect,game.hud.get_global_rect()]):return
		if not require(not map_rect.intersects(game.action_pad.get_global_rect()),"Map does not overlap actions."):return
		if not require(not map_rect.intersects(game.movement_pad.get_global_rect()),"Map does not overlap movement."):return
		if not require(not game.hud.get_global_rect().intersects(game.movement_pad.get_global_rect()),"Status HUD does not overlap movement."):return
		if not require(not game.action_pad.get_global_rect().intersects(game.movement_pad.get_global_rect()),"Touch action and movement buttons remain separate."):return
		if not require(not game.hud.get_global_rect().intersects(game.action_pad.get_global_rect()),"Status HUD does not overlap actions."):return
		if not require(game.minimap.mouse_filter==Control.MOUSE_FILTER_IGNORE,"Map does not intercept touch control."):return
		await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		if not require(picture.get_size()==resolution,"Capture uses the requested viewport size."):return
		var image_path := output.path_join("hud-%dx%d.png"%[resolution.x,resolution.y])
		if not require(picture.save_png(image_path)==OK,"Real HUD frame saved."):return
		rows.append({"path":image_path,"width":resolution.x,"height":resolution.y,"minimapFits":true,"controlsClear":true})
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify({"status":"pass","engine":Engine.get_version_info().string,"renderer":RenderingServer.get_video_adapter_name(),"images":rows,"scope":"Actual software-rendered X11/OpenGL HUD and layout checks at three viewport sizes. No physical touchscreen, device performance or Unreal acceptance."},"  "))
	print("PASS Navigation HUD: desktop, landscape and portrait")
	game.queue_free()
	await process_frame
	quit(0)

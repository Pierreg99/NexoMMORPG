extends SceneTree
## Real Quantum scene/profile frames; isolated from player saves.

func _initialize() -> void:
	_run.call_deferred()

func require(condition: bool, message: String) -> bool:
	if not condition:
		push_error(message)
		quit(1)
	return condition

func _run() -> void:
	if not require(DisplayServer.get_name()!="headless","A real display is required."):return
	var output := ProjectSettings.globalize_path("res://../build/quantum")
	DirAccess.make_dir_recursive_absolute(output)
	var report_path := output.path_join("visual.json")
	if FileAccess.file_exists(report_path):DirAccess.remove_absolute(report_path)
	var game: Node3D = load("res://main.tscn").instantiate()
	if not require(game.get_script()!=null,"Game script loads."):return
	game.test_mode=true
	root.add_child(game)
	if not require(game._switch_world(9),"Quantum Realms loads."):return
	for frame in range(24):await physics_frame
	if not require(game.player.is_on_floor() and game.health==100,"The playable camp remains safe and grounded."):return
	game.set_physics_process(false)
	game.set_process(false)
	game.ui.visible=false
	for enemy in game.enemies:enemy.label.visible=false
	game.camera_rig.position=game.player.position+Vector3(0,4.0,0)
	game.camera_rig.rotation.y=-PI/2
	game.camera_pitch.rotation.x=-.02
	game.camera.fov=68
	game.camera_arm.spring_length=8
	var images: Array = []
	for quality in range(3):
		game.quality=quality
		game.reduced_motion=false
		game._apply_quality()
		game.clock=4.0
		game._process(0)
		for frame in range(5):await process_frame
		if not require(game.quantum_panels.size()==2 and game.quantum_fields.size()==2,"Both energy fields exist."):return
		for panel in game.quantum_panels:
			if not require(panel.visible==(quality>0),"Performance hides the transparent fields."):return
		for detail in game.quantum_detail:
			if not require(detail.visible==(quality>0),"Fine fasteners and vents follow the quality profile."):return
		await RenderingServer.frame_post_draw
		var captured: Image = root.get_texture().get_image()
		var path := output.path_join("quantum-%d.png"%quality)
		if not require(not captured.is_empty() and captured.save_png(path)==OK,"A real profile frame is captured."):return
		images.append({"quality":quality,"path":path,"width":captured.get_width(),"height":captured.get_height(),"fieldsVisible":quality>0})
	game.camera_rig.position=Vector3(24,8,-13)
	game.camera_rig.rotation.y=-PI/2
	game.camera_pitch.rotation.x=-.08
	game.camera.fov=52
	game.camera_arm.spring_length=2
	for frame in range(5):await process_frame
	await RenderingServer.frame_post_draw
	var closeup := root.get_texture().get_image()
	if not require(closeup.save_png(output.path_join("quantum-closeup.png"))==OK,"Architectural details are captured close up."):return
	game.reduced_motion=true
	game._apply_quality()
	for node in game.find_children("*","AnimationPlayer",true,false):node.speed_scale=0
	game.clock=6
	game._process(0)
	for frame in range(6):await process_frame
	await RenderingServer.frame_post_draw
	var before: PackedByteArray = root.get_texture().get_image().get_data()
	game.clock=123
	game._process(0)
	for frame in range(4):await process_frame
	await RenderingServer.frame_post_draw
	if not require(before==root.get_texture().get_image().get_data(),"Reduced motion holds Quantum pixels still across game times."):return
	var report := {"status":"pass","engine":Engine.get_version_info().string,"renderer":RenderingServer.get_video_adapter_name(),"images":images,
		"closeup":{"path":output.path_join("quantum-closeup.png"),"width":closeup.get_width(),"height":closeup.get_height()},
		"qualityGatedDetailGroups":game.quantum_detail.size(),"reducedMotionPixelIdentical":true,"safeCampHealth":game.health,
		"scope":"Actual Quantum Realms X11/OpenGL Compatibility frames in all three profiles, field visibility, grounded camp and reduced-motion pixel comparison. Software rendering; no physical tablet or FPS acceptance. Floating structures are decorative landmarks outside the walking radius."}
	var file := FileAccess.open(report_path,FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "))
	print("PASS Quantum: three actual profile frames and frozen reduced-motion pixels")
	game.queue_free()
	await process_frame
	quit(0)

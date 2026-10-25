extends SceneTree
## Real camera/input/animation integration and PNG export, using isolated test mode.

var game: Node3D
var output := ProjectSettings.globalize_path("res://../build/cinematic")
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func require(condition: bool, message: String) -> bool:
	checks += 1
	if not condition:
		push_error(message)
		quit(1)
	return condition

func _run() -> void:
	if not require(DisplayServer.get_name() != "headless", "A real display is required."): return
	DirAccess.make_dir_recursive_absolute(output)
	var report_path := output.path_join("cinematic.json")
	if FileAccess.file_exists(report_path): DirAccess.remove_absolute(report_path)
	game = load("res://main.tscn").instantiate()
	if not require(game.get_script() != null, "Production script loads."): return
	game.test_mode = true
	root.add_child(game)
	for frame in range(24): await physics_frame
	var snapshot := [game.camera.fov, game.camera_arm.spring_length, game.camera_rig.rotation.y, game.camera_pitch.rotation.x]
	game._toggle_photo()
	var position: Vector3 = game.player.position
	Input.action_press("forward")
	for frame in range(12): await physics_frame
	Input.action_release("forward")
	if not require(Vector2(game.player.position.x-position.x,game.player.position.z-position.z).length()<.001, "Photo controls cannot move the player."): return
	if not require(not game._cast(0), "Photo mode cannot cast combat skills."): return
	var inventory: Dictionary = game.inventory.duplicate(true)
	game._interact()
	if not require(game.inventory==inventory, "Photo mode cannot grant rewards."): return
	for index in range(3):
		game._set_photo_shot(index)
		if not require(game.camera.fov==[36.0,48.0,72.0][index], "Each lens preset applies."): return
	game.photo_orbit = true
	var yaw: float = game.camera_rig.rotation.y
	game._physics_process(.25)
	if not require(game.camera_rig.rotation.y>yaw, "The camera orbit advances."): return
	game.reduced_motion = true
	yaw=game.camera_rig.rotation.y
	game._physics_process(.25)
	if not require(game.camera_rig.rotation.y==yaw, "Reduced motion suppresses the orbit."): return
	game.photo_orbit=false
	game.reduced_motion=false
	for clip in ["Walk","Run"]:
		game.photo_clip=clip
		for frame in range(8): await physics_frame
		var animator: AnimationPlayer = game._animation_player(game.visual)
		if not require(str(animator.current_animation).ends_with(clip), "The actual imported clip plays."): return
		game.photo_paused=true
		for frame in range(3): await physics_frame
		var time: float = animator.current_animation_position
		for frame in range(5): await physics_frame
		if not require(is_equal_approx(time,animator.current_animation_position), "Animation pause holds its actual position."): return
		game.photo_paused=false
	game._toggle_photo()
	if not require(snapshot==[game.camera.fov,game.camera_arm.spring_length,game.camera_rig.rotation.y,game.camera_pitch.rotation.x], "Leaving photo mode restores the original lens and camera angles."): return
	if not require(game._animation_player(game.visual).speed_scale==1, "Gameplay animation resumes."): return
	var images: Array = []
	for index in [0,8,9,10]:
		game._switch_world(index)
		for frame in range(24): await physics_frame
		game._toggle_photo()
		game.photo_clip="Idle"
		game._set_photo_shot(0 if index==0 else 2)
		for frame in range(5): await process_frame
		if index==0:
			if not require((-game.visual.global_basis.z).dot(game.camera.global_position-game.visual.global_position)>0, "Portrait camera faces the character's authored front."): return
		var folder := ProjectSettings.globalize_path("user://Screenshots")
		var before := DirAccess.get_files_at(folder) if DirAccess.dir_exists_absolute(folder) else PackedStringArray()
		await game._capture_photo()
		var created: Array[String] = []
		for name in DirAccess.get_files_at(folder):
			if not name in before: created.append(name)
		if not require(created.size()==1 and not game.capture_busy and game.ui.visible, "Production PNG export creates one file and restores controls."): return
		var source: String = folder.path_join(created[0])
		var captured := Image.load_from_file(source)
		if not require(not captured.is_empty() and captured.get_width()>=1000, "The exported PNG contains an actual full-size viewport."): return
		var destination: String = output.path_join(str(game.worlds[index].id)+".png")
		DirAccess.copy_absolute(source,destination)
		DirAccess.remove_absolute(source)
		images.append({"world":game.worlds[index].id,"shot":game.photo_shot,"fov":game.camera.fov,"width":captured.get_width(),"height":captured.get_height(),"path":destination})
		game._toggle_photo()
	game._toggle_photo()
	game._toggle_menu()
	if not require(not game.photo and game.menu_open and game._animation_player(game.visual).speed_scale==1, "Opening the menu leaves photo mode cleanly."): return
	var report := {"status":"pass","engine":Engine.get_version_info().string,"renderer":RenderingServer.get_video_adapter_name(),"checks":checks,"images":images,
		"scope":"Actual X11/OpenGL camera, imported animation playback/pause, reduced-motion orbit, blocked movement/combat, camera restoration and production PNG export. Software renderer, no physical tablet or FPS acceptance. Test mode bypasses normal saves; only newly created test PNGs are removed."}
	var file := FileAccess.open(report_path,FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "))
	print("PASS cinematic camera: "+str(checks)+" checks and four real PNG exports")
	game.queue_free()
	await process_frame
	quit(0)

extends SceneTree
## Actual X11/OpenGL frames of the hero classes: the eight new classes' chest and back kits on the traveler,
## two class skills mid-cast, and the hero class menu with stats, passive and class skill.
## godot --path godot --script res://tests/heroes_capture.gd -- --heroes-dir=<dir>

var output := ""
var rows: Array = []

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/heroes")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--heroes-dir="): output = arg.trim_prefix("--heroes-dir=")
	_run.call_deferred()

func require(condition: bool, message: String) -> bool:
	if not condition:
		push_error(message)
		quit(1)
	return condition

func _shot(name: String, frames: int = 4) -> void:
	for frame in range(frames): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image.is_empty(): return
	image.save_png(output.path_join(name + ".png"))
	rows.append(name)

func _frame(game: Node3D, yaw: float, distance: float) -> void:
	game.camera_rig.position = game.player.position + Vector3(0, 1.25, 0)
	game.camera_rig.rotation.y = 0.0
	game.camera_pitch.rotation.x = -.12
	game.camera_arm.spring_length = distance
	game.visual.rotation.y = yaw

func _run() -> void:
	if not require(DisplayServer.get_name() != "headless", "A real display is required."): return
	DirAccess.make_dir_recursive_absolute(output)
	root.size = Vector2i(960, 720)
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
	for entry in game.class_styles:
		if not entry.get("isNew", false): continue
		game._select_class(str(entry.id))
		game._play_animation(game.visual, "Idle")
		_frame(game, 2.55, 1.8)
		await _shot("class-" + str(entry.id).to_lower(), 6)
	# Class skills mid-cast, with targets around the traveler.
	game.ui.visible = false
	for id in ["DragonKnight", "Elementarist"]:
		game._select_class(id)
		_frame(game, -.35, 5.0)
		game.camera_pitch.rotation.x = -.55
		if not require(game.heroes.cast(), "Class skill casts: " + id): return
		await _shot("skill-" + id.to_lower(), 3)
		game.heroes.ready_at = 0.0
	# The hero class menu.
	game.ui.visible = true
	game._select_class("Necromancer")
	game._toggle_menu()
	for index in range(game.menu_tabs.get_tab_count()):
		if game.menu_tabs.get_tab_title(index) == "Figur": game.menu_tabs.current_tab = index
	await _shot("menu-heroes", 6)
	var file := FileAccess.open(output.path_join("heroes.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"status": "rendered", "images": rows, "classes": game.class_styles.size(), "renderer": RenderingServer.get_video_adapter_name()}, "  "))
	print("PASS heroes capture: %d frames" % rows.size())
	game.queue_free()
	await process_frame
	quit(0)

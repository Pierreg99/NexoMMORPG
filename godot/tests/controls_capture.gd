extends SceneTree
## Actual X11/OpenGL frames of the controls and menu work: the touch layout with the analog stick
## and the context action button, the left-handed mirror, the controls tab with comfort options,
## the key binding tab mid-capture, the world map with fast travel, and the boss bar on a Hypergod.

var output := ""
var rows: Array = []

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/controls")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--controls-dir="): output = arg.trim_prefix("--controls-dir=")
	_run.call_deferred()

func require(condition: bool, message: String) -> bool:
	if not condition:
		push_error(message)
		quit(1)
	return condition

func _shot(name: String) -> void:
	for frame in range(4): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image.is_empty(): return
	image.save_png(output.path_join(name + ".png"))
	rows.append(name)

func _run() -> void:
	if not require(DisplayServer.get_name() != "headless", "A real display is required."): return
	DirAccess.make_dir_recursive_absolute(output)
	root.size = Vector2i(1280, 720)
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
	# Touch: the stick pushed forward, and the action button naming the nearby merchant.
	game._reveal_touch()
	game.controls.device = "touch"
	var merchant: Vector3 = Vector3.ZERO
	for entry in game.open_world.pois:
		if str(entry.kind) == "merchant": merchant = entry.position
	game.player.position = merchant + Vector3(1.4, 0, 0)
	game.player.position.y = game._ground(game.player.position.x, game.player.position.z) + .05
	game.camera_rig.position = game.player.position + Vector3(0, 1.5, 0)
	game.camera_rig.rotation.y = 1.2
	var stick: Control = game.controls.stick
	stick.index = 0
	stick.follow(stick.get_global_rect().get_center() + Vector2(10, -58))
	game._refresh_ui()
	if not require(game.controls.movement().y < -.5, "The stick moves the traveler forward"): return
	await _shot("touch-layout")
	game.settings.left_handed = true
	game.settings.touch_scale = 1.2
	game._layout_ui()
	game._refresh_ui()
	await _shot("touch-left-handed")
	game.settings.left_handed = false
	game.settings.touch_scale = 1.0
	stick.release()
	game._layout_ui()
	# Menu: the controls tab with comfort options, then the key bindings capturing a key.
	game.controls.device = "kbm"
	game._toggle_menu()
	game.menu_tabs.current_tab = 4
	await _shot("menu-controls")
	for index in range(game.menu_tabs.get_tab_count()):
		if game.menu_tabs.get_tab_title(index) == "Tasten": game.menu_tabs.current_tab = index
	game.controls._begin_capture("dodge")
	await _shot("menu-keys")
	game.controls.capturing = ""
	game._toggle_menu()
	# World map with fast travel.
	game._toggle_map()
	if not require(game.world_map.first_travel_button() != null, "The map offers fast travel"): return
	await _shot("map-fast-travel")
	game._toggle_map()
	# Boss bar on a Hypergod in Hyperform.
	var dungeons: RefCounted = game.dungeons
	game.player.position = dungeons.gate.position + Vector3(0, 0, 2)
	dungeons._enter()
	dungeons._spawn_wave(3)
	var god: Dictionary = dungeons.god
	(god.body as Node3D).position = dungeons.center + Vector3(0, 0, -6)
	god.health = float(god.max_health) * .42
	god.enraged = true
	dungeons.phase = "idle"
	dungeons.GodMesh.animate(dungeons.parts, 1.0, 0.0, true, true)
	game.camera_rig.position = game.player.position + Vector3(0, 1.5, 0)
	game.camera_rig.rotation.y = 0.0
	game.camera_pitch.rotation.x = .05
	game.camera_arm.spring_length = 6.0
	game.title_at = -100.0
	game._refresh_ui()
	if not require(game.boss_bar.visible, "The boss bar shows the Hypergod"): return
	await _shot("boss-bar")
	var file := FileAccess.open(output.path_join("controls.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"status": "rendered", "images": rows, "renderer": RenderingServer.get_video_adapter_name()}, "  "))
	print("PASS controls capture: %d frames" % rows.size())
	game.queue_free()
	await process_frame
	quit(0)

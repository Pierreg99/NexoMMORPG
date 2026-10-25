extends SceneTree
## Actual X11/OpenGL frames of the holo interface and the open world: HUD with title card, compass,
## minimap and hotbar; menu tabs; merchant window; a guarded camp; a chest; a memory stone; the
## low-health vignette; and the menu at a small landscape viewport.

var output := ""
var rows: Array = []

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/holo")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--holo-dir="): output = arg.trim_prefix("--holo-dir=")
	_run.call_deferred()

func require(condition: bool, message: String) -> bool:
	if not condition:
		push_error(message)
		quit(1)
	return condition

func _shot(game: Node3D, name: String) -> void:
	for frame in range(4): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image.is_empty(): return
	image.save_png(output.path_join(name + ".png"))
	rows.append({"view": name, "width": image.get_width(), "height": image.get_height()})

func _look_at(game: Node3D, target: Vector3, distance: float, yaw_offset: float = .6) -> void:
	var to: Vector3 = target - game.player.position
	game.camera_rig.position = game.player.position + Vector3(0, 1.5, 0)
	game.camera_rig.rotation.y = atan2(-to.x, -to.z) + yaw_offset
	game.camera_pitch.rotation.x = -.2
	game.camera_arm.spring_length = distance

func _stand(game: Node3D, entry: Dictionary, offset: Vector3) -> void:
	game.player.position = entry.position + offset
	game.player.position.y = game._ground(game.player.position.x, game.player.position.z) + .05
	var to: Vector3 = entry.position - game.player.position
	game.visual.rotation.y = atan2(to.x, to.z)

func _run() -> void:
	if not require(DisplayServer.get_name() != "headless", "A real display is required."): return
	DirAccess.make_dir_recursive_absolute(output)
	root.size = Vector2i(1280, 720)
	var game: Node3D = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	await process_frame
	game.title_cards = true
	game.quality = 1
	game._apply_quality()
	if not require(game._switch_world(0), "Auralis loads"): return
	for frame in range(30): await physics_frame
	game.set_physics_process(false)
	game.gold = 245
	game.xp = 140
	game.inventory["item-riftblade"] = 1
	game.inventory["item-potion"] = 2
	game.equipped = "item-riftblade"
	game._apply_equipment()
	game.cooldowns[game.skills[4].id] = game.clock + 2.4
	game.cooldowns[game.skills[game.hotbar[0]].id] = game.clock + 4.6
	game.title_at = game.clock - 1.0
	game.notice = "Willkommen in Auralis Basin · E / Y interagiert in deiner Nähe"
	game._refresh_ui()
	await _shot(game, "hud-title")
	var ow: RefCounted = game.open_world
	var find := func(kind: String, camp_chest: bool = false) -> Dictionary:
		for entry in ow.pois:
			if entry.kind == kind and entry.has("camp") == camp_chest: return entry
		return {}
	game.title_cards = false
	# Merchant in the camp, then the merchant window.
	var merchant: Dictionary = find.call("merchant")
	_stand(game, merchant, Vector3(1.8, 0, .6))
	_look_at(game, merchant.position, 4.2)
	game.open_world.update(0.0)
	game._refresh_ui()
	await _shot(game, "merchant")
	game._open_shop()
	await _shot(game, "shop")
	game._close_shop()
	# A free chest and a memory stone in the wider region.
	var chest: Dictionary = find.call("chest")
	_stand(game, chest, Vector3(1.6, 0, 1.2))
	_look_at(game, chest.position, 3.6)
	game.open_world.update(0.0)
	game._refresh_ui()
	await _shot(game, "chest")
	var shrine: Dictionary = find.call("shrine")
	_stand(game, shrine, Vector3(2.2, 0, 1.4))
	_look_at(game, shrine.position + Vector3.UP * 1.2, 5.0)
	game.open_world.update(0.0)
	game._refresh_ui()
	await _shot(game, "memory-stone")
	# A guarded camp from its edge.
	var camp: Dictionary = find.call("camp")
	_stand(game, camp, Vector3(7.5, 0, 5.0))
	_look_at(game, camp.position, 6.5, .35)
	game.open_world.update(0.0)
	game._refresh_ui()
	await _shot(game, "enemy-camp")
	# Low health: the vignette pulses at the screen edge.
	game.health = 18.0
	game.combat.flinch_at = game.clock - .1
	game._refresh_ui()
	await _shot(game, "low-health")
	game.health = 100.0
	game.combat.flinch_at = -100.0
	# Menu tabs.
	game._toggle_menu()
	for tab in range(game.menu_tabs.get_tab_count()):
		game.menu_tabs.current_tab = tab
		game._refresh_ui()
		await _shot(game, "menu-" + str(game.menu_tabs.get_tab_title(tab)).to_lower().replace("ä", "ae"))
	game._toggle_menu()
	# Small landscape viewport: the menu must fit.
	root.size = Vector2i(960, 540)
	game._toggle_menu()
	game.menu_tabs.current_tab = 0
	for frame in range(4): await process_frame
	var menu_rect: Rect2 = game.menu.get_global_rect()
	if not require(Rect2(Vector2.ZERO, root.get_visible_rect().size).encloses(menu_rect), "Menu fits a small landscape window"): return
	await _shot(game, "menu-small")
	var report := {"status": "rendered", "engine": Engine.get_version_info().string, "renderer": RenderingServer.get_video_adapter_name(),
		"images": rows, "scope": "Actual X11/OpenGL Compatibility frames of the holo HUD, menus, merchant window and open-world points of interest in Auralis Basin. Software rendering; no Android device or FPS acceptance."}
	var file := FileAccess.open(output.path_join("holo.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "  "))
	print("PASS holo capture: %d frames" % rows.size())
	game.queue_free()
	await process_frame
	quit(0)

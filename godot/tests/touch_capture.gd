extends SceneTree
## Real GL frames, fixed scene and simulated touch states. No player saves.
var game: Node3D
var out := ProjectSettings.globalize_path("res://../build/touch")

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
	_run.call_deferred()

func _shot(key: String) -> void:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	if frame.is_empty() or frame.save_png(out.path_join(key + ".png")) != OK:
		quit(1)
	print("Shot ", key)

func _run() -> void:
	if DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(out) != OK:
		quit(1)
		return
	seed(50021)
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game._select_profile(1)
	game.clock = 10
	game.settings.hud_mode = 0
	game.settings.touch_opacity = .95
	game.inventory["item-potion"] = 4
	game.camera_rig.position = game.player.position + Vector3.UP * 1.65
	game.camera_rig.rotation.y = .56
	game.camera_pitch.rotation.x = -.13
	game.camera_arm.spring_length = 4.7
	game.camera_arm.collision_mask = 0
	game.solar.hour = 17.5
	game.solar.apply(true)
	game.terrain_stream.complete(game.player.position, game.player.position)
	game.wild_flora.complete(game.player.position)
	game.controls.device = "touch"
	game._reveal_touch()
	game.display.immersion(.5)
	await _shot("travel")
	game._touch_action("switch")
	game.cooldowns[game.skills[4].id] = game.clock + 2.4
	game.combat.echo_until = game.clock + 2.5
	game._touch_event(8, true, game.touch_buttons.attack.get_global_rect().get_center())
	game.combat.attack_held_since = game.clock - .6
	game.display.immersion(.25)
	game._refresh_ui()
	await _shot("combat")
	game._touch_event(8, false, Vector2.ZERO)
	game._toggle_menu()
	game.menu_tabs.current_tab = 4
	game.settings_panel.choose_page(1, game.menu_tabs.get_child(4).get_child(0))
	await _shot("controls")
	game.touch_editor.launcher.pressed.emit()
	game.touch_editor.select_key("dodge")
	await _shot("editor")
	game.touch_editor.select_key("skill3")
	game.touch_editor.open_book()
	await _shot("spells")
	game.touch_editor.book.cards[7].pressed.emit()
	await _shot("binding")
	game.touch_editor.close(false)
	game.settings.left_handed = true
	game.settings.touch_scale = 1.5
	game.settings.hud_scale = 1.4
	game.display.test_insets = Vector4(80, 20, 40, 30)
	game._toggle_menu()
	game._layout_ui()
	game.display.immersion(.25)
	await _shot("left")
	game._toggle_menu()
	game.touch_editor.launcher.pressed.emit()
	game.touch_editor.select_key("vehicle")
	await _shot("mirrored")
	game.queue_free()
	await process_frame
	await process_frame
	quit()

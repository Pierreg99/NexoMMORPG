extends SceneTree
## Real game scene with a private save. Inject controller events without hardware.
var game: Node3D
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _button(code: int) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.device = 3
	event.pressed = true
	event.button_index = code
	return event

func _key(code: int) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	return event

func _run() -> void:
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	game.save_path = "user://nexo_controls_%d.json" % OS.get_process_id()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	await process_frame
	var c: RefCounted = game.controls
	var panel: Control = game.settings_panel
	game._toggle_menu()
	game.menu_tabs.current_tab = 6
	game._input(_key(KEY_PAGEUP))
	_check(game.menu_tabs.current_tab == 5, "keyboard changes tab")
	c.select_bindings(1)
	c.filter_rows(1)
	c.rows.dodge.pressed.emit()
	game._input(_button(JOY_BUTTON_X))
	_check(c.bindings.attack == JOY_BUTTON_B and c.bindings.dodge == JOY_BUTTON_X, "swap two assigned gamepad actions")
	_check(c.capturing == "" and game.menu_open and c.last_pad == 3, "capture wins over UI and remembers controller")
	_check(_button(JOY_BUTTON_X).is_action_pressed("dodge") and not _button(JOY_BUTTON_X).is_action_pressed("attack"), "physical X routes to one action from slot 3")
	c.rows.attack.pressed.emit()
	game._input(_button(JOY_BUTTON_START))
	_check(game.menu_open and c.capturing == "" and c.bindings.attack == JOY_BUTTON_B, "Start cancels capture")
	var trigger := InputEventJoypadMotion.new()
	trigger.device = 3
	trigger.axis = JOY_AXIS_TRIGGER_RIGHT
	trigger.axis_value = .25
	c._begin_capture("heal")
	game._input(trigger)
	_check(c.capturing == "heal", "resting trigger does not bind")
	trigger.axis_value = .85
	game._input(trigger)
	_check(c.bindings.heal == "RT" and c.bindings.cast == JOY_BUTTON_DPAD_DOWN, "swap trigger and button")
	_check(trigger.is_action_pressed("heal") and not trigger.is_action_pressed("cast"), "trigger reaches new action")
	_check(not c.trigger_edge(trigger), "holding a trigger cannot repeatedly toggle the map")
	trigger.axis_value = .1
	_check(not c.trigger_edge(trigger), "release resets the trigger")
	trigger.axis_value = .82
	_check(c.trigger_edge(trigger), "fresh press after release")
	game.settings.pad_style = 2
	_check(c.glyph("heal") == "R2" and c.glyph("attack") == "Kreis", "PlayStation remap labels")
	game.settings.pad_style = 3
	_check(c.glyph("heal") == "ZR" and c.glyph("attack") == "A", "Nintendo remap labels")
	c.assign_pad("map", JOY_BUTTON_BACK)
	_check(not c.bindings.has("photo") and c.bindings.map == JOY_BUTTON_BACK, "assign optional action")
	c.select_bindings(0)
	c._begin_capture("jump")
	game._input(_key(KEY_ESCAPE))
	_check(c.capturing == "" and game.menu_open, "escape cancels key capture")
	c._begin_capture("jump")
	game._input(_key(KEY_E))
	_check(c.keys_of("interact").is_empty() and c.keys_of("jump") == [KEY_E], "old keyboard conflict cleared")
	c._begin_capture("cast")
	game.menu_tabs.current_tab = 4
	_check(c.capturing.is_empty(), "tab change cancels capture")
	var column: Control = game.menu_tabs.get_child(4).get_child(0)
	for i in 4:
		panel.buttons[column][i].pressed.emit()
		_check(panel.sections[column][i].visible, "control section %d" % i)
	game.settings_widgets.touch_look.value = 1.65
	game.settings_widgets.touch_deadzone.value = .35
	game.settings_widgets.touch_fixed.button_pressed = true
	game.settings_widgets.touch_run.button_pressed = false
	game._input(_button(JOY_BUTTON_RIGHT_SHOULDER))
	_check(game.menu_tabs.current_tab == 5 and game.menu_open, "shoulder tab navigation")
	game._input(_button(JOY_BUTTON_B))
	_check(not game.menu_open, "back is fixed during menu navigation")
	game._reveal_touch()
	var stick: Control = c.stick
	var left: Vector2 = stick.zone.position
	_check(not stick.begin(0, left + Vector2(10, 10)), "fixed stick ignores distant press")
	var center: Vector2 = stick.get_global_rect().get_center()
	_check(stick.begin(0, center + Vector2(18, 0)) and c.movement() == Vector2.ZERO, "custom touch deadzone")
	stick.follow(center + Vector2(88, 0))
	_check(c.movement().x > .95 and not c.sprinting(), "walking at full tilt")
	stick.release()
	for mirrored in [true, false]:
		game.settings_widgets.left_handed.button_pressed = mirrored
		game.settings_widgets.touch_scale.value = 1.5
		game._layout_ui()
		for action in ["skill3", "skill4", "jump", "sprint"]:
			var rect: Rect2 = game.touch_buttons[action].get_global_rect()
			_check(root.get_visible_rect().encloses(rect) and not rect.intersects(stick.get_global_rect()), action + " reachable, mirrored = " + str(mirrored))
	game._touch_event(21, true, game.touch_buttons.skill3.get_global_rect().get_center())
	_check(game.combat.edge("skill3") == 1, "touch can activate the third slot")
	game._touch_event(21, false, Vector2.ZERO)
	game._input(_key(KEY_W))
	_check(not game.movement_pad.visible and game.hotbar_view.visible, "keyboard hides touch controls")
	game._touch_event(22, true, game.controls.stick.home + Vector2(70, 70))
	_check(game.movement_pad.visible and not game.hotbar_view.visible, "first touch restores pads")
	game._touch_event(22, false, Vector2.ZERO)
	game._input(_button(JOY_BUTTON_LEFT_STICK))
	_check(not game.action_pad.visible, "controller hides pads on hybrid device")
	game._select_profile(1)
	game.settings_widgets.render_scale.value = .65
	_check(game.settings.profile == 5 and is_equal_approx(root.scaling_3d_scale, .65), "custom scale updates viewport")
	game.settings_widgets.fov.value = 73
	_check(is_equal_approx(game.camera.fov, 73), "FOV applies directly")
	game.test_mode = false
	game._save_progress()
	game.test_mode = true
	game.settings.pad_bindings = {}
	game.settings.bindings = {}
	game.settings.touch_fixed = false
	game._load_progress()
	c.apply_saved()
	_check(c.keys_of("interact").is_empty() and c.keys_of("jump") == [KEY_E], "cleared keys stay clear on disk")
	_check(c.bindings.heal == "RT" and c.bindings.map == JOY_BUTTON_BACK and not c.bindings.has("photo"), "pad layout survives disk")
	_check(game.settings.touch_fixed and not game.settings.touch_run and is_equal_approx(game.settings.touch_look, 1.65), "independent touch settings survive")
	c.select_bindings(1)
	c.reset()
	_check(c.bindings == c.PAD_DEFAULT and c.keys_of("jump") == [KEY_E], "reset pad only")
	c.pad_preset(1)
	_check(c.bindings.overdrive == JOY_BUTTON_BACK and c.bindings.class_skill == JOY_BUTTON_DPAD_RIGHT, "XInput combat preset")
	_check(c.bindings.size() == 15 and not c.bindings.has("photo"), "combat on a standard controller")
	c.pad_preset(2)
	_check(c.bindings.map == JOY_BUTTON_BACK and c.bindings.dragon == JOY_BUTTON_DPAD_LEFT and c.bindings.grapple == JOY_BUTTON_DPAD_RIGHT, "XInput travel preset")
	_check(c.bindings.size() == 15 and _button(JOY_BUTTON_START).is_action_pressed("menu"), "travel leaves Start intact")
	c.pad_preset(0)
	_check(c.bindings == c.PAD_DEFAULT, "restore defaults")
	c.select_bindings(0)
	c.reset()
	_check(c.keys_of("interact") == [KEY_E], "reset keyboard")
	_counter()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	print("Settings: %d checks, %d failures" % [checks, failures])
	game.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)

func _counter() -> void:
	var combat: RefCounted = game.combat
	var foe: Dictionary = game.enemies[1]
	game.clock = 30
	game.player.position = foe.body.position - Vector3(0, 0, 1.3)
	game.visual.rotation.y = 0
	game.health = 100
	foe.health = 900
	combat.stamina = 100
	combat.dodge(Vector3.ZERO)
	game.clock += .2
	combat.receive_hit(12, foe)
	_check(not combat.echo_ready() and game.health == 100, "late invulnerability grants no echo")
	game.clock += 1
	combat.dodge(Vector3.ZERO)
	game.clock += .1
	combat.receive_hit(12, foe)
	_check(combat.echo_ready() and game.health == 100, "early dodge primes echo")
	game.clock += .4
	combat.stamina = 0
	_check(not combat.start_attack(false) and combat.echo_ready(), "failed attack keeps charge")
	combat.stamina = 55
	_check(combat.start_attack(false) and combat.attack.echo and not combat.echo_ready(), "next attack consumes echo once")
	var spent: float = combat.stamina
	combat._melee_hit()
	var enhanced: float = 900 - foe.health
	_check(enhanced > 0 and is_equal_approx(combat.stamina, spent + 15), "counter refunds stamina on hit")
	combat.attack.clear()
	game.clock += 1
	combat.start_attack(false)
	var before: float = foe.health
	combat._melee_hit()
	_check(is_equal_approx(enhanced, (before - foe.health) * 1.5), "light counter damage multiplier")
	combat.attack.clear()
	combat.blocking = true
	combat.block_start = game.clock
	combat.receive_hit(12, foe)
	_check(combat.echo_ready(), "parry primes echo")
	game.clock += .4
	combat.stamina = 100
	combat.start_attack(true)
	combat._melee_hit()
	_check(foe.root_until > game.clock + 1.7, "charged hit roots nearby foe")
	combat._prime_echo()
	game.clock += 3.1
	_check(not combat.echo_ready(), "echo expires")
	combat._prime_echo()
	combat.reset_world()
	_check(not combat.echo_ready(), "travel clears echo")

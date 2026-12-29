extends SceneTree
## Simulated multitouch and pointer input against the real Godot client.
const Layout = preload("res://scripts/touch_layout.gd")
var game: Node3D
var editor: Control
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _run() -> void:
	_geometry()
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	game.save_path = "user://nexo_touch_%d.json" % OS.get_process_id()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	await process_frame
	game.clock = 10
	game._reveal_touch()
	editor = game.touch_editor
	_input_checks()
	_overdrive(true)
	_running()
	await _targeting()
	_shortcut()
	await _edit()
	_loadout()
	_recovery()
	await _traversal()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	game.queue_free()
	await process_frame
	await process_frame
	print("Touch: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _geometry() -> void:
	var model := Layout.new()
	for i in 2:
		var slots: Dictionary = Layout.defaults(i).slots
		_check(Layout.valid(slots), "default layout %d" % i)
		for area: Rect2 in [Rect2(16, 16, 1248, 768), Rect2(96, 36, 1128, 718), Rect2(96, 16, 1730, 768), Rect2(16, 16, 1248, 992)]:
			for mirrored in [true, false]:
				for scale_factor in [.75, 1.0, 1.5]:
					model.configure(area, mirrored, scale_factor)
					_check(_fits(slots, model), "safe layout %d at %s, mirrored %s, scale %s" % [i, area, mirrored, scale_factor])
	for invalid: Variant in [[NAN, 1, 120], [620, 220, 60], [600, 97, 60], [86, 304, 60], [333,188,60], [0,0,66], [340,270,500], [1,2], null]:
		var broken: Dictionary = Layout.defaults(0).slots
		broken.attack = invalid
		_check(not Layout.valid(broken), "invalid coordinates %s" % str(invalid))

func _fits(slots: Dictionary, model: Layout) -> bool:
	var disks := []
	for key in slots:
		var p := Layout.point(slots[key])
		var at := model.screen(p)
		var r := model.diameter(slots, key) * .5
		if not model.model(at).is_equal_approx(p) or r < 26: return false
		if not model.safe.grow(-r).has_point(at): return false
		if model.meter_rect().grow(r).has_point(at): return false
		for other in disks:
			if at.distance_to(other[0]) <= r + other[1]: return false
		disks.append([at, r])
	return true

func _center(button: Control) -> Vector2:
	return button.get_global_rect().get_center()

func _tap(key: String) -> void:
	game._touch_event(4, true, _center(game.touch_buttons[key]))
	game._touch_event(4, false, Vector2.ZERO)

func _drag(finger: int, pos: Vector2) -> void:
	var drag := InputEventScreenDrag.new()
	drag.index = finger
	drag.position = pos
	game._input(drag)

func _cancel(finger: int) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.canceled = true
	game._input(event)

func _input_checks() -> void:
	var buttons: Dictionary = game.touch_buttons
	_check(buttons.size() == Layout.NAMES.size() - 1 and buttons.vehicle.is_visible_in_tree(), "all travel controls available")
	var at := _center(buttons.attack)
	_check(not buttons.attack.contains(buttons.attack.get_global_rect().position), "hit test excludes transparent corners")
	game._touch_event(1, true, at)
	var fired: int = game.touch_fired
	game._touch_event(2, true, at)
	game._touch_event(2, false, Vector2.ZERO)
	_check(game.touch_fired == fired and game._touch_held("attack"), "duplicate finger cannot fire or release the attack")
	game.combat.update(.016, Vector3.ZERO)
	game.clock += .5
	game.display.immersion(.1)
	_check(buttons.attack.charge > 0 and buttons.attack.pressed, "charged attack feedback")
	_cancel(1)
	game.combat.update(.016, Vector3.ZERO)
	_check(not game._touch_held("attack") and game.combat.attack.is_empty(), "canceled press never swings")
	game._touch_event(1, true, at)
	game.combat.update(.016, Vector3.ZERO)
	game.clock += .45
	_drag(1, at + Vector2(220,0))
	game._touch_event(1, false, at)
	game.combat.update(.016, Vector3.ZERO)
	_check(not game._touch_held("attack") and game.combat.attack.is_empty(), "dragging away cancels charged strike")
	game.inventory["item-potion"] = 2
	game.inventory["item-food"] = 1
	game.cooldowns[game.skills[4].id] = game.clock + 2.4
	game.combat._prime_echo()
	game._refresh_ui()
	_check(buttons.dash.seconds == 3 and buttons.dash.fraction > 0.0, "cooldown arc and seconds")
	_check(buttons.heal.amount == 3 and buttons.attack.text == "Echo", "consumables and counter prompt")
	game._touch_event(1, true, _center(game.controls.stick) + Vector2.UP * 55)
	_tap("switch")
	_check(game.settings.touch_layout.active == 1 and game.controls.movement().y < -.5, "switch with moving thumb")
	game._touch_event(1, false, Vector2.ZERO)
	_check(not buttons.aircraft.visible and buttons.attack.size.x > 120, "combat layout removes mounts and enlarges attack")
	_check(buttons.dash.seconds == 3, "switch keeps active cooldown")
	game.clock += 4
	game._refresh_ui()
	_check(buttons.dash.seconds == 0 and buttons.attack.text == "Angriff", "ready state returns after timeout")
	_tap("switch")
	_check(buttons.vehicle.visible and game.settings.touch_layout.active == 0, "return to travel layout")
	game.cooldowns.clear()

func _move(key: String, dest: Vector2) -> void:
	game._touch_event(2, true, _center(editor.keys[key]))
	_drag(2, dest)
	game._touch_event(2, false, dest)

func _overdrive(start_compact: bool) -> void:
	var meter: Control = game.hud_overdrive
	_check(meter.is_visible_in_tree(), "meter is interactive immediately after closing the menu")
	_check(meter.compact() == start_compact, "per-profile Overdrive preference")
	var event := InputEventScreenTouch.new()
	event.index = 7
	event.position = meter.get_global_transform() * meter.CENTER
	for folded in [not start_compact, start_compact]:
		event.pressed = true
		root.push_input(event, true)
		event.pressed = false
		root.push_input(event, true)
		_check(meter.compact() == folded and game.controls.stick.index == -1 and game.look_pointer == -1, "Overdrive ring receives scaled tap exactly once")

func _running() -> void:
	var play: RefCounted = game.touch_play
	_tap("autorun")
	_check(play.movement(Vector2.ZERO) == Vector2.UP and game.touch_buttons.autorun.text == "Stopp", "one tap runs along camera heading")
	_tap("autorun")
	_check(not play.running, "second tap stops")
	_tap("autorun")
	game._touch_event(1, true, _center(game.controls.stick))
	_check(play.movement(Vector2.ZERO) == Vector2.ZERO and not play.running, "even a neutral stick stops automatic movement")
	game._touch_event(1, false, Vector2.ZERO)
	_tap("autorun")
	game._toggle_menu()
	game._toggle_menu()
	_check(not play.running, "opening a menu cancels travel")
	_tap("autorun")
	_tap("block")
	_check(not play.running, "defense cancels travel")
	_tap("autorun")
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(not play.running, "app focus loss cancels travel")
	_tap("autorun")
	_tap("switch")
	_check(not play.running and not game.touch_buttons.autorun.visible, "hidden automatic movement never stays on")
	_tap("switch")

func _aim(at: Vector2, swipe := false) -> void:
	game._touch_event(9, true, at)
	if swipe: _drag(9, at + Vector2(90, 0))
	game._touch_event(9, false, at)
	game.touch_play.movement(Vector2.ZERO)

func _targeting() -> void:
	var foe: Dictionary = game.enemies[0]
	var original: Vector3 = foe.body.position
	var camera: Camera3D = game.camera
	var pose := camera.global_transform
	var chest: Vector3 = game.player.position + Vector3(0, 9.2, -4)
	foe.body.position = chest - Vector3.UP * 1.2
	var eye := Transform3D(Basis.IDENTITY, chest + Vector3.BACK * 7)
	camera.global_transform = eye
	var at := camera.unproject_position(chest)
	_aim(at, true)
	_check(game.combat.lock_target.is_empty(), "a camera swipe returning to the origin never targets")
	game.settings.touch_target = false
	_aim(at)
	_check(game.combat.lock_target.is_empty(), "opt out of tap targeting")
	game.settings.touch_target = true
	_aim(at)
	_check(is_same(game.combat.lock_target, foe), "tap a projected enemy to lock")
	_check(game._boss_status().sub.begins_with("Ziel erfasst"), "target health overrides the nearest guardian")
	_aim(at)
	_check(game.combat.lock_target.is_empty(), "tap same enemy to release")
	var wall := StaticBody3D.new()
	wall.collision_layer = 8
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	wall.add_child(shape)
	game.add_child(wall)
	wall.global_position = chest + Vector3.BACK * 3
	await physics_frame
	camera.global_transform = eye
	_aim(at)
	_check(game.combat.lock_target.is_empty(), "a solid wall occludes the target")
	wall.queue_free()
	foe.body.position = original
	camera.global_transform = pose

func _mouse_drag(from: Vector2, to: Vector2) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = from
	root.push_input(click, true)
	var move := InputEventMouseMotion.new()
	move.position = to
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(move, true)
	click.pressed = false
	click.position = to
	root.push_input(click, true)

func _shortcut() -> void:
	var at := _center(game.touch_buttons.switch)
	game._touch_event(5, true, at)
	game.clock += .4
	game.display.immersion(.1)
	_check(game.touch_buttons.switch.charge > .5 and game.settings.touch_layout.active == 0, "holding layout fills progress without switching")
	_drag(5, at + Vector2(85,0))
	game._touch_event(5, false, at)
	_check(game.settings.touch_layout.active == 0 and not editor.visible, "drag off the switch to cancel")
	game._touch_event(5, true, at)
	game.clock += .7
	game._physics_process(.016)
	game._touch_event(5, false, at)
	_check(editor.visible and game.menu_tabs.current_tab == 4 and editor.draft.active == 0, "long press opens editor on current layout")
	var back := InputEventJoypadButton.new()
	back.button_index = JOY_BUTTON_B
	back.pressed = true
	game._input(back)
	_check(not editor.visible and editor.launcher.has_focus(), "gamepad back restores focus")
	game._toggle_menu()

func _edit() -> void:
	game._toggle_menu()
	game.menu_tabs.current_tab = 4
	game.settings_panel.choose_page(1, game.menu_tabs.get_child(4).get_child(0))
	editor.launcher.pressed.emit()
	await process_frame
	await process_frame
	var model: Layout = game.touch_layout
	var fired: int = game.touch_fired
	_check(editor.visible and game.menu_open and not game.menu.visible and not game.action_pad.visible, "modal preview pauses input")
	_check(editor.selector.has_focus() and editor.visibility.disabled, "keyboard focus and essential actions")
	_check(model.safe.encloses(editor.tools.get_global_rect()) and editor.tools.get_global_rect().end.y < model.screen(Vector2.ZERO).y, "toolbar within safe area")
	var stick := _center(editor.keys.stick)
	_mouse_drag(stick, model.screen(Vector2(96, 304)))
	_check(Layout.point(editor.profile().slots.stick) == Vector2(96,304) and editor.visibility.disabled, "mouse drag on PC relocates stick")
	editor.revert()
	_move("switch", model.screen(Vector2(356,180)))
	_check(Layout.point(editor.profile().slots.switch) == Vector2(356,180), "quick switch can be moved")
	editor.revert()
	var original := _center(editor.keys.attack)
	var other := _center(editor.keys.block)
	_move("attack", other)
	_check(_center(editor.keys.attack).is_equal_approx(other) and _center(editor.keys.block).is_equal_approx(original), "drag onto another action swaps both slots")
	_check(game.settings.touch_layout.profiles[0].slots.attack == Layout.PLACES.attack, "draft stays private")
	editor.revert()
	_check(_center(editor.keys.attack).is_equal_approx(original) and editor.undo.disabled, "undo swap")
	_move("attack", _center(editor.keys.stick))
	_check(_center(editor.keys.attack).is_equal_approx(original) and editor.hint.text.begins_with("Kein Platz"), "reject stick collision")
	game._touch_event(2, true, original)
	game._touch_event(3, true, other)
	_drag(3, other)
	_check(editor.selection == "attack" and editor.finger == 2, "one drag owner")
	_drag(2, other)
	_cancel(2)
	_check(_center(editor.keys.attack).is_equal_approx(original), "canceled swap")
	game._touch_event(2, true, original)
	_drag(2, other)
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(editor.finger == -1 and _center(editor.keys.attack).is_equal_approx(original), "focus loss restores preview")
	_move("grapple", model.screen(Vector2(308, 278)))
	_check(Layout.point(editor.profile().slots.grapple) == Vector2(308,278), "free drag")
	editor.nudge(Vector2.RIGHT)
	editor.resize_key(-8)
	_check(editor.profile().slots.grapple == [316,278,64], "fine movement and resize")
	editor.toggle_key()
	editor.toggle_names()
	editor.overdrive.pressed.emit()
	_check(not editor.profile().compact, "editor expands the travel bar")
	_check(editor.keys.grapple.ghost and not editor.keys.block.caption, "hidden state and label mode")
	editor.select_profile(1)
	_check(editor.profile().labels and "grapple" not in editor.profile().hidden, "independent profiles")
	editor.select_key("skill3")
	editor.spell.pressed.emit()
	await process_frame
	await process_frame
	_check(editor.book.visible and not editor.tools.visible and editor.book.cards.size() == 9, "open a focused nine-spell grid")
	_check(model.safe.encloses(editor.book.get_global_rect()) and editor.book.cards[game.hotbar[0]].has_focus(), "spellbook stays within safe area and focuses current spell")
	editor.book.cards[0].pressed.emit()
	_check(not editor.book.visible and editor.tools.visible and editor.spell.has_focus(), "choosing a spell returns focus to the layout")
	_check(editor.profile().spells.skill3 == game.skills[0].id and editor.keys.skill3.mode == game.skills[0].mode, "preview assigned spell including index zero")
	editor.reset_profile()
	_check(editor.profile().spells.is_empty(), "reset only active profile")
	editor.revert()
	_check(editor.profile().spells.has("skill3") and not editor.draft.profiles[0].labels, "undo reset preserves both profiles")
	_check(game.touch_fired == fired and game.touch_points.is_empty(), "editing triggers no combat actions")
	var escape := InputEventKey.new()
	escape.pressed = true
	escape.keycode = KEY_ESCAPE
	escape.physical_keycode = KEY_ESCAPE
	game._input(escape)
	_check(not editor.visible and game.menu.visible and editor.launcher.has_focus(), "cancel returns focus to launcher")
	_check(game.settings.touch_layout == Layout.initial(), "cancel discards every change")
	game.settings.left_handed = true
	game.settings.touch_scale = 1.5
	game.settings.hud_scale = 1.4
	game.display.test_insets = Vector4(80, 20, 40, 30)
	game._layout_ui()
	editor.launcher.pressed.emit()
	editor.select_profile(1)
	editor.select_key("block")
	editor.toggle_key()
	editor.toggle_names()
	await process_frame
	await process_frame
	_check(model.safe.encloses(editor.tools.get_global_rect()) and editor.tools.get_global_rect().end.y < model.screen(Vector2.ZERO).y, "mirrored editor with asymmetric safe area")
	_move("grapple", model.screen(Vector2(308,278)))
	_check(editor.hint.text.begins_with("Kein Platz"), "larger combat grapple cannot overlap slot four")
	_move("grapple", model.screen(Vector2(292,268)))
	editor.nudge(Vector2.RIGHT)
	_check(Layout.point(editor.profile().slots.grapple) == Vector2(284,268), "mirrored right arrow moves right on screen")
	editor.select_key("skill3")
	editor.assign_spell(1)
	editor.select_key("dash")
	editor.assign_spell(8)
	editor.open_book()
	await process_frame
	_check(model.safe.encloses(editor.book.get_global_rect()) and editor.book.cards[7].equipped, "mirrored layout opens on assigned skill")
	editor.book.standard.pressed.emit()
	_check(not editor.profile().spells.has("dash"), "restore linked slot")
	editor.assign_spell(8)
	editor.select_key("stick")
	editor.resize_key(-8)
	editor.nudge(Vector2.LEFT)
	game.settings.touch_target = false
	game.test_mode = false
	editor.close(true)
	game.test_mode = true
	_check(FileAccess.file_exists(game.save_path), "save writes isolated file")
	game.settings.touch_layout = Layout.initial()
	game.settings.touch_target = true
	game._load_progress()
	game._toggle_menu()
	game._layout_ui()
	game._refresh_ui()
	_check(game.settings.touch_layout.active == 1 and not game.touch_buttons.block.visible and not game.touch_buttons.attack.caption, "reload layout, visibility and captions")
	_check(_center(game.touch_buttons.grapple).is_equal_approx(model.screen(Vector2(284,268))), "persist mirrored position")
	_check(game._touch_profile().spells.dash == game.skills[7].id, "persist skill by stable ID")
	_check(_center(game.controls.stick).is_equal_approx(model.screen(Vector2(94,304))) and game._touch_profile().slots.stick[2] == 132, "stick home and size survive reload")
	_check(not game.settings.touch_target, "targeting preference persisted")
	_check(not game.boss_bar.get_global_rect().intersects(game.minimap.get_global_rect()) and not game.compass.get_global_rect().intersects(game.hud.get_global_rect()), "zoom keeps compass and enemy health clear of side panels")
	_check(game.hud.get_global_rect().end.y < game.action_pad.position.y, "zoomed status panel leaves controls visible")

func _loadout() -> void:
	var buttons: Dictionary = game.touch_buttons
	_overdrive(false)
	var hotbar: Array = game.hotbar.duplicate()
	_tap("dash")
	_check(game.cooldowns.has(game.skills[7].id) and not game.cooldowns.has(game.skills[4].id), "cast customized ability")
	_tap("skill3")
	_tap("switch")
	game.combat.update(.016, Vector3.ZERO)
	_check(game.cooldowns.has(game.skills[0].id), "queued tap before profile switch casts original spell")
	_check(game.hotbar == hotbar and game._slot_spell("dash") == 4, "physical bindings unchanged")
	_check(buttons.block.visible and buttons.dash.mode == game.skills[4].mode, "travel profile uses regular hotbar")
	_tap("switch")
	_check(buttons.dash.seconds > 0, "switching back retains cooldown")
	for mode in ["plane", "dragon", "car"]:
		game.pad_mode = mode
		game._layout_ui()
		_check(not buttons.switch.visible and buttons.interact.visible and buttons.sprint.visible and not buttons.cast.visible and not buttons.lock.visible, "mounted actions in " + mode)
		_tap("attack")
		_check(not game.combat.pressed.has("attack"), "firing from " + mode + " never queues an attack after dismount")
		if mode != "car": _check(buttons.block.visible and buttons.block.text == "Sinken" and buttons.block.caption, "descent overrides hidden block")
	game._touch_pad_mode()
	game._refresh_ui()
	_check(not buttons.block.visible and buttons.switch.visible and buttons.weapon.text == "Waffe", "dismount restores foot controls")

func _traversal() -> void:
	game.combat.reset_world()
	game.clock += 5
	game.combat.stamina = 100
	game.player.velocity = Vector3.ZERO
	await physics_frame
	for tick in 60:
		game._physics_process(1.0 / 60)
		if game.player.is_on_floor(): break
	_check(game.player.is_on_floor(), "ground contact before short touch")
	_tap("jump")
	game._physics_process(1.0 / 60)
	_check(game.player.velocity.y > 4 and not game.player.is_on_floor(), "jump tap shorter than a physics frame works")
	_tap("jump")
	game._physics_process(1.0 / 60)
	_check(game.traversal.jumps_used == 1, "second tap double jumps")
	_tap("dodge")
	game._physics_process(1.0 / 60)
	_check(game.traversal.dash_used, "dodge button triggers the air dash")
	game.traversal.start_flight(10)
	game._refresh_ui()
	var sink: Control = game.touch_buttons.block
	_check(sink.visible and sink.caption and sink.text == "Sinken", "wings restore a hidden descent button")
	game._touch_event(3, true, _center(sink))
	for tick in 30: game._physics_process(1.0 / 60)
	_check(game.traversal.vertical < 0 and not game.combat.blocking, "flight descent does not block")
	game._touch_event(3, false, Vector2.ZERO)
	game.traversal.stop_flight()
	game._refresh_ui()
	_check(not sink.visible, "hidden block restored after landing")

func _recovery() -> void:
	var raw: Dictionary = game.settings.touch_layout.duplicate(true)
	raw.profiles[0].slots.attack = raw.profiles[0].slots.block
	raw.profiles[1].hidden = ["attack", "jump", "interact", "hack", "lock", "lock"]
	raw.profiles[1].spells = {"lock": game.skills[0].id, "cast": "unknown", "dash": game.skills[7].id}
	var clean := Layout.restored(raw, game.skills)
	_check(clean.profiles[0] == Layout.defaults(0), "invalid profile resets safely")
	_check(clean.profiles[1].hidden == ["lock"], "essential and unknown actions protected")
	_check(clean.profiles[1].spells == {"dash": game.skills[7].id}, "only known valid spell assignments survive")
	_check(Layout.restored(null) == Layout.initial() and Layout.restored({"active": {}, "profiles":[null,42]}) == Layout.initial(), "legacy and malformed settings")

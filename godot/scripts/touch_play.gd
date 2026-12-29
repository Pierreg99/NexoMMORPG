extends RefCounted
## Only the free camera finger can select a target. Resolve the ray on the
## physics thread and never let a swipe become a tap when it returns to start.
const SLOP := 16.0
const TAP_MS := 300
const EDIT_HOLD := .65
const TARGET_RANGE := 16.0
var game: Node3D
var running := false
var started := -1
var origin := Vector2.ZERO
var pending := Vector2.INF

func _init(owner: Node3D) -> void:
	game = owner

func reset() -> void:
	running = false
	started = -1
	pending = Vector2.INF

func begin(at: Vector2) -> void:
	started = -1
	if not game.settings.touch_target or game.photo or game.menu_open: return
	for cover: Control in [game.hud, game.minimap, game.boss_bar, game.compass]:
		if cover.is_visible_in_tree() and cover.get_global_rect().has_point(at): return
	if not game.hud_overdrive.compact() and game.hud_overdrive.get_global_rect().has_point(at): return
	origin = at
	started = Time.get_ticks_msec()

func drag(at: Vector2) -> void:
	if started >= 0 and origin.distance_to(at) > SLOP: started = -1

func finish(event: InputEventScreenTouch) -> void:
	drag(event.position)
	if not event.canceled and started >= 0 and Time.get_ticks_msec() - started <= TAP_MS:
		pending = event.position
	started = -1

func layout_charge() -> float:
	for point in game.touch_points.values():
		if point.action == "switch": return clampf((game.clock - point.since) / EDIT_HOLD, 0, 1)
	return 0.0

func check_shortcut() -> void:
	if not game.touch_buttons.switch.is_visible_in_tree() or layout_charge() < 1: return
	game.display.rumble(.2, 0, .04)
	game._toggle_menu()
	game.menu_tabs.current_tab = 4
	game.settings_panel.choose_page(1, game.menu_tabs.get_child(4).get_child(0))
	game.touch_editor.open()

func movement(manual: Vector2) -> Vector2:
	if not running and not pending.is_finite(): return manual
	if game.menu_open or game.photo or game.health <= 0 or not game._show_touch() or game.vehicles.driving() or game.aircraft.flying() or game.riding.riding():
		reset()
		return manual
	if pending.is_finite():
		_pick(pending)
		pending = Vector2.INF
	if not running: return manual
	if manual != Vector2.ZERO or game.controls.stick.index >= 0 or game.combat.attacking() or game.combat.blocking or game.traversal.flying():
		running = false
		return manual
	return Vector2.UP

func _pick(at: Vector2) -> void:
	var camera: Camera3D = game.camera
	var best := INF
	var choice := {}
	for enemy in game.patrols + game.enemies:
		if enemy.health <= 0 or not is_instance_valid(enemy.body) or not enemy.body.is_visible_in_tree(): continue
		var feet: Vector3 = enemy.body.global_position
		if feet.distance_squared_to(game.player.global_position) > TARGET_RANGE * TARGET_RANGE: continue
		var height := 3.2 if enemy.get("boss", false) else 2.0
		var chest := feet + Vector3.UP * height * .6
		if not camera.is_position_in_frustum(chest): continue
		var low := camera.unproject_position(feet + Vector3.UP * .25)
		var high := camera.unproject_position(feet + Vector3.UP * height)
		var dist := at.distance_to(Geometry2D.get_closest_point_to_segment(at, low, high))
		if dist > clampf(low.distance_to(high) * .32, 24, 64) or dist >= best: continue
		var ray := PhysicsRayQueryParameters3D.create(camera.global_position, chest, 1 | 8, [game.player.get_rid()])
		var hit := camera.get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty() and hit.collider != enemy.body: continue
		best = dist
		choice = enemy
	if choice.is_empty(): return
	running = false
	var release := is_same(game.combat.lock_target, choice)
	game.combat.lock_target = {} if release else choice
	game.notice = "Zielerfassung aus" if release else "Ziel erfasst"
	game.immersion_wake = game.clock

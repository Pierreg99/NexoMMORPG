extends RefCounted
## Overdrive: four ultimate superpowers fed by a charge meter (damage dealt and kills fill it).
## Gravity Well pulls and lifts enemies for 3 s, then slams them; Chrono Stasis freezes (root_until)
## or slows (slow_until) everything in a time bubble; Orbital Lance drops a delayed sky beam on the lock
## target or the ground ahead; Nexus Wings grants flight through traversal.gd. Set pieces: ultimate_fx.gd.
## Gamepad: hold the "overdrive" button (Share/Touchpad) and point the right stick, release to cast;
## a short tap toggles the Nexus Eye.

const Data = preload("res://scripts/superpower_data.gd")
const Rules = preload("res://scripts/world_rules.gd")
const UltimateFX = preload("res://scripts/ultimate_fx.gd")
const KEYS := ["5", "6", "7", "8"]
const STICK := ["↑", "→", "↓", "←"]

var game: Node3D
var traversal: RefCounted
var eye: RefCounted
var fx: UltimateFX
var tuning: Dictionary
var specs: Array = []
var meter := 0.0
var ready_at: Array = [0.0, 0.0, 0.0, 0.0]
var running: Array = []
var frozen: Array = []
var self_hit := false
var world: Node3D
var was_full := false
var pad_since := -1.0
var wheel := -1

func _init(owner: Node3D, traversal_module: RefCounted = null, eye_module: RefCounted = null) -> void:
	game = owner
	traversal = traversal_module
	eye = eye_module
	fx = UltimateFX.new(owner)
	var data := Data.load_data()
	tuning = data.overdrive
	specs = data.ultimates

# ---------------------------------------------------------------- charge

func max_charge() -> float:
	return float(tuning.get("max", 100.0))

## Raw meter points (0 .. max).
func add_charge(amount: float) -> void:
	meter = clampf(meter + amount, 0.0, max_charge())
	if meter >= max_charge() and not was_full:
		was_full = true
		game.notice = "OVERDRIVE BEREIT · 5–8"
	elif meter < max_charge():
		was_full = false

## Converts damage dealt (and a kill) into charge; the ultimates' own hits are ignored.
func on_damage(dealt: float, killed: bool = false) -> void:
	if self_hit or dealt <= 0: return
	add_charge(dealt * float(tuning.chargePerDamage) + (float(tuning.chargePerKill) if killed else 0.0))

func charge() -> float:
	return meter

func charge_ratio() -> float:
	return meter / max_charge()

## Optional save support: {"overdrive": meter}.
func to_save() -> Dictionary:
	return {"overdrive": snappedf(meter, .1)}

func from_save(data: Dictionary) -> void:
	meter = clampf(float(data.get("overdrive", 0.0)), 0.0, max_charge())
	was_full = meter >= max_charge()

# ---------------------------------------------------------------- HUD data

func slots() -> Array:
	var list: Array = []
	var now: float = game.clock
	for i in range(specs.size()):
		var spec: Dictionary = specs[i]
		var wait := maxf(0.0, float(ready_at[i]) - now)
		list.append({"key": KEYS[i], "pad": STICK[i], "name": str(spec.name), "mode": i, "color": str(spec.color),
			"wait": snappedf(wait, .1), "total": float(spec.cooldown), "cost": float(spec.cost),
			"ready": wait <= 0 and meter >= float(spec.cost) and not _running(str(spec.id)),
			"active": _running(str(spec.id)) or (str(spec.id) == "nexusWings" and traversal != null and traversal.flying()),
			"selected": wheel == i})
	return list

func wheel_open() -> bool:
	return pad_since >= 0 and float(game.clock) - pad_since >= .3

## 0..1 time scale for an enemy: 0 while frozen by stasis, slowed inside a bubble, else 1.
func time_scale_for(enemy: Dictionary) -> float:
	var now: float = game.clock
	for entry in frozen:
		if is_same(entry.target, enemy) and now < float(entry.until): return 0.0
	for run in running:
		if run.id == "chronoStasis" and is_instance_valid(enemy.get("body")) and (enemy.body as Node3D).position.distance_to(run.at) <= float(run.radius):
			return .4
	return 1.0

# ---------------------------------------------------------------- casting

func cast(index: int) -> bool:
	if index < 0 or index >= specs.size(): return false
	if game.menu_open or game.photo or float(game.health) <= 0: return false
	_check_world()
	var spec: Dictionary = specs[index]
	var now: float = game.clock
	var wait := float(ready_at[index]) - now
	if wait > 0:
		game.notice = "%s lädt nach · %d s" % [spec.name, ceili(wait)]
		return false
	if _running(str(spec.id)) or (str(spec.id) == "nexusWings" and traversal != null and traversal.flying()):
		game.notice = "%s ist bereits aktiv." % spec.name
		return false
	if meter < float(spec.cost):
		game.notice = "Overdrive %d / %d · Treffer und Siege laden ihn auf" % [int(meter), int(spec.cost)]
		return false
	var ok := false
	match str(spec.id):
		"gravityWell": ok = _gravity_well(spec)
		"chronoStasis": ok = _chrono_stasis(spec)
		"orbitalLance": ok = _orbital_lance(spec)
		"nexusWings": ok = _nexus_wings(spec)
	if not ok: return false
	meter -= float(spec.cost)
	was_full = false
	ready_at[index] = now + float(spec.cooldown)
	if game.combat != null:
		game.combat.cast_at = now
		game.combat.cast_style = "ult_" + str(spec.id)
	game.notice = "OVERDRIVE · " + str(spec.name)
	return true

func _running(id: String) -> bool:
	for run in running:
		if run.id == id: return true
	return false

func _damage(spec: Dictionary) -> float:
	return float(spec.damage) * Rules.damage_scale(int(game._player_level()))

func _targets(at: Vector3, radius: float) -> Array:
	var list: Array = []
	for target in game.patrols + game.enemies:
		if float(target.health) > 0 and is_instance_valid(target.get("body")) and (target.body as Node3D).position.distance_to(at) <= radius: list.append(target)
	return list

func _hit(target: Dictionary, amount: float, root: float, push: float) -> int:
	self_hit = true
	var earned: int = game.combat.hit_enemy(target, amount, root, push, true)
	self_hit = false
	return earned

## Lock target if valid and within reach, else the ground `ahead` metres in front of the avatar.
func _aim(reach: float, ahead: float) -> Dictionary:
	var lock: Dictionary = game.combat.lock_target if game.combat != null else {}
	if not lock.is_empty() and float(lock.health) > 0 and is_instance_valid(lock.get("body")) and (lock.body as Node3D).position.distance_to(game.player.position) <= reach:
		return lock
	return {}

func _ahead(distance: float) -> Vector3:
	var forward: Vector3 = game.visual.global_basis.z
	forward.y = 0
	var at: Vector3 = game.player.position + forward.normalized() * distance
	at.y = game._ground(at.x, at.z)
	return at

func _gravity_well(spec: Dictionary) -> bool:
	var lock := _aim(16.0, 0.0)
	var at: Vector3 = (lock.body as Node3D).position if not lock.is_empty() else _ahead(5.0)
	at.y = float(game._ground(at.x, at.z)) + 2.4
	var state := {"captured": []}
	running.append({"id": "gravityWell", "start": float(game.clock), "at": at, "radius": float(spec.radius), "duration": float(spec.duration),
		"damage": _damage(spec), "lift": float(spec.get("lift", 2.4)), "color": Color(str(spec.color)), "state": state, "tick": float(game.clock) + .5})
	fx.gravity_well(at, float(spec.radius), float(spec.duration), Color(str(spec.color)), state)
	return true

func _chrono_stasis(spec: Dictionary) -> bool:
	var at: Vector3 = game.player.position
	var radius := float(spec.radius)
	var freeze := float(spec.get("freeze", 4.0))
	var color := Color(str(spec.color))
	var now: float = game.clock
	for target in _targets(at, radius):
		var boss: bool = target.get("boss", false)
		target.slow_until = maxf(float(target.get("slow_until", 0.0)), now + freeze + 1.0)
		target.root_until = maxf(float(target.root_until), now + (1.0 if boss else freeze))
		var animator: AnimationPlayer = game._animation_player(target.visual) if is_instance_valid(target.get("visual")) else null
		if animator != null and not boss: animator.speed_scale = 0.0
		frozen.append({"target": target, "until": now + (1.0 if boss else freeze), "animator": animator})
		fx.chrono_shell(target.body, 3.0 if boss else 2.0, 1.0 if boss else freeze, color)
	running.append({"id": "chronoStasis", "start": now, "at": at, "radius": radius, "duration": float(spec.duration),
		"damage": _damage(spec), "color": color})
	fx.chrono_bubble(at, radius, float(spec.duration), color)
	return true

func _orbital_lance(spec: Dictionary) -> bool:
	var lock := _aim(float(spec.get("range", 26.0)), 0.0)
	var at: Vector3 = (lock.body as Node3D).position if not lock.is_empty() else _ahead(8.0)
	var state := {"position": at, "lock": lock}
	running.append({"id": "orbitalLance", "start": float(game.clock), "at": at, "radius": float(spec.radius), "duration": float(spec.duration),
		"damage": _damage(spec), "color": Color(str(spec.color)), "state": state})
	fx.lance_telegraph(state, float(spec.duration), float(spec.radius), Color(str(spec.color)))
	return true

func _nexus_wings(spec: Dictionary) -> bool:
	if traversal == null:
		game.notice = "Nexus Wings: Flugmodul nicht verbunden"
		return false
	traversal.start_flight(float(spec.duration))
	fx.nexus_wings(Color(str(spec.color)), float(spec.duration), traversal)
	game.notice = "Nexus Wings · Springen steigt, Sinken senkt"
	return true

# ---------------------------------------------------------------- per-frame update

func _check_world() -> void:
	if game.world_root == world: return
	world = game.world_root
	running.clear()
	frozen.clear()
	fx.reset()

func reset() -> void:
	world = null
	_check_world()

func update(delta: float) -> void:
	_check_world()
	_poll_pad()
	var now: float = game.clock
	for run in running.duplicate():
		var age := now - float(run.start)
		match str(run.id):
			"gravityWell": _step_well(run, age, delta)
			"chronoStasis": _step_stasis(run, age)
			"orbitalLance": _step_lance(run, age)
		if age >= float(run.duration): running.erase(run)
	for entry in frozen.duplicate():
		if now < float(entry.until): continue
		if is_instance_valid(entry.animator): (entry.animator as AnimationPlayer).speed_scale = 1.0
		frozen.erase(entry)
	fx.update(delta)

func _step_well(run: Dictionary, age: float, delta: float) -> void:
	var at: Vector3 = run.at
	var radius := float(run.radius)
	var now: float = game.clock
	var captured: Array = []
	var done := age >= float(run.duration)
	for target in _targets(at, radius * 1.15):
		var body: CharacterBody3D = target.body
		captured.append(target)
		target.root_until = maxf(float(target.root_until), now + .25)
		if target.get("boss", false):
			target.slow_until = maxf(float(target.get("slow_until", 0.0)), now + .5)
			continue
		var to := Vector3(at.x - body.position.x, 0, at.z - body.position.z)
		var distance := to.length()
		if distance > 1.0: body.position += to / distance * minf(distance - 1.0, (3.0 + distance * .4) * delta)
		var ground: float = game._ground(body.position.x, body.position.z)
		var hover := ground + float(run.lift) * (.8 + .2 * sin(age * 3.0 + body.get_instance_id() % 7))
		body.position.y = move_toward(body.position.y, hover, 3.5 * delta)
		body.velocity.y = 0.0
		if is_instance_valid(target.get("visual")) and not game.reduced_motion: (target.visual as Node3D).rotation.y += delta * 4.0
	run.state.captured = captured
	if now >= float(run.tick) and not done:
		run.tick = float(run.tick) + .5
		var earned := 0
		for target in captured: earned += _hit(target, float(run.damage) * .06, .3, 0.0)
		game._grant_xp(earned)
	if done:
		var earned := 0
		for target in captured:
			if not target.get("boss", false): (target.body as CharacterBody3D).velocity.y = -24.0
			earned += _hit(target, float(run.damage), 1.2, 2.0)
		game._grant_xp(earned)
		fx.gravity_slam(Vector3(at.x, float(game._ground(at.x, at.z)), at.z), radius, run.color)

func _step_stasis(run: Dictionary, age: float) -> void:
	var now: float = game.clock
	# Enemies that wander into the bubble are slowed while they stay inside.
	for target in _targets(run.at, float(run.radius)):
		target.slow_until = maxf(float(target.get("slow_until", 0.0)), now + .3)
	if age >= float(run.duration):
		var earned := 0
		for target in _targets(run.at, float(run.radius)): earned += _hit(target, float(run.damage), 0.0, 0.0)
		game._grant_xp(earned)
		fx.chrono_break(run.at, float(run.radius), run.color)

func _step_lance(run: Dictionary, age: float) -> void:
	var state: Dictionary = run.state
	var lock: Dictionary = state.lock
	# Track the locked enemy until the last 0.3 s, then the strike point is fixed.
	if not lock.is_empty() and float(lock.health) > 0 and is_instance_valid(lock.get("body")) and age < float(run.duration) - .3:
		state.position = (lock.body as Node3D).position
	if age < float(run.duration): return
	var at: Vector3 = state.position
	at.y = game._ground(at.x, at.z)
	var radius := float(run.radius)
	var earned := 0
	for target in _targets(at, radius):
		var body: CharacterBody3D = target.body
		var distance := body.position.distance_to(at)
		earned += _hit(target, float(run.damage) * lerpf(1.0, .5, clampf(distance / radius, 0, 1)), .8, 0.0)
		if not target.get("boss", false):
			var away := Vector3(body.position.x - at.x, 0, body.position.z - at.z)
			if away.length() > .05: body.position += away.normalized() * 2.0
			body.velocity.y = 6.0
	game._grant_xp(earned)
	fx.lance_impact(at, radius, run.color)

# ---------------------------------------------------------------- gamepad wheel

## Hold "overdrive" (Share / Touchpad): right stick picks a slot, release casts. A tap toggles the eye.
func _poll_pad() -> void:
	if not InputMap.has_action("overdrive"): return
	var held: bool = Input.is_action_pressed("overdrive") and not game.menu_open and not game.photo
	var now: float = game.clock
	if held:
		if pad_since < 0: pad_since = now
		var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
		if stick.length() > .5:
			# Up, right, down, left -> slots 1..4.
			var a := wrapf(atan2(stick.x, -stick.y), 0, TAU)
			wheel = int(round(a / (PI / 2))) % 4
		return
	if pad_since < 0: return
	var tap := now - pad_since < .3
	pad_since = -1.0
	if wheel >= 0: cast(wheel)
	elif tap and eye != null: eye.toggle()
	wheel = -1

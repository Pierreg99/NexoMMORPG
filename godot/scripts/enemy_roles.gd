extends RefCounted
## Enemy roles and affixes (Data/enemies.json) for wild patrols, wilderness packs and camp guards, and
## the locomotion every patrol shares: turning at a limited rate, stride speed matched to the ground
## speed, knockback as a decaying impulse and corpses that sink away before a respawn.
##   grunt       walks up and strikes (game._attack_step)
##   brute       slow; a telegraphed ground slam hits everything in a red circle (jump or dodge it)
##   skirmisher  circles the traveler, lunges in and springs back
##   ranged      keeps its distance and fires bolts that a sidestep, dodge or guard beats
##   charger     lowers its antlers and charges along a red line; a miss leaves it dazed and exposed
##   shaman      stays back and heals wounded allies, otherwise fires slow bolts
## Affixes: armored (less damage taken), swift, vampiric (heals on hits), volatile (explodes on death).
## The mythic creatures (gargoyle, vampire lord, hydra, chimera) behave in mythic_ai.gd.

const ActorLook = preload("res://scripts/actor_look.gd")
const STAGED := "res://Data/enemies.json"
const SOURCE := "res://../unreal/Content/Data/enemies.json"
const INFERNAL := [2, 9, 10]
const WATER := [3, 5]
## Base chase speed of a patrol (game._update_patrols) that role speed factors scale.
const CHASE := 2.6
const WARN := Color("#ff3a2a")

var game: Node3D
var data: Dictionary = {}
var bolts: Array = []
var blasts: Array = []
var random := RandomNumberGenerator.new()

func _init(owner: Node3D) -> void:
	game = owner
	data = _load()

static func _load() -> Dictionary:
	for path in [STAGED, ProjectSettings.globalize_path(SOURCE)]:
		if not FileAccess.file_exists(path): continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary and parsed.get("roles", null) is Dictionary: return parsed
	return {"roles": {"grunt": {"name": "", "short": "", "health": 1.0, "damage": 1.0, "speed": 1.0, "interval": 1.4, "xp": 1.0}},
		"affixes": {}, "packs": {}, "patrolRoles": ["grunt"], "campRoles": ["grunt"], "affixChance": {}}

## Region rebuilds: bolts and pending blasts die with the old world root.
func reset() -> void:
	bolts.clear()
	blasts.clear()
	random.seed = 9151 + int(game.selected_world) * 37
	if game.mythic_ai != null: game.mythic_ai.reset()

func role(id: String) -> Dictionary:
	var roles: Dictionary = data.roles
	return roles.get(id, roles.get("grunt", {}))

func affix(id: String) -> Dictionary:
	return data.get("affixes", {}).get(id, {})

func _anim(key: String, fallback: float) -> float:
	return float(data.get("animation", {}).get(key, fallback))

# ---------------------------------------------------------------- spawning

## Role of the n-th wild patrol around the camp; the first always stays a grunt.
func patrol_role(index: int) -> String:
	var order: Array = data.get("patrolRoles", ["grunt"])
	return "grunt" if index == 0 or order.is_empty() else str(order[index % order.size()])

## Role of a camp guard: the leader is a brute, the guards follow `campRoles`.
func camp_role(elite: bool, index: int) -> String:
	if elite: return "brute" if data.roles.has("brute") else "grunt"
	var order: Array = data.get("campRoles", ["grunt"])
	return "grunt" if order.is_empty() else str(order[index % order.size()])

## Members of a wilderness pack of `tier` (1 to 3), drawn from the pack table.
func pack(tier: int) -> Array:
	var table: Array = data.get("packs", {}).get(str(clampi(tier, 1, 3)), [])
	if table.is_empty(): return ["grunt", "grunt"] if tier < 2 else ["grunt", "grunt", "grunt"]
	return table[random.randi() % table.size()]

## A random affix with the chance for `key` (pack1..pack3, elite); empty for none.
func roll_affix(key: String) -> String:
	var chance := float(data.get("affixChance", {}).get(key, 0.0))
	var names: Array = data.get("affixes", {}).keys()
	if names.is_empty() or random.randf() >= chance: return ""
	return str(names[random.randi() % names.size()])

## Model id, scale and capsule [radius, height] for a role in the current region; empty when the
## creature keeps the region's own kind.
func model_for(id: String) -> Dictionary:
	var spec := role(id)
	if not spec.has("model"): return {}
	var model: Variant = spec.model
	if model is Dictionary:
		var biome := int(game.worlds[game.selected_world].biome)
		var group := "water" if biome in WATER else "infernal" if biome in INFERNAL else "default"
		model = model.get(group, model.get("default", ""))
	return {"model": str(model), "scale": float(spec.get("scale", 1.0)), "capsule": spec.get("capsule", [])}

## Applies role stats, an individual size and an optional affix to a freshly spawned creature.
func assign(patrol: Dictionary, id: String, affix_id: String = "") -> void:
	var spec := role(id)
	patrol.role = id
	patrol.max_health = float(patrol.max_health) * float(spec.get("health", 1.0))
	patrol.health = patrol.max_health
	patrol.damage = float(patrol.damage) * float(spec.get("damage", 1.0))
	patrol.speed_factor = float(spec.get("speed", 1.0))
	patrol.interval = float(spec.get("interval", 1.4))
	patrol.poise = bool(spec.get("poise", false))
	patrol.state = ""
	patrol.state_until = 0.0
	patrol.ready_at = 0.0
	patrol.knock = Vector3.ZERO
	if not str(spec.get("name", "")).is_empty():
		patrol.name = "%s · %s" % [patrol.name, spec.short] if patrol.has("camp") else str(spec.name)
	var spread := float(data.get("variation", .1))
	var size := 1.0 + random.randf_range(-spread, spread)
	(patrol.visual as Node3D).scale *= size
	patrol.size = size
	if not affix_id.is_empty(): add_affix(patrol, affix_id)
	if game.mythic_ai != null and game.mythic_ai.handles(id): game.mythic_ai.prepare(patrol)

func add_affix(patrol: Dictionary, id: String) -> void:
	var spec := affix(id)
	if spec.is_empty(): return
	patrol.affix = id
	patrol.name = "%s %s" % [spec.name, patrol.name]
	if spec.has("taken"): patrol.taken = float(spec.taken)
	if spec.has("speed"): patrol.speed_factor = float(patrol.get("speed_factor", 1.0)) * float(spec.speed)
	if spec.has("interval"): patrol.interval = float(patrol.get("interval", 1.4)) * float(spec.interval)
	var color := Color(str(spec.get("color", "#ffffff")))
	if is_instance_valid(patrol.get("label")): (patrol.label as Label3D).modulate = color.lerp(Color.WHITE, .3)
	if is_instance_valid(patrol.get("visual")) and not (patrol.visual as Node).has_node("Presence"):
		ActorLook._presence(game, patrol.visual, color, false)

## Engagement range: casters and chargers notice the traveler from further away.
func aggro_range(patrol: Dictionary, base: float) -> float:
	return maxf(base, float(role(str(patrol.get("role", "grunt"))).get("aggro", base)))

# ---------------------------------------------------------------- shared locomotion

## Moves a patrol: chase or flee along `move` at `speed`, plus any knockback impulse, with gravity.
## The body turns toward `face` (or its travel direction) at a limited rate and the stride follows
## the actual ground speed, so feet neither slide nor run in place.
func drive(patrol: Dictionary, move: Vector3, speed: float, delta: float, face: Vector3 = Vector3.ZERO) -> void:
	var body: CharacterBody3D = patrol.body
	move.y = 0
	var planar := move.normalized() * speed if move.length_squared() > .0001 and speed > 0 else Vector3.ZERO
	var knock: Vector3 = patrol.get("knock", Vector3.ZERO)
	body.velocity.x = planar.x + knock.x
	body.velocity.z = planar.z + knock.z
	if knock.y > 0:
		body.velocity.y = maxf(body.velocity.y, knock.y)
		knock.y = 0.0
	patrol.knock = knock.move_toward(Vector3.ZERO, _anim("knockFriction", 9.0) * delta)
	if not body.is_on_floor(): body.velocity.y -= delta * 18
	body.move_and_slide()
	var look := face if face.length_squared() > .0001 else planar
	look.y = 0
	var visual: Node3D = patrol.visual
	if look.length_squared() > .0001:
		visual.rotation.y = rotate_toward(visual.rotation.y, atan2(look.x, look.z), float(patrol.get("turn_rate", _anim("turnRate", 7.0))) * delta)
	var moved := Vector2(body.velocity.x, body.velocity.z).length() if speed > 0 or knock.length_squared() > .01 else 0.0
	stride(patrol, moved)

## Locomotion clip and playback rate from the ground speed; a playing attack or reaction is left alone.
func stride(patrol: Dictionary, speed: float) -> void:
	var visual: Node3D = patrol.visual
	if float(game.clock) < float(visual.get_meta("busy_until", -1.0)) or float(game.clock) < float(visual.get_meta("hold_until", -1.0)): return
	if speed < .15:
		game._play_animation(visual, "Idle")
		pace(visual, 1.0)
		return
	var running := speed > 2.0
	game._play_animation(visual, "Run" if running else "Walk")
	var natural := 0.0
	if visual.has_method("natural_speed"): natural = float(visual.natural_speed(running)) * visual.scale.x
	if natural <= .05:
		natural = _anim("walkSpeed", 1.3) * visual.scale.x
		# Imported models without a Run clip play Walk 1.6 times as fast (game._play_animation).
		if running and game._animation_player(visual) != null and game._clip_name(game._animation_player(visual), "Run").is_empty(): natural *= 1.6
	pace(visual, clampf(speed / natural, .6, 2.4))

func pace(visual: Node3D, rate: float) -> void:
	if visual.has_method("set_pace"):
		visual.set_pace(rate)
		return
	var animator: AnimationPlayer = game._animation_player(visual)
	if animator != null: animator.speed_scale = rate

## An attack clip at normal speed that locomotion does not cut short.
func play_attack(patrol: Dictionary, seconds: float) -> void:
	var visual: Node3D = patrol.visual
	pace(visual, 1.0)
	game._play_animation(visual, "Attack_A")
	visual.set_meta("busy_until", float(game.clock) + seconds)

## A hit's push as a decaying impulse; strong hits on light creatures lift them off their feet.
## Bosses, guardians and creatures with poise (brutes) stand their ground.
func knock(target: Dictionary, away: Vector3, push: float) -> bool:
	if not target.has("knock") or bool(target.get("poise", false)): return false
	away.y = 0
	if away.length_squared() < .0001: return false
	var impulse := away.normalized() * push * 4.0
	if push >= 2.0: impulse.y = minf(push * 1.4, 5.0)
	target.knock = impulse
	return true

## Lands a hit on the traveler through the shared guard rules; true when damage got through.
func strike(patrol: Dictionary, damage: float) -> bool:
	if float(game.health) <= 0: return false
	var before := float(game.health)
	game.combat.receive_hit(damage, patrol)
	var dealt := before - float(game.health)
	if dealt > 0 and str(patrol.get("affix", "")) == "vampiric" and float(patrol.health) > 0:
		var healed := dealt * float(affix("vampiric").get("leech", .6))
		patrol.health = minf(float(patrol.max_health), float(patrol.health) + healed)
		game.combat.damage_number((patrol.body as Node3D).position + Vector3.UP * 2.6, "+%d" % int(round(healed)), Color(str(affix("vampiric").get("color", "#ff4a6a"))))
	return dealt > 0

# ---------------------------------------------------------------- death

func on_death(patrol: Dictionary) -> void:
	patrol.died_at = game.clock
	if game.mythic_ai != null and game.mythic_ai.handles(str(patrol.get("role", ""))): game.mythic_ai.on_death(patrol)
	patrol.state = ""
	patrol.knock = Vector3.ZERO
	if str(patrol.get("affix", "")) != "volatile": return
	var spec := affix("volatile")
	var center: Vector3 = (patrol.body as Node3D).position
	var radius := float(spec.get("blast", 3.8))
	var fuse := float(spec.get("fuse", 1.2))
	ring(center, radius, fuse, Color(str(spec.get("color", "#ffb347"))))
	game.combat.damage_number(center + Vector3.UP * 2.2, "!", Color(str(spec.get("color", "#ffb347"))))
	blasts.append({"at": float(game.clock) + fuse, "center": center, "radius": radius, "damage": float(patrol.damage) * float(spec.get("blastDamage", 1.6)), "owner": patrol})

## The fallen lie a while, then sink into the ground and vanish until they respawn.
func corpse(patrol: Dictionary) -> void:
	var visual: Node3D = patrol.visual
	if not is_instance_valid(visual): return
	var since := float(game.clock) - float(patrol.get("died_at", game.clock))
	var delay := _anim("corpseSeconds", 4.0)
	if since < delay: return
	var k := clampf((since - delay) / _anim("sinkSeconds", 1.6), 0.0, 1.0)
	visual.position.y = -1.8 * k * visual.scale.y
	visual.visible = k < 1.0

## A respawned creature rises in a shimmer of its colour.
func revive(patrol: Dictionary) -> void:
	var visual: Node3D = patrol.visual
	if not is_instance_valid(visual): return
	visual.position.y = 0.0
	visual.visible = true
	visual.set_meta("busy_until", -1.0)
	patrol.state = ""
	patrol.knock = Vector3.ZERO
	var at: Vector3 = (patrol.body as Node3D).position
	if game.mythic_ai != null and game.mythic_ai.handles(str(patrol.get("role", ""))): game.mythic_ai.prepare(patrol)
	game.fx._shockwave(at, 1.8, Color("#ff8a6a"), .6, .2, false)
	game.fx.sparks(at + Vector3.UP * .8, Color("#ffb79a"), false)

# ---------------------------------------------------------------- behaviour

## Role behaviour while engaged. False lets the default walk-up-and-strike run.
func step(patrol: Dictionary, delta: float, distance: float, aggro: bool) -> bool:
	var id := str(patrol.get("role", "grunt"))
	if id == "grunt" or not data.roles.has(id): return false
	var spec := role(id)
	if game.mythic_ai != null and game.mythic_ai.handles(id): return game.mythic_ai.step(patrol, spec, delta, distance, aggro)
	var body: CharacterBody3D = patrol.body
	var now := float(game.clock)
	var to: Vector3 = game.player.position - body.position
	to.y = 0
	var state := str(patrol.get("state", ""))
	# A stagger (parry, root, freeze) cancels any wind-up or charge.
	if now < float(patrol.root_until):
		patrol.state = ""
		patrol.strike_at = -1.0
		drive(patrol, Vector3.ZERO, 0.0, delta, to)
		return true
	# A started move plays out even if the traveler steps out of reach.
	if not aggro and state == "": return false
	var speed := CHASE * float(patrol.get("speed_factor", 1.0)) * (.5 if now < float(patrol.get("slow_until", 0.0)) else 1.0)
	match id:
		"brute": _brute(patrol, spec, delta, distance, to, speed)
		"skirmisher": _skirmisher(patrol, spec, delta, distance, to, speed)
		"charger": _charger(patrol, spec, delta, distance, to, speed)
		_: _caster(patrol, spec, delta, distance, to, speed, id == "shaman")
	return true

func _warn(patrol: Dictionary) -> void:
	game.combat.damage_number((patrol.body as Node3D).position + Vector3.UP * (2.2 + .9 * float(patrol.get("size", 1.0))), "!", Color("#ff5a4a"))

func _brute(patrol: Dictionary, spec: Dictionary, delta: float, distance: float, to: Vector3, speed: float) -> void:
	var now := float(game.clock)
	var body: CharacterBody3D = patrol.body
	match str(patrol.state):
		"windup":
			drive(patrol, Vector3.ZERO, 0.0, delta)
			if now < float(patrol.state_until): return
			var center: Vector3 = patrol.slam_at
			var radius := float(spec.get("radius", 3.3))
			game.fx._shockwave(center, radius, Color("#ff6a3a"), .5, .25)
			game.fx.sparks(center + Vector3.UP * .3, Color("#ffb067"), true)
			if not game.reduced_motion: game.combat.shake = maxf(game.combat.shake, .22)
			var p: Vector3 = game.player.position
			# Only what stands on the ground is hit: a jump clears the slam.
			if p.y - game._ground(p.x, p.z) < 1.0 and Vector2(p.x - center.x, p.z - center.z).length() <= radius:
				if strike(patrol, float(patrol.damage)):
					var away := p - center
					away.y = 0
					game.player.velocity += away.normalized() * 6.0 + Vector3.UP * 4.0
			patrol.state = "recover"
			patrol.state_until = now + float(spec.get("recover", .9))
		"recover":
			drive(patrol, Vector3.ZERO, 0.0, delta)
			if now >= float(patrol.state_until): patrol.state = ""
		_:
			if distance < 2.8 and now >= float(patrol.ready_at):
				var windup := float(spec.get("windup", .95))
				var forward := to.normalized()
				var center := body.position + forward * minf(distance, 1.4)
				center.y = game._ground(center.x, center.z)
				patrol.slam_at = center
				patrol.state = "windup"
				patrol.state_until = now + windup
				patrol.ready_at = now + float(patrol.interval)
				(patrol.visual as Node3D).rotation.y = atan2(to.x, to.z)
				play_attack(patrol, windup + .3)
				ring(center, float(spec.get("radius", 3.3)), windup, WARN)
				_warn(patrol)
				drive(patrol, Vector3.ZERO, 0.0, delta)
			else:
				drive(patrol, to if distance > 2.0 else Vector3.ZERO, speed, delta, to)

func _skirmisher(patrol: Dictionary, spec: Dictionary, delta: float, distance: float, to: Vector3, speed: float) -> void:
	var now := float(game.clock)
	match str(patrol.state):
		"windup":
			drive(patrol, Vector3.ZERO, 0.0, delta, to)
			if now >= float(patrol.state_until):
				patrol.state = "lunge"
				patrol.state_until = now + .3
				patrol.lunge_dir = to.normalized()
				patrol.struck = false
		"lunge":
			var direction: Vector3 = patrol.lunge_dir
			drive(patrol, direction, float(spec.get("lunge", 9.0)), delta, direction)
			if not bool(patrol.struck) and distance < 1.8:
				patrol.struck = true
				strike(patrol, float(patrol.damage))
			if now >= float(patrol.state_until):
				patrol.state = "retreat"
				patrol.state_until = now + .55
		"retreat":
			drive(patrol, -to, speed * 1.5, delta, to)
			if now >= float(patrol.state_until): patrol.state = ""
		_:
			var orbit := float(spec.get("orbit", 3.4))
			if now >= float(patrol.ready_at) and distance < orbit + 1.2:
				var windup := float(spec.get("windup", .32))
				patrol.state = "windup"
				patrol.state_until = now + windup
				patrol.ready_at = now + float(patrol.interval) * random.randf_range(.8, 1.5)
				play_attack(patrol, windup + .35)
				_warn(patrol)
				drive(patrol, Vector3.ZERO, 0.0, delta, to)
				return
			if now >= float(patrol.get("swap_at", 0.0)):
				patrol.spin = 1.0 if random.randf() < .5 else -1.0
				patrol.swap_at = now + random.randf_range(1.6, 3.2)
			var radial := to.normalized()
			var tangent := Vector3(-radial.z, 0, radial.x) * float(patrol.get("spin", 1.0))
			drive(patrol, tangent + radial * clampf((distance - orbit) * .7, -1.0, 1.6), speed, delta, to)

func _charger(patrol: Dictionary, spec: Dictionary, delta: float, distance: float, to: Vector3, speed: float) -> void:
	var now := float(game.clock)
	var body: CharacterBody3D = patrol.body
	var windup := float(spec.get("windup", .8))
	match str(patrol.state):
		"windup":
			# The line follows the traveler for the first half of the wind-up, then locks.
			if now < float(patrol.state_until) - windup * .5 and to.length_squared() > .01:
				patrol.charge_dir = to.normalized()
				if is_instance_valid(patrol.get("line")): (patrol.line as Node3D).rotation.y = atan2(to.x, to.z)
			drive(patrol, Vector3.ZERO, 0.0, delta, patrol.charge_dir)
			if now >= float(patrol.state_until):
				patrol.state = "charge"
				patrol.state_until = now + float(spec.get("chargeSeconds", 1.1))
				patrol.struck = false
				patrol.charge_start = now
		"charge":
			var direction: Vector3 = patrol.charge_dir
			drive(patrol, direction, float(spec.get("chargeSpeed", 15.0)), delta, direction)
			if not bool(patrol.struck) and distance < 1.9:
				patrol.struck = true
				if strike(patrol, float(patrol.damage)): game.player.velocity += direction * 8.0 + Vector3.UP * 5.0
			var crashed := body.is_on_wall() and now - float(patrol.charge_start) > .15
			if now >= float(patrol.state_until) or crashed or bool(patrol.struck):
				patrol.state = "dazed"
				var dazed := float(spec.get("dazed", 1.8)) * (1.4 if crashed else 1.0)
				patrol.state_until = now + (.6 if bool(patrol.struck) else dazed)
				if not bool(patrol.struck):
					patrol.exposed_until = patrol.state_until
					game.combat.damage_number(body.position + Vector3.UP * 2.6, "Benommen", Color("#ffe3aa"))
					if crashed: game.fx.sparks(body.position + direction + Vector3.UP, Color("#ffe3aa"), true)
		"dazed":
			drive(patrol, Vector3.ZERO, 0.0, delta)
			if now >= float(patrol.state_until): patrol.state = ""
		_:
			var reach: Array = spec.get("range", [5.0, 16.0])
			if now >= float(patrol.ready_at) and distance >= float(reach[0]) and distance <= float(reach[1]):
				patrol.state = "windup"
				patrol.state_until = now + windup
				patrol.ready_at = now + float(patrol.interval)
				patrol.charge_dir = to.normalized()
				var length := float(spec.get("chargeSpeed", 15.0)) * float(spec.get("chargeSeconds", 1.1))
				patrol.line = line(body.position, patrol.charge_dir, length, 1.6, windup, WARN)
				_warn(patrol)
				drive(patrol, Vector3.ZERO, 0.0, delta, to)
			elif distance < float(reach[0]):
				# Too close to charge: a goring strike like any patrol.
				var busy: bool = game._attack_step(patrol, distance, float(patrol.damage) * .7, float(patrol.interval) * .4, true)
				drive(patrol, to if not busy and distance > 1.6 else Vector3.ZERO, speed, delta, to)
			else:
				drive(patrol, to, speed, delta, to)

func _caster(patrol: Dictionary, spec: Dictionary, delta: float, distance: float, to: Vector3, speed: float, healer: bool) -> void:
	var now := float(game.clock)
	var keep: Array = spec.get("keep", [7.0, 13.0])
	match str(patrol.state):
		"windup":
			drive(patrol, Vector3.ZERO, 0.0, delta, to)
			if now >= float(patrol.state_until):
				patrol.state = ""
				if not (healer and _heal(patrol, spec)): _fire(patrol, spec)
		_:
			if now >= float(patrol.ready_at) and distance <= float(keep[1]) + 3.0:
				var windup := float(spec.get("windup", .55))
				patrol.state = "windup"
				patrol.state_until = now + windup
				patrol.ready_at = now + float(patrol.interval) * random.randf_range(.85, 1.2)
				play_attack(patrol, windup + .3)
				_charge_glow(patrol, Color(str(spec.get("boltColor", "#ff7a3a"))), windup)
				drive(patrol, Vector3.ZERO, 0.0, delta, to)
				return
			var radial := to.normalized()
			var move := Vector3.ZERO
			var rate := speed * .8
			if distance < float(keep[0]):
				move = -radial
				rate = speed * 1.15
			elif distance > float(keep[1]): move = radial
			else:
				if now >= float(patrol.get("swap_at", 0.0)):
					patrol.spin = 1.0 if random.randf() < .5 else -1.0
					patrol.swap_at = now + random.randf_range(2.0, 4.0)
				move = Vector3(-radial.z, 0, radial.x) * float(patrol.get("spin", 1.0))
				rate = speed * .45
			drive(patrol, move, rate, delta, to)

## A healer's pulse: wounded allies close by regain part of their health.
func _heal(patrol: Dictionary, spec: Dictionary) -> bool:
	var center: Vector3 = (patrol.body as Node3D).position
	var radius := float(spec.get("radius", 10.0))
	var color := Color(str(spec.get("boltColor", "#8dff6a")))
	var healed := false
	for other in game.patrols:
		if is_same(other, patrol) or float(other.health) <= 0 or float(other.health) >= float(other.max_health): continue
		if (other.body as Node3D).position.distance_to(center) > radius: continue
		var amount := float(other.max_health) * float(spec.get("heal", .22))
		other.health = minf(float(other.max_health), float(other.health) + amount)
		game.fx.sparks((other.body as Node3D).position + Vector3.UP * 1.2, color, false)
		game.combat.damage_number((other.body as Node3D).position + Vector3.UP * 2.4, "+%d" % int(round(amount)), color)
		healed = true
	if healed: game.fx._shockwave(center, radius, color, .7, .12, false)
	return healed

func _charge_glow(patrol: Dictionary, color: Color, seconds: float) -> void:
	var holder: Node3D = patrol.visual
	var root := Node3D.new()
	holder.add_child(root)
	root.position = Vector3(0, 1.45, .5) / maxf(.01, holder.scale.x) * float(patrol.get("size", 1.0))
	var ball := SphereMesh.new()
	ball.radius = .2
	ball.height = .4
	ball.radial_segments = 10
	ball.rings = 6
	var material: ShaderMaterial = game.fx._material(color, 0.0, 6.0)
	game.fx._mesh(root, ball, material)
	game.fx._add(root, seconds, func(node: Node3D, t: float) -> void:
		node.scale = Vector3.ONE * lerpf(.3, 1.4, t) / maxf(.01, holder.scale.x)
		material.set_shader_parameter("fade", .4 + .6 * t))

func _fire(patrol: Dictionary, spec: Dictionary) -> void:
	var body: CharacterBody3D = patrol.body
	var visual: Node3D = patrol.visual
	var forward := Vector3(sin(visual.rotation.y), 0, cos(visual.rotation.y))
	var from := body.position + Vector3.UP * 1.45 * float(patrol.get("size", 1.0)) + forward * .6
	var aim: Vector3 = game.player.position + Vector3.UP
	var speed := float(spec.get("boltSpeed", 15.0))
	# Lead the traveler by half the flight time: walking on still gets clipped, a sidestep does not.
	var flight := from.distance_to(aim) / speed
	aim += Vector3(game.player.velocity.x, 0, game.player.velocity.z) * flight * .5
	var color := Color(str(spec.get("boltColor", "#ff7a3a")))
	var root: Node3D = game.fx._root(from)
	var ball := SphereMesh.new()
	ball.radius = .22
	ball.height = .44
	ball.radial_segments = 10
	ball.rings = 6
	game.fx._mesh(root, ball, game.fx._material(color, 0.0, 6.0))
	var trail: CPUParticles3D = game.fx._particles(root, color, 18, .35, Vector2(.1, .6), 180, Vector3.ZERO, Vector2(.4, .8), .08)
	trail.one_shot = false
	trail.explosiveness = 0.0
	trail.local_coords = false
	bolts.append({"node": root, "dir": (aim - from).normalized(), "speed": speed, "until": float(game.clock) + 2.6,
		"damage": float(patrol.damage), "radius": float(spec.get("boltRadius", .85)), "owner": patrol, "color": color})

## Bolts in flight and volatile blasts; called once per physics frame.
func update(delta: float) -> void:
	if game.mythic_ai != null: game.mythic_ai.update(delta)
	for bolt in bolts.duplicate():
		var node: Node3D = bolt.node
		if not is_instance_valid(node):
			bolts.erase(bolt)
			continue
		node.position += (bolt.dir as Vector3) * float(bolt.speed) * delta
		var p := node.position
		var hit: bool = p.distance_to(game.player.position + Vector3.UP) <= float(bolt.radius) and float(game.health) > 0
		if hit: strike(bolt.owner, float(bolt.damage))
		if hit or float(game.clock) >= float(bolt.until) or p.y < game._ground(p.x, p.z):
			game.fx.sparks(p, bolt.color, hit)
			node.queue_free()
			bolts.erase(bolt)
	for blast in blasts.duplicate():
		if float(game.clock) < float(blast.at): continue
		blasts.erase(blast)
		var center: Vector3 = blast.center
		game.fx._shockwave(center, float(blast.radius), Color("#ffb347"), .55, .3)
		game.fx.sparks(center + Vector3.UP * .6, Color("#ffcf7a"), true)
		if not game.reduced_motion: game.combat.shake = maxf(game.combat.shake, .3)
		var p: Vector3 = game.player.position
		if Vector2(p.x - center.x, p.z - center.z).length() <= float(blast.radius) and absf(p.y - center.y) < 2.5:
			strike(blast.owner, float(blast.damage))

# ---------------------------------------------------------------- telegraphs

## A red disc that fills toward its rim while an area attack winds up.
func ring(center: Vector3, radius: float, seconds: float, color: Color) -> void:
	if not is_instance_valid(game.world_root): return
	var root: Node3D = game.fx._root(Vector3(center.x, game._ground(center.x, center.z) + .08, center.z))
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = .02
	disc.radial_segments = 40
	disc.rings = 1
	var fill: ShaderMaterial = game.fx._material(color, 0.0, 0.0)
	var fill_node: MeshInstance3D = game.fx._mesh(root, disc, fill)
	var edge := TorusMesh.new()
	edge.inner_radius = .94
	edge.outer_radius = 1.0
	edge.rings = 48
	edge.ring_segments = 4
	game.fx._mesh(root, edge, game.fx._material(color, .6, 5.0)).scale = Vector3(radius, 1, radius)
	game.fx._add(root, seconds, func(_node: Node3D, t: float) -> void:
		fill_node.scale = Vector3(radius * t, 1, radius * t)
		fill.set_shader_parameter("fade", .3 + .4 * t))

## A red lane along a charge.
func line(from: Vector3, direction: Vector3, length: float, width: float, seconds: float, color: Color) -> Node3D:
	var root: Node3D = game.fx._root(Vector3(from.x, game._ground(from.x, from.z) + .25, from.z))
	root.rotation.y = atan2(direction.x, direction.z)
	var lane := BoxMesh.new()
	lane.size = Vector3(width, .03, length)
	var material: ShaderMaterial = game.fx._material(color, .5, 6.0)
	game.fx._mesh(root, lane, material, Vector3(0, 0, length * .5))
	game.fx._add(root, seconds, func(_node: Node3D, t: float) -> void: material.set_shader_parameter("fade", .3 + .5 * t))
	return root

extends RefCounted
## Behaviour of the mythic creatures (enemies.json roles gargoyle, vampire, hydra, chimera) on top of
## enemy_roles.gd's locomotion, strikes and telegraphs.
## - Gargoyle: perches as a statue (stone skin takes a quarter of the damage) and wakes when the
##   traveler comes close or strikes it. It rises, circles overhead, dives at a marked spot and crouches
##   a moment on the ground before taking off again; without a foe it returns to its perch.
## - Vampirfürst: closes in and claws; vanishes in a swarm of bats and reappears behind the traveler;
##   drains life with a crimson beam that heals it, broken by distance.
## - Hydra: a slow, heavy world boss. Its heads strike in turn at marked spots and the middle head
##   breathes venom. Every fifth of its health a head is severed; it grows back after a while (healing
##   the hydra) unless the stump burns.
## - Chimäre: circles and pounces, breathes fire from the lion's jaws, and the serpent tail bites what
##   stands behind it.
## The realm variants (enemies.json "behaviour") fight like one of the four: Dämon like a gargoyle that
## never sits as stone, Seraph and Seelenwraith like the vampire lord with a beam of their own colour,
## Xenomorph like the chimera, and the infernal, abyssal and swarm hydras like the hydra.

const MYTHIC := ["gargoyle", "vampire", "hydra", "chimera"]

var game: Node3D
var roles: RefCounted
var pending: Array = []

func _init(owner: Node3D, enemy_roles: RefCounted) -> void:
	game = owner
	roles = enemy_roles

func reset() -> void:
	pending.clear()

func handles(id: String) -> bool:
	return kind_of(id) in MYTHIC

## The behaviour a role fights with: its own id, or the mythic body it borrows.
func kind_of(id: String) -> String:
	return str(roles.role(id).get("behaviour", id))

## Initial state after spawning or a respawn.
func prepare(patrol: Dictionary) -> void:
	var spec: Dictionary = roles.role(str(patrol.role))
	var visual: Node3D = patrol.visual
	patrol.state = ""
	patrol.elite = bool(spec.get("elite", false))
	patrol.turn_rate = float(spec.get("turn", 7.0))
	match kind_of(str(patrol.role)):
		"gargoyle" when not bool(spec.get("perch", true)):
			# Demons hunt on the wing from the start.
			patrol.state = "grounded"
			patrol.state_until = 0.0
			patrol.flying = false
			patrol.taken = 1.0
			patrol.orbit = randf() * TAU
			if visual.has_method("set_awake"): visual.set_awake(1.0)
		"gargoyle":
			patrol.state = "perch"
			patrol.flying = false
			patrol.taken = float(spec.get("stone", .25))
			patrol.orbit = randf() * TAU
			if visual.has_method("set_awake"): visual.set_awake(0.0)
			game._play_animation(visual, "Perch")
			if is_instance_valid(patrol.get("label")): (patrol.label as Label3D).visible = false
		"vampire":
			patrol.blink_ready = 0.0
			patrol.drain_ready = 2.0
		"hydra":
			patrol.cuts = 0
			patrol.stumps = {}
			patrol.burned = {}
			patrol.next_head = 0
			patrol.breath_ready = float(game.clock) + 4.0
		"chimera":
			patrol.breath_ready = float(game.clock) + 2.0
			patrol.tail_ready = 0.0

func on_death(patrol: Dictionary) -> void:
	_end_beam(patrol)
	if bool(patrol.get("flying", false)):
		var body: Node3D = patrol.body
		body.position.y = game._ground(body.position.x, body.position.z) + .05
		patrol.flying = false

func step(patrol: Dictionary, spec: Dictionary, delta: float, distance: float, aggro: bool) -> bool:
	var body: CharacterBody3D = patrol.body
	var to: Vector3 = game.player.position - body.position
	to.y = 0
	var speed: float = roles.CHASE * float(patrol.get("speed_factor", 1.0)) * (.5 if float(game.clock) < float(patrol.get("slow_until", 0.0)) else 1.0)
	match kind_of(str(patrol.role)):
		"gargoyle": return _gargoyle(patrol, spec, delta, distance, to, speed, aggro)
		"vampire": return _vampire(patrol, spec, delta, distance, to, speed, aggro)
		"hydra": return _hydra(patrol, spec, delta, distance, to, speed, aggro)
		_: return _chimera(patrol, spec, delta, distance, to, speed, aggro)

func _rooted(patrol: Dictionary, delta: float, to: Vector3) -> bool:
	if float(game.clock) >= float(patrol.root_until): return false
	patrol.state = ""
	_end_beam(patrol)
	roles.drive(patrol, Vector3.ZERO, 0.0, delta, to)
	return true

# ---------------------------------------------------------------- gargoyle

func _fly_to(patrol: Dictionary, target: Vector3, rate: float, delta: float, face: Vector3) -> bool:
	var body: CharacterBody3D = patrol.body
	var gap := target - body.position
	body.velocity = Vector3.ZERO
	body.position += gap.limit_length(rate * delta)
	var visual: Node3D = patrol.visual
	var look := face if face.length_squared() > .01 else Vector3(gap.x, 0, gap.z)
	if look.length_squared() > .01: visual.rotation.y = rotate_toward(visual.rotation.y, atan2(look.x, look.z), 5.0 * delta)
	return gap.length() < .6

func _gargoyle(patrol: Dictionary, spec: Dictionary, delta: float, distance: float, to: Vector3, speed: float, aggro: bool) -> bool:
	var now := float(game.clock)
	var body: CharacterBody3D = patrol.body
	var visual: Node3D = patrol.visual
	var hover := float(spec.get("hover", 5.5))
	var stirred: bool = float(patrol.health) < float(patrol.max_health)
	match str(patrol.state):
		"perch":
			body.velocity = Vector3.ZERO
			game._play_animation(visual, "Perch")
			if (aggro and distance < float(spec.get("wake", 9.0))) or stirred:
				patrol.state = "wake"
				patrol.state_until = now + .9
				game._play_animation(visual, "Idle")
				game.fx.sparks(body.position + Vector3.UP * 1.0, Color("#b9b4a8"), true)
				game.combat.damage_number(body.position + Vector3.UP * 2.4, "!", Color(str(spec.get("color", "#ff6a2a"))))
				if is_instance_valid(patrol.get("label")): (patrol.label as Label3D).visible = true
				game.notice = "Ein Gargoyle erwacht!"
		"wake":
			var k := 1.0 - (float(patrol.state_until) - now) / .9
			if visual.has_method("set_awake"): visual.set_awake(k)
			visual.rotation.z = sin(now * 40.0) * .03 * (1.0 - k)
			if now >= float(patrol.state_until):
				visual.rotation.z = 0.0
				patrol.state = "hover"
				patrol.taken = 1.0
				patrol.flying = true
				patrol.ready_at = now + 1.2
				game._play_animation(visual, "Fly")
		"hover":
			game._play_animation(visual, "Fly")
			if not aggro and distance > 30.0 and not stirred:
				patrol.state = "return"
			elif not _rooted_air(patrol):
				patrol.orbit = float(patrol.get("orbit", 0.0)) + delta * .7
				var around: Vector3 = game.player.position + Vector3(cos(float(patrol.orbit)), 0, sin(float(patrol.orbit))) * 5.0
				around.y = game._ground(around.x, around.z) + hover
				_fly_to(patrol, around, speed * 2.2, delta, to)
				if now >= float(patrol.ready_at) and distance < 18.0:
					var target: Vector3 = game.player.position
					target.y = game._ground(target.x, target.z)
					var windup := float(spec.get("windup", .6))
					patrol.dive_at = target
					patrol.state = "windup"
					patrol.state_until = now + windup
					roles.ring(target, 1.9, windup + .5, roles.WARN)
					roles._warn(patrol)
		"windup":
			_fly_to(patrol, body.position, 0.0, delta, to)
			if now >= float(patrol.state_until):
				patrol.state = "dive"
				patrol.struck = false
				roles.play_attack(patrol, .9)
		"dive":
			var target: Vector3 = patrol.dive_at
			if _fly_to(patrol, target + Vector3.UP * .05, float(spec.get("dive", 14.0)), delta, Vector3(target.x - body.position.x, 0, target.z - body.position.z)) or body.position.y <= game._ground(body.position.x, body.position.z) + .1:
				game.fx._shockwave(target, 2.2, Color("#b9b4a8"), .45, .2)
				var p: Vector3 = game.player.position
				if Vector2(p.x - target.x, p.z - target.z).length() < 2.2 and p.y - game._ground(p.x, p.z) < 1.2:
					if roles.strike(patrol, float(patrol.damage)): game.player.velocity += Vector3(p.x - target.x, 0, p.z - target.z).normalized() * 5.0 + Vector3.UP * 3.0
				patrol.state = "grounded"
				patrol.state_until = now + float(spec.get("rest", 1.6))
				patrol.flying = false
				game._play_animation(visual, "Idle")
		"grounded":
			roles.drive(patrol, Vector3.ZERO, 0.0, delta, to)
			if now >= float(patrol.state_until):
				patrol.state = "hover"
				patrol.flying = true
				patrol.ready_at = now + float(patrol.interval)
		"return":
			game._play_animation(visual, "Fly")
			var home: Vector3 = patrol.home
			if _fly_to(patrol, home + Vector3.UP * (.3 if body.position.distance_to(home) < 2.0 else hover), speed * 2.0, delta, Vector3.ZERO):
				if body.position.distance_to(home) < 1.0:
					body.position = home
					prepare(patrol)
			if aggro and distance < 14.0: patrol.state = "hover"
		_:
			prepare(patrol)
	return true

## A rooted gargoyle in the air sinks to the ground and is stunned there.
func _rooted_air(patrol: Dictionary) -> bool:
	if float(game.clock) >= float(patrol.root_until): return false
	var body: CharacterBody3D = patrol.body
	body.position.y = game._ground(body.position.x, body.position.z) + .05
	patrol.state = "grounded"
	patrol.state_until = float(patrol.root_until) + .4
	patrol.flying = false
	game._play_animation(patrol.visual, "Idle")
	return true

# ---------------------------------------------------------------- vampire lord

## The colour a role's effects take: its own for the realm variants, the original otherwise.
func _tone(patrol: Dictionary, key: String, fallback: String) -> Color:
	var spec: Dictionary = roles.role(str(patrol.get("role", "")))
	return Color(str(spec.get(key, fallback))) if spec.has("behaviour") else Color(fallback)

## A swarm of bats (vampire lord), a burst of light (seraph) or shadow wisps (wraith).
func _bats(at: Vector3, tone: Color) -> void:
	var root: Node3D = game.fx._root(at + Vector3.UP * 1.2)
	game.fx._particles(root, tone.darkened(.85) if tone.v < .9 else tone.lightened(.3), 40, .8, Vector2(3, 7), 180, Vector3(0, 1.5, 0), Vector2(1.2, 2.4), .5)
	game.fx._particles(root, tone, 14, .6, Vector2(1, 3), 180, Vector3.ZERO, Vector2(.5, 1.0), .4)
	game.fx._add(root, 1.0, func(_node: Node3D, _t: float) -> void: pass)

func _beam(patrol: Dictionary) -> MeshInstance3D:
	if is_instance_valid(patrol.get("beam")): return patrol.beam
	var beam := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = .05
	mesh.bottom_radius = .09
	mesh.height = 1.0
	mesh.radial_segments = 8
	beam.mesh = mesh
	beam.material_override = game.fx._material(Color(str(roles.role(str(patrol.role)).get("beamColor", "#ff1a3a"))), .7, 10.0)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.world_root.add_child(beam)
	patrol.beam = beam
	return beam

func _end_beam(patrol: Dictionary) -> void:
	if is_instance_valid(patrol.get("beam")): (patrol.beam as Node).queue_free()
	patrol.erase("beam")

func _vampire(patrol: Dictionary, spec: Dictionary, delta: float, distance: float, to: Vector3, speed: float, aggro: bool) -> bool:
	var now := float(game.clock)
	var body: CharacterBody3D = patrol.body
	var visual: Node3D = patrol.visual
	if str(patrol.state) != "blink" and _rooted(patrol, delta, to): return true
	if not aggro and str(patrol.state) == "": return false
	match str(patrol.state):
		"windup":
			roles.drive(patrol, Vector3.ZERO, 0.0, delta, to)
			if now >= float(patrol.state_until):
				patrol.state = ""
				if distance < 2.6: roles.strike(patrol, float(patrol.damage))
		"blink":
			body.velocity = Vector3.ZERO
			if now >= float(patrol.state_until):
				# Out of the swarm, behind the traveler.
				var facing: Vector3 = game.visual.global_basis.z if is_instance_valid(game.visual) else Vector3.FORWARD
				facing.y = 0
				var spot: Vector3 = game.player.position - facing.normalized() * 2.1
				body.position = Vector3(spot.x, game._ground(spot.x, spot.z) + .05, spot.z)
				visual.visible = true
				body.collision_layer = 4
				visual.rotation.y = atan2(game.player.position.x - spot.x, game.player.position.z - spot.z)
				_bats(body.position, _tone(patrol, "beamColor", "#c0102a"))
				patrol.state = "windup"
				patrol.state_until = now + .4
				roles.play_attack(patrol, .8)
				roles._warn(patrol)
		"drain":
			roles.drive(patrol, Vector3.ZERO, 0.0, delta, to)
			var beam := _beam(patrol)
			var hand: Vector3 = visual.bone_position("wrist_r") if visual.has_method("bone_position") else body.position + Vector3.UP * 1.3
			var chest: Vector3 = game.player.position + Vector3.UP * 1.2
			var span := chest - hand
			if span.length() > .1:
				var up := span.normalized()
				var side := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < .9 else Vector3.RIGHT).normalized()
				beam.global_transform = Transform3D(Basis(side, up * span.length(), side.cross(up)), hand + span * .5)
			if distance > float(spec.get("drainBreak", 11.0)):
				_end_beam(patrol)
				patrol.state = ""
				game.notice = "Der Blutbann bricht!"
			elif now >= float(patrol.get("drain_tick", 0.0)):
				patrol.drain_tick = now + .3
				var bite := float(patrol.damage) * float(spec.get("drain", .3))
				if roles.strike(patrol, bite):
					patrol.health = minf(float(patrol.max_health), float(patrol.health) + bite * 1.5)
					game.fx.sparks(body.position + Vector3.UP * 1.4, _tone(patrol, "beamColor", "#ff1a3a"), false)
			if now >= float(patrol.state_until):
				_end_beam(patrol)
				patrol.state = ""
		_:
			if distance < 2.2 and now >= float(patrol.ready_at):
				patrol.state = "windup"
				patrol.state_until = now + float(spec.get("windup", .45))
				patrol.ready_at = now + float(patrol.interval)
				roles.play_attack(patrol, .9)
				roles._warn(patrol)
				roles.drive(patrol, Vector3.ZERO, 0.0, delta, to)
			elif distance > 5.0 and distance < 15.0 and now >= float(patrol.blink_ready):
				patrol.state = "blink"
				patrol.state_until = now + .55
				patrol.blink_ready = now + float(spec.get("blink", 8.0))
				_bats(body.position, _tone(patrol, "beamColor", "#c0102a"))
				visual.visible = false
				body.collision_layer = 0
			elif distance > 3.5 and distance < 9.0 and now >= float(patrol.drain_ready):
				patrol.state = "drain"
				patrol.state_until = now + float(spec.get("drainSeconds", 1.8))
				patrol.drain_ready = now + float(spec.get("drainCooldown", 7.0))
				patrol.drain_tick = now + .35
				roles.pace(visual, 1.0)
				game._play_animation(visual, "Cast")
				visual.set_meta("busy_until", float(patrol.state_until))
				roles.drive(patrol, Vector3.ZERO, 0.0, delta, to)
			else:
				roles.drive(patrol, to if distance > 1.8 else Vector3.ZERO, speed, delta, to)
	return true

# ---------------------------------------------------------------- hydra

func _burning(patrol: Dictionary) -> bool:
	for burn in game.combat.burns:
		if is_same(burn.target, patrol): return true
	return false

func _alive_heads(patrol: Dictionary) -> Array:
	var heads: Array = []
	var visual: Node3D = patrol.visual
	for k in range(5):
		if not visual.has_method("head_alive") or visual.head_alive(k): heads.append(k)
	return heads

func _hydra(patrol: Dictionary, spec: Dictionary, delta: float, distance: float, to: Vector3, speed: float, aggro: bool) -> bool:
	var now := float(game.clock)
	var body: CharacterBody3D = patrol.body
	var visual: Node3D = patrol.visual
	# Severed heads: one per fifth of health lost; they grow back unless the stump burns.
	var fraction := clampf(float(patrol.health) / float(patrol.max_health), 0.0, 1.0)
	var due := mini(4, int((1.0 - fraction) * 5.0))
	var stumps: Dictionary = patrol.stumps
	while int(patrol.cuts) < due:
		var heads := _alive_heads(patrol)
		for k in stumps: heads.erase(k)
		patrol.cuts = int(patrol.cuts) + 1
		if heads.is_empty(): break
		var k: int = heads[randi() % heads.size()]
		if visual.has_method("sever"): visual.sever(k)
		stumps[k] = now + float(spec.get("regrow", 9.0))
		game.fx.sparks(visual.mouth_position(k) if visual.has_method("mouth_position") else body.position + Vector3.UP * 3.0, _tone(patrol, "color", "#9dff5a"), true)
		game.notice = "Ein Hydrakopf fällt! Feuer am Stumpf verhindert, dass er nachwächst."
	for k in stumps.keys():
		if _burning(patrol):
			(patrol.burned as Dictionary)[k] = true
		if now < float(stumps[k]): continue
		stumps.erase(k)
		if (patrol.burned as Dictionary).has(k):
			game.notice = "Der Stumpf ist ausgebrannt · dieser Kopf bleibt fort."
			continue
		if visual.has_method("regrow"): visual.regrow(k)
		patrol.health = minf(float(patrol.max_health), float(patrol.health) + float(patrol.max_health) * float(spec.get("regrowHeal", .06)))
		game.notice = "Der Hydrakopf wächst nach!"
	if _rooted(patrol, delta, to): return true
	if not aggro and str(patrol.state) == "": return false
	var reach := float(spec.get("reach", 6.5)) * float(patrol.get("size", 1.0))
	var heads := _alive_heads(patrol)
	match str(patrol.state):
		"breath":
			roles.drive(patrol, Vector3.ZERO, 0.0, delta, to)
			if now >= float(patrol.get("breath_tick", 0.0)) and now >= float(patrol.state_until) - 1.3:
				patrol.breath_tick = now + .25
				var mouth: Vector3 = visual.mouth_position(2) if visual.has_method("mouth_position") else body.position + Vector3.UP * 3.5
				var aim: Vector3 = (game.player.position + Vector3.UP - mouth).normalized()
				game.dragons._breath(mouth, aim, _tone(patrol, "color", "#9dff5a"), 30)
				var hit: Vector3 = game.player.position + Vector3.UP - mouth
				if hit.length() < float(spec.get("breathRange", 11.0)) and hit.normalized().dot(aim) > .85:
					roles.strike(patrol, float(patrol.damage) * float(spec.get("breathDamage", .35)))
			if now >= float(patrol.state_until): patrol.state = ""
		_:
			if heads.has(2) and now >= float(patrol.breath_ready) and distance < float(spec.get("breathRange", 11.0)) and distance > 3.0:
				patrol.state = "breath"
				patrol.state_until = now + 1.9
				patrol.breath_ready = now + float(spec.get("breathCooldown", 9.0))
				patrol.breath_tick = 0.0
				roles.pace(visual, 1.0)
				game._play_animation(visual, "Cast")
				visual.set_meta("busy_until", float(patrol.state_until))
				roles._warn(patrol)
			elif not heads.is_empty() and now >= float(patrol.ready_at) and distance <= reach + 1.0:
				# The next living head rears and strikes at the marked spot.
				var k: int = heads[int(patrol.next_head) % heads.size()]
				patrol.next_head = int(patrol.next_head) + 1
				var spot: Vector3 = game.player.position
				spot.y = game._ground(spot.x, spot.z)
				roles.ring(spot, 1.6, .55, roles.WARN)
				if visual.has_method("strike"): visual.strike(k)
				pending.append({"at": now + .58, "spot": spot, "damage": float(patrol.damage), "owner": patrol, "radius": 1.7, "color": _tone(patrol, "color", "#9dff5a")})
				patrol.ready_at = now + float(patrol.interval) * 5.0 / maxf(1.0, heads.size()) * .5
			roles.drive(patrol, to if distance > reach * .8 else Vector3.ZERO, speed, delta, to)
	return true

# ---------------------------------------------------------------- chimera

func _chimera(patrol: Dictionary, spec: Dictionary, delta: float, distance: float, to: Vector3, speed: float, aggro: bool) -> bool:
	var now := float(game.clock)
	var body: CharacterBody3D = patrol.body
	var visual: Node3D = patrol.visual
	if _rooted(patrol, delta, to): return true
	if not aggro and str(patrol.state) == "": return false
	# The serpent bites whatever stands behind the lion.
	var facing := Vector3(sin(visual.rotation.y), 0, cos(visual.rotation.y))
	if distance < 3.8 and now >= float(patrol.tail_ready) and to.length() > .1 and facing.dot(to.normalized()) < -.35:
		patrol.tail_ready = now + float(spec.get("tailCooldown", 3.0))
		if visual.has_method("tail_strike"): visual.tail_strike()
		var spot: Vector3 = game.player.position
		pending.append({"at": now + .3, "spot": spot, "damage": float(patrol.damage) * .8, "owner": patrol, "radius": 1.6, "color": _tone(patrol, "color", "#9dff5a")})
	match str(patrol.state):
		"windup":
			roles.drive(patrol, Vector3.ZERO, 0.0, delta, to)
			if now >= float(patrol.state_until):
				patrol.state = "pounce"
				patrol.state_until = now + .42
				patrol.lunge_dir = to.normalized()
				patrol.struck = false
		"pounce":
			var direction: Vector3 = patrol.lunge_dir
			roles.drive(patrol, direction, float(spec.get("pounce", 11.0)), delta, direction)
			if not bool(patrol.struck) and distance < 2.6:
				patrol.struck = true
				if roles.strike(patrol, float(patrol.damage)): game.player.velocity += direction * 6.0 + Vector3.UP * 3.0
			if now >= float(patrol.state_until):
				patrol.state = "recover"
				patrol.state_until = now + .6
		"recover":
			roles.drive(patrol, Vector3.ZERO, 0.0, delta, to)
			if now >= float(patrol.state_until): patrol.state = ""
		"breath":
			roles.drive(patrol, Vector3.ZERO, 0.0, delta, to)
			if now >= float(patrol.get("breath_tick", 0.0)) and now >= float(patrol.state_until) - 1.1:
				patrol.breath_tick = now + .22
				var mouth: Vector3 = visual.mouth_position() if visual.has_method("mouth_position") else body.position + Vector3.UP * 1.3
				var aim: Vector3 = (game.player.position + Vector3.UP * .8 - mouth).normalized()
				game.dragons._breath(mouth, aim, _tone(patrol, "color", "#ff8a2a"), 24)
				var hit: Vector3 = game.player.position + Vector3.UP - mouth
				if hit.length() < float(spec.get("breathRange", 8.0)) and hit.normalized().dot(aim) > .8:
					roles.strike(patrol, float(patrol.damage) * float(spec.get("breathDamage", .3)))
			if now >= float(patrol.state_until): patrol.state = ""
		_:
			if now >= float(patrol.breath_ready) and distance < 7.0 and distance > 2.5:
				patrol.state = "breath"
				patrol.state_until = now + 1.4
				patrol.breath_ready = now + float(spec.get("breathCooldown", 7.0))
				patrol.breath_tick = 0.0
				roles.pace(visual, 1.0)
				game._play_animation(visual, "Cast")
				visual.set_meta("busy_until", float(patrol.state_until))
				roles._warn(patrol)
			elif now >= float(patrol.ready_at) and distance < 6.5 and distance > 3.0:
				patrol.state = "windup"
				patrol.state_until = now + float(spec.get("windup", .45))
				patrol.ready_at = now + float(patrol.interval)
				roles.play_attack(patrol, 1.1)
				roles._warn(patrol)
				roles.drive(patrol, Vector3.ZERO, 0.0, delta, to)
			else:
				# Circle at pouncing distance.
				if now >= float(patrol.get("swap_at", 0.0)):
					patrol.spin = 1.0 if randf() < .5 else -1.0
					patrol.swap_at = now + randf_range(2.0, 3.5)
				var radial := to.normalized()
				var tangent := Vector3(-radial.z, 0, radial.x) * float(patrol.get("spin", 1.0))
				roles.drive(patrol, tangent + radial * clampf((distance - 4.8) * .7, -1.0, 1.6), speed, delta, to)
	return true

# ---------------------------------------------------------------- shared

## Delayed hits (hydra heads, the serpent tail) that land if the traveler is still on the spot.
func update(_delta: float) -> void:
	for hit in pending.duplicate():
		if float(game.clock) < float(hit.at): continue
		pending.erase(hit)
		var owner: Dictionary = hit.owner
		if float(owner.get("health", 0.0)) <= 0: continue
		var spot: Vector3 = hit.spot
		game.fx.sparks(spot + Vector3.UP * .4, hit.color, true)
		var p: Vector3 = game.player.position
		if Vector2(p.x - spot.x, p.z - spot.z).length() <= float(hit.radius) and absf(p.y - spot.y) < 2.5:
			roles.strike(owner, float(hit.damage))

## Map, compass and minimap rows for the world bosses.
func markers() -> Array:
	var rows: Array = []
	for patrol in game.patrols:
		if float(patrol.health) <= 0 or not kind_of(str(patrol.get("role", ""))) in ["hydra", "vampire"]: continue
		var spec: Dictionary = roles.role(str(patrol.role))
		rows.append([(patrol.body as Node3D).position, Color(str(spec.get("color", "#ff3a4a"))), 5.0 if kind_of(str(patrol.role)) == "hydra" else 4.0, str(spec.name)])
	return rows

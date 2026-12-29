extends RefCounted
## Dragons of a region: a flight of companion dragons on staggered 70 s cycles (perched, takeoff,
## banking circuit at their cruise altitude with breath bursts, landing), and the Sky Tyrant world
## boss. The tyrant rises once the region's three anchors are active. It circles its arena, then
## strafes with breath along a telegraphed strip, lands with a telegraphed slam, and bites on the
## ground; it enrages below its threshold. It joins `game.patrols` as a target (its own AI runs
## here) and pays gold, experience and an artifact once.

const OW = preload("res://scripts/open_world_rules.gd")
const FxShader = preload("res://shaders/power_fx.gdshader")
const STAGED := "res://Data/dragons.json"
const SOURCE := "res://../unreal/Content/Data/dragons.json"
const DANGER := Color("#ff3048")

var game: Node3D
var data: Dictionary = {}
var flights: Array = []
var tyrant: Dictionary = {}
var arena := Vector3.ZERO
var phase := ""
var phase_start := 0.0
var plan: Dictionary = {}

func _init(owner: Node3D) -> void:
	game = owner
	data = _load()

static func _load() -> Dictionary:
	for path in [STAGED, ProjectSettings.globalize_path(SOURCE)]:
		if not FileAccess.file_exists(path): continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary and parsed.has("species"): return parsed
	return {"species": [{"id": "neralyth", "name": "Neralyth", "breath": "#58f4ec", "scale": 1.0, "flightSpeed": 14.0, "cruiseAltitude": 16.0}],
		"flights": {"perRegion": [2, 2, 3, 2, 3, 3, 3, 3, 4, 4, 4, 4]},
		"tyrant": {"scale": 2.6, "healthBase": 900, "healthPerRegion": 150, "breathDamage": 18, "slamDamage": 30, "biteDamage": 22, "enrageBelow": .3, "rewardGold": 300, "rewardXp": 400}}

func has_species(id: String) -> bool:
	for row in data.get("species", []):
		if str(row.id) == id: return true
	return false

## Breath origin and direction: the procedural dragon's real mouth, else a point ahead of the body.
static func mouth(node: Node3D, fallback: Vector3, direction: Vector3) -> Array:
	if node.has_method("mouth_position"):
		node.breathe(.45)
		return [node.mouth_position(), node.mouth_direction()]
	return [fallback, direction]

func _species(id: String) -> Dictionary:
	for row in data.species:
		if str(row.id) == id: return row
	return data.species[0]

func reset() -> void:
	flights.clear()
	tyrant = {}
	phase = ""

# ---------------------------------------------------------------- companion flights

func build() -> void:
	reset()
	var world: int = game.selected_world
	var own := str(game.worlds[world].dragon)
	var pool: Array = []
	for row in data.species:
		if str(row.id) != own: pool.append(row)
	if pool.is_empty(): pool = data.species.duplicate()
	var per_region: Array = data.flights.perRegion
	var planned := 3
	if world < per_region.size(): planned = int(per_region[world])
	var count: int = maxi(0, planned - 1)
	var radius: float = game.open_world.radius
	for i in range(count):
		var species: Dictionary = pool[(world * 3 + i * 2) % pool.size()]
		var a := TAU * (i + .5) / maxf(1, count) + world * .6
		var perch2 := Vector2.from_angle(a) * clampf(radius * .62, 16.0, 44.0)
		var perch := Vector3(perch2.x, game._ground(perch2.x, perch2.y), perch2.y)
		var node: Node3D = game._model(str(species.id), game.world_root, perch, "Idle")
		node.scale = Vector3.ONE * float(species.scale) * .9
		node.rotation.y = a + PI
		game.ActorLook.apply(game, node, "dragon", Color(str(species.breath)))
		flights.append({"node": node, "species": species, "perch": perch, "offset": 13.0 + i * 17.0,
			"radius": clampf(radius * (.42 + .12 * i), 16.0, 42.0), "altitude": float(species.cruiseAltitude) + i * 2.5,
			"speed": float(species.flightSpeed), "breath_at": 0.0})
	if _tyrant_due(): _spawn_tyrant()

## Visual flight cycle; frozen on the perch with reduced motion.
func animate(seconds: float) -> void:
	for flight in flights:
		var node: Node3D = flight.node
		if not is_instance_valid(node): continue
		var cycle := fmod(seconds + float(flight.offset), 70.0)
		var perch: Vector3 = flight.perch
		var center := Vector3(0, game._ground(0, 0) + float(flight.altitude), 0)
		var r: float = flight.radius
		var rate := float(flight.speed) / r
		var circuit := func(s: float) -> Vector3:
			var angle := atan2(perch.z, perch.x) + (s - 17.0) * rate
			return center + Vector3(cos(angle) * r, sin((s - 17.0) * .6) * 1.2, sin(angle) * r)
		var at: Vector3
		var airborne := true
		if cycle < 14.0 or cycle >= 65.0:
			at = perch
			airborne = false
		elif cycle < 17.0:
			var k := ease((cycle - 14.0) / 3.0, -2.0)
			at = perch.lerp(circuit.call(17.0), k)
		elif cycle < 62.0: at = circuit.call(cycle)
		else: at = (circuit.call(62.0) as Vector3).lerp(perch, ease((cycle - 62.0) / 3.0, -2.0))
		var heading := at - node.position
		node.position = at
		if airborne and Vector2(heading.x, heading.z).length() > .001:
			node.rotation.y = lerp_angle(node.rotation.y, atan2(heading.x, heading.z), .15)
		node.rotation.z = lerpf(node.rotation.z, -.35 if airborne and cycle >= 17.0 and cycle < 62.0 else 0.0, .05)
		game._play_animation(node, "Fly" if airborne else "Idle")
		if airborne and cycle > 20.0 and cycle < 60.0 and seconds >= float(flight.breath_at):
			flight.breath_at = seconds + 9.0 + fmod(float(flight.offset), 5.0)
			var forward := Vector3(sin(node.rotation.y), -.25, cos(node.rotation.y)).normalized()
			var origin := mouth(node, node.position + forward * 2.5 * node.scale.x + Vector3.UP * .8, forward)
			_breath(origin[0], origin[1], Color(str(flight.species.breath)), 40)

func _breath(at: Vector3, direction: Vector3, color: Color, amount: int) -> void:
	if game.reduced_motion or not is_instance_valid(game.world_root): return
	var root: Node3D = game.fx._root(at)
	var particles: CPUParticles3D = game.fx._particles(root, color, amount, .9, Vector2(10, 16), 10, Vector3(0, -2, 0), Vector2(1.0, 2.4), .3)
	particles.direction = direction
	game.fx._add(root, 1.2, func(_node: Node3D, _t: float) -> void: pass)

# ---------------------------------------------------------------- the Sky Tyrant

func _state() -> Dictionary:
	return game.open_world.state()

func _tyrant_due() -> bool:
	var progress: Dictionary = game._progress_for(str(game.worlds[game.selected_world].id))
	return int(progress.anchors) == 7 and not bool(_state().get("tyrant", false))

## Flat arena opposite the camp, clear of anchors and the portal.
func _arena() -> Vector3:
	var biome := int(game.worlds[game.selected_world].biome)
	for k in range(24):
		var a := PI * .1 + k * TAU / 24
		for r in [20.0, 17.0, 23.0]:
			var p: Vector2 = Vector2.from_angle(a) * r
			var clear: bool = p.distance_to(OW.CAMP) > 14 and p.distance_to(OW.PORTAL) > 10
			for anchor in OW.ANCHORS: clear = clear and p.distance_to(anchor) > 9
			if clear and OW.walkable(biome, p.x, p.y) and not OW.in_lava(biome, p.x, p.y):
				return Vector3(p.x, game._ground(p.x, p.y), p.y)
	return Vector3(0, game._ground(0, -18), -18)

func _spawn_tyrant() -> void:
	var world: int = game.selected_world
	var species := _species(str(game.worlds[world].dragon))
	var tuning: Dictionary = data.tyrant
	arena = _arena()
	var body := CharacterBody3D.new()
	body.name = "SkyTyrant"
	body.collision_layer = 4
	body.collision_mask = 0
	var shape := CapsuleShape3D.new()
	shape.radius = 1.4
	shape.height = 4.2
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 2.1
	body.add_child(collider)
	game.world_root.add_child(body)
	body.position = arena + Vector3(0, 12, 0)
	var model: Node3D = game._dread(str(species.id), body, Vector3.ZERO, "Fly", "elder") if has_species(str(species.id)) else game._model(str(species.id), body, Vector3.ZERO, "Fly")
	model.scale = Vector3.ONE * float(tuning.scale) * float(species.get("scale", 1.0))
	game.ActorLook.apply(game, model, "boss")
	var label: Label3D = game._new_world_caption()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 6.5
	label.font_size = 34
	label.outline_size = 8
	label.pixel_size = .007
	label.modulate = Color("#ff9ad8")
	label.font = game.Holo.body_font
	body.add_child(label)
	var health := float(tuning.healthBase) + float(tuning.healthPerRegion) * float(game.difficulty())
	tyrant = {"body": body, "visual": model, "health": health, "max_health": health, "label": label, "boss": true, "elite": true,
		"tyrant": true, "respawn_at": 0.0, "root_until": 0.0, "slow_until": 0.0, "attack_at": 0.0, "dead": false,
		"name": "Himmelstyrann " + str(species.name), "level": 6 + world * 2, "species": species, "home": arena}
	game.patrols.append(tyrant)
	_enter("circle")

func _enter(next: String) -> void:
	phase = next
	phase_start = float(game.clock)
	plan = {}

func _enraged() -> bool:
	return float(tyrant.health) < float(tyrant.max_health) * float(data.tyrant.enrageBelow)

func _decal(at: Vector3, size: Vector3, yaw: float, life: float) -> void:
	var root: Node3D = game.fx._root(Vector3(at.x, game._ground(at.x, at.z) + .06, at.z))
	root.rotation.y = yaw
	var material := ShaderMaterial.new()
	material.shader = FxShader
	material.set_shader_parameter("tint", DANGER)
	var plate := MeshInstance3D.new()
	plate.mesh = BoxMesh.new()
	plate.material_override = material
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plate.scale = Vector3(size.x, .03, size.z)
	root.add_child(plate)
	game.fx._add(root, life, func(_node: Node3D, t: float) -> void:
		plate.scale = Vector3(size.x * lerpf(.35, 1.0, ease(t, .5)), .03, size.z * lerpf(.35, 1.0, ease(t, .5)))
		material.set_shader_parameter("fade", .35 + .45 * absf(sin(t * 14.0))))

func _ring(at: Vector3, radius: float, life: float) -> void:
	var root: Node3D = game.fx._root(Vector3(at.x, game._ground(at.x, at.z) + .08, at.z))
	var material := ShaderMaterial.new()
	material.shader = FxShader
	material.set_shader_parameter("tint", DANGER)
	var disc := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.0
	mesh.bottom_radius = 1.0
	mesh.height = .02
	mesh.radial_segments = 48
	disc.mesh = mesh
	disc.material_override = material
	root.add_child(disc)
	game.fx._add(root, life, func(_node: Node3D, t: float) -> void:
		disc.scale = Vector3.ONE * radius * lerpf(.2, 1.0, ease(t, .4))
		material.set_shader_parameter("fade", .3 + .4 * absf(sin(t * 12.0))))

func _hit_player(amount: float) -> void:
	game.combat.receive_hit(amount * (1.3 if _enraged() else 1.0), tyrant)

## Tyrant behavior; runs with the world (not while the menu or photo mode pauses it).
func update(delta: float) -> void:
	if tyrant.is_empty():
		if _tyrant_due():
			_spawn_tyrant()
			game.notice = "Ein Himmelstyrann erhebt sich über %s!" % game.worlds[game.selected_world].name
		return
	var body: CharacterBody3D = tyrant.body
	if not is_instance_valid(body): return
	if float(tyrant.health) <= 0:
		_defeat(delta)
		return
	tyrant.label.text = "%s · %d" % [tyrant.name, int(tyrant.health)]
	var now := float(game.clock)
	var age := now - phase_start
	var pace := .75 if _enraged() else 1.0
	var player: Vector3 = game.player.position
	var model: Node3D = tyrant.visual
	match phase:
		"circle":
			var angle := age * .45 / pace
			var at := arena + Vector3(cos(angle) * 13, 12, sin(angle) * 13)
			_face(body, at - body.position)
			body.position = body.position.lerp(at, minf(1.0, delta * 2.0))
			game._play_animation(model, "Fly")
			if age > 6.0 * pace: _enter("strafe")
		"strafe":
			if plan.is_empty():
				var dir := Vector3(player.x - body.position.x, 0, player.z - body.position.z).normalized()
				if dir == Vector3.ZERO: dir = Vector3.FORWARD
				plan = {"dir": dir, "center": player, "from": player - dir * 20 + Vector3.UP * 9, "to": player + dir * 20 + Vector3.UP * 9, "tick": 0.0}
				_decal(player, Vector3(3.6, 0, 40), atan2(dir.x, dir.z), 1.2 * pace + 2.0)
			var warn := 1.2 * pace
			var center: Vector3 = plan.center
			var dir: Vector3 = plan.dir
			if age < warn:
				body.position = body.position.lerp(plan.from, minf(1.0, delta * 3.0))
				_face(body, dir)
			else:
				var k := clampf((age - warn) / 2.0, 0, 1)
				body.position = (plan.from as Vector3).lerp(plan.to, k)
				_face(body, dir)
				game._play_animation(model, "Attack_A")
				if now >= float(plan.tick):
					plan.tick = now + .3
					var origin := mouth(tyrant.visual, body.position + dir * 3.5 + Vector3.DOWN * 1.5, (dir + Vector3.DOWN * .8).normalized())
					_breath(origin[0], ((origin[1] as Vector3) + Vector3.DOWN * .5).normalized(), Color(str(tyrant.species.breath)), 50)
					var rel := player - center
					var along := rel.dot(dir)
					var across := (rel - dir * along).length()
					var front := ((body.position - center).dot(dir))
					if across < 1.9 and absf(along) < 20 and absf(along - front) < 6: _hit_player(float(data.tyrant.breathDamage))
				if k >= 1.0: _enter("land")
		"land":
			if plan.is_empty():
				var spot := player if Vector2(player.x - arena.x, player.z - arena.z).length() < 12 else arena
				spot.y = game._ground(spot.x, spot.z)
				plan = {"spot": spot, "from": body.position}
				_ring(spot, 6.5, 1.1 * pace)
			var k := clampf(age / (1.1 * pace), 0, 1)
			body.position = (plan.from as Vector3).lerp(plan.spot, ease(k, -2.2))
			game._play_animation(model, "Fly")
			if k >= 1.0:
				var spot: Vector3 = plan.spot
				game.fx._shockwave(spot, 7.5, DANGER, .6, .22)
				game.fx.sparks(spot + Vector3.UP, Color("#ffb067"), true)
				if Vector2(player.x - spot.x, player.z - spot.z).length() < 6.5: _hit_player(float(data.tyrant.slamDamage))
				if not game.reduced_motion: game.combat.shake = maxf(game.combat.shake, .35)
				_enter("ground")
		"ground":
			var to := Vector3(player.x - body.position.x, 0, player.z - body.position.z)
			var distance := to.length()
			_face(body, to)
			body.position.y = game._ground(body.position.x, body.position.z)
			if plan.is_empty() and distance < 5.5 and now >= float(tyrant.attack_at) and now >= float(tyrant.root_until):
				plan = {"bite": now + .6 * pace}
				tyrant.attack_at = now + 1.8 * pace
				_ring(body.position + to.normalized() * 3.0, 2.8, .6 * pace)
				game.combat.damage_number(body.position + Vector3.UP * 6, "!", DANGER)
				game._play_animation(model, "Attack_A")
			elif not plan.is_empty() and now >= float(plan.bite):
				if distance < 6.0: _hit_player(float(data.tyrant.biteDamage))
				plan = {}
			elif plan.is_empty() and distance > 4.5 and now >= float(tyrant.root_until):
				var speed := 3.2 * (.5 if now < float(tyrant.slow_until) else 1.0) / pace
				body.position += to.normalized() * speed * delta
				game._play_animation(model, "Walk")
			if age > 7.0 * pace and plan.is_empty(): _enter("rise")
		"rise":
			body.position = body.position.lerp(arena + Vector3(0, 12, 0), minf(1.0, delta * 1.5))
			game._play_animation(model, "Fly")
			if age > 1.6: _enter("circle")

func _face(body: Node3D, direction: Vector3) -> void:
	if Vector2(direction.x, direction.z).length() > .01:
		body.rotation.y = lerp_angle(body.rotation.y, atan2(direction.x, direction.z), .12)

func _defeat(delta: float) -> void:
	var body: CharacterBody3D = tyrant.body
	if not tyrant.dead:
		tyrant.dead = true
		tyrant.label.text = ""
		game._play_animation(tyrant.visual, "Death")
		var tuning: Dictionary = data.tyrant
		game.gold += int(tuning.rewardGold)
		game._grant_xp(int(tuning.rewardXp))
		game.inventory["item-artifact"] = mini(999, int(game.inventory.get("item-artifact", 0)) + 1)
		# The tyrant's soul sigil tames any resting dragon at once.
		game.inventory["tame-sigil"] = mini(99, int(game.inventory.get("tame-sigil", 0)) + 1)
		_state().tyrant = true
		game.notice = "%s besiegt! +%d Gold, +%d EP, Artefakt" % [tyrant.name, int(tuning.rewardGold), int(tuning.rewardXp)]
		game.fx._shockwave(body.position, 9.0, Color(str(tyrant.species.breath)), .9, .2)
		game._save_progress()
	var ground: float = game._ground(body.position.x, body.position.z)
	body.position.y = move_toward(body.position.y, ground, delta * 9.0)

## Map row for the arena while the tyrant lives: [position, color, size, label].
func markers() -> Array:
	if tyrant.is_empty() or float(tyrant.health) <= 0: return []
	return [[arena, Color("#ff4fd8"), 6.0, "Himmelstyrann"]]

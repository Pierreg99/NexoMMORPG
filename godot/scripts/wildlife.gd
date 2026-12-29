extends RefCounted
## Fixed-step, non-hostile wildlife. Each animal steers on the same heightfield
## as the traveler. The gait clock drives both movement and bone animation.
const Beast = preload("res://scripts/beast.gd")
const OW = preload("res://scripts/open_world_rules.gd")
const Outpost = preload("res://scripts/neo_outpost.gd")
const Contact = preload("res://shaders/animal_contact.gdshader")
const CELL := 8.0
const SENSE := { # Notice (m), bolt (m), foraging radius (m), running cadence.
	"fauna-fox": Vector4(10, 4.4, 5, 1.94),
	"fauna-stag": Vector4(12, 6, 6, 1.74),
	"fauna-frog": Vector4(3.2, 1.7, 2.4, 1.65),
	"fauna-beetle": Vector4(1.7, .85, 1.25, 2.0),
}
const FAN := [0.0, .45, -.45, .96, -.96, 1.6, -1.6, 2.3, -2.3, PI]

var game: Node3D
var biome: int
var radius: float
var rng := RandomNumberGenerator.new()
var boxes: Array
var obstacles := {}
var deer: Array[Dictionary] = []
var escape := Vector2.ZERO
var camp: Array[Beast] = []
var reduced := false
var browse_in := .0
var call_in := 12.0
var roamers: Array[Dictionary] = []
var contacts: MultiMeshInstance3D
var grounded: Array[Beast] = []

func _init(owner: Node3D) -> void:
	game = owner
	biome = int(game.worlds[game.selected_world].biome)
	radius = OW.explorable_radius(biome) - 1.0
	rng.seed = 777 + game.selected_world

static func _xz(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)

static func _cell(at: Vector2) -> Vector2i:
	return Vector2i((at / CELL).floor())

func _exclude(at: Vector2, width: float) -> void:
	var start := _cell(at - Vector2.ONE * width)
	var end := _cell(at + Vector2.ONE * width)
	var disk := Vector3(at.x, at.y, width * width)
	for x in range(start.x, end.x + 1):
		for z in range(start.y, end.y + 1):
			var cell := Vector2i(x, z)
			if not obstacles.has(cell): obstacles[cell] = []
			obstacles[cell].append(disk)

func _obstacles() -> void:
	# Index only the local colliders. A moving footstep tests one grid cell
	# instead of scanning the entire forest or casting physics rays.
	boxes = game.open_world._boxes(biome)
	for zone in game._flora_zones(): _exclude(zone[0], float(zone[1]) + .45)
	var outpost: Variant = game._outpost_site()
	if outpost != null: _exclude(outpost + Outpost.PAD_OFFSET, 5.2)
	for group in ["FloraColliders", "RockColliders"]:
		var body: Node = game.world_root.find_child(group, true, false)
		if body == null: continue
		for shape in body.get_children():
			if shape is CollisionShape3D and shape.shape is CylinderShape3D:
				_exclude(_xz(shape.global_position), shape.shape.radius + .8)

func _clear(at: Vector2) -> bool:
	if at.length_squared() > radius * radius: return false
	for box in boxes:
		if box.has_point(at): return false
	var key := _cell(at)
	if obstacles.has(key):
		for disk: Vector3 in obstacles[key]:
			if at.distance_squared_to(Vector2(disk.x, disk.y)) < disk.z: return false
	return true

func safe(at: Vector2) -> bool:
	return (_clear(at) and OW.dry(biome, at.x, at.y)
		and not OW.in_lava(biome, at.x, at.y) and OW.walkable(biome, at.x, at.y))

func _site(center: Vector2, inner: float, outer: float, spacing: float, hidden := false) -> Vector2:
	for attempt in (16 if hidden else 96):
		var at := center + Vector2.RIGHT.rotated(rng.randf() * TAU) * rng.randf_range(inner, outer)
		if not safe(at): continue
		if hidden:
			var point := Vector3(at.x, game._ground(at.x, at.y) + .5, at.y)
			var forward: Vector3 = -game.camera.global_basis.z
			if forward.dot((point - game.camera.global_position).normalized()) > .3: continue
		var free := true
		for other in game.wildlife:
			if not other.flying and _xz(other.node.position).distance_to(at) < spacing:
				free = false
				break
		if free: return at
	return Vector2.INF

func _actor(id: String, coat := "") -> Beast:
	var node: Beast = game._beast(id, game.world_root, Vector3.ZERO)
	node.set_process(false)
	node.time = rng.randf_range(0.0, 7.0)
	node.set_coat(coat, rng.randf_range(0.0, 4.0))
	for part in node.parts.values():
		part.visibility_range_end = 122.0 if id == "fauna-bird" else 96.0
		part.visibility_range_end_margin = 4.0
	return node

func _ground_animal(id: String, at: Vector2, coat: String, size: float) -> Dictionary:
	var node := _actor(id, coat)
	node.scale = Vector3.ONE * size
	node.position = Vector3(at.x, game._ground(at.x, at.y), at.y)
	var entry := {
		"node": node, "flying": false, "clip": "Hop" if id == "fauna-frog" else "Walk",
		"home": at, "target": at, "state": "rest", "remaining": rng.randf_range(.4, 3.2),
		"sense": SENSE[id], "heading": Vector2.RIGHT.rotated(rng.randf() * TAU),
		"probe": 0.0, "pose_in": rng.randf() * .1, "slope": Vector2.ZERO, "sample": at,
	}
	game.wildlife.append(entry)
	_align(entry, at, true)
	node.advance(0.0)
	return entry

func spawn() -> void:
	_obstacles()
	for child in game.world_root.get_children():
		if child is Beast:
			child.set_process(false)
			var at := _xz(child.position)
			var dir := _xz(child.basis.z).normalized()
			_align({"node": child, "heading": dir}, at, true)
			camp.append(child)
	var id := "fauna-frog" if biome in [3, 5] else "fauna-beetle" if biome in [4, 2, 9] else "fauna-fox"
	var fur := "winter" if biome == 1 else ""
	for i in 5:
		var at := _site(Vector2.ZERO, minf(radius * .6, 24.0), minf(radius, 45.0), 5.0)
		if not at.is_finite(): continue
		var entry := _ground_animal(id, at, fur, rng.randf_range(.9, 1.07))
		if i >= 2: roamers.append(entry)
	if biome in [0, 1, 4, 6, 7, 8]:
		# Three individuals share an alarm. The calf follows the hind.
		var meadow := _site(Vector2.ZERO, minf(radius * .65, 29.0), minf(radius, 43.0), 5.0)
		if meadow.is_finite():
			deer.append(_ground_animal("fauna-stag", meadow, "stag", 1.0))
			for coat in ["hind", "fawn"]:
				var at := _site(meadow, 2.25, 5.0, 2.2)
				if not at.is_finite(): continue
				deer.append(_ground_animal("fauna-stag", at, coat, .87 if coat == "hind" else .62))
				meadow = at
	for i in 4:
		var node := _actor("fauna-bird")
		node.play_clip("Fly")
		node.clip_start -= rng.randf_range(0, 5.0)
		var entry := {
			"node": node, "flying": true, "phase": 1.32 + i * 1.71,
			"center": Vector2.ZERO if i == 0 else Vector2(rng.randf_range(-10, 10), rng.randf_range(-10, 10)),
			"radius": 11.5 + i * 6.0, "speed": .35 - i * .06, "height": 6.0 + i * 2.6,
			"pose_in": rng.randf() * .1,
		}
		game.wildlife.append(entry)
		_fly(entry, 0.0)
		node.advance(0.0)

func _setup_contacts() -> void:
	grounded.append_array(camp)
	for entry in game.wildlife:
		if not entry.flying: grounded.append(entry.node)
	var mesh := PlaneMesh.new()
	mesh.size = Vector2.ONE
	mesh.subdivide_depth = 0
	mesh.subdivide_width = 0
	var material := ShaderMaterial.new()
	material.shader = Contact
	mesh.material = material
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = mesh
	batch.instance_count = grounded.size()
	contacts = MultiMeshInstance3D.new()
	contacts.multimesh = batch
	contacts.name = "AnimalContacts"
	contacts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.world_root.add_child(contacts)

func _contacts() -> void:
	if contacts == null or not contacts.visible: return
	var batch := contacts.multimesh
	for i in grounded.size():
		var node := grounded[i]
		var l: float = node.spec.length
		var strength := .46
		if node.clip == "Hop":
			var lift := node.skeleton.get_bone_pose_position(0).y - float(node.rig.pos.root.y)
			strength *= 1.0 - smoothstep(.0, .35, lift)
		var aligned := node.transform
		aligned.basis = aligned.basis.scaled_local(Vector3(l * 1.11, 1.0, l * 2.15))
		aligned.origin.y += clampf(l * .019, .008, .022)
		batch.set_instance_transform(i, aligned)
		batch.set_instance_custom_data(i, Color(strength, 0, 0))

func settings(quality: int, still: bool) -> void:
	# Leave explicit "off" and real shadow maps alone.
	var use_contacts: bool = quality == 0 and int(game.settings.get("shadows", 0)) == 0
	if use_contacts and contacts == null: _setup_contacts()
	if contacts != null: contacts.visible = use_contacts
	for node in camp: node.set_quality(quality, still)
	for entry in game.wildlife:
		var node: Beast = entry.node
		node.set_quality(quality, still)
		if still and not reduced:
			# Settle the feet immediately, including frogs interrupted in mid-hop.
			node.play_clip("Fly" if entry.flying else "Idle")
			node.clip_start = node.time - (2.5 if entry.flying else .5)
			node.advance(0.0)
			if not entry.flying:
				entry.state = "rest"
				entry.remaining = .7
				node.pace = 1.0
	reduced = still
	_contacts()

func _fly(entry: Dictionary, delta: float) -> void:
	var node: Beast = entry.node
	entry.phase += delta * entry.speed
	var angle: float = entry.phase
	var at: Vector2 = entry.center + Vector2(cos(angle), .82 * sin(angle)) * entry.radius
	var forward := Vector2(-sin(angle), .82 * cos(angle))
	var floor_y: float = game._ground(at.x, at.y)
	var y: float = maxf(floor_y + 3.7, entry.height + 1.17 * sin(angle * 2.0))
	if delta > 0.0: y = maxf(floor_y + 2.75, move_toward(node.position.y, y, delta * 2.6))
	node.position = Vector3(at.x, y, at.y)
	node.rotation = Vector3(-.12 * cos(angle * 2.0), atan2(forward.x, forward.y), .23 + .09 * cos(angle * 2.0))

func _align(entry: Dictionary, at: Vector2, first := false) -> void:
	var node: Beast = entry.node
	var dir: Vector2 = entry.heading
	if first or at.distance_squared_to(entry.sample) > .09:
		var d := clampf(float(node.spec.length) * .46, .11, .52)
		var dx: float = game._ground(at.x + d, at.y) - game._ground(at.x - d, at.y)
		var dz: float = game._ground(at.x, at.y + d) - game._ground(at.x, at.y - d)
		entry.slope = Vector2(dx, dz) / (2.0 * d)
		entry.sample = at
	var slope: Vector2 = entry.slope
	node.rotation = Vector3(-atan(slope.dot(dir)), atan2(dir.x, dir.y), atan(slope.dot(Vector2(dir.y, -dir.x))))

func _state(entry: Dictionary, state: String, duration: float) -> void:
	var node: Beast = entry.node
	entry.state = state
	entry.remaining = duration
	entry.probe = 0.0
	node.pace = 1.0
	match state:
		"flee":
			if node.spec.kind == "quad": game.soundscape.animal_call(node.id, node.position)
			node.play_clip("Hop" if entry.clip == "Hop" else "Run")
			node.pace = entry.sense.w / maxf(.74, node.scale.x)
		"follow":
			node.play_clip("Run")
			node.pace = 1.28
		"walk":
			node.play_clip(entry.clip)
			node.pace = 1.1 if node.coat != "fawn" else 1.57
		"graze": node.play_clip("Graze")
		"watch": node.play_clip("Alert")
		_: node.play_clip("Idle")

func _forage(entry: Dictionary, at: Vector2) -> void:
	var node: Beast = entry.node
	var home: Vector2 = entry.home
	var reach: float = entry.sense.z
	if node.coat == "fawn" and deer.size() > 1:
		home = _xz(deer[1].node.position)
		reach = 2.8
		# Walking alone barely closes the gap to a moving adult. Follow in
		# short bursts, then fall back to browsing inside the smaller radius.
		if at.distance_to(home) > (reach if entry.state == "follow" else 4.0):
			entry.target = home
			_state(entry, "follow", .8)
			return
	var returning := at.distance_to(home) > reach * 1.15
	if not returning and entry.state in ["walk", "rest"] and node.spec.kind == "quad":
		_state(entry, "graze", 4.65)
		return
	if entry.state == "walk" and not returning:
		_state(entry, "rest", rng.randf_range(1.2, 4.8))
		return
	for attempt in 6:
		var goal := home + Vector2.RIGHT.rotated(rng.randf() * TAU) * rng.randf_range(.35, reach)
		if not safe(goal) or at.distance_to(goal) < .32: continue
		entry.target = goal
		_state(entry, "walk", rng.randf_range(3.0, 6.5))
		return
	_state(entry, "rest", 1.1)

func _react(entry: Dictionary, at: Vector2, distance: float, alarm: bool, traveler: Vector2, delta: float) -> void:
	var node: Beast = entry.node
	entry.remaining -= delta
	if alarm or distance < entry.sense.y:
		if entry.state != "flee": _state(entry, "flee", 1.45)
		entry.remaining = 1.45
		entry.threat = traveler
		return
	var phase := fposmod(node.time - node.clip_start, 1.0)
	if node.clip == "Hop" and phase > .15 and phase < .60: return
	if entry.state == "flee":
		if entry.remaining > 0.0: return
		_state(entry, "watch", 1.3)
	elif distance < entry.sense.x:
		if entry.state != "watch": _state(entry, "watch", .75)
		entry.remaining = .75
	elif entry.remaining <= 0.0:
		_forage(entry, at)

## The nearest threatened animal chooses the way out. Keep that direction
## through the short run after the traveler leaves. Independent radial
## steering would scatter the family when the traveler gets between them.
func _herd_alarm(visitor: Vector3, noise: float) -> bool:
	if game.health <= 0 or deer.is_empty(): return false
	var nearest := INF
	var course := Vector2.ZERO
	for member in deer:
		var offset: Vector3 = member.node.position - visitor
		var distance := offset.length()
		if distance >= member.sense.y * noise or distance >= nearest: continue
		nearest = distance
		course = _xz(offset).normalized()
		if course.is_zero_approx(): course = member.heading
	if nearest == INF: return false
	escape = course
	return true

func _herd_course(entry: Dictionary, at: Vector2, away: Vector2) -> Vector2:
	var node: Beast = entry.node
	var course := escape
	if deer.size() == 3:
		# The calf runs beside the hind. Match world speeds through stride
		# frequency, letting the leader slow down when the other falls behind.
		var calf := node.coat == "fawn"
		var partner := _xz(deer[2 if node.coat == "hind" else 1].node.position) - at
		course += partner.limit_length(4.0) * (.21 if calf else .095)
		var ahead := partner.dot(escape)
		var pace := clampf(1.0 + ahead * .043, .83, 1.08 if calf else 1.0)
		node.pace = entry.sense.w * pace / node.scale.x
	# If the shared route crosses the threat, veer around it first.
	if at.distance_squared_to(entry.threat) < 10.0 and course.dot(away) < .15:
		course = course.slide(away) + away * .26
	return course.normalized()

## Choose a passing side before bodies meet. A moving neighbor can enter
## the path between probes, so also check the actual step before committing.
func _herd_clear(node: Beast, at: Vector2) -> bool:
	for member in deer:
		var other: Beast = member.node
		if other == node: continue
		var gap := .63 * (node.scale.x + other.scale.x)
		if _xz(other.position).distance_squared_to(at) < gap * gap: return false
	return true

func _steer(entry: Dictionary, at: Vector2) -> Vector2:
	var node: Beast = entry.node
	var fleeing: bool = entry.state == "flee"
	var want: Vector2 = at - entry.threat if fleeing else entry.target - at
	want = want.normalized() if want.length_squared() > .001 else entry.heading
	if node.id == "fauna-stag":
		if fleeing: want = _herd_course(entry, at, want)
		for other in deer:
			if other.node == node: continue
			var apart := at - _xz(other.node.position)
			var gap := apart.length()
			if gap < 2.5: want += apart.normalized() * (2.5 - gap) * .8
		want = want.normalized()
	var step := clampf(node.natural_speed(node.clip == "Run") * node.pace * node.scale.x * .34, .42, 1.65)
	if node.clip == "Hop": step = .58 * node.scale.x
	for angle in FAN:
		var dir := want.rotated(angle)
		var peek := at + dir * step
		if node.id == "fauna-stag" and not _herd_clear(node, at + dir * minf(step, .78)): continue
		if not safe(peek): continue
		if step > .8 and not safe(at.lerp(peek, .5)): continue
		return dir
	return Vector2.ZERO

func _move(entry: Dictionary, at: Vector2, delta: float) -> void:
	var node: Beast = entry.node
	var fleeing: bool = entry.state == "flee"
	var phase := fposmod(node.time - node.clip_start, 1.0)
	var airborne := node.clip == "Hop" and phase > .15 and phase < .60
	entry.probe -= delta
	if not airborne and entry.probe <= 0.0:
		if not fleeing and at.distance_to(entry.target) < .32:
			entry.remaining = 0.0
			return
		entry.course = _steer(entry, at)
		entry.probe = .11 if fleeing and node.id == "fauna-stag" else .21
		if entry.course == Vector2.ZERO:
			_state(entry, "rest", .9)
			return
	var dir: Vector2 = entry.heading
	var turn := dir.angle_to(entry.course)
	var rate := (11.0 if fleeing else 4.8) * delta
	if not airborne: dir = dir.rotated(clampf(turn, -rate, rate))
	entry.heading = dir
	# Give the frog time to turn on its feet. Once launched it keeps its
	# heading until landing, even if the traveler crosses its path.
	if node.clip == "Hop" and phase <= .15 and absf(dir.angle_to(entry.course)) > .1:
		node.clip_start += delta * node.pace
		_align(entry, at)
		return
	# Pivot before moving to avoid running straight into the traveler.
	var advance := node.step_distance(delta) if absf(turn) <= .63 or airborne else .0
	if advance > 0.0:
		# A planted foot travels along the slope. Project the stride into
		# the horizontal plane before sampling the destination height.
		var grade: float = entry.slope.dot(dir)
		advance /= sqrt(1.0 + grade * grade)
		var next := at + dir * advance
		if node.id == "fauna-stag" and not _herd_clear(node, next):
			entry.probe = .0
			_align(entry, at)
			return
		var h: float = game._ground(next.x, next.y)
		if (not _clear(next) or absf(h - node.position.y) > advance * .95 + .001
				or not OW.dry(biome, next.x, next.y) or OW.in_lava(biome, next.x, next.y)):
			entry.probe = .0
			if not fleeing: _state(entry, "rest", .6)
			return
		node.position = Vector3(next.x, h, next.y)
		at = next
	_align(entry, at)

func _observe(entry: Dictionary, at: Vector2, target: Vector2, delta: float) -> void:
	var dir: Vector2 = entry.heading
	var turn := dir.angle_to(target - at)
	entry.heading = dir.rotated(clampf(turn, -delta * 2.8, delta * 2.8))
	_align(entry, at)

## Keep two residents and the herd near camp. Reuse up to three out-of-range
## individuals as the traveler explores the kilometre-wide terrain. Both ends
## of a move must be out of view. Never move an actor being watched.
func _populate_trail(visitor: Vector3) -> void:
	var traveler := _xz(visitor)
	for entry in roamers:
		var node: Beast = entry.node
		if _xz(node.position).distance_to(traveler) < 124.0: continue
		if node.global_position.distance_to(game.camera.global_position) < 112.0: continue
		if visitor.y > game._ground(visitor.x, visitor.z) + 5.0: return
		var at := _site(traveler, 19.0, 41.0, 6.0, true)
		if not at.is_finite(): return
		node.position = Vector3(at.x, game._ground(at.x, at.y), at.y)
		entry.home = at
		entry.target = at
		_state(entry, "rest", rng.randf_range(.6, 3.2))
		node.clip_start = node.time - 1.0
		_align(entry, at, true)
		node.advance(.0)
		return

## Daytime flyovers and evening frog calls are sparse. Use local time
## for variation so audio settings never alter the animals' routes.
func _listen(delta: float) -> void:
	call_in -= delta
	if call_in > .0: return
	var night: bool = game.solar.is_night()
	var id := "fauna-frog" if night else "fauna-bird"
	var candidates: Array[Beast] = []
	for entry in game.wildlife:
		if entry.node.id == id: candidates.append(entry.node)
	if night:
		for resident in camp:
			if resident.id == id: candidates.append(resident)
	for node in candidates:
		if night and (node.clip != "Idle" or sin(node.time * 2.35) < .7): continue
		if game.soundscape.animal_call(id, node.position):
			call_in = (11.0 if night else 32.0) + 4.0 * sin(game.clock)
			return
	call_in = .33 if night and biome in [3, 5] else 4.0

func tick(delta: float) -> void:
	if reduced != game.reduced_motion: settings(game.quality, game.reduced_motion)
	if reduced or game.photo or game.menu_open or game.dungeons.inside() or game.warp.active(): return
	_listen(delta)
	var visitor: Vector3 = game.player.position
	var traveler := _xz(visitor)
	browse_in -= delta
	if browse_in <= .0:
		_populate_trail(visitor)
		browse_in = 1.25
	var noisy: bool = game.combat.attacking() or _xz(game.player.velocity).length_squared() > 32.0
	var sound := 1.58 if noisy else 1.0
	var herd_alarm := _herd_alarm(visitor, sound)
	for node in camp:
		if node.position.distance_squared_to(visitor) < 70.0 * 70.0: node.advance(delta)
	for entry in game.wildlife:
		var node: Beast = entry.node
		var distance := node.position.distance_to(visitor)
		if distance > 132.0: continue
		if entry.flying:
			_fly(entry, delta)
		else:
			var at := _xz(node.position)
			_react(entry, at, distance / sound if game.health > 0 else INF, herd_alarm and node.id == "fauna-stag", traveler, delta)
			match entry.state:
				"flee", "walk", "follow": _move(entry, at, delta)
				"watch": _observe(entry, at, traveler, delta)
		# Root motion always advances at the physics rate. Sample joint poses
		# less often beyond reading distance, with a tighter budget on Android.
		entry.pose_in -= delta
		var full := distance < (15.0 if game.quality == 0 else 28.0)
		var pose: bool = full or entry.pose_in <= .0
		node.advance(delta, pose)
		if pose: entry.pose_in = .05 if distance < 45.0 else .1
	_contacts()

## Photo mode only lists nearby, already spawned actors. The menu holds
## their animation and the chosen camera target remains fixed until exit.
func subjects() -> Array[Beast]:
	var result: Array[Beast] = []
	if game.dungeons.inside() or game.aircraft.flying() or game.vehicles.driving() or game.riding.riding():
		return result
	var visitor: Vector3 = game.player.position
	var candidates := camp.duplicate()
	for entry in game.wildlife: candidates.append(entry.node)
	for node in candidates:
		if node.is_visible_in_tree() and node.position.distance_squared_to(visitor) <= 55.0 * 55.0:
			result.append(node)
	result.sort_custom(func(a: Beast, b: Beast) -> bool:
		return a.position.distance_squared_to(visitor) < b.position.distance_squared_to(visitor))
	return result

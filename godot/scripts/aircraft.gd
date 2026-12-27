extends RefCounted
## Hyperplanes: one VTOL jet parked per region on open flat ground. Arcade flight: W/S throttle,
## A/D turn with bank, Space climb, Z descend, Shift boost. Below 8 m/s it hovers; near the
## ground and slow it lands. The airspace reaches 1.6 times the region radius with a soft turn-back
## and a ceiling above the terrain. Chase camera, engine plumes and wingtip contrails.
## Two planes park per region; K calls one down beside the traveler from anywhere (again: the next
## model of the catalog), and wing cannons fire on attack through the vehicles' bolt system.

const HyperplaneMesh = preload("res://scripts/hyperplane_mesh.gd")
const OW = preload("res://scripts/open_world_rules.gd")
const STAGED := "res://Data/vehicles.json"
const SOURCE := "res://../unreal/Content/Data/vehicles.json"
const DEFAULT := {"id": "stratos-delta", "name": "Stratos Delta", "length": 9.6, "span": 7.4, "maxSpeed": 72.0, "boostFactor": 1.5,
	"acceleration": 18.0, "climb": 14.0, "turnRate": 1.1, "ceiling": 90.0, "paint": "#e8edf2", "accent": "#1d2330", "glow": "#4ff3ff"}
const GEAR := 0.05
const ENTER_DISTANCE := 5.0
const SUMMON_COOLDOWN := 15.0
const GUN_RATE := .11
## How fast the plane rolls into a bank and back out of it (radians per second).
const ROLL_IN := 2.2
const ROLL_OUT := 3.0

var game: Node3D
var catalog: Array = []
var planes: Array = []
var current: Dictionary = {}
var last_plane: Dictionary = {}
var summon_ready := 0.0
var gun_ready := 0.0
var gun_side := 1.0

func _init(owner: Node3D) -> void:
	game = owner
	for path in [STAGED, ProjectSettings.globalize_path(SOURCE)]:
		if not FileAccess.file_exists(path): continue
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is Dictionary and data.get("aircraft", []) is Array and not data.aircraft.is_empty():
			catalog = data.aircraft
			break
	if catalog.is_empty(): catalog = [DEFAULT]

func flying() -> bool:
	return not current.is_empty()

func reset() -> void:
	if flying(): _leave(false)
	planes.clear()
	last_plane = {}

## True where a 10 m pad of dry, walkable ground is flat enough to land on.
func _flat_pad(at: Vector2) -> bool:
	var biome := int(game.worlds[game.selected_world].biome)
	var low := INF
	var high := -INF
	for j in range(9):
		var q: Vector2 = at if j == 0 else at + Vector2.from_angle(j * TAU / 8) * 5.0
		var h: float = game._ground(q.x, q.y)
		if not OW.walkable(biome, q.x, q.y) or OW.in_lava(biome, q.x, q.y) or (biome in [3, 5] and h < -.6): return false
		low = minf(low, h)
		high = maxf(high, h)
	return high - low < .9

## Flat meadows with room for the wingspan, clear of camp, objectives, places, the outpost and each other.
func _spots(count: int) -> Array:
	var found: Array = []
	for attempt in range(count):
		var spot: Variant = _spot(found)
		if spot == null: break
		found.append(spot)
	return found

func _spot(taken: Array = []) -> Variant:
	var biome := int(game.worlds[game.selected_world].biome)
	var radius: float = game.open_world.radius
	var blockers: Array = [OW.CAMP, OW.PORTAL] + OW.ANCHORS
	for poi in game.open_world.layout_for(game.selected_world): blockers.append(poi.at)
	var outpost: Variant = game._outpost_site()
	if outpost != null: blockers.append(outpost)
	for other in taken: blockers.append(other[0])
	for r in [26.0, 22.0, 32.0, 18.0, 38.0]:
		if r > radius - 6: continue
		for k in range(24):
			var a: float = k * TAU / 24 + game.selected_world * .9 + 1.3
			var at: Vector2 = Vector2.from_angle(a) * r
			var clear := true
			for other in blockers: clear = clear and at.distance_to(other) > 11.0
			if not clear: continue
			var low := INF
			var high := -INF
			var dry := true
			for j in range(9):
				var q: Vector2 = at if j == 0 else at + Vector2.from_angle(j * TAU / 8) * 5.0
				var h: float = game._ground(q.x, q.y)
				dry = dry and OW.walkable(biome, q.x, q.y) and not OW.in_lava(biome, q.x, q.y) and not (biome in [3, 5] and h < -.6)
				low = minf(low, h)
				high = maxf(high, h)
			if dry and high - low < .7: return [at, a + PI * .5]
	return null

func build() -> void:
	reset()
	var spots := _spots(2)
	for i in range(spots.size()):
		var data: Dictionary = catalog[(int(game.selected_world) * 2 + i) % catalog.size()]
		_place(data, spots[i][0], float(spots[i][1]))

func _place(data: Dictionary, at: Vector2, yaw: float) -> Dictionary:
	var built: Dictionary = HyperplaneMesh.build(str(data.id), data, int(game.quality), not game.reduced_motion)
	var root: Node3D = built.root
	game.world_root.add_child(root)
	root.position = Vector3(at.x, game._ground(at.x, at.y) + GEAR, at.y)
	root.rotation.y = yaw
	var body := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(float(built.span) * .9, 1.2, float(data.length) * .9)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 1.2
	body.add_child(collider)
	root.add_child(body)
	game.camera_arm.add_excluded_object(body.get_rid())
	var trails: Array = []
	for side in [-1.0, 1.0]:
		var trail := CPUParticles3D.new()
		trail.amount = [10, 24, 40][clampi(int(game.quality), 0, 2)]
		trail.lifetime = 1.4
		trail.emitting = false
		trail.direction = Vector3.BACK
		trail.spread = 4.0
		trail.initial_velocity_min = 0.0
		trail.initial_velocity_max = .5
		trail.gravity = Vector3.ZERO
		trail.scale_amount_min = .8
		trail.scale_amount_max = 1.4
		trail.local_coords = false
		var ramp := Gradient.new()
		ramp.set_color(0, Color(1, 1, 1, .7))
		ramp.set_color(1, Color(1, 1, 1, 0))
		trail.color_ramp = ramp
		var quad := QuadMesh.new()
		quad.size = Vector2(.25, .25)
		var sprite := StandardMaterial3D.new()
		sprite.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sprite.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		sprite.vertex_color_use_as_albedo = true
		sprite.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		trail.mesh = quad
		trail.material_override = sprite
		trail.position = Vector3(side * float(built.span) * .5, 1.0, -1.0)
		root.add_child(trail)
		trails.append(trail)
	var plane := {"data": data, "root": root, "built": built, "body": body, "yaw": yaw, "speed": 0.0, "climb": 0.0,
		"throttle": 0.0, "boosting": false, "roll": 0.0, "pitch": 0.0, "turn": 0.0, "trails": trails, "parked": root.position, "arriving": false,
		"landing": false}
	planes.append(plane)
	return plane

## Calls the last plane flown (or the nearest) down beside the traveler; called again while it waits
## close by, the next model of the catalog comes instead.
func summon() -> bool:
	if flying() or game.vehicles.driving() or (game.riding != null and game.riding.riding()) or game.dungeons.inside(): return false
	var plane := last_plane if not last_plane.is_empty() and is_instance_valid(last_plane.get("root")) else {}
	var waiting: bool = not plane.is_empty() and not bool(plane.arriving) and (plane.root as Node3D).position.distance_to(game.player.position) < 30.0
	if game.clock < summon_ready and not waiting:
		game.notice = "Flugzeugruf lädt · %d s" % int(ceil(summon_ready - game.clock))
		return false
	if waiting:
		var next: Dictionary = catalog[(catalog.find(plane.data) + 1) % catalog.size()]
		var keep: Vector3 = (plane.root as Node3D).position
		(plane.root as Node).queue_free()
		planes.erase(plane)
		plane = _place(next, Vector2(keep.x, keep.z), float(plane.yaw))
	if plane.is_empty():
		var best := INF
		for other in planes:
			if not is_instance_valid(other.get("root")): continue
			var distance: float = (other.root as Node3D).position.distance_to(game.player.position)
			if distance < best:
				best = distance
				plane = other
	if plane.is_empty():
		var spot: Variant = _spot()
		if spot == null:
			game.notice = "Hier kann kein Flugzeug landen."
			return false
		plane = _place(catalog[0], spot[0], float(spot[1]))
	var yaw: float = game.visual.rotation.y if is_instance_valid(game.visual) else 0.0
	var landing := Vector2.INF
	for k in range(12):
		var offset := Vector2.from_angle(-yaw + PI * .5 * (k % 4) + .4 * (k / 4)) * (14.0 + 4.0 * (k / 4))
		var at := Vector2(game.player.position.x, game.player.position.z) + offset
		if _flat_pad(at):
			landing = at
			break
	if landing == Vector2.INF: landing = Vector2(game.player.position.x, game.player.position.z) + Vector2.from_angle(-yaw + PI * .5) * 16.0
	var root: Node3D = plane.root
	var forward := Vector3(sin(yaw), 0, cos(yaw))
	plane.yaw = yaw
	root.rotation = Vector3(0, yaw, 0)
	plane.arrive_to = Vector3(landing.x, game._ground(landing.x, landing.y) + GEAR, landing.y)
	plane.arrive_from = (plane.arrive_to as Vector3) - forward * 60.0 + Vector3.UP * 45.0
	plane.arrive_at = game.clock
	plane.arriving = true
	root.position = plane.arrive_from
	(plane.body as StaticBody3D).collision_layer = 0
	last_plane = plane
	summon_ready = game.clock + SUMMON_COOLDOWN
	game.notice = "%s im Landeanflug · E / Y einsteigen · K erneut: nächstes Modell (%d/%d)" % [plane.data.name, catalog.find(plane.data) + 1, catalog.size()]
	return true

## Across a region border: the same plane in the air at `at`, `height` metres up, flying `speed`.
func carry(id: String, at: Vector2, yaw: float, height: float, speed: float) -> void:
	var data: Dictionary = catalog[0]
	for row in catalog:
		if str(row.id) == id: data = row
	var plane := _place(data, at, yaw)
	game.player.position = (plane.root as Node3D).position
	if try_interact():
		(plane.root as Node3D).position.y = float(game._ground(at.x, at.y)) + maxf(height, GEAR)
		plane.speed = speed
		plane.yaw = yaw

func _nearest() -> Dictionary:
	for plane in planes:
		if not is_instance_valid(plane.root): continue
		var to: Vector3 = (plane.root as Node3D).position - game.player.position
		if Vector2(to.x, to.z).length() < ENTER_DISTANCE + float(plane.data.get("span", 7.0)) * .3: return plane
	return {}

func _altitude() -> float:
	var root: Node3D = current.root
	return root.position.y - game._ground(root.position.x, root.position.z)

func prompt() -> String:
	if flying():
		var gauge := "%d km/h · Höhe %d m" % [roundi(float(current.speed) * 3.6), roundi(_altitude())]
		if _altitude() < 2.5 and float(current.speed) < 10: return "E / Y · Aussteigen · " + gauge
		var c: RefCounted = game.controls
		if c.device == "touch": return gauge
		if c.device == "pad": return "Stick Schub und Kurve · %s steigen · %s sinken · %s Kanonen · %s" % [c.glyph("jump"), game.display.pad_label("LT"), c.glyph("attack"), gauge]
		return "W/S Schub · A/D Kurve · %s steigen · %s/%s sinken · %s Boost · %s Kanonen · %s" % [c.glyph("jump"), c.glyph("descend"), c.glyph("block"), c.glyph("sprint"), c.glyph("attack"), gauge]
	var plane := _nearest()
	return "" if plane.is_empty() else "E / Y · %s fliegen" % plane.data.name

## Low and slow enough to step out.
func landed() -> bool:
	return flying() and _altitude() < 2.5 and float(current.speed) < 10

func try_interact() -> bool:
	if flying():
		if landed(): _leave()
		else:
			# In the air the same button lands the plane: it slows down and sinks onto the ground;
			# pressed again (or climbing) it flies on.
			current.landing = not bool(current.landing)
			game.notice = "Landeanflug · erneut drücken oder steigen: weiterfliegen" if current.landing else "Landung abgebrochen"
		return true
	var plane := _nearest()
	if plane.is_empty() or bool(plane.get("arriving", false)): return false
	current = plane
	last_plane = plane
	game.visual.visible = false
	game.player.collision_layer = 0
	game.player.collision_mask = 0
	(plane.body as StaticBody3D).collision_layer = 0
	game.notice = "%s · %s" % [plane.data.name, "Sprung abheben · Stick Schub und Kurve · Block sinken" if game.controls.device != "kbm" else "Leertaste abheben · W/S Schub · A/D Kurve · Z sinken · Shift Boost"]
	return true

func _leave(disembark := true) -> void:
	var plane := current
	current = {}
	game.visual.visible = true
	game.player.collision_layer = 2
	game.player.collision_mask = 1 | 4 | 8
	# During a region change the old terrain and plane have already left the tree.
	if disembark and is_instance_valid(plane.get("root")):
		var root: Node3D = plane.root
		var spot := root.position + root.global_basis.x * (float(plane.data.get("span", 7.0)) * .5 + 1.2)
		game.safety.place(spot, 1.5, NAN, 6.0)
		(plane.body as StaticBody3D).collision_layer = 1
		plane.speed = 0.0
		plane.climb = 0.0
		plane.roll = 0.0
		plane.turn = 0.0
		plane.landing = false
		for trail in plane.trails: (trail as CPUParticles3D).emitting = false
	game.player.velocity = Vector3.ZERO
	game.camera_arm.spring_length = float(game.settings.distance)
	game.camera.fov = game.base_fov()

func physics(delta: float, move: Vector2, boost: bool, climb: bool, descend: bool, fire: bool = false) -> void:
	var plane := current
	var data: Dictionary = plane.data
	var root: Node3D = plane.root
	if not is_instance_valid(root):
		current = {}
		return
	var throttle := clampf(move.y, -1, 1)
	var turn := clampf(move.x, -1, 1)
	# Landing: slow down and sink until on the ground; climbing takes the controls back.
	if bool(plane.landing):
		if climb: plane.landing = false
		else:
			throttle = -.6 if float(plane.speed) > 8.0 else 0.0
			descend = true
	var top := float(data.maxSpeed) * (float(data.boostFactor) if boost and throttle > 0 else 1.0)
	plane.boosting = boost and throttle > 0
	var target := top * maxf(0.0, throttle) if throttle >= 0 else 0.0
	# In the air a released stick holds the speed (cruise); only pulling back slows the plane down.
	var cruising := root.position.y - float(game._ground(root.position.x, root.position.z)) > 1.2 and absf(throttle) < .05
	if cruising: target = float(plane.speed)
	var rate := float(data.acceleration) * (1.5 if plane.boosting else 1.0)
	plane.speed = move_toward(float(plane.speed), target, (rate if target > float(plane.speed) else rate * (1.6 if throttle < 0 else .6)) * delta)
	var ground: float = game._ground(root.position.x, root.position.z)
	var altitude := root.position.y - ground
	var airborne := altitude > 1.2
	var vertical := (1.0 if climb else 0.0) - (1.0 if descend else 0.0)
	# A landing sinks faster while high up and settles at the normal rate near the ground.
	if bool(plane.landing) and altitude > 20.0: vertical *= 1.6
	plane.climb = move_toward(float(plane.climb), vertical * float(data.climb), 22.0 * delta)
	if not airborne and float(plane.climb) <= 0: plane.speed = move_toward(float(plane.speed), 0.0, 20.0 * delta)
	# Coordinated turns: the stick sets the bank, and the plane turns with its bank, so it rolls in
	# before it swings round and rolls out as it straightens. Slow, it turns on the spot like a VTOL.
	var ratio := clampf(float(plane.speed) / float(data.maxSpeed), 0, 1)
	var max_bank := .45 + .35 * ratio
	var bank_target := turn * max_bank if airborne else 0.0
	var rolling_in := absf(bank_target) > absf(float(plane.roll))
	plane.roll = move_toward(float(plane.roll), bank_target, (ROLL_IN if rolling_in else ROLL_OUT) * delta)
	var hover := 1.0 - clampf((float(plane.speed) - 4.0) / 16.0, 0.0, 1.0)
	var steer := lerpf(float(plane.roll) / max_bank, turn, hover) if airborne else 0.0
	plane.turn = float(data.turnRate) * steer * (.6 + .4 * clampf(float(plane.speed) / 30.0, 0, 1))
	if airborne: plane.yaw = float(plane.yaw) - float(plane.turn) * delta
	var forward := Vector3(sin(plane.yaw), 0, cos(plane.yaw))
	var position := root.position + forward * float(plane.speed) * delta + Vector3.UP * float(plane.climb) * delta
	# Airspace: ceiling above the terrain and a soft wall beyond 1.6 times the region radius.
	var floor_y: float = game._ground(position.x, position.z) + GEAR
	position.y = clampf(position.y, floor_y, floor_y + float(data.ceiling))
	var limit: float = game.open_world.radius * 1.6
	var planar := Vector2(position.x, position.z)
	# Over the region edge toward a neighbour the flight goes on there.
	if planar.length() > float(game.open_world.radius) and game.world_links.cross(planar, "plane"): return
	if planar.length() > limit:
		planar = planar.limit_length(limit)
		position.x = planar.x
		position.z = planar.y
		plane.yaw = lerp_angle(float(plane.yaw), atan2(-planar.x, -planar.y), delta * 1.5)
		game.notice = "Grenze des Luftraums · zurück zur Region"
	root.position = position
	# Down: the landing is done the moment the plane sits on the ground.
	if bool(plane.landing) and landed():
		plane.landing = false
		game.notice = "Gelandet · E / Y aussteigen"
	# The nose rises a little in a banked turn, as a pilot pulls through it.
	plane.pitch = lerpf(float(plane.pitch), clampf(float(plane.climb) / 30.0, -.35, .35) + (.04 * ratio + absf(float(plane.roll)) * .08 if airborne else 0.0), minf(1.0, delta * 3.0))
	root.rotation = Vector3(-float(plane.pitch), float(plane.yaw), float(plane.roll))
	plane.throttle = throttle
	# Wing cannons, left and right in turn, auto-aimed in a narrow cone ahead.
	if fire and airborne and game.clock >= gun_ready:
		gun_ready = game.clock + GUN_RATE
		gun_side = -gun_side
		var span := float(plane.built.get("span", 7.0))
		var muzzle: Vector3 = root.global_transform * Vector3(gun_side * minf(span * .22, 2.2), 1.0, float(data.length) * .15)
		var ahead: Vector3 = root.global_basis.z.normalized()
		game.vehicles.spawn_bolt(muzzle, game.vehicles.aim(muzzle, ahead, 90.0), Color(str(data.get("glow", "#4ff3ff"))), float(data.get("guns", 1.4)))
	# Wingtip vapour at speed and in hard turns.
	var vapour := float(plane.speed) > 30 or (absf(float(plane.roll)) > .45 and float(plane.speed) > 18)
	for trail in plane.trails: (trail as CPUParticles3D).emitting = airborne and vapour and not game.reduced_motion
	game.player.position = root.position
	game.player.velocity = Vector3.ZERO
	game.camera_rig.position = root.position + Vector3(0, 3.0, 0)
	if game.clock - float(game.looked_at) > game.vehicles.LOOK_HOLD:
		game.camera_rig.rotation.y = lerp_angle(game.camera_rig.rotation.y, float(plane.yaw) + PI - float(plane.roll) * .25, minf(1.0, delta * 3.0))
		game.camera_pitch.rotation.x = lerpf(game.camera_pitch.rotation.x, -.18 - float(plane.pitch) * .5, minf(1.0, delta * 3.0))
	game.camera_arm.spring_length = lerpf(game.camera_arm.spring_length, 13.0 + ratio * 5.0, minf(1.0, delta * 2.5))
	game.camera.fov = lerpf(game.camera.fov, game.base_fov() + 2.0 + ratio * 10.0 + (10.0 if plane.boosting else 0.0), minf(1.0, delta * 3.0))

func update(_delta: float) -> void:
	for plane in planes:
		if not is_instance_valid(plane.get("root")): continue
		if bool(plane.get("arriving", false)):
			# Landing approach: a descending glide that flares into a vertical touchdown.
			var k := clampf((game.clock - float(plane.arrive_at)) / 2.6, 0.0, 1.0)
			var from: Vector3 = plane.arrive_from
			var to: Vector3 = plane.arrive_to
			var glide := ease(k, -1.8)
			(plane.root as Node3D).position = Vector3(lerpf(from.x, to.x, minf(1.0, glide * 1.15)), lerpf(from.y, to.y, glide), lerpf(from.z, to.z, minf(1.0, glide * 1.15)))
			(plane.root as Node3D).rotation.x = -.18 * sin(k * PI)
			if k >= 1.0:
				plane.arriving = false
				plane.parked = to
				(plane.body as StaticBody3D).collision_layer = 1
				(plane.root as Node3D).rotation.x = 0.0
				game.fx._shockwave(to, 6.0, Color(str(plane.data.get("glow", "#4ff3ff"))), .6, .2, false)
		var active: bool = not current.is_empty() and is_same(plane, current)
		var lights: ShaderMaterial = plane.built.lights
		var throttle := clampf(float(plane.speed) / float(plane.data.maxSpeed), 0, 1) if active else 0.0
		lights.set_shader_parameter("thrust", clampf(.15 + throttle * .6 + (.4 if plane.boosting else 0.0), 0, 1))
		lights.set_shader_parameter("energy", 1.0 if active else .5)
		for plume in plane.built.plumes:
			var stretch := .3 + throttle * 2.2 + (1.5 if active and plane.boosting else 0.0) if active else .1
			# The outer engine pushes harder in a turn (+X is the left wing).
			if active: stretch *= 1.0 + .3 * clampf(float(plane.turn) / maxf(float(plane.data.turnRate), .1), -1.0, 1.0) * signf((plume as Node3D).position.x)
			(plume as Node3D).scale = Vector3(1, stretch, 1)
			(plume as Node3D).position.z = float(plume.get_meta("nozzle")) - stretch * .5

func markers() -> Array:
	var rows: Array = []
	for plane in planes:
		if is_instance_valid(plane.get("root")) and not is_same(plane, current):
			rows.append([(plane.root as Node3D).position, Color(str(plane.data.get("glow", "#4ff3ff"))), 4.5, str(plane.data.name)])
	return rows

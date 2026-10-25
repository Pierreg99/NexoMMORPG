extends RefCounted
## Hover cars in the open world: catalog, parking beside the camp and on the Nexus Outpost pad,
## entering and leaving, arcade hover physics (throttle, brake and reverse, speed-scaled steering,
## grip and drift, boost meter, banking, pitch from the terrain, hovering over water and lava),
## ramming enemies, a chase camera with a boost FOV kick, and thruster, light and dust feedback.

const CarMesh = preload("res://scripts/hover_car_mesh.gd")
const OW = preload("res://scripts/open_world_rules.gd")
const BiomeFlora = preload("res://scripts/biome_flora.gd")
const STAGED := "res://Data/vehicles.json"
const SOURCE := "res://../unreal/Content/Data/vehicles.json"
const DEFAULT := {"id": "aero-lancer", "name": "Aero Lancer", "length": 4.7, "width": 2.05, "height": 1.12, "hoverHeight": .55,
	"maxSpeed": 42.0, "boostFactor": 1.6, "acceleration": 16.0, "turnRate": 2.3, "grip": .82, "paint": "#d8e6f0", "accent": "#4ff3ff",
	"glow": "#4ff3ff", "boostSeconds": 3.0, "boostRecharge": 6.0}
# Camp furniture the parking search keeps clear of: merchant, bounty giver, mount, visitors, rack, fox, props.
const CAMP_OBJECTS := [Vector2(-8.5, 4.5), Vector2(-8.5, -2.5), Vector2(-11, 5), Vector2(-17, 6), Vector2(-3, -4), Vector2(-10, -6.5), Vector2(-3, 2.7)]
const ENTER_DISTANCE := 3.6
const RAM_SPEED := 12.0

var game: Node3D
var catalog: Array = []
var cars: Array = []
var current: Dictionary = {}

func _init(owner: Node3D) -> void:
	game = owner
	catalog = _load()

static func _load() -> Array:
	for path in [STAGED, ProjectSettings.globalize_path(SOURCE)]:
		if not FileAccess.file_exists(path): continue
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is Dictionary and data.get("vehicles", []) is Array and not data.vehicles.is_empty(): return data.vehicles
	return [DEFAULT]

func driving() -> bool:
	return not current.is_empty()

## Leaves any car without moving the player (region rebuilds) and forgets the parked cars.
func reset() -> void:
	if driving(): _leave(false)
	cars.clear()

# ---------------------------------------------------------------- parking

func _surface(x: float, z: float) -> float:
	var biome := int(game.worlds[game.selected_world].biome)
	var ground: float = game._ground(x, z)
	if biome in [3, 5]: ground = maxf(ground, -.7)
	if biome in [2, 9] and x >= 26: ground = maxf(ground, .65)
	return ground

func _flat(biome: int, at: Vector2, radius: float) -> bool:
	var low := INF
	var high := -INF
	for k in range(9):
		var q := at if k == 0 else at + Vector2.from_angle(k * TAU / 8) * radius
		if not OW.walkable(biome, q.x, q.y) or OW.in_lava(biome, q.x, q.y): return false
		var h: float = game._ground(q.x, q.y)
		if biome in [3, 5] and h < -.6: return false
		low = minf(low, h)
		high = maxf(high, h)
	return high - low < .6

## A free spot beside the camp, facing outward, and the Nexus Outpost landing pad when it exists.
func _spots() -> Array:
	var biome := int(game.worlds[game.selected_world].biome)
	var blockers: Array = CAMP_OBJECTS + OW.ANCHORS + [OW.PORTAL]
	for poi in game.open_world.layout_for(game.selected_world): blockers.append(poi.at)
	var spots: Array = []
	for radius in [9.0, 11.0, 13.0]:
		if not spots.is_empty(): break
		for k in range(16):
			var a: float = k * TAU / 16 + game.selected_world * .37
			var at: Vector2 = OW.CAMP + Vector2.from_angle(a) * radius
			var clear := true
			for other in blockers: clear = clear and at.distance_to(other) >= 4.5
			if not clear or not _flat(biome, at, 2.6): continue
			spots.append([at, a + PI * .5])
			break
	var outpost: Variant = game._outpost_site()
	if outpost != null:
		var pad := Vector3.FORWARD.rotated(Vector3.UP, .3) * 13.0
		spots.append([outpost + Vector2(pad.x, pad.z), atan2(pad.x, pad.z)])
	return spots

func build() -> void:
	reset()
	var spots := _spots()
	for i in range(spots.size()):
		var data: Dictionary = catalog[(int(game.selected_world) + i) % catalog.size()]
		var at: Vector2 = spots[i][0]
		_spawn(data, Vector3(at.x, _surface(at.x, at.y), at.y), float(spots[i][1]))

func _spawn(data: Dictionary, at: Vector3, yaw: float) -> void:
	var built: Dictionary = CarMesh.build(str(data.id), data, int(game.quality), not game.reduced_motion)
	var length := float(data.get("length", 4.7))
	var width := float(built.width)
	var height := float(built.height)
	var body := CharacterBody3D.new()
	body.name = "Car_" + str(data.id)
	# Parked cars are solid world geometry; while driving they collide with terrain, trees and enemies.
	body.collision_layer = 1
	body.collision_mask = 1 | 4 | BiomeFlora.FLORA_LAYER
	var shape := BoxShape3D.new()
	shape.size = Vector3(width * .92, height * .7, length * .94)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = height * .45
	body.add_child(collider)
	game.world_root.add_child(body)
	var model: Node3D = built.root
	body.add_child(model)
	body.position = at + Vector3.UP * float(data.get("hoverHeight", .55))
	body.rotation.y = yaw
	game.camera_arm.add_excluded_object(body.get_rid())
	var light: SpotLight3D = null
	if int(game.quality) > 0:
		light = SpotLight3D.new()
		light.light_color = Color("#eaf6ff")
		light.light_energy = 0.0
		light.spot_range = 28.0
		light.spot_angle = 28.0
		light.shadow_enabled = false
		light.position = Vector3(0, height * .45, length * .5)
		light.rotation.y = PI
		body.add_child(light)
	var dust := CPUParticles3D.new()
	dust.amount = [8, 18, 28][clampi(int(game.quality), 0, 2)]
	dust.lifetime = .9
	dust.emitting = false
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(width * .45, .05, length * .4)
	dust.direction = Vector3.UP
	dust.spread = 70.0
	dust.initial_velocity_min = .6
	dust.initial_velocity_max = 2.0
	dust.gravity = Vector3(0, -1.5, 0)
	dust.scale_amount_min = .6
	dust.scale_amount_max = 1.4
	var ramp := Gradient.new()
	ramp.set_color(0, Color(str(data.get("glow", "#4ff3ff"))).lightened(.4))
	ramp.set_color(1, Color(1, 1, 1, 0))
	dust.color_ramp = ramp
	var quad := QuadMesh.new()
	quad.size = Vector2(.18, .18)
	var sprite := StandardMaterial3D.new()
	sprite.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sprite.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sprite.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sprite.vertex_color_use_as_albedo = true
	sprite.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust.mesh = quad
	dust.material_override = sprite
	dust.position.y = .05
	body.add_child(dust)
	for plume in built.plumes: plume.set_meta("nozzle", (plume as Node3D).position.z + .5)
	cars.append({"data": data, "body": body, "model": model, "built": built, "yaw": yaw, "velocity": Vector3.ZERO, "throttle": 0.0,
		"steer": 0.0, "boost": float(data.get("boostSeconds", 3.0)), "boosting": false, "braking": false, "pitch": 0.0, "roll": 0.0,
		"light": light, "dust": dust, "rammed": {}, "phase": randf() * TAU})

# ---------------------------------------------------------------- entering and leaving

func _nearest() -> Dictionary:
	var best := {}
	var best_distance := ENTER_DISTANCE
	for car in cars:
		if not is_instance_valid(car.body): continue
		var to: Vector3 = car.body.position - game.player.position
		var distance := Vector2(to.x, to.z).length() - float(car.data.get("width", 2.0)) * .3
		if distance < best_distance:
			best_distance = distance
			best = car
	return best

func prompt() -> String:
	if driving(): return "E / Y · Aussteigen · Shift Boost · Leertaste Drift"
	var car := _nearest()
	return "" if car.is_empty() else "E / Y · %s fahren" % car.data.name

func try_interact() -> bool:
	if driving():
		_leave(true)
		return true
	var car := _nearest()
	if car.is_empty(): return false
	current = car
	game.visual.visible = false
	game.player.collision_layer = 0
	game.player.collision_mask = 0
	game.player.velocity = Vector3.ZERO
	game.notice = "%s · W/S Gas und Bremse · A/D lenken · Shift Boost · Leertaste Drift · E aussteigen" % car.data.name
	return true

func _leave(place_player: bool) -> void:
	var car := current
	current = {}
	if is_instance_valid(game.visual): game.visual.visible = true
	game.player.collision_layer = 2
	game.player.collision_mask = 1 | 4 | BiomeFlora.FLORA_LAYER
	if is_instance_valid(car.get("body")):
		var body: CharacterBody3D = car.body
		if place_player:
			# Step out on the driver's side (+X is the car's left), clear of the hull.
			var side: Vector3 = body.global_basis.x * (float(car.data.get("width", 2.0)) * .5 + .9)
			var spot := body.position + side
			game.player.position = Vector3(spot.x, game._ground(spot.x, spot.z) + .2, spot.z)
			game.visual.rotation.y = car.yaw
		car.velocity = Vector3.ZERO
		car.throttle = 0.0
		car.boosting = false
		if car.light != null: car.light.light_energy = 0.0
	game.player.velocity = Vector3.ZERO
	game.camera_arm.spring_length = float(game.settings.distance)
	game.camera.fov = 62.0

# ---------------------------------------------------------------- driving

## move: x steers (right positive), y < 0 accelerates, y > 0 brakes and reverses.
func physics(delta: float, move: Vector2, boost: bool, drift: bool) -> void:
	var car := current
	var data: Dictionary = car.data
	var body: CharacterBody3D = car.body
	if not is_instance_valid(body):
		current = {}
		return
	var throttle := clampf(-move.y, -1, 1)
	var steer := clampf(move.x, -1, 1)
	var max_speed := float(data.maxSpeed)
	var accel := float(data.acceleration)
	var forward := Vector3(sin(car.yaw), 0, cos(car.yaw))
	var lateral := Vector3(cos(car.yaw), 0, -sin(car.yaw))
	var along: float = car.velocity.dot(forward)
	var boosting: bool = boost and float(car.boost) > 0 and throttle > 0
	if boosting:
		car.boost = maxf(0, float(car.boost) - delta)
		max_speed *= float(data.boostFactor)
		accel *= 1.4
	else: car.boost = minf(float(data.boostSeconds), float(car.boost) + delta * float(data.boostSeconds) / float(data.boostRecharge))
	car.braking = throttle < 0 and along > 1.0
	if throttle > 0: along = move_toward(along, max_speed * throttle, accel * delta) if along >= 0 else along + accel * 2.2 * delta
	elif throttle < 0: along = along - accel * 2.2 * delta if along > 0 else move_toward(along, -max_speed * .3, accel * .8 * delta)
	else: along = move_toward(along, 0.0, (5.0 + absf(along) * .22) * delta)
	# Steering bites with speed, eases off near top speed and inverts in reverse.
	var bite := clampf(absf(along) / 7.0, 0.0, 1.0) * (1.0 - clampf(absf(along) / (max_speed * 2.5), 0.0, .35))
	car.yaw = float(car.yaw) - float(data.turnRate) * steer * bite * delta * (1.0 if along >= -.1 else -1.0)
	forward = Vector3(sin(car.yaw), 0, cos(car.yaw))
	lateral = Vector3(cos(car.yaw), 0, -sin(car.yaw))
	# Hover grip pulls the slide back in line; drift (Space) lets it slide.
	var slide: float = car.velocity.dot(lateral)
	slide = move_toward(slide, 0.0, float(data.grip) * (.25 if drift else 1.0) * 34.0 * delta)
	car.velocity = forward * along + lateral * slide
	body.rotation.y = car.yaw
	body.velocity = car.velocity
	body.move_and_slide()
	var speed: float = car.velocity.length()
	var slid := Vector3(body.velocity.x, 0, body.velocity.z)
	for i in range(body.get_slide_collision_count()):
		var hit := body.get_slide_collision(i)
		var collider := hit.get_collider()
		var struck := false
		for target in game.patrols + game.enemies:
			if target.health <= 0 or target.body != collider: continue
			struck = true
			var key: int = (target.body as Node).get_instance_id()
			if speed >= RAM_SPEED and float(game.clock) >= float(car.rammed.get(key, -1.0)):
				car.rammed[key] = float(game.clock) + 1.0
				game._grant_xp(game.combat.hit_enemy(target, speed * 1.4, 0.0, 3.5, true))
				slid *= .7
		if not struck and speed > 6 and hit.get_normal().dot(car.velocity.normalized()) < -.55:
			game.fx.sparks(hit.get_position(), Color("#ffe3aa"), true)
			slid *= .45
	car.velocity = slid
	# Region edge.
	var planar := Vector2(body.position.x, body.position.z)
	var edge: float = game.open_world.radius
	if planar.length() > edge:
		planar = planar.limit_length(edge)
		body.position.x = planar.x
		body.position.z = planar.y
		car.velocity *= .5
	# Hover height over the highest of five pad samples; pitch and roll follow the ground.
	var length := float(data.length)
	var half_width := float(car.built.width) * .5
	var p := body.position
	var front := _surface(p.x + forward.x * length * .4, p.z + forward.z * length * .4)
	var back := _surface(p.x - forward.x * length * .4, p.z - forward.z * length * .4)
	var left := _surface(p.x + lateral.x * half_width, p.z + lateral.z * half_width)
	var right := _surface(p.x - lateral.x * half_width, p.z - lateral.z * half_width)
	var ground := maxf(_surface(p.x, p.z), maxf(maxf(front, back), maxf(left, right)))
	var bob := 0.0 if game.reduced_motion else sin(float(game.clock) * 2.2 + float(car.phase)) * .025
	body.position.y = lerpf(body.position.y, ground + float(data.hoverHeight) + bob, minf(1.0, delta * 9.0))
	var ratio := clampf(speed / float(data.maxSpeed), 0.0, 1.0)
	var pitch := atan2(front - back, length * .8) + (.05 if car.braking else 0.0) - (.025 * throttle if throttle > 0 else 0.0)
	var roll := atan2(left - right, half_width * 2.0) + steer * ratio * .16
	car.pitch = lerpf(float(car.pitch), pitch, minf(1.0, delta * 6.0))
	car.roll = lerpf(float(car.roll), roll, minf(1.0, delta * 5.0))
	(car.model as Node3D).rotation = Vector3(-float(car.pitch), 0, float(car.roll))
	car.throttle = throttle
	car.steer = steer
	car.boosting = boosting
	# The traveler rides along; the camera chases from behind.
	game.player.position = body.position
	game.player.velocity = Vector3.ZERO
	game.camera_rig.position = body.position + Vector3(0, 1.7, 0)
	game.camera_rig.rotation.y = lerp_angle(game.camera_rig.rotation.y, float(car.yaw) + PI, minf(1.0, delta * 4.0))
	game.camera_pitch.rotation.x = lerpf(game.camera_pitch.rotation.x, -.2, minf(1.0, delta * 3.0))
	game.camera_arm.spring_length = lerpf(game.camera_arm.spring_length, 6.8 + ratio * 2.2, minf(1.0, delta * 3.0))
	game.camera.fov = lerpf(game.camera.fov, 62.0 + ratio * 8.0 + (12.0 if boosting else 0.0), minf(1.0, delta * 4.0))

# ---------------------------------------------------------------- presentation

func update(_delta: float) -> void:
	for car in cars:
		if not is_instance_valid(car.get("body")): continue
		var active: bool = not current.is_empty() and is_same(car, current)
		var throttle: float = maxf(0.0, float(car.throttle)) if active else 0.0
		var boost := 1.0 if active and car.boosting else 0.0
		var lights: ShaderMaterial = car.built.lights
		lights.set_shader_parameter("thrust", clampf(.12 + throttle * .5 + boost * .5, 0.0, 1.0))
		lights.set_shader_parameter("energy", 1.0 if active else .55)
		lights.set_shader_parameter("tail_energy", 1.4 if car.braking and active else .6)
		lights.set_shader_parameter("head_energy", 1.2 if active else .45)
		for plume in car.built.plumes:
			var stretch := .25 + throttle * 1.1 + boost * 1.6 if active else .12
			(plume as Node3D).scale = Vector3(1, stretch, 1)
			(plume as Node3D).position.z = float(plume.get_meta("nozzle")) - stretch * .5
		if car.light != null: (car.light as SpotLight3D).light_energy = 2.4 if active else 0.0
		(car.dust as CPUParticles3D).emitting = active and car.velocity.length() > 4.0 and not game.reduced_motion
		if not active and not game.reduced_motion:
			(car.model as Node3D).position.y = sin(float(game.clock) * 1.6 + float(car.phase)) * .03

## Minimap, compass and map rows: [position, color, size, label].
func markers() -> Array:
	var rows: Array = []
	for car in cars:
		if is_instance_valid(car.get("body")) and not is_same(car, current):
			rows.append([(car.body as Node3D).position, Color(str(car.data.get("glow", "#4ff3ff"))), 3.5, str(car.data.name)])
	return rows

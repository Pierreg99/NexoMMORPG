extends RefCounted
## Hover cars in the open world: catalog, parking beside the camp and on the Nexus Outpost pad,
## entering and leaving, arcade hover physics (throttle, brake and reverse, speed-scaled steering,
## grip and drift, boost meter, banking, pitch from the terrain, hovering over water and lava),
## ramming enemies, a chase camera with a boost FOV kick, and thruster, light and dust feedback.
## The driver sits visibly under the canopy; a summoned car flies in from anywhere in the region (J);
## twin pulse cannons fire ahead with a heat meter (attack); a hover hop clears obstacles (dodge).

const CarMesh = preload("res://scripts/hover_car_mesh.gd")
const OW = preload("res://scripts/open_world_rules.gd")
const BiomeFlora = preload("res://scripts/biome_flora.gd")
const Rules = preload("res://scripts/world_rules.gd")
const STAGED := "res://Data/vehicles.json"
const SOURCE := "res://../unreal/Content/Data/vehicles.json"
const DEFAULT := {"id": "aero-lancer", "name": "Aero Lancer", "length": 4.7, "width": 2.05, "height": 1.12, "hoverHeight": .55,
	"maxSpeed": 42.0, "boostFactor": 1.6, "acceleration": 16.0, "turnRate": 2.3, "grip": .82, "paint": "#d8e6f0", "accent": "#4ff3ff",
	"glow": "#4ff3ff", "boostSeconds": 3.0, "boostRecharge": 6.0}
# Camp furniture the parking search keeps clear of: merchant, bounty giver, mount, visitors, rack, fox, props.
const CAMP_OBJECTS := [Vector2(-8.5, 4.5), Vector2(-8.5, -2.5), Vector2(-11, 5), Vector2(-17, 6), Vector2(-3, -4), Vector2(-10, -6.5), Vector2(-3, 2.7)]
const ENTER_DISTANCE := 3.6
const RAM_SPEED := 12.0
const CANNON_DAMAGE := 9.0
const CANNON_RATE := .16
const CANNON_HEAT := 8.0
const CANNON_COOL := 30.0
const CANNON_SPEED := 70.0
const CANNON_RANGE := 60.0
## Auto-aim cone of the cannons, as the cosine of its half angle (14°).
const CANNON_CONE := .97
const HOP_SPEED := 7.5
const SUMMON_COOLDOWN := 12.0
## Seconds the chase camera waits after the player looked around before it swings back behind.
const LOOK_HOLD := 1.4
## Steering speed toward the stick or key (per second) and back to centre; the largest bank in a turn.
const STEER_RATE := 5.5
const STEER_RELEASE := 8.0
const MAX_BANK := .3
## Touch and pad steering: a small straight-ahead zone (radians of stick angle), then a gentle curve.
const STEER_DEAD := .08
const STEER_CURVE := 1.25

var game: Node3D
var catalog: Array = []
var cars: Array = []
var current: Dictionary = {}
var last_car: Dictionary = {}
var bolts: Array = []
var heat := 0.0
var overheated_until := -1.0
var fire_ready := 0.0
var summon_ready := 0.0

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
	bolts.clear()
	last_car = {}
	heat = 0.0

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
	# A small motor pool: up to three cars around the camp, a few metres apart.
	for radius in [9.0, 11.0, 13.0, 15.0]:
		if spots.size() >= 3: break
		for k in range(16):
			if spots.size() >= 3: break
			var a: float = k * TAU / 16 + game.selected_world * .37
			var at: Vector2 = OW.CAMP + Vector2.from_angle(a) * radius
			var clear := true
			for other in blockers: clear = clear and at.distance_to(other) >= 4.5
			# Keep the paths from the camp to the anchors and the portal free.
			for goal in OW.ANCHORS + [OW.PORTAL]:
				clear = clear and at.distance_to(Geometry2D.get_closest_point_to_segment(at, OW.CAMP, goal)) >= 3.6
			for other in spots: clear = clear and at.distance_to(other[0]) >= 6.0
			if not clear or not _flat(biome, at, 2.6): continue
			spots.append([at, a + PI * .5])
	var outpost: Variant = game._outpost_site()
	if outpost != null:
		var pad := Vector3.FORWARD.rotated(Vector3.UP, .3) * 13.0
		spots.append([outpost + Vector2(pad.x, pad.z), atan2(pad.x, pad.z)])
	return spots

func build() -> void:
	reset()
	var spots := _spots()
	for i in range(spots.size()):
		var data: Dictionary = catalog[(int(game.selected_world) * 3 + i) % catalog.size()]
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
		"steer": 0.0, "turn": 0.0, "lead": 0.0, "boost": float(data.get("boostSeconds", 3.0)), "boosting": false, "braking": false, "pitch": 0.0, "roll": 0.0,
		"light": light, "dust": dust, "rammed": {}, "phase": randf() * TAU, "seat": CarMesh.seat(str(data.id), length),
		"lift": 0.0, "lift_velocity": 0.0, "hop_ready": 0.0, "gun_side": 1.0, "arriving": false})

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
	if driving():
		var gauge := "%d km/h · Kanone %s" % [roundi((current.velocity as Vector3).length() * 3.6), "überhitzt" if game.clock < overheated_until else "%d %%" % int(heat)]
		var c: RefCounted = game.controls
		# Touch buttons name their vehicle action themselves; keys and pads get their glyphs.
		if c.device == "touch": return gauge
		if c.device == "pad": return "%s Aussteigen · %s/%s Gas/Bremse · %s Boost · %s Drift · %s Hüpfer · %s Kanone · %s" % [c.glyph("interact"), c.glyph("cast"), c.glyph("block"), c.glyph("dash"), c.glyph("jump"), c.glyph("dodge"), c.glyph("attack"), gauge]
		return "%s Aussteigen · %s Boost · %s Drift · %s Hüpfer · %s Kanone · %s" % [c.glyph("interact"), c.glyph("sprint"), c.glyph("jump"), c.glyph("dodge"), c.glyph("attack"), gauge]
	var car := _nearest()
	return "" if car.is_empty() else "E / Y · %s fahren" % car.data.name

func try_interact() -> bool:
	if driving():
		_leave(true)
		return true
	var car := _nearest()
	if car.is_empty() or bool(car.arriving): return false
	current = car
	last_car = car
	# The driver stays visible, seated under the canopy (combat_pose RIDE).
	game.visual.scale = Vector3.ONE * float(car.seat.scale)
	game.player.collision_layer = 0
	game.player.collision_mask = 0
	game.player.velocity = Vector3.ZERO
	game.notice = "%s · %s" % [car.data.name, "Stick in Fahrtrichtung schieben · zurückziehen bremst" if game.controls.device != "kbm" else "W/S Gas und Bremse · A/D lenken"]
	return true

## Across a region border: the same car stands at `at`, heading `yaw`, already driven at `speed`.
func carry(id: String, at: Vector3, yaw: float, speed: float) -> void:
	var data: Dictionary = catalog[0]
	for row in catalog:
		if str(row.id) == id: data = row
	_spawn(data, Vector3(at.x, _surface(at.x, at.z) + float(data.get("hoverHeight", .55)), at.z), yaw)
	var car: Dictionary = cars[-1]
	game.player.position = (car.body as Node3D).position
	if try_interact():
		car.velocity = Vector3(sin(yaw), 0, cos(yaw)) * speed
		physics(.016, Vector2.ZERO, false, false)

## Steering and throttle (x, y) from the devices. Keyboard: W/S gas and brake, A/D steer. A stick,
## on the touch screen or a gamepad, is pushed where the vehicle should go: its tilt is the throttle,
## its angle steers and pulling it back brakes and reverses, so turning never takes the gas away.
## On a gamepad the triggers are gas (RT) and brake (LT) as soon as they are used.
static func drive_input(device: String, move: Vector2, gas: float = 0.0, brake: float = 0.0) -> Vector2:
	if device == "kbm": return Vector2(clampf(move.x, -1, 1), clampf(-move.y, -1, 1))
	if gas > .05 or brake > .05: return Vector2(clampf(move.x, -1, 1), clampf(gas - brake, -1, 1))
	var tilt := minf(1.0, move.length())
	if tilt < .12: return Vector2.ZERO
	var angle := atan2(move.x, -move.y)
	if absf(angle) <= 2.3: return Vector2(steer_curve(angle), tilt)
	return Vector2(steer_curve((PI - absf(angle)) * signf(angle)) * .5, -tilt)

## Stick angle (radians off straight ahead) to steering: straight within the dead zone, then a curve
## that is fine near the centre and full at a right angle.
static func steer_curve(angle: float) -> float:
	var off := absf(angle)
	if off < STEER_DEAD: return 0.0
	return signf(angle) * pow(minf((off - STEER_DEAD) / (1.1 - STEER_DEAD), 1.0), STEER_CURVE)

func _leave(place_player: bool) -> void:
	var car := current
	current = {}
	if is_instance_valid(game.visual):
		game.visual.visible = true
		game.visual.scale = Vector3.ONE
		game.visual.rotation = Vector3(0, game.visual.rotation.y, 0)
	game.player.collision_layer = 2
	game.player.collision_mask = 1 | 4 | BiomeFlora.FLORA_LAYER
	if is_instance_valid(car.get("body")):
		var body: CharacterBody3D = car.body
		if place_player:
			# Step out on the driver's side (+X is the car's left), clear of the hull.
			var side: Vector3 = body.global_basis.x * (float(car.data.get("width", 2.0)) * .5 + .9)
			# Beside the hull on dry, open ground; never into water, lava, a rock or a tree.
			game.safety.place(body.position + side, 1.5, float(car.yaw), 6.0)
		car.velocity = Vector3.ZERO
		car.throttle = 0.0
		car.steer = 0.0
		car.turn = 0.0
		car.boosting = false
		# A car left mid-hop settles back onto its hover height.
		car.lift = 0.0
		car.lift_velocity = 0.0
		body.position.y = _surface(body.position.x, body.position.z) + float(car.data.get("hoverHeight", .55))
		if car.light != null: car.light.light_energy = 0.0
	game.player.velocity = Vector3.ZERO
	game.camera_arm.spring_length = float(game.settings.distance)
	game.camera.fov = game.base_fov()

# ---------------------------------------------------------------- driving

## move: x steers (right positive), y > 0 accelerates, y < 0 brakes and reverses (see drive_input); `fire` holds the
## cannons, `hop` lifts the car off the ground.
func physics(delta: float, move: Vector2, boost: bool, drift: bool, fire: bool = false, hop: bool = false) -> void:
	var car := current
	var data: Dictionary = car.data
	var body: CharacterBody3D = car.body
	if not is_instance_valid(body):
		current = {}
		return
	var throttle := clampf(move.y, -1, 1)
	# Steering eases in (keys are all or nothing) and lets go a little faster than it bites.
	var wanted := clampf(move.x, -1, 1)
	var settling := absf(wanted) < absf(float(car.steer)) or signf(wanted) != signf(float(car.steer))
	var steer := move_toward(float(car.steer), wanted, (STEER_RELEASE if settling else STEER_RATE) * delta)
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
	# Hover pads turn the car slowly even from a standstill while the driver gives gas.
	bite = maxf(bite, .35 * absf(throttle))
	car.turn = float(data.turnRate) * steer * bite * (1.0 if along >= -.1 else -1.0)
	car.yaw = float(car.yaw) - float(car.turn) * delta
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
	if planar.length() > edge and game.world_links.cross(planar, "car"): return
	if planar.length() > edge:
		var allowed: Vector2 = game.world_links.confine(planar)
		if allowed != planar:
			body.position.x = allowed.x
			body.position.z = allowed.y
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
	# Hover hop: a thrust kick upward, gravity brings it down onto the pads with a jolt.
	if hop and float(car.lift) <= .05 and game.clock >= float(car.hop_ready):
		car.lift_velocity = HOP_SPEED
		car.hop_ready = game.clock + 1.0
		game.fx._shockwave(body.position, 3.0, Color(str(data.get("glow", "#4ff3ff"))), .45, .2, false)
	if float(car.lift) > 0 or float(car.lift_velocity) > 0:
		car.lift_velocity = float(car.lift_velocity) - 18.0 * delta
		car.lift = maxf(0.0, float(car.lift) + float(car.lift_velocity) * delta)
		if car.lift <= 0.0:
			if float(car.lift_velocity) < -6.0:
				game.fx.sparks(body.position, Color("#ffe3aa"), true)
				if not game.reduced_motion: game.combat.shake = maxf(game.combat.shake, .12)
				game.display.rumble(.3, .6, .2)
			car.lift_velocity = 0.0
		body.position.y = ground + float(data.hoverHeight) + float(car.lift)
	else: body.position.y = lerpf(body.position.y, ground + float(data.hoverHeight) + bob, minf(1.0, delta * 9.0))
	var ratio := clampf(speed / float(data.maxSpeed), 0.0, 1.0)
	var pitch := atan2(front - back, length * .8) + (.05 if car.braking else 0.0) - (.025 * throttle if throttle > 0 else 0.0)
	# The hull banks into the turn with the sideways pull (turn rate times speed) and its nose leads
	# into it; on the ground it follows the slope.
	var bank := clampf(float(car.turn) * speed * .011, -MAX_BANK, MAX_BANK)
	var roll := atan2(left - right, half_width * 2.0) + bank
	car.pitch = lerpf(float(car.pitch), pitch, minf(1.0, delta * 6.0))
	car.roll = lerpf(float(car.roll), roll, minf(1.0, delta * 5.0))
	car.lead = lerpf(float(car.get("lead", 0.0)), -steer * .07 * clampf(speed / 12.0, 0.0, 1.0), minf(1.0, delta * 6.0))
	(car.model as Node3D).rotation = Vector3(-float(car.pitch), float(car.lead), float(car.roll))
	car.throttle = throttle
	car.steer = steer
	car.boosting = boosting
	# Twin pulse cannons with a heat meter.
	if fire and game.clock >= fire_ready and game.clock >= overheated_until:
		_fire(car)
		fire_ready = game.clock + CANNON_RATE
		heat += CANNON_HEAT
		if heat >= 100.0:
			overheated_until = game.clock + 2.2
			game.notice = "Kanone überhitzt · kühlt ab"
	elif not fire: heat = maxf(0.0, heat - CANNON_COOL * delta)
	if game.clock < overheated_until: heat = maxf(0.0, heat - CANNON_COOL * .5 * delta)
	# The driver sits in the seat and leans with the car; the camera chases from behind.
	var model: Node3D = car.model
	var seat: Dictionary = car.seat
	var hips: Vector3 = model.global_transform * (seat.position as Vector3)
	game.player.position = hips - model.global_basis.y.normalized() * .95 * float(seat.scale)
	game.player.velocity = Vector3.ZERO
	if is_instance_valid(game.visual):
		game.visual.position = Vector3.ZERO
		# The driver leans a little further into the turn than the hull.
		game.visual.rotation = Vector3(-float(car.pitch), float(car.yaw) + float(car.lead), float(car.roll) * 1.3)
		game._play_animation(game.visual, "Idle")
	game.camera_rig.position = body.position + Vector3(0, 1.7, 0)
	# The chase camera swings back behind the car unless the player just looked around.
	if game.clock - float(game.looked_at) > LOOK_HOLD:
		# ... looking a little into the turn.
		game.camera_rig.rotation.y = lerp_angle(game.camera_rig.rotation.y, float(car.yaw) + PI - steer * ratio * .2, minf(1.0, delta * 4.0))
		game.camera_pitch.rotation.x = lerpf(game.camera_pitch.rotation.x, -.2, minf(1.0, delta * 3.0))
	game.camera_arm.spring_length = lerpf(game.camera_arm.spring_length, 6.8 + ratio * 2.2, minf(1.0, delta * 3.0))
	game.camera.fov = lerpf(game.camera.fov, game.base_fov() + ratio * 8.0 + (12.0 if boosting else 0.0), minf(1.0, delta * 4.0))

## Fires one cannon (left and right alternate), auto-aimed at the closest enemy in a narrow cone ahead.
func _fire(car: Dictionary) -> void:
	var body: CharacterBody3D = car.body
	var forward := Vector3(sin(float(car.yaw)), 0, cos(float(car.yaw)))
	var lateral := Vector3(cos(float(car.yaw)), 0, -sin(float(car.yaw)))
	car.gun_side = -float(car.gun_side)
	var from := body.position + forward * float(car.data.length) * .5 + lateral * float(car.built.width) * .34 * float(car.gun_side) + Vector3.UP * float(car.built.height) * .45
	var direction := aim(from, forward)
	spawn_bolt(from, direction, Color(str(car.data.get("glow", "#4ff3ff"))))

## The closest living enemy in a narrow cone ahead of `from`, as an aim direction; `forward` otherwise.
func aim(from: Vector3, forward: Vector3, reach: float = CANNON_RANGE) -> Vector3:
	var direction := forward
	var best := reach
	for target in game.patrols + game.enemies:
		if float(target.health) <= 0 or not is_instance_valid(target.get("body")): continue
		var to: Vector3 = (target.body as Node3D).position + Vector3.UP - from
		if to.length() < best and to.normalized().dot(forward.normalized()) > CANNON_CONE:
			best = to.length()
			direction = to.normalized()
	return direction

## A pulse bolt from any vehicle or aircraft; it flies, hits the first enemy on its path and fades.
func spawn_bolt(from: Vector3, direction: Vector3, color: Color, damage_factor: float = 1.0) -> void:
	if not is_instance_valid(game.world_root): return
	var root: Node3D = game.fx._root(from)
	var beam := BoxMesh.new()
	beam.size = Vector3(.09, .09, 1.4)
	game.fx._mesh(root, beam, game.fx._material(color, 0.0, 8.0))
	root.basis = Basis.looking_at(direction, Vector3.UP)
	bolts.append({"node": root, "dir": direction, "until": game.clock + CANNON_RANGE / CANNON_SPEED, "color": color, "factor": damage_factor})

func _update_bolts(delta: float) -> void:
	var damage := CANNON_DAMAGE * Rules.damage_scale(game._player_level())
	for bolt in bolts.duplicate():
		var node: Node3D = bolt.node
		if not is_instance_valid(node):
			bolts.erase(bolt)
			continue
		var start := node.position
		var step: Vector3 = (bolt.dir as Vector3) * CANNON_SPEED * delta
		node.position += step
		var done: bool = game.clock >= float(bolt.until) or node.position.y < game._ground(node.position.x, node.position.z)
		for target in game.patrols + game.enemies:
			if done: break
			if float(target.health) <= 0 or not is_instance_valid(target.get("body")): continue
			var center: Vector3 = (target.body as Node3D).position + Vector3.UP
			var t := clampf((center - start).dot(step) / maxf(step.length_squared(), .0001), 0.0, 1.0)
			if (start + step * t).distance_to(center) < (1.6 if target.get("boss", false) else 1.1):
				game._grant_xp(game.combat.hit_enemy(target, damage * float(bolt.get("factor", 1.0)), 0.0, .6, false))
				done = true
		if done:
			game.fx.sparks(node.position, bolt.color, false)
			node.queue_free()
			bolts.erase(bolt)

## Calls the last car driven (or the nearest parked one) to the traveler from anywhere in the region.
func summon() -> bool:
	if driving() or game.aircraft.flying() or (game.riding != null and game.riding.riding()) or game.dungeons.inside(): return false
	var car := last_car if not last_car.is_empty() and is_instance_valid(last_car.get("body")) else {}
	var waiting: bool = not car.is_empty() and not bool(car.arriving) and (car.body as Node3D).position.distance_to(game.player.position) < 14.0
	if game.clock < summon_ready and not waiting:
		game.notice = "Fahrzeugruf lädt · %d s" % int(ceil(summon_ready - game.clock))
		return false
	# Called again while the last car waits close by: the next model of the catalog answers instead.
	if waiting:
		var next: Dictionary = catalog[(catalog.find(car.data) + 1) % catalog.size()]
		var keep: Vector3 = (car.body as Node3D).position
		(car.body as Node).queue_free()
		cars.erase(car)
		_spawn(next, Vector3(keep.x, _surface(keep.x, keep.z), keep.z), float(car.yaw))
		car = cars[-1]
		summon_ready = 0.0
	if car.is_empty():
		var best := INF
		for other in cars:
			if not is_instance_valid(other.get("body")): continue
			var distance: float = (other.body as Node3D).position.distance_to(game.player.position)
			if distance < best:
				best = distance
				car = other
	if car.is_empty():
		game.notice = "In dieser Region steht kein Fahrzeug bereit."
		return false
	var biome := int(game.worlds[game.selected_world].biome)
	var yaw: float = game.visual.rotation.y if is_instance_valid(game.visual) else 0.0
	var spot := Vector3.INF
	for k in range(8):
		var offset := Vector3(5.0, 0, 0).rotated(Vector3.UP, yaw + PI * .5 * k * .5)
		var at: Vector3 = game.player.position + offset
		if _flat(biome, Vector2(at.x, at.z), 2.0):
			spot = at
			break
	if spot == Vector3.INF: spot = game.player.position + Vector3(5.0, 0, 0).rotated(Vector3.UP, yaw)
	var body: CharacterBody3D = car.body
	var forward := Vector3(sin(yaw), 0, cos(yaw))
	car.yaw = yaw
	body.rotation.y = yaw
	car.arrive_from = spot - forward * 14.0 + Vector3.UP * 24.0
	car.arrive_to = Vector3(spot.x, _surface(spot.x, spot.z) + float(car.data.get("hoverHeight", .55)), spot.z)
	car.arrive_at = game.clock
	car.arriving = true
	body.position = car.arrive_from
	last_car = car
	summon_ready = game.clock + SUMMON_COOLDOWN
	game.notice = "%s kommt angeflogen · E / Y einsteigen · J erneut: nächstes Modell (%d/%d)" % [car.data.name, catalog.find(car.data) + 1, catalog.size()]
	return true

# ---------------------------------------------------------------- presentation

func update(delta: float) -> void:
	_update_bolts(delta)
	for car in cars:
		if not is_instance_valid(car.get("body")): continue
		if bool(car.get("arriving", false)):
			var k := clampf((game.clock - float(car.arrive_at)) / 1.5, 0.0, 1.0)
			(car.body as Node3D).position = (car.arrive_from as Vector3).lerp(car.arrive_to, ease(k, -2.2))
			if k >= 1.0:
				car.arriving = false
				game.fx._shockwave(car.arrive_to, 3.2, Color(str(car.data.get("glow", "#4ff3ff"))), .5, .2, false)
		var active: bool = not current.is_empty() and is_same(car, current)
		var throttle: float = maxf(0.0, float(car.throttle)) if active else 0.0
		var boost := 1.0 if active and car.boosting else 0.0
		var lights: ShaderMaterial = car.built.lights
		lights.set_shader_parameter("thrust", clampf(.12 + throttle * .5 + boost * .5, 0.0, 1.0))
		lights.set_shader_parameter("energy", 1.0 if active else .55)
		lights.set_shader_parameter("tail_energy", 1.4 if car.braking and active else .6)
		lights.set_shader_parameter("head_energy", 1.2 if active else .45)
		var steer := float(car.steer) if active else 0.0
		for plume in car.built.plumes:
			var stretch := .25 + throttle * 1.1 + boost * 1.6 if active else .12
			# The outer thrusters push harder in a turn (+X is the car's left).
			stretch *= 1.0 + .45 * steer * signf((plume as Node3D).position.x)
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

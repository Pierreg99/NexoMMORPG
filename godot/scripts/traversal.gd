extends RefCounted
## Traversal powers called from the player physics:
## - coyote jump, double jump (second press in the air), air dash (dodge in the air), glide (hold jump
##   while falling) and the Nexus Wings flight mode, with wind trails and small bursts,
## - Enterhaken (B, or Y in the air): a hook shot along the view onto terrain, rock or trunk up to 48 m
##   away; the rope pulls the traveler there, jump lets go with the momentum,
## - Klettern: pushing into a wall or a slope too steep to walk climbs it while stamina lasts and
##   mantles over the top,
## - Rutschen: sprinting down a steep slope (or Z on any downhill) slides along the fall line,
##   speeding up with the gradient; jump leaps out of the slide with its speed.
## `physics` only adjusts the velocity the game computed; ground movement, dodge and the ground jump
## stay in game.gd. `apply_pose` leans/flips the avatar.

const Data = preload("res://scripts/superpower_data.gd")
const PowerFX = preload("res://scripts/power_fx.gd")
const FxShader = preload("res://shaders/power_fx.gdshader")
const GROUND_JUMP := 6.0
const TRAIL := Color("#bff8ff")

var game: Node3D
var tuning: Dictionary
var air_jumps := 1
var jumps_used := 0
var dash_used := false
var grounded_at := -100.0
var airborne_since := -100.0
var left_by_jump := false
var gliding := false
var dash_until := -100.0
var dash_dir := Vector3.FORWARD
var flight_until := -100.0
var flight_started := -100.0
var flight_total := 0.0
var planar := Vector2.ZERO
var vertical := 0.0
var flip_at := -100.0
var lean := 0.0
var lean_avatar := true
var hints := {"air": 0.0, "glide": 0.0, "fly": 0.0, "dash": 0.0, "flip": 0.0, "climb": 0.0, "slide": 0.0}
const GRAPPLE_RANGE := 48.0
const GRAPPLE_SPEED := 26.0
const CLIMB_SPEED := 3.2
const CLIMB_STAMINA := 14.0
const SLIDE_TOP := 20.0
var grapple_at := Vector3.INF
var grapple_until := -100.0
var grapple_ready := 0.0
var rope: MeshInstance3D
var climbing := false
var sliding := false
var slide_velocity := Vector2.ZERO
var world: Node3D
var trails: Array = []
var bursts: Array = []

func _init(owner: Node3D) -> void:
	game = owner
	tuning = Data.load_data().traversal

# ---------------------------------------------------------------- flight API (Nexus Wings)

func start_flight(seconds: float) -> void:
	flight_started = game.clock
	flight_until = game.clock + seconds
	flight_total = seconds
	jumps_used = 0
	dash_used = false
	gliding = false

func stop_flight() -> void:
	flight_until = minf(flight_until, game.clock)

func flying() -> bool:
	return game.clock < flight_until

func flight_left() -> float:
	return maxf(0.0, flight_until - float(game.clock))

func is_gliding() -> bool:
	return gliding

## Blend weights for the pose layer: air, glide, fly, dash, flip (all 0..1).
func airborne_pose() -> Dictionary:
	return hints

func reset() -> void:
	release_grapple()
	climbing = false
	sliding = false
	for entry in bursts:
		if is_instance_valid(entry.node): entry.node.queue_free()
	bursts.clear()
	for trail in trails:
		if is_instance_valid(trail): trail.queue_free()
	trails.clear()
	world = null

# ---------------------------------------------------------------- Enterhaken

func grappling() -> bool:
	return grapple_at != Vector3.INF and float(game.clock) < grapple_until

## Fires the hook along the view. Hits terrain (collision windows), boulders and trunks; returns false
## (with a note) when nothing is in reach or the hook is still reeling in.
func grapple() -> bool:
	if game.clock < grapple_ready or grappling() or flying() or float(game.health) <= 0: return false
	if game.vehicles.driving() or game.aircraft.flying() or (game.riding != null and game.riding.riding()): return false
	var eye: Vector3 = game.camera.global_position
	var view: Vector3 = -game.camera.global_basis.z
	# Start past the traveler so nothing between camera and body catches the hook.
	var from: Vector3 = eye + view * (game.camera.global_position.distance_to(game.player.position + Vector3.UP * 1.4) + .5)
	var query := PhysicsRayQueryParameters3D.create(from, from + view * GRAPPLE_RANGE)
	query.exclude = [game.player.get_rid()]
	query.collision_mask = 1 | 8
	var hit: Dictionary = game.player.get_world_3d().direct_space_state.intersect_ray(query)
	var point := Vector3.INF
	if not hit.is_empty(): point = hit.position
	else:
		# Beyond the collision windows: march the ray against the heightfield.
		for k in range(1, 49):
			var p: Vector3 = from + view * float(k)
			if p.y <= game._ground(p.x, p.z):
				point = p
				break
	if point == Vector3.INF or point.distance_to(game.player.position) > GRAPPLE_RANGE + 2.0 or point.distance_to(game.player.position) < 3.0:
		game.notice = "Enterhaken · kein Halt in Reichweite (48 m)"
		grapple_ready = game.clock + .3
		return false
	grapple_at = point
	grapple_until = game.clock + 2.8
	grapple_ready = game.clock + 1.2
	sliding = false
	climbing = false
	_burst(point, Color("#ffd27a"), 1.0)
	return true

func release_grapple() -> void:
	grapple_at = Vector3.INF
	if is_instance_valid(rope): rope.visible = false

func _rope() -> void:
	if not grappling():
		if is_instance_valid(rope): rope.visible = false
		return
	if not is_instance_valid(rope):
		rope = MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = .025
		mesh.bottom_radius = .025
		mesh.height = 1.0
		mesh.radial_segments = 6
		rope.mesh = mesh
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("#ffd27a")
		material.emission_enabled = true
		material.emission = Color("#ffb347")
		material.emission_energy_multiplier = 1.2
		rope.material_override = material
		rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		game.world_root.add_child(rope)
	rope.visible = true
	var hand: Vector3 = game.player.position + Vector3.UP * 1.35
	var span := grapple_at - hand
	if span.length() < .05: return
	var up := span.normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < .9 else Vector3.RIGHT).normalized()
	rope.global_transform = Transform3D(Basis(side, up * span.length(), side.cross(up)), hand + span * .5)

# ---------------------------------------------------------------- physics

## Input keys: move (world Vector3), jump_pressed, jump_held, dodge_pressed, sprint, descend (optional).
func physics(delta: float, velocity: Vector3, on_floor: bool, input: Dictionary) -> Vector3:
	if game.world_root != world:
		reset()
		world = game.world_root
	var now: float = game.clock
	var move: Vector3 = input.get("move", Vector3.ZERO)
	move.y = 0
	var jump_pressed: bool = input.get("jump_pressed", false)
	var jump_held: bool = input.get("jump_held", false)
	var dodge_pressed: bool = input.get("dodge_pressed", false)
	var sprint: bool = input.get("sprint", false)
	var descend: bool = input.get("descend", false)
	if float(game.health) <= 0: stop_flight()
	var facing: Vector3 = game.visual.global_basis.z if is_instance_valid(game.visual) else Vector3.FORWARD
	facing.y = 0
	facing = facing.normalized()
	var heading := move.normalized() if move.length_squared() > .01 else facing
	var dashing := false
	if game.world_root != null and is_instance_valid(rope) and rope.get_parent() != game.world_root: rope = null
	if grappling():
		var to: Vector3 = grapple_at - (game.player.position + Vector3.UP * .9)
		if jump_pressed or to.length() < 2.0:
			# Let go with the momentum (a hop when jumping off the rope).
			release_grapple()
			if jump_pressed: velocity.y = maxf(velocity.y, GROUND_JUMP)
			elif to.length() < 2.0: velocity = velocity * .35 + Vector3.UP * 3.0
			jumps_used = 0
			dash_used = false
		else:
			velocity = velocity.move_toward(to.normalized() * GRAPPLE_SPEED, 70.0 * delta)
		_rope()
		hints.air = move_toward(float(hints.air), 1.0, delta * 6)
		_update_effects(delta, true)
		return velocity
	_rope()
	# Klettern: pushing into a wall or a slope too steep to walk.
	var was_climbing := climbing
	climbing = false
	if not flying() and game.player.is_on_wall() and move.length_squared() > .01 and game.combat.stamina > 0:
		var wall: Vector3 = game.player.get_wall_normal()
		var into := -Vector3(wall.x, 0, wall.z).normalized()
		if move.normalized().dot(into) > .5 and wall.y < .7:
			climbing = true
			var along := move - into * move.dot(into)
			velocity = into * 1.2 + along * 1.4 + Vector3.UP * CLIMB_SPEED * (1.25 if sprint else 1.0)
			game.combat.stamina = maxf(0.0, game.combat.stamina - CLIMB_STAMINA * (1.5 if sprint else 1.0) * delta)
			game.combat.stamina_spent_at = now
			gliding = false
			jumps_used = 0
	if was_climbing and not climbing and not on_floor and move.length_squared() > .01:
		# Over the top: mantle onto the ledge.
		velocity = move.normalized() * 3.0 + Vector3.UP * 4.5
	if climbing:
		hints.climb = move_toward(float(hints.climb), 1.0, delta * 8)
		hints.slide = move_toward(float(hints.slide), 0.0, delta * 8)
		hints.air = move_toward(float(hints.air), 0.0, delta * 6)
		lean = lerpf(lean, 0.0, minf(1.0, delta * 7))
		return velocity
	if flying():
		if now - flight_started < .05:
			planar = Vector2(velocity.x, velocity.z)
			vertical = maxf(velocity.y, 5.0)
			_burst(game.player.position, Color("#4ff3ff"), 2.4)
		var speed := float(tuning.flightSpeed) * (1.4 if sprint else 1.0)
		planar = planar.move_toward(Vector2(move.x, move.z) * speed, (14.0 if move.length_squared() > .01 else 9.0) * delta)
		var climb := (1.0 if jump_held else 0.0) - (1.0 if descend else 0.0)
		var target := climb * float(tuning.flightClimb)
		if climb == 0.0 and not game.reduced_motion: target = sin(now * 2.4) * .35
		var height: float = game.player.position.y - game._ground(game.player.position.x, game.player.position.z)
		if height > float(tuning.flightCeiling): target = minf(target, -1.0)
		vertical = move_toward(vertical, target, 14.0 * delta)
		if on_floor and vertical < 0: vertical = 0.0
		if dodge_pressed:
			planar += Vector2(heading.x, heading.z) * float(tuning.airDash) * .8
			planar = planar.limit_length(float(tuning.flightSpeed) * 2.0)
			_burst(game.player.position + Vector3.UP, Color("#4ff3ff"), 1.6)
		velocity = Vector3(planar.x, vertical, planar.y)
		gliding = false
	elif on_floor:
		grounded_at = now
		jumps_used = 0
		dash_used = false
		gliding = false
		left_by_jump = jump_pressed or velocity.y > 1.0
		velocity = _slide(delta, velocity, move, sprint, descend, jump_pressed)
	else:
		if airborne_since < grounded_at: airborne_since = now
		if jump_pressed and not left_by_jump and jumps_used == 0 and now - grounded_at <= float(tuning.coyoteTime):
			# Coyote jump: walked off a ledge and pressed jump right after.
			velocity.y = GROUND_JUMP
			left_by_jump = true
		elif jump_pressed and jumps_used < air_jumps:
			jumps_used += 1
			velocity.y = float(tuning.doubleJump)
			gliding = false
			flip_at = now
			if move.length_squared() > .01:
				var carry := maxf(Vector2(velocity.x, velocity.z).length(), 4.2)
				velocity.x = heading.x * carry
				velocity.z = heading.z * carry
			_burst(game.player.position, Color("#9fe8ff"), 1.4)
		if dodge_pressed and not dash_used:
			dash_used = true
			dash_dir = heading
			dash_until = now + float(tuning.airDashTime)
			# Keep the rest of the combat dodge flowing the same way.
			if game.combat != null: game.combat.dodge_dir = dash_dir
			_burst(game.player.position + Vector3.UP * .9, Color("#d6a8ff"), 1.2)
		if now < dash_until:
			dashing = true
			velocity.x = dash_dir.x * float(tuning.airDash)
			velocity.z = dash_dir.z * float(tuning.airDash)
			velocity.y = .3
			gliding = false
		elif jump_held and velocity.y < 0 and now - airborne_since > .12:
			if not gliding:
				gliding = true
				planar = Vector2(velocity.x, velocity.z)
				vertical = velocity.y
			var target := Vector2(heading.x, heading.z) * float(tuning.glideSpeed) * (1.15 if sprint else 1.0)
			planar = planar.move_toward(target, 9.0 * delta)
			vertical = move_toward(vertical, -float(tuning.glideFall), 30.0 * delta)
			velocity = Vector3(planar.x, vertical, planar.y)
		else:
			gliding = false
	if not on_floor and sliding and now - grounded_at > .25: sliding = false
	hints.climb = move_toward(float(hints.climb), 0.0, delta * 8)
	hints.slide = move_toward(float(hints.slide), 1.0 if sliding else 0.0, delta * 8)
	var air := 0.0 if on_floor and not flying() else 1.0
	hints.air = move_toward(float(hints.air), air, delta * 6)
	hints.glide = move_toward(float(hints.glide), 1.0 if gliding else 0.0, delta * 5)
	hints.fly = move_toward(float(hints.fly), 1.0 if flying() else 0.0, delta * 4)
	hints.dash = 1.0 if dashing else move_toward(float(hints.dash), 0.0, delta * 6)
	hints.flip = clampf((now - flip_at) / .42, 0, 1) if now - flip_at < .42 else 0.0
	var target_lean := 0.0
	if gliding: target_lean = .55
	elif flying(): target_lean = clampf(planar.length() / float(tuning.flightSpeed), 0, 1) * .6
	elif dashing: target_lean = .35
	lean = lerpf(lean, target_lean, minf(1.0, delta * 7))
	_update_effects(delta, gliding or flying() or dashing)
	return velocity

## Rutschen along the fall line of the heightfield; returns the velocity (unchanged when not sliding).
func _slide(delta: float, velocity: Vector3, move: Vector3, sprint: bool, descend: bool, jump_pressed: bool) -> Vector3:
	var p: Vector3 = game.player.position
	var gradient := Vector2(game._ground(p.x + .5, p.z) - game._ground(p.x - .5, p.z), game._ground(p.x, p.z + .5) - game._ground(p.x, p.z - .5))
	var steepness := gradient.length()
	var downhill := -gradient.normalized() if steepness > .001 else Vector2.ZERO
	var heading := Vector2(move.x, move.z)
	if not sliding:
		var along := heading.normalized().dot(downhill) if heading.length_squared() > .01 else 0.0
		if along > .5 and ((sprint and steepness > .3) or (descend and steepness > .1)):
			sliding = true
			slide_velocity = Vector2(velocity.x, velocity.z)
			_burst(p, Color("#e8dcc0"), .9)
		else: return velocity
	if jump_pressed:
		# Leap out of the slide and keep its speed.
		sliding = false
		return Vector3(slide_velocity.x, GROUND_JUMP * 1.15, slide_velocity.y)
	var accel := 9.8 * steepness / sqrt(1.0 + steepness * steepness)
	slide_velocity += downhill * accel * delta
	slide_velocity = slide_velocity.move_toward(Vector2.ZERO, 1.6 * delta)
	if heading.length_squared() > .01: slide_velocity = slide_velocity.rotated(clampf(slide_velocity.angle_to(heading), -1.2 * delta, 1.2 * delta))
	slide_velocity = slide_velocity.limit_length(SLIDE_TOP)
	if slide_velocity.length() < 2.5 or (steepness < .05 and not descend):
		sliding = false
		return velocity
	return Vector3(slide_velocity.x, minf(velocity.y, -2.0), slide_velocity.y)

## Avatar lean (glide/flight) and the double-jump flip. Call after `combat.update_pose(pose, delta)`.
func apply_pose() -> void:
	if not lean_avatar or not is_instance_valid(game.visual): return
	var visual: Node3D = game.visual
	var angle := lean
	if float(hints.flip) > 0 and not game.reduced_motion: angle += TAU * ease(float(hints.flip), -1.6)
	if absf(angle) < .001 and absf(visual.rotation.x) < .001: return
	visual.rotation.x = angle
	# Rotate about the hips (1 m) instead of the feet.
	var offset := Basis(Vector3.UP, visual.rotation.y) * Vector3(0, 1.0 - cos(angle), -sin(angle))
	visual.position.x = offset.x
	visual.position.z = offset.z
	visual.position.y += offset.y

# ---------------------------------------------------------------- effects

func _density() -> float:
	return [.4, .75, 1.0][clampi(int(game.quality), 0, 2)]

func _trail(side: float) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.amount = maxi(8, int(36 * _density()))
	particles.lifetime = .45
	particles.local_coords = false
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = .05
	particles.spread = 8
	particles.initial_velocity_min = 0.0
	particles.initial_velocity_max = .3
	particles.gravity = Vector3.ZERO
	particles.scale_amount_min = .5
	particles.scale_amount_max = .9
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, .1))
	particles.scale_amount_curve = curve
	var ramp := Gradient.new()
	ramp.set_color(0, Color(TRAIL, .9))
	ramp.set_color(1, Color(TRAIL, 0))
	particles.color_ramp = ramp
	var quad := QuadMesh.new()
	quad.size = Vector2(.16, .16)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = PowerFX._soft_dot()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	particles.mesh = quad
	particles.material_override = material
	particles.emitting = false
	game.player.add_child(particles)
	particles.position = Vector3(side * .55, 1.2, 0)
	return particles

func _update_effects(delta: float, streaming: bool) -> void:
	if trails.is_empty() and streaming and is_instance_valid(game.player):
		trails = [_trail(1.0), _trail(-1.0)]
	if not trails.is_empty() and is_instance_valid(game.visual):
		var side: Vector3 = game.visual.global_basis.x
		for i in range(trails.size()):
			var trail: CPUParticles3D = trails[i]
			if not is_instance_valid(trail): continue
			trail.emitting = streaming
			trail.global_position = game.player.global_position + Vector3.UP * 1.2 + side * (.55 if i == 0 else -.55)
	for entry in bursts.duplicate():
		entry.age += delta
		var t: float = entry.age / .5
		if not is_instance_valid(entry.node) or t >= 1.0:
			if is_instance_valid(entry.node): entry.node.queue_free()
			bursts.erase(entry)
			continue
		entry.node.scale = Vector3(1, 1.6, 1) * lerpf(.3, float(entry.radius), ease(t, .35))
		(entry.material as ShaderMaterial).set_shader_parameter("fade", 1.0 - t)

## Expanding energy ring (double jump, dash, take-off).
func _burst(at: Vector3, color: Color, radius: float) -> void:
	if not is_instance_valid(game.world_root): return
	var torus := TorusMesh.new()
	torus.inner_radius = .88
	torus.outer_radius = 1.0
	torus.rings = 32
	torus.ring_segments = 4
	var material := ShaderMaterial.new()
	material.shader = FxShader
	material.set_shader_parameter("tint", color)
	var node := MeshInstance3D.new()
	node.mesh = torus
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.world_root.add_child(node)
	node.position = at + Vector3.UP * .1
	bursts.append({"node": node, "material": material, "age": 0.0, "radius": radius})

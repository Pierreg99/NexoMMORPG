extends RefCounted
## Overdrive set pieces in the power_fx style (additive energy meshes and soft-dot CPU particles,
## GL Compatibility and mobile safe): the Gravity Well singularity and slam, the Chrono Stasis time
## bubble and frozen shells, the Orbital Lance telegraph and impact, and the Nexus Wings. Purely
## visual; ultimates.gd applies the rules. Particle counts follow the graphics profile.

const FxShader = preload("res://shaders/power_fx.gdshader")
const PowerFX = preload("res://scripts/power_fx.gd")

var game: Node3D
var effects: Array = []

func _init(owner: Node3D) -> void:
	game = owner

func reset() -> void:
	for entry in effects:
		if is_instance_valid(entry.node): entry.node.queue_free()
	effects.clear()

func _density() -> float:
	return [.4, .75, 1.0][clampi(int(game.quality), 0, 2)]

func _motion() -> float:
	return .3 if game.reduced_motion else 1.0

func _material(color: Color, bands: float = 0.0, speed: float = 4.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = FxShader
	material.set_shader_parameter("tint", color)
	material.set_shader_parameter("bands", bands)
	material.set_shader_parameter("speed", speed * _motion())
	return material

func _root(at: Vector3, parent: Node3D = null) -> Node3D:
	var root := Node3D.new()
	(parent if parent != null else game.world_root).add_child(root)
	root.position = at
	return root

func _mesh(parent: Node3D, mesh: Mesh, material: Material, at: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = at
	parent.add_child(node)
	return node

func _sphere(radius: float, segments: int = 20) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2
	mesh.radial_segments = segments
	mesh.rings = segments / 2
	return mesh

func _torus(thickness: float, rings: int = 48) -> TorusMesh:
	var mesh := TorusMesh.new()
	mesh.inner_radius = 1.0 - thickness
	mesh.outer_radius = 1.0
	mesh.rings = rings
	mesh.ring_segments = 5
	return mesh

func _cylinder(top: float, bottom: float, height: float, caps: bool = false) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 16
	mesh.rings = 1
	mesh.cap_top = caps
	mesh.cap_bottom = caps
	return mesh

func _particles(parent: Node3D, color: Color, amount: int, lifetime: float, velocity: Vector2, spread: float, gravity: Vector3,
		size: Vector2, emit_radius: float = .3, one_shot: bool = true, mesh: Mesh = null) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.amount = maxi(4, int(amount * _density()))
	particles.lifetime = lifetime
	particles.one_shot = one_shot
	particles.explosiveness = .85 if one_shot else 0.0
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = emit_radius
	particles.direction = Vector3.UP
	particles.spread = spread
	particles.initial_velocity_min = velocity.x
	particles.initial_velocity_max = velocity.y
	particles.gravity = gravity
	particles.damping_min = 1.0
	particles.damping_max = 2.5
	particles.scale_amount_min = size.x
	particles.scale_amount_max = size.y
	var ramp := Gradient.new()
	ramp.set_color(0, Color(color.lightened(.35), 1))
	ramp.set_color(1, Color(color.darkened(.3), 0))
	particles.color_ramp = ramp
	if mesh == null:
		var quad := QuadMesh.new()
		quad.size = Vector2(.22, .22)
		mesh = quad
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES if mesh is QuadMesh else BaseMaterial3D.BILLBOARD_DISABLED
	material.vertex_color_use_as_albedo = true
	if mesh is QuadMesh: material.albedo_texture = PowerFX._soft_dot()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	particles.mesh = mesh
	particles.material_override = material
	parent.add_child(particles)
	particles.emitting = true
	return particles

func _light(parent: Node3D, color: Color, energy: float, reach: float) -> OmniLight3D:
	if int(game.quality) == 0: return null
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.shadow_enabled = false
	parent.add_child(light)
	return light

## Registers a timed effect; `step(node, t)` runs with t in 0..1. Setting meta "done" ends it early.
func _add(node: Node3D, life: float, step: Callable) -> void:
	effects.append({"node": node, "age": 0.0, "life": life, "step": step})

func update(delta: float) -> void:
	for entry in effects.duplicate():
		if not is_instance_valid(entry.node):
			effects.erase(entry)
			continue
		entry.age += delta
		var t: float = entry.age / entry.life
		if t >= 1.0 or entry.node.has_meta("done"):
			entry.node.queue_free()
			effects.erase(entry)
			continue
		entry.step.call(entry.node, t)

func _shake(amount: float) -> void:
	if game.reduced_motion or game.combat == null: return
	game.combat.shake = maxf(float(game.combat.shake), amount)

func _shockwave(at: Vector3, radius: float, color: Color, life: float, thickness: float = .14) -> void:
	var root := _root(at + Vector3.UP * .15)
	var material := _material(color)
	_mesh(root, _torus(thickness), material)
	_add(root, life, func(node: Node3D, t: float) -> void:
		node.scale = Vector3(1, 2.5, 1) * lerpf(.3, radius, ease(t, .35))
		material.set_shader_parameter("fade", 1.0 - t))

func _flash(at: Vector3, radius: float, color: Color, life: float) -> void:
	var root := _root(at)
	var material := _material(color, .4, 12.0)
	var ball := _mesh(root, _sphere(1.0, 18), material)
	_add(root, life, func(_node: Node3D, t: float) -> void:
		ball.scale = Vector3.ONE * lerpf(.3, radius, ease(t, .25))
		material.set_shader_parameter("fade", (1.0 - t) * (1.0 - t)))

## Orients a unit-height cylinder between two points.
static func _span(node: Node3D, from: Vector3, to: Vector3, width: float) -> void:
	var dir := to - from
	var length := dir.length()
	if length < .01:
		node.visible = false
		return
	var y := dir / length
	var x := y.cross(Vector3.FORWARD if absf(y.z) < .9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	node.global_transform = Transform3D(Basis(x * width, y * length, z * width), (from + to) * .5)
	node.visible = true

# ---------------------------------------------------------------- Gravity Well

## Singularity at `at`. `state.captured` (enemy dictionaries) is read live for the tethers.
func gravity_well(at: Vector3, radius: float, duration: float, color: Color, state: Dictionary) -> void:
	var root := _root(at)
	var core := _mesh(root, _sphere(.55), _black())
	var horizon_material := _material(color.lightened(.25), 0.0)
	var horizon := _mesh(root, _sphere(.55), horizon_material)
	var photon_material := _material(Color(1, .92, 1), 0.0)
	var photon := _mesh(root, _torus(.12), photon_material)
	photon.scale = Vector3.ONE * .78
	var disc_material := _material(color, 1.0, 14.0)
	var disc := _mesh(root, _torus(.62, 56), disc_material)
	disc.rotation = Vector3(.35, 0, .2)
	var halo_material := _material(color.darkened(.1), 1.0, 8.0)
	var halo := _mesh(root, _torus(.25, 56), halo_material)
	halo.rotation = Vector3(-.25, 0, -.3)
	var dust := _particles(root, color.lightened(.4), 80, .9, Vector2(0, .4), 10, Vector3.ZERO, Vector2(.5, 1.0), radius, false)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	dust.emission_ring_axis = Vector3.UP
	dust.emission_ring_radius = radius
	dust.emission_ring_inner_radius = radius * .7
	dust.emission_ring_height = 2.5
	dust.radial_accel_min = -18.0
	dust.radial_accel_max = -12.0
	dust.tangential_accel_min = 8.0
	dust.tangential_accel_max = 12.0
	var ground: float = game._ground(at.x, at.z)
	var floor_material := _material(color, 1.0, -10.0)
	var floor_ring := _mesh(root, _torus(.5, 64), floor_material, Vector3(0, ground - at.y + .12, 0))
	var tether_material := _material(color.lightened(.4), 1.0, 20.0)
	var tether_mesh := _cylinder(1.0, 1.0, 1.0)
	var tethers: Array = []
	for i in range(8):
		var tether := _mesh(root, tether_mesh, tether_material)
		tether.visible = false
		tethers.append(tether)
	var light := _light(root, color, 3.0, radius * 1.4)
	var spin := _motion()
	_add(root, duration, func(node: Node3D, t: float) -> void:
		var age := t * duration
		var grow := ease(clampf(age / .35, 0, 1), .4)
		var collapse := 1.0 - ease(clampf((t - .93) / .07, 0, 1), 2.0)
		var throb := 1.0 + sin(age * 11.0) * .06 * spin
		core.scale = Vector3.ONE * grow * collapse * throb * (1.0 + t * .4)
		horizon.scale = core.scale * 1.22
		horizon_material.set_shader_parameter("fade", grow * collapse)
		photon.scale = core.scale * .95
		photon.rotation = Vector3(age * 1.3, age * 5.0, 0) * spin
		disc.scale = Vector3(1, .05, 1) * radius * .38 * grow * collapse
		disc.rotation.y = -age * 6.0 * spin
		disc_material.set_shader_parameter("fade", grow * collapse)
		halo.scale = Vector3(1, .04, 1) * radius * .6 * grow * collapse
		halo.rotation.y = age * 3.0 * spin
		halo_material.set_shader_parameter("fade", grow * collapse * .6)
		floor_ring.scale = Vector3(1, 2, 1) * radius * (1.0 - fmod(age * .8, 1.0) * .85)
		floor_material.set_shader_parameter("fade", grow * collapse * .8)
		if light != null: light.light_energy = 3.0 * grow * collapse
		var captured: Array = state.get("captured", [])
		for i in range(tethers.size()):
			var tether: MeshInstance3D = tethers[i]
			if i >= captured.size() or not is_instance_valid(captured[i].get("body")) or float(captured[i].health) <= 0:
				tether.visible = false
				continue
			var body: Node3D = captured[i].body
			_span(tether, node.global_position, body.global_position + Vector3.UP * 1.0, .05 + .03 * sin(age * 30.0 + i))
		tether_material.set_shader_parameter("fade", grow * collapse * .8))

## The Gravity Well release: implosion flash, shockwaves, crystal spikes and debris.
func gravity_slam(at: Vector3, radius: float, color: Color) -> void:
	_flash(at + Vector3.UP * 1.0, radius * .55, color.lightened(.3), .45)
	_shockwave(at, radius * 1.15, color, .7, .2)
	_shockwave(at, radius * .7, Color.WHITE, .45, .1)
	var root := _root(at)
	_particles(root, color, 110, 1.2, Vector2(5, 11), 50, Vector3(0, -14, 0), Vector2(.7, 1.4), radius * .4)
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * .18
	_particles(root, Color("#5a4a7a"), 40, 1.4, Vector2(4, 9), 45, Vector3(0, -18, 0), Vector2(.6, 1.3), radius * .5, true, cube)
	var spike_material := _material(color.lightened(.2))
	var cone := _cylinder(0.0, .3, 2.2, true)
	var spikes: Array = []
	var random := RandomNumberGenerator.new()
	random.seed = int(at.x * 31 + at.z * 17)
	for i in range(10):
		var a := i * TAU / 10 + random.randf_range(-.25, .25)
		var r := random.randf_range(radius * .3, radius * .8)
		var ground: float = game._ground(at.x + cos(a) * r, at.z + sin(a) * r) - at.y
		var spike := _mesh(root, cone, spike_material, Vector3(cos(a) * r, ground, sin(a) * r))
		spike.rotation = Vector3(sin(a) * .35, random.randf() * TAU, -cos(a) * .35)
		spikes.append([spike, ground])
	_add(root, 1.4, func(_node: Node3D, t: float) -> void:
		var rise := ease(clampf(t / .12, 0, 1), .4) * (1.0 - ease(clampf((t - .6) / .4, 0, 1), 2.0))
		for piece in spikes: piece[0].position.y = float(piece[1]) + (rise - 1.0) * 1.1
		spike_material.set_shader_parameter("fade", 1.0 - clampf((t - .7) / .3, 0, 1)))
	_shake(.4)

func _black() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0, 0, 0)
	return material

# ---------------------------------------------------------------- Chrono Stasis

func chrono_bubble(at: Vector3, radius: float, duration: float, color: Color) -> void:
	var root := _root(at)
	var bubble_material := _material(color, .35, 2.0)
	var bubble := _mesh(root, _sphere(1.0, 32), bubble_material)
	var inner_material := _material(color.lightened(.4), 1.0, -3.0)
	var inner := _mesh(root, _sphere(1.0, 16), inner_material)
	var dial_material := _material(color.lightened(.2), 0.0)
	var dial := _mesh(root, _torus(.03, 72), dial_material, Vector3.UP * .15)
	var dial_inner := _mesh(root, _torus(.05, 48), dial_material, Vector3.UP * .15)
	var hand_material := _material(Color(.85, .95, 1), 0.0)
	var hand_mesh := BoxMesh.new()
	hand_mesh.size = Vector3(.08, .04, 1.0)
	var hands: Array = []
	for i in range(2):
		var pivot := Node3D.new()
		root.add_child(pivot)
		pivot.position = Vector3.UP * .2
		var hand := _mesh(pivot, hand_mesh, hand_material)
		var length := radius * (.75 if i == 0 else .5)
		hand.scale = Vector3(1, 1, length)
		hand.position.z = length * .5
		hands.append(pivot)
	var ticks: Array = []
	var tick_mesh := BoxMesh.new()
	tick_mesh.size = Vector3(.1, .05, .8)
	for i in range(12):
		var a := i * TAU / 12
		var tick := _mesh(root, tick_mesh, dial_material, Vector3(cos(a), 0, sin(a)) * radius * .9 + Vector3.UP * .15)
		tick.rotation.y = -a + PI / 2
		ticks.append(tick)
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * .1
	var shards := _particles(root, color.lightened(.5), 70, duration, Vector2(.05, .25), 180, Vector3.ZERO, Vector2(.6, 1.4), radius * .85, true, cube)
	shards.explosiveness = 1.0
	shards.position.y = 1.5
	shards.damping_min = .2
	shards.damping_max = .4
	var light := _light(root, color, 1.6, radius * 1.2)
	_shockwave(at, radius, color, .6)
	var spin := _motion()
	_add(root, duration, func(_node: Node3D, t: float) -> void:
		var age := t * duration
		var open := ease(clampf(age / .45, 0, 1), .35)
		var closing := clampf((t - .9) / .1, 0, 1)
		var warn: float = 1.0 if t < .8 or game.reduced_motion else .65 + .35 * (1.0 if fmod(age * 6.0, 1.0) >= .5 else 0.0)
		bubble.scale = Vector3(1, .75, 1) * radius * open * (1.0 + closing * .1)
		bubble.position.y = radius * .1
		bubble_material.set_shader_parameter("fade", .75 * warn * (1.0 - closing))
		inner.scale = Vector3(1, .7, 1) * radius * .96 * open
		inner.position.y = bubble.position.y
		inner.rotation.y = -age * .4 * spin
		inner_material.set_shader_parameter("fade", .12 * warn * (1.0 - closing))
		dial.scale = Vector3(1, 3, 1) * radius * open
		dial_inner.scale = Vector3(1, 3, 1) * radius * .62 * open
		dial_material.set_shader_parameter("fade", warn * (1.0 - closing))
		hand_material.set_shader_parameter("fade", warn * (1.0 - closing))
		# Clock hands run backward, the minute hand fast, the hour hand slow.
		hands[0].rotation.y = age * 2.6 * spin
		hands[1].rotation.y = age * .5 * spin
		for tick in ticks: tick.scale = Vector3.ONE * open
		if light != null: light.light_energy = 1.6 * open * (1.0 - closing))

## Frozen crystal shell on one enemy, parented to its body.
func chrono_shell(body: Node3D, height: float, life: float, color: Color) -> void:
	if not is_instance_valid(body): return
	var root := _root(Vector3.ZERO, body)
	var shell_material := _material(color.lightened(.2), .6, 1.5)
	var shell := _mesh(root, _sphere(1.0, 12), shell_material, Vector3.UP * height * .5)
	shell.scale = Vector3(.8, height * .6, .8)
	var ring_material := _material(Color(.85, .95, 1))
	var ring := _mesh(root, _torus(.08, 32), ring_material, Vector3.UP * height * .55)
	ring.scale = Vector3(.95, 2.0, .95)
	var spin := _motion()
	_add(root, life, func(_node: Node3D, t: float) -> void:
		var age := t * life
		var on := ease(clampf(age / .2, 0, 1), .5) * (1.0 - clampf((t - .9) / .1, 0, 1))
		shell_material.set_shader_parameter("fade", .7 * on)
		ring_material.set_shader_parameter("fade", on)
		ring.rotation = Vector3(.4, age * 1.2 * spin, 0))

## Time snaps back: the bubble shatters outward.
func chrono_break(at: Vector3, radius: float, color: Color) -> void:
	_flash(at + Vector3.UP, radius * .9, color, .35)
	_shockwave(at, radius * 1.1, color.lightened(.3), .55)
	var root := _root(at + Vector3.UP * 1.5)
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * .12
	_particles(root, color.lightened(.4), 90, .9, Vector2(6, 12), 180, Vector3(0, -6, 0), Vector2(.6, 1.3), radius * .6, true, cube)
	_add(root, 1.0, func(_node: Node3D, _t: float) -> void: pass)
	_shake(.2)

# ---------------------------------------------------------------- Orbital Lance

## Telegraph that follows `state.position` until the impact.
func lance_telegraph(state: Dictionary, delay: float, radius: float, color: Color) -> void:
	var root := _root(state.position)
	var ring_material := _material(color, 0.0)
	var outer := _mesh(root, _torus(.05, 64), ring_material, Vector3.UP * .2)
	var inner := _mesh(root, _torus(.08, 48), ring_material, Vector3.UP * .2)
	var bracket_mesh := BoxMesh.new()
	bracket_mesh.size = Vector3(.9, .05, .14)
	var brackets: Array = []
	for i in range(4):
		var pivot := Node3D.new()
		root.add_child(pivot)
		pivot.position.y = .2
		pivot.rotation.y = i * PI / 2
		brackets.append([pivot, _mesh(pivot, bracket_mesh, ring_material), i * PI / 2])
	var beam_material := _material(color.lightened(.3), 1.0, -20.0)
	var beam := _mesh(root, _cylinder(1.0, 1.0, 1.0), beam_material)
	var star := _mesh(root, _sphere(1.0, 10), _material(Color(1, .95, .85)), Vector3.UP * 60)
	var charge := _particles(root, color.lightened(.4), 50, .6, Vector2(0, .3), 10, Vector3.ZERO, Vector2(.5, .9), radius, false)
	charge.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	charge.emission_ring_axis = Vector3.UP
	charge.emission_ring_radius = radius * 1.2
	charge.emission_ring_inner_radius = radius
	charge.emission_ring_height = .3
	charge.radial_accel_min = -22.0
	charge.radial_accel_max = -16.0
	charge.position.y = .4
	var spin := _motion()
	_add(root, delay, func(node: Node3D, t: float) -> void:
		var at: Vector3 = state.position
		node.position = Vector3(at.x, game._ground(at.x, at.z), at.z)
		var age := t * delay
		outer.scale = Vector3(1, 3, 1) * radius * (1.25 - t * .25)
		inner.scale = Vector3(1, 3, 1) * radius * lerpf(.2, .45, t)
		for entry in brackets:
			entry[0].rotation.y = float(entry[2]) + age * 2.0 * spin
			entry[1].position.x = radius * lerpf(1.5, .85, ease(t, .5))
		ring_material.set_shader_parameter("fade", .5 + .5 * t)
		var width := lerpf(.04, .22, t * t) * (1.0 + .3 * sin(age * 40.0) * spin)
		beam.scale = Vector3(width, 70.0, width)
		beam.position.y = 35.0
		beam_material.set_shader_parameter("fade", .3 + .7 * t)
		star.scale = Vector3.ONE * (.4 + t * 1.2))

func lance_impact(at: Vector3, radius: float, color: Color) -> void:
	var root := _root(at)
	var outer_material := _material(color, 1.0, -30.0)
	var core_material := _material(Color(1, .97, .9), .5, -40.0)
	var outer := _mesh(root, _cylinder(1.0, 1.0, 1.0), outer_material)
	var core := _mesh(root, _cylinder(1.0, 1.0, 1.0), core_material)
	var light := _light(root, color, 8.0, radius * 3.0)
	if light != null: light.position.y = 2.0
	_add(root, .7, func(_node: Node3D, t: float) -> void:
		var width := ease(clampf(t / .08, 0, 1), .3) * (1.0 - ease(clampf((t - .35) / .65, 0, 1), 1.5))
		outer.scale = Vector3(radius * .4 * width, 90.0, radius * .4 * width)
		outer.position.y = 45.0
		core.scale = Vector3(radius * .15 * width, 90.0, radius * .15 * width)
		core.position.y = 45.0
		outer_material.set_shader_parameter("fade", width)
		core_material.set_shader_parameter("fade", width)
		if light != null: light.light_energy = 8.0 * (1.0 - t))
	_flash(at + Vector3.UP * .8, radius * 1.1, Color(1, .9, .7), .4)
	_shockwave(at, radius * 1.6, color, .6, .2)
	_shockwave(at, radius * 2.6, color.darkened(.2), .9, .08)
	var debris := _root(at)
	_particles(debris, Color("#ffcf7a"), 130, 1.4, Vector2(6, 14), 35, Vector3(0, -14, 0), Vector2(.6, 1.5), radius * .4)
	_particles(debris, Color("#ff7a3a"), 60, 2.0, Vector2(1, 3), 60, Vector3(0, 1.5, 0), Vector2(1.0, 2.0), radius * .8)
	# Scorched ring that keeps glowing for a moment.
	var scorch_material := _material(Color("#ff8a3a"), 1.0, 6.0)
	var scorch := _mesh(debris, _torus(.35, 64), scorch_material, Vector3.UP * .12)
	scorch.scale = Vector3(radius, 2.0, radius)
	_add(debris, 2.0, func(_node: Node3D, t: float) -> void:
		scorch_material.set_shader_parameter("fade", (1.0 - t) * .8))
	_shake(.5)

# ---------------------------------------------------------------- Nexus Wings

static var wing_mesh: ArrayMesh

## Fan of six tapered energy feathers along +X, swept back toward -Z.
static func _wing_mesh() -> ArrayMesh:
	if wing_mesh != null: return wing_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lengths := [1.2, 1.55, 1.8, 1.7, 1.4, 1.05]
	for i in range(lengths.size()):
		var angle := deg_to_rad(lerpf(38, -48, i / 5.0))
		var dir := Vector3(cos(angle), sin(angle), 0)
		var side := Vector3(-dir.y, dir.x, 0)
		var length: float = lengths[i]
		var steps := 4
		var rows: Array = []
		for k in range(steps + 1):
			var s := float(k) / steps
			var center := dir * (.12 + s * length) + Vector3(0, 0, -.35 * s * s)
			var half := .13 * pow(1.0 - s, .7) + .005
			rows.append([center - side * half, center + side * half, s])
		for k in range(steps):
			var a: Array = rows[k]
			var b: Array = rows[k + 1]
			var quad := [[a[0], Vector2(a[2], 0)], [a[1], Vector2(a[2], 1)], [b[1], Vector2(b[2], 1)], [b[0], Vector2(b[2], 0)]]
			for index in [0, 1, 2, 0, 2, 3]:
				st.set_uv(quad[index][1])
				st.set_normal(Vector3.BACK)
				st.add_vertex(quad[index][0])
	wing_mesh = st.commit()
	return wing_mesh

## Energy wings on the avatar; `traversal.flight_left()` drives the fold-in and the end warning.
func nexus_wings(color: Color, duration: float, traversal: RefCounted) -> void:
	if not is_instance_valid(game.visual): return
	var root := _root(Vector3(0, 1.32, -.18), game.visual)
	var material := _material(color, .8, -7.0)
	var edge_material := _material(Color(.9, 1, 1), 0.0)
	var wings: Array = []
	for mirror in [1.0, -1.0]:
		var pivot := Node3D.new()
		root.add_child(pivot)
		pivot.scale = Vector3(mirror, 1, 1)
		var wing := _mesh(pivot, _wing_mesh(), material)
		var glow := _mesh(wing, _wing_mesh(), edge_material)
		glow.scale = Vector3(1.03, 1.03, 1.0)
		var tip := _particles(wing, color.lightened(.4), 30, .6, Vector2(0, .4), 40, Vector3(0, -.5, 0), Vector2(.4, .8), .15, false)
		tip.position = Vector3(1.75, -.1, -.3)
		tip.local_coords = false
		wings.append(wing)
	var ground := _root(game.player.position)
	_particles(ground, color, 70, .9, Vector2(4, 9), 25, Vector3(0, -6, 0), Vector2(.6, 1.2), .6)
	_add(ground, 1.0, func(_node: Node3D, _t: float) -> void: pass)
	_shockwave(game.player.position, 3.2, color, .5)
	var life := duration + .8
	var spin := _motion()
	_add(root, life, func(node: Node3D, t: float) -> void:
		var age := t * life
		var left: float = traversal.flight_left() if traversal != null else maxf(0.0, duration - age)
		var unfold := ease(clampf(age / .35, 0, 1), .5)
		var fold := clampf(left / .4, 0, 1) if age > .5 else 1.0
		if left <= 0.0 and age > .5:
			if not node.has_meta("ending"): node.set_meta("ending", age)
			fold = 1.0 - clampf((age - float(node.get_meta("ending"))) / .4, 0, 1)
			if fold <= 0.0: node.set_meta("done", true)
		var open := unfold * fold
		var climb: float = game.player.velocity.y
		var speed := Vector2(game.player.velocity.x, game.player.velocity.z).length()
		var beat := sin(age * (6.0 + clampf(climb, 0, 6) * .8)) * (.35 if climb > .5 else .15) * spin
		var sweep := clampf(speed / 14.0, 0, 1) * .45
		for wing in wings:
			wing.scale = Vector3.ONE * maxf(.01, open)
			wing.rotation = Vector3(0, sweep + (1.0 - open) * .9, beat + (open - 1.0) * .8)
		var warn: float = 1.0 if left > 1.5 or game.reduced_motion else .55 + .45 * (1.0 if fmod(age * 7.0, 1.0) >= .5 else 0.0)
		material.set_shader_parameter("fade", open * warn)
		edge_material.set_shader_parameter("fade", open * warn * .5))

extends RefCounted
## Superpower effects: every ability mode gets its own short set piece of additive energy meshes and
## CPU particles (GL Compatibility and mobile safe), plus hit sparks. Purely visual: damage, roots,
## pulls and slows stay in the game rules. Particle counts follow the graphics profile.
## Blasts on the ground leave scorch marks that glow in their colour, then fade.

const FxShader = preload("res://shaders/power_fx.gdshader")

var game: Node3D
var effects: Array = []
var spawned := 0
var scorches: Array = []
static var soft_dot: Texture2D
static var scorch_mask: Texture2D
const MAX_SCORCHES := 24

## Round, soft-edged sprite for particles, generated once.
static func _soft_dot() -> Texture2D:
	if soft_dot == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1, 1, 1, 1))
		gradient.set_color(1, Color(1, 1, 1, 0))
		gradient.add_point(.35, Color(1, 1, 1, .8))
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(.5, .5)
		texture.fill_to = Vector2(1, .5)
		texture.width = 64
		texture.height = 64
		soft_dot = texture
	return soft_dot

func _init(owner: Node3D) -> void:
	game = owner

func reset() -> void:
	effects.clear()
	scorches.clear()

func _density() -> float:
	return [.4, .75, 1.0][clampi(int(game.quality), 0, 2)]

func _material(color: Color, bands: float = 0.0, speed: float = 4.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = FxShader
	material.set_shader_parameter("tint", color)
	material.set_shader_parameter("bands", bands)
	material.set_shader_parameter("speed", speed)
	return material

func _root(at: Vector3) -> Node3D:
	var root := Node3D.new()
	game.world_root.add_child(root)
	root.position = at
	spawned += 1
	return root

func _mesh(parent: Node3D, mesh: Mesh, material: Material, at: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = at
	parent.add_child(node)
	return node

## One-shot particle burst; `velocity` is a min/max speed, `ramp` fades color to transparent.
func _particles(parent: Node3D, color: Color, amount: int, lifetime: float, velocity: Vector2, spread: float, gravity: Vector3,
		size: Vector2, emit_radius: float = .3, mesh: Mesh = null) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.amount = maxi(4, int(amount * _density()))
	particles.lifetime = lifetime
	particles.one_shot = true
	particles.explosiveness = .85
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
	if mesh is QuadMesh: material.albedo_texture = _soft_dot()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	particles.mesh = mesh
	particles.material_override = material
	parent.add_child(particles)
	particles.emitting = true
	return particles

func _add(node: Node3D, life: float, step: Callable) -> void:
	effects.append({"node": node, "age": 0.0, "life": life, "step": step})

func update(delta: float) -> void:
	for entry in effects.duplicate():
		if not is_instance_valid(entry.node):
			effects.erase(entry)
			continue
		entry.age += delta
		var t: float = entry.age / entry.life
		if t >= 1.0:
			entry.node.queue_free()
			effects.erase(entry)
			continue
		entry.step.call(entry.node, t)

# ---------------------------------------------------------------- building blocks

func _shockwave(at: Vector3, radius: float, color: Color, life: float, thickness: float = .14, mark: bool = true) -> void:
	if mark and radius >= 2.0: scorch(at, radius * .8, color)
	var root := _root(at + Vector3.UP * .12)
	var torus := TorusMesh.new()
	torus.inner_radius = 1.0 - thickness
	torus.outer_radius = 1.0
	torus.rings = 48
	torus.ring_segments = 6
	var material := _material(color)
	_mesh(root, torus, material)
	_add(root, life, func(node: Node3D, t: float) -> void:
		node.scale = Vector3(1, 2.5, 1) * lerpf(.3, radius, ease(t, .35))
		material.set_shader_parameter("fade", 1.0 - t))

func _spikes(at: Vector3, radius: float, count: int, color: Color, life: float, height: float, seed_value: int, tilt: float = .25) -> void:
	var root := _root(at)
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = .22
	cone.height = height
	cone.radial_segments = 5
	cone.rings = 1
	var material := _material(color)
	var pieces: Array = []
	for i in range(count):
		var a := i * TAU / count + random.randf_range(-.3, .3)
		var r := random.randf_range(radius * .35, radius * .85)
		var x := cos(a) * r
		var z := sin(a) * r
		var ground: float = game._ground(at.x + x, at.z + z) - at.y
		var spike := _mesh(root, cone, material, Vector3(x, ground, z))
		spike.rotation = Vector3(sin(a) * tilt, random.randf() * TAU, -cos(a) * tilt)
		pieces.append([spike, ground])
	_add(root, life, func(node: Node3D, t: float) -> void:
		# Erupt fast, hold, then sink back into the ground.
		var rise := ease(clampf(t / .18, 0, 1), .4) * (1.0 - ease(clampf((t - .65) / .35, 0, 1), 2.0))
		for piece in pieces: piece[0].position.y = float(piece[1]) + (rise - 1.0) * height * .5
		material.set_shader_parameter("fade", 1.0 - clampf((t - .7) / .3, 0, 1)))

# ---------------------------------------------------------------- abilities

## Spawns the set piece for an ability. `arrival` is the dash end point, `targets` the struck enemies.
func spawn(mode: int, origin: Vector3, radius: float, color: Color, arrival: Vector3, targets: Array) -> void:
	if not is_instance_valid(game.world_root): return
	match mode:
		0: # Magma Forge: molten spikes, a lava shockwave and rising embers.
			_shockwave(origin, radius, color, .7, .18)
			_spikes(origin, radius, 9, Color("#ff7a1a"), 1.3, 1.5, int(game.clock * 100))
			var embers := _root(origin)
			_particles(embers, Color("#ff9a3a"), 70, 1.3, Vector2(3, 8), 40, Vector3(0, -3, 0), Vector2(.6, 1.4), radius * .5)
			_add(embers, 1.6, func(_node: Node3D, _t: float) -> void: pass)
		1: # Coral Surge: a rising ring wall of water and spray.
			var root := _root(origin)
			var wall := CylinderMesh.new()
			wall.top_radius = 1.0
			wall.bottom_radius = 1.0
			wall.height = 1.0
			wall.radial_segments = 40
			wall.rings = 1
			wall.cap_top = false
			wall.cap_bottom = false
			var material := _material(color, 1.0, 9.0)
			var ring := _mesh(root, wall, material)
			_particles(root, Color("#bff8ff"), 80, 1.0, Vector2(4, 8), 25, Vector3(0, -14, 0), Vector2(.5, 1.1), radius * .3)
			_add(root, 1.0, func(_node: Node3D, t: float) -> void:
				var r := lerpf(.6, radius, ease(t, .4))
				var h := sin(t * PI) * 1.9 + .05
				ring.scale = Vector3(r, h, r)
				ring.position.y = h * .5
				material.set_shader_parameter("fade", 1.0 - t * t))
		2: # Rime Barrier: a faceted ice dome that follows the traveler, frost shards and snow.
			var root := _root(game.player.position)
			var dome := SphereMesh.new()
			dome.radius = 1.0
			dome.height = 2.0
			dome.radial_segments = 6
			dome.rings = 4
			var material := _material(Color("#b8f6ff"), .6, 2.0)
			var shell := _mesh(root, dome, material, Vector3(0, .95, 0))
			shell.scale = Vector3(1.25, 1.15, 1.25)
			_particles(root, Color("#e8fbff"), 50, 2.0, Vector2(.3, 1.2), 180, Vector3(0, -.6, 0), Vector2(.4, .9), radius * .6)
			_add(root, 2.0, func(node: Node3D, t: float) -> void:
				node.position = game.player.position
				shell.rotation.y = t * 1.6
				material.set_shader_parameter("fade", clampf(t / .1, 0, 1) * (1.0 - clampf((t - .8) / .2, 0, 1))))
			_spikes(origin, 3.0, 8, Color("#9fe8ff"), 2.0, 1.1, 77, .45)
			_shockwave(origin, radius, Color("#9fe8ff"), .9)
		3: # Rootstrider Call: roots burst up around every held enemy.
			var spots: Array = targets if not targets.is_empty() else [origin]
			for spot in spots.slice(0, 6): _spikes(spot, 1.6, 6, color, 4.0, 2.0, int(spot.x * 13 + spot.z * 7), .6)
			var leaves := _root(origin)
			_particles(leaves, Color("#9be27a"), 50, 1.6, Vector2(2, 5), 60, Vector3(0, -2.5, 0), Vector2(.6, 1.2), radius * .6)
			_add(leaves, 1.8, func(_node: Node3D, _t: float) -> void: pass)
		4, 6: # Shade Step and Hyper Fold: afterimages along the dash; Hyper Fold adds folding cubes.
			var root := _root(Vector3.ZERO)
			var ghost := CapsuleMesh.new()
			ghost.radius = .3
			ghost.height = 1.7
			var images: Array = []
			for i in range(4):
				var material := _material(color, .5, 6.0)
				var image := _mesh(root, ghost, material, origin.lerp(arrival, i / 4.0) + Vector3.UP * .9)
				images.append([image, material, i])
			var smoke := _particles(root, color.darkened(.3), 36, .8, Vector2(.5, 2), 90, Vector3(0, 1, 0), Vector2(.8, 1.6), .5)
			smoke.position = origin + Vector3.UP * .6
			_add(root, .7, func(_node: Node3D, t: float) -> void:
				for entry in images: entry[1].set_shader_parameter("fade", clampf(1.0 - t * 1.6 + int(entry[2]) * .12, 0, 1) * .8))
			if mode == 6:
				for at in [origin, arrival]:
					var fold := _root(at + Vector3.UP * 1.0)
					var material := _material(color, .0)
					var cube := _mesh(fold, BoxMesh.new(), material)
					var opening: bool = at == arrival
					_particles(fold, color, 30, .6, Vector2(2, 5), 180, Vector3.ZERO, Vector2(.6, 1.0), .4)
					_add(fold, .6, func(_node: Node3D, t: float) -> void:
						var s := (lerpf(.2, radius * .7, ease(t, .4)) if opening else lerpf(1.6, .05, ease(t, .5)))
						cube.scale = Vector3.ONE * s
						cube.rotation = Vector3(t * 2.4, t * 3.1, t * 1.7)
						material.set_shader_parameter("fade", 1.0 - t))
		5: # Star Rift: a spinning vortex that draws starlight inward.
			var root := _root(origin + Vector3.UP * .2)
			var disc := TorusMesh.new()
			disc.inner_radius = .55
			disc.outer_radius = 1.0
			disc.rings = 48
			disc.ring_segments = 4
			var material := _material(color, 1.0, 12.0)
			var swirl := _mesh(root, disc, material)
			var core := SphereMesh.new()
			core.radius = .35
			core.height = .7
			var heart := _mesh(root, core, _material(Color.WHITE), Vector3.UP * .9)
			var stars := _particles(root, color.lightened(.4), 90, 1.0, Vector2(0, .5), 10, Vector3.ZERO, Vector2(.5, 1.0), radius)
			stars.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			stars.emission_ring_axis = Vector3.UP
			stars.emission_ring_radius = radius
			stars.emission_ring_inner_radius = radius * .8
			stars.emission_ring_height = .3
			stars.radial_accel_min = -14.0
			stars.radial_accel_max = -9.0
			stars.tangential_accel_min = 6.0
			stars.tangential_accel_max = 9.0
			_add(root, 1.2, func(_node: Node3D, t: float) -> void:
				swirl.rotation.y = -t * 9.0
				swirl.scale = Vector3(1, .3, 1) * lerpf(radius, .4, ease(t, .6))
				heart.scale = Vector3.ONE * (1.0 + sin(t * 30.0) * .15) * (1.0 - t)
				material.set_shader_parameter("fade", 1.0 - t * t))
		7: # Quantum Echo: a shockwave, rising scan rings and glitch cubes.
			_shockwave(origin, radius, color, .6)
			var root := _root(origin)
			var torus := TorusMesh.new()
			torus.inner_radius = .95
			torus.outer_radius = 1.0
			torus.rings = 40
			torus.ring_segments = 4
			var scans: Array = []
			for i in range(3):
				var material := _material(color)
				scans.append([_mesh(root, torus, material), material, i])
			var cube := BoxMesh.new()
			cube.size = Vector3.ONE * .12
			var glitch := _particles(root, color, 40, 1.0, Vector2(1, 4), 180, Vector3.ZERO, Vector2(.6, 1.2), 1.2, cube)
			glitch.position.y = 1.0
			_add(root, 1.2, func(_node: Node3D, t: float) -> void:
				for entry in scans:
					var k := clampf(t * 1.4 - int(entry[2]) * .15, 0, 1)
					entry[0].position.y = k * 2.4
					entry[0].scale = Vector3.ONE * (1.2 - k * .5)
					entry[1].set_shader_parameter("fade", (1.0 - k) * (1.0 if k > 0 else 0.0)))
		_: # Devil Nova: an expanding fire sphere, shock ring and flames thrown outward.
			var root := _root(origin + Vector3.UP * .9)
			var sphere := SphereMesh.new()
			sphere.radial_segments = 24
			sphere.rings = 12
			var material := _material(color, .7, 10.0)
			var ball := _mesh(root, sphere, material)
			_particles(root, Color("#ff6a2a"), 110, .9, Vector2(6, 11), 180, Vector3(0, 2, 0), Vector2(.8, 1.8), .5)
			_add(root, .8, func(_node: Node3D, t: float) -> void:
				ball.scale = Vector3.ONE * lerpf(.4, radius * .9, ease(t, .3))
				material.set_shader_parameter("fade", 1.0 - t))
			_shockwave(origin, radius * 1.1, Color("#ff3a1a"), .55, .2)

## A burnt mark on the ground under a blast, tilted to the slope; it glows in the blast's colour at
## first and fades out after `life` seconds. At most MAX_SCORCHES stay at once.
func scorch(at: Vector3, radius: float, color: Color, life: float = 10.0) -> void:
	if not is_instance_valid(game.world_root): return
	var inside: bool = game.dungeons != null and game.dungeons.inside()
	var ground: float = game._ground(at.x, at.z)
	if not inside and absf(at.y - ground) > 2.0: return
	if scorch_mask == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1, 1, 1, 1))
		gradient.set_color(1, Color(1, 1, 1, 0))
		gradient.add_point(.5, Color(1, 1, 1, .85))
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(.5, .5)
		texture.fill_to = Vector2(1, .5)
		texture.width = 128
		texture.height = 128
		scorch_mask = texture
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	var material := StandardMaterial3D.new()
	material.albedo_texture = scorch_mask
	material.albedo_color = Color(.05, .04, .035, .78)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 1.0
	material.emission_enabled = true
	material.emission = color
	material.emission_texture = scorch_mask
	material.emission_energy_multiplier = 1.4
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.world_root.add_child(node)
	var normal := Vector3.UP
	if not inside:
		normal = Vector3(game._ground(at.x - 1, at.z) - game._ground(at.x + 1, at.z), 2.0, game._ground(at.x, at.z - 1) - game._ground(at.x, at.z + 1)).normalized()
	node.basis = Basis(Quaternion(Vector3.UP, normal)) * Basis(Vector3.UP, randf() * TAU)
	node.position = Vector3(at.x, (at.y if inside else ground) + .06, at.z)
	scorches = scorches.filter(func(other: Node3D) -> bool: return is_instance_valid(other))
	scorches.append(node)
	if scorches.size() > MAX_SCORCHES: (scorches.pop_front() as Node3D).queue_free()
	_add(node, life, func(_node: Node3D, t: float) -> void:
		material.albedo_color.a = .78 * (1.0 - smoothstep(.6, 1.0, t))
		material.emission_energy_multiplier = 1.4 * maxf(0.0, 1.0 - t * 5.0))

## Small spark burst where a hit lands.
func sparks(at: Vector3, color: Color, strong: bool) -> void:
	if not is_instance_valid(game.world_root): return
	var root := _root(at)
	_particles(root, color, 26 if strong else 14, .45, Vector2(3, 7), 70, Vector3(0, -9, 0), Vector2(.4, .9), .15)
	_add(root, .6, func(_node: Node3D, _t: float) -> void: pass)

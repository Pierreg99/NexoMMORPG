extends RefCounted
## Class skill set pieces: every hero class skill (heroes.json) gets its own effect instead of reusing an
## ability's. Built from additive energy meshes and CPU particles through power_fx.gd's helpers, so they
## stay GL Compatibility and mobile safe and follow the graphics profile. Purely visual.

var fx: RefCounted
var game: Node3D

func _init(owner: Node3D, power_fx: RefCounted) -> void:
	game = owner
	fx = power_fx

## origin: caster, center: landing point (dashes) or caster, facing: flat forward, radius: reach in metres.
func play(id: String, origin: Vector3, center: Vector3, facing: Vector3, radius: float, color: Color, targets: Array) -> void:
	if not is_instance_valid(game.world_root): return
	var yaw := atan2(facing.x, facing.z)
	match id:
		"Guardian": _guardian(origin, radius, color)
		"Mage": _mage(origin, radius, color)
		"Support": _support(origin, radius, color)
		"Artisan": _artisan(origin, radius, color)
		"Duelist": _duelist(origin, center, yaw, radius, color)
		"Healer": _healer(origin, radius, color)
		"Tracker": _tracker(origin, yaw, radius, color)
		"Summoner": _summoner(origin, radius, color)
		"Collector": _collector(origin, radius, color)
		"Scout": _scout(origin, center, yaw, color)
		"Berserker": _berserker(origin, radius, color)
		"Paladin": _paladin(origin, radius, color)
		"Necromancer": _necromancer(origin, radius, color, targets)
		"Elementarist": _elementarist(origin, radius, color)
		"Shadowblade": _shadowblade(origin, center, yaw, color)
		"Ranger": _ranger(origin, yaw, radius, color)
		"Chronomancer": _chronomancer(origin, radius, color)
		"DragonKnight": _dragon_knight(origin, yaw, radius, color)
		_: fx.spawn(0, origin, radius, color, center, targets)

# ---------------------------------------------------------------- building blocks

func _torus(inner: float, outer: float, rings: int = 48) -> TorusMesh:
	var torus := TorusMesh.new()
	torus.inner_radius = inner
	torus.outer_radius = outer
	torus.rings = rings
	torus.ring_segments = 6
	return torus

## Flat ribbon arc (a slash crescent): from angle a0 to a1 at radius r, width w, in the XZ plane.
static func _arc_mesh(r: float, w: float, a0: float, a1: float, segments: int = 24) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(segments):
		for corner in [[0, 0], [1, 0], [0, 1], [1, 0], [1, 1], [0, 1]]:
			var f := float(i + corner[0]) / segments
			var a := lerpf(a0, a1, f)
			# Thickest in the middle of the swing, thin at both ends.
			var half := w * sin(f * PI) * .5 + .01
			var rr := r + (half if corner[1] == 1 else -half)
			tool.set_uv(Vector2(f, float(corner[1])))
			tool.add_vertex(Vector3(sin(a) * rr, 0, cos(a) * rr))
	tool.generate_normals()
	return tool.commit()

## A thin glowing rod between two points.
func _rod(parent: Node3D, a: Vector3, b: Vector3, thickness: float, material: Material) -> MeshInstance3D:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = thickness
	cylinder.bottom_radius = thickness
	cylinder.height = 1.0
	cylinder.radial_segments = 6
	cylinder.rings = 1
	var node: MeshInstance3D = fx._mesh(parent, cylinder, material, (a + b) * .5)
	var along := b - a
	if along.length() > .001:
		var up := along.normalized()
		var side := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < .95 else Vector3.RIGHT).normalized()
		node.basis = Basis(side, up * along.length(), side.cross(up))
	return node

func _pillar(at: Vector3, radius: float, height: float, color: Color, life: float) -> void:
	var root: Node3D = fx._root(at)
	var beam := CylinderMesh.new()
	beam.top_radius = radius * .6
	beam.bottom_radius = radius
	beam.height = height
	beam.radial_segments = 24
	beam.cap_top = false
	beam.cap_bottom = false
	var material: ShaderMaterial = fx._material(color, .8, 7.0)
	var node: MeshInstance3D = fx._mesh(root, beam, material, Vector3.UP * height * .5)
	fx._add(root, life, func(_n: Node3D, t: float) -> void:
		node.scale = Vector3(1.0 - t * .6, 1, 1.0 - t * .6)
		material.set_shader_parameter("fade", sin(minf(t * 3.0, 1.0) * PI * .5) * (1.0 - t)))

## Rotating rune circle: rings and spokes flat on the ground.
func _sigil(at: Vector3, radius: float, color: Color, life: float, spokes: int, spin: float) -> Node3D:
	var root: Node3D = fx._root(at + Vector3.UP * .06)
	var material: ShaderMaterial = fx._material(color, .4, 5.0)
	fx._mesh(root, _torus(.94, 1.0), material).scale = Vector3(radius, 1, radius)
	fx._mesh(root, _torus(.68, .72), material).scale = Vector3(radius, 1, radius)
	for i in range(spokes):
		var a := TAU * i / spokes
		_rod(root, Vector3(sin(a), 0, cos(a)) * radius * .7, Vector3(sin(a + PI / spokes), 0, cos(a + PI / spokes)) * radius, .025, material)
	fx._add(root, life, func(node: Node3D, t: float) -> void:
		node.rotation.y = t * spin
		material.set_shader_parameter("fade", clampf(t * 6.0, 0, 1) * (1.0 - t * t)))
	return root

func _burst(at: Vector3, color: Color, amount: int, life: float, speed: Vector2, spread: float, gravity: Vector3, size: Vector2, radius: float = .4) -> void:
	var root: Node3D = fx._root(at)
	fx._particles(root, color, amount, life, speed, spread, gravity, size, radius)
	fx._add(root, life + .2, func(_n: Node3D, _t: float) -> void: pass)

# ---------------------------------------------------------------- the eighteen class skills

## Bollwerk: six hexagonal energy panels rise around the warden and hold, then a stomp ring.
func _guardian(at: Vector3, radius: float, color: Color) -> void:
	var root: Node3D = fx._root(at)
	var material: ShaderMaterial = fx._material(color, .25, 3.0)
	var panels: Array = []
	for i in range(6):
		var a := TAU * i / 6.0
		var panel: MeshInstance3D = fx._mesh(root, BoxMesh.new(), material, Vector3(sin(a), 0, cos(a)) * 1.6)
		panel.rotation.y = a
		panels.append(panel)
	fx._add(root, 2.5, func(node: Node3D, t: float) -> void:
		node.position = game.player.position
		var rise := ease(clampf(t * 5.0, 0, 1), .4)
		for panel in panels:
			panel.scale = Vector3(1.6, 2.2 * rise, .06)
			panel.position.y = 1.1 * rise
		material.set_shader_parameter("fade", (1.0 - clampf((t - .8) / .2, 0, 1)) * .8))
	fx._shockwave(at, radius, color.lightened(.3), .5, .25)
	_burst(at, color.lightened(.4), 40, .7, Vector2(2, 5), 25, Vector3(0, -6, 0), Vector2(.5, 1.0), 1.0)

## Arkannova: a turning rune circle gathers, the air implodes, then a violet nova with lightning arcs.
func _mage(at: Vector3, radius: float, color: Color) -> void:
	_sigil(at, radius * .55, color, 1.2, 8, 3.0)
	var root: Node3D = fx._root(at + Vector3.UP * 1.0)
	var sphere := SphereMesh.new()
	sphere.radial_segments = 20
	sphere.rings = 10
	var material: ShaderMaterial = fx._material(color.lightened(.2), .9, 12.0)
	var ball: MeshInstance3D = fx._mesh(root, sphere, material)
	var arcs: Array = []
	var arc_material: ShaderMaterial = fx._material(Color(.85, .75, 1.0))
	for i in range(7):
		var a := TAU * i / 7.0
		arcs.append(_rod(root, Vector3.ZERO, Vector3(sin(a), randf_range(-.3, .5), cos(a)) * radius * .8, .03, arc_material))
	fx._add(root, 1.1, func(_n: Node3D, t: float) -> void:
		# Implode for the first third, then burst outward.
		var s := lerpf(1.6, .2, ease(t / .3, .5)) if t < .3 else lerpf(.2, radius * .9, ease((t - .3) / .7, .3))
		ball.scale = Vector3.ONE * s
		material.set_shader_parameter("fade", 1.0 - clampf((t - .3) / .7, 0, 1))
		for arc in arcs: arc.visible = t > .3 and fmod(t * 23.0 + arcs.find(arc), 2.0) > .7
		arc_material.set_shader_parameter("fade", 1.0 - t))
	_burst(at + Vector3.UP, color.lightened(.3), 90, .9, Vector2(5, 10), 180, Vector3.ZERO, Vector2(.5, 1.2), .3)

## Relaisfeld: three relay pylons around the traveler, linked by beams, under a soft green field.
func _support(at: Vector3, radius: float, color: Color) -> void:
	var root: Node3D = fx._root(at)
	var material: ShaderMaterial = fx._material(color, .5, 6.0)
	var beam: ShaderMaterial = fx._material(color.lightened(.3))
	var spots: Array = []
	for i in range(3):
		var a := TAU * i / 3.0 + .5
		var p := Vector3(sin(a), 0, cos(a)) * radius * .55
		spots.append(p)
		var pylon := CylinderMesh.new()
		pylon.top_radius = .02
		pylon.bottom_radius = .14
		pylon.height = 1.4
		pylon.radial_segments = 6
		fx._mesh(root, pylon, material, p + Vector3.UP * .7)
	for i in range(3): _rod(root, spots[i] + Vector3.UP * 1.3, spots[(i + 1) % 3] + Vector3.UP * 1.3, .03, beam)
	var dome := SphereMesh.new()
	dome.radial_segments = 24
	dome.rings = 8
	var field: ShaderMaterial = fx._material(color, .3, 2.0)
	var shell: MeshInstance3D = fx._mesh(root, dome, field)
	fx._add(root, 2.0, func(_n: Node3D, t: float) -> void:
		shell.scale = Vector3(1, .45, 1) * radius * ease(clampf(t * 4.0, 0, 1), .4)
		var f := clampf(t * 5.0, 0, 1) * (1.0 - clampf((t - .75) / .25, 0, 1))
		material.set_shader_parameter("fade", f)
		beam.set_shader_parameter("fade", f * (.6 + .4 * sin(t * 40.0)))
		field.set_shader_parameter("fade", f * .35))
	_burst(at, color.lightened(.4), 40, 1.6, Vector2(.5, 2), 30, Vector3(0, 1.5, 0), Vector2(.4, .8), radius * .5)

## Geschützimpuls: three shells streak down from the sky, one per pulse, each with a blast and smoke.
func _artisan(at: Vector3, radius: float, color: Color) -> void:
	for i in range(3):
		var land := at + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * radius * .45
		var delay := .05 + i * .7
		var root: Node3D = fx._root(land + Vector3(3, 14, -2))
		var shell := CapsuleMesh.new()
		shell.radius = .12
		shell.height = .9
		var material: ShaderMaterial = fx._material(Color("#fff0c0"))
		var node: MeshInstance3D = fx._mesh(root, shell, material)
		node.rotation = Vector3(.2, 0, .2)
		var exploded := [false]
		fx._add(root, delay + .45, func(n: Node3D, t: float) -> void:
			var k := clampf((t * (delay + .45) - delay) / .45, 0, 1)
			n.visible = k > 0
			n.position = (land + Vector3(3, 14, -2)).lerp(land + Vector3.UP * .3, k * k)
			if k >= .99 and not exploded[0]:
				exploded[0] = true
				fx._shockwave(land, radius * .6, color, .45, .25)
				_burst(land + Vector3.UP * .4, Color("#ffb04a"), 50, .7, Vector2(3, 8), 70, Vector3(0, -6, 0), Vector2(.6, 1.4), .3)
				_burst(land + Vector3.UP * .6, Color("#6a625a"), 24, 1.6, Vector2(.5, 1.5), 40, Vector3(0, .8, 0), Vector2(1.2, 2.2), .5))

## Klingenwirbel: three crossing crescents of light along the dash and at the landing point.
func _duelist(origin: Vector3, center: Vector3, yaw: float, radius: float, color: Color) -> void:
	for i in range(3):
		var root: Node3D = fx._root(origin.lerp(center, .35 + i * .3) + Vector3.UP * (.8 + i * .25))
		root.rotation = Vector3((i - 1) * .55, yaw + i * 1.2, (i - 1) * .4)
		var material: ShaderMaterial = fx._material(color.lightened(.2), .0, 8.0)
		var arc: MeshInstance3D = fx._mesh(root, _arc_mesh(radius * .55, .35, -1.4, 1.4), material)
		var start := i * .08
		fx._add(root, .55, func(_n: Node3D, t: float) -> void:
			var k := clampf((t - start) / .3, 0, 1)
			arc.rotation.y = lerpf(-1.2, 1.2, ease(k, .4))
			arc.visible = k > 0
			material.set_shader_parameter("fade", 1.0 - clampf((t - start - .15) / .3, 0, 1)))
	_burst(center + Vector3.UP * .9, Color.WHITE, 30, .4, Vector2(4, 8), 90, Vector3.ZERO, Vector2(.3, .7), .2)

## Heilwelle: a column of soft light on the healer, green motes spiralling up and leaves on the wave.
func _healer(at: Vector3, radius: float, color: Color) -> void:
	_pillar(at, .9, 6.0, color.lightened(.3), 1.4)
	fx._shockwave(at, radius, color, 1.0, .1)
	var root: Node3D = fx._root(at)
	var motes: CPUParticles3D = fx._particles(root, color.lightened(.5), 80, 1.6, Vector2(1.5, 3), 15, Vector3(0, .5, 0), Vector2(.4, .9), .9)
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	motes.emission_ring_axis = Vector3.UP
	motes.emission_ring_radius = 1.0
	motes.emission_ring_inner_radius = .6
	motes.emission_ring_height = .1
	motes.tangential_accel_min = 4.0
	motes.tangential_accel_max = 6.0
	fx._add(root, 1.8, func(node: Node3D, _t: float) -> void: node.position = game.player.position)
	_burst(at + Vector3.UP * .3, Color("#9be27a"), 30, 1.4, Vector2(2, 5), 70, Vector3(0, -1.5, 0), Vector2(.5, 1.0), radius * .5)

## Fangnetz: a glowing net flies out in a cone, unfolds and drops onto the ground.
func _tracker(at: Vector3, yaw: float, radius: float, color: Color) -> void:
	var root: Node3D = fx._root(at + Vector3.UP * 1.2)
	root.rotation.y = yaw
	var material: ShaderMaterial = fx._material(color, .0, 4.0)
	var net := Node3D.new()
	root.add_child(net)
	for i in range(7):
		var f := (i - 3) / 3.0
		_rod(net, Vector3(f, 0, -1), Vector3(f, 0, 1), .015, material)
		_rod(net, Vector3(-1, 0, f), Vector3(1, 0, f), .015, material)
	fx._add(root, 1.2, func(_n: Node3D, t: float) -> void:
		var fly := ease(clampf(t / .45, 0, 1), .5)
		net.position = Vector3(0, sin(fly * PI) * .8 - fly * 1.1, fly * radius * .65)
		net.scale = Vector3.ONE * lerpf(.15, radius * .35, fly)
		net.rotation.y = (1.0 - fly) * 2.0
		material.set_shader_parameter("fade", 1.0 - clampf((t - .7) / .3, 0, 1)))
	_burst(at + Vector3.UP * 1.2 + Vector3(sin(yaw), 0, cos(yaw)) * radius * .6, color, 26, .6, Vector2(1, 3), 120, Vector3(0, -4, 0), Vector2(.4, .8), 1.5)

## Astralgeist: a translucent spirit rises beside the summoner and pulses four times.
func _summoner(at: Vector3, radius: float, color: Color) -> void:
	var root: Node3D = fx._root(at + Vector3(.9, 0, -.4))
	var material: ShaderMaterial = fx._material(color.lightened(.25), .7, 3.0)
	var body := CapsuleMesh.new()
	body.radius = .35
	body.height = 1.6
	var torso: MeshInstance3D = fx._mesh(root, body, material, Vector3.UP * 1.4)
	var head := SphereMesh.new()
	head.radius = .26
	head.height = .52
	var face: MeshInstance3D = fx._mesh(root, head, material, Vector3.UP * 2.45)
	fx._particles(root, color, 40, 2.0, Vector2(.2, .8), 180, Vector3(0, .6, 0), Vector2(.4, .8), .5)
	fx._add(root, 3.4, func(node: Node3D, t: float) -> void:
		node.position = game.player.position + Vector3(.9, sin(t * 6.0) * .1, -.4)
		torso.scale = Vector3(1, 1, 1) * (1.0 + sin(t * 9.0) * .05)
		face.position.y = 2.45 + sin(t * 4.0) * .05
		material.set_shader_parameter("fade", clampf(t * 6.0, 0, 1) * (1.0 - clampf((t - .85) / .15, 0, 1)) * .75))
	for i in range(4):
		var delay := .05 + i * .8
		var ring: Node3D = fx._root(at)
		var ring_material: ShaderMaterial = fx._material(color)
		var mesh: MeshInstance3D = fx._mesh(ring, _torus(.9, 1.0), ring_material)
		fx._add(ring, delay + .6, func(node: Node3D, t: float) -> void:
			var k := clampf((t * (delay + .6) - delay) / .6, 0, 1)
			node.position = game.player.position + Vector3.UP * .2
			mesh.scale = Vector3(1, 3, 1) * lerpf(.4, radius, ease(k, .4))
			ring_material.set_shader_parameter("fade", (1.0 - k) * (1.0 if k > 0 else 0.0)))

## Magnetfeld: curved field lines draw inward to the collector while coins orbit faster and faster.
func _collector(at: Vector3, radius: float, color: Color) -> void:
	var root: Node3D = fx._root(at + Vector3.UP * .8)
	var material: ShaderMaterial = fx._material(color, .6, 10.0)
	var lines: Array = []
	for i in range(10):
		var a := TAU * i / 10.0
		var line := Node3D.new()
		root.add_child(line)
		line.rotation.y = a
		var previous := Vector3(0, 0, radius)
		for k in range(1, 7):
			var f := k / 6.0
			var p := Vector3(sin(f * 1.4) * radius * .25, sin(f * PI) * .8, radius * (1.0 - f))
			_rod(line, previous, p, .02, material)
			previous = p
		lines.append(line)
	var coin := CylinderMesh.new()
	coin.top_radius = .12
	coin.bottom_radius = .12
	coin.height = .03
	var coins: Array = []
	var gold: ShaderMaterial = fx._material(Color("#ffd86b"))
	for i in range(8): coins.append(fx._mesh(root, coin, gold))
	fx._add(root, 1.4, func(_n: Node3D, t: float) -> void:
		for line in lines: line.scale = Vector3.ONE * (1.0 - t * .7)
		for i in range(coins.size()):
			var a := TAU * i / coins.size() + t * t * 14.0
			var r := lerpf(radius * .8, .4, ease(t, .6))
			coins[i].position = Vector3(cos(a) * r, sin(a * 2.0) * .2, sin(a) * r)
			coins[i].rotation = Vector3(PI / 2, a, 0)
		material.set_shader_parameter("fade", 1.0 - t)
		gold.set_shader_parameter("fade", 1.0 - clampf((t - .8) / .2, 0, 1)))

## Sprintimpuls: a burst of wind at the start, streaking speed lines and a light trail to the landing.
func _scout(origin: Vector3, center: Vector3, yaw: float, color: Color) -> void:
	var root: Node3D = fx._root(origin + Vector3.UP * .9)
	root.rotation.y = yaw
	var material: ShaderMaterial = fx._material(color.lightened(.3), .0, 12.0)
	var streaks: Array = []
	for i in range(12): streaks.append(_rod(root, Vector3(randf_range(-.7, .7), randf_range(-.6, .6), 0), Vector3(randf_range(-.7, .7), randf_range(-.6, .6), -2.5), .012, material))
	var trail: ShaderMaterial = fx._material(color, .3, 8.0)
	var lane := _rod(fx._root(Vector3.ZERO), origin + Vector3.UP * .2, center + Vector3.UP * .2, .25, trail)
	lane.scale.x = 2.0
	fx._add(root, .9, func(node: Node3D, t: float) -> void:
		node.position = game.player.position + Vector3.UP * .9
		material.set_shader_parameter("fade", (1.0 - t))
		trail.set_shader_parameter("fade", (1.0 - t) * .6))
	fx._add(lane.get_parent(), .9, func(_n: Node3D, _t: float) -> void: pass)
	fx._shockwave(origin, 2.5, color, .35, .3)
	_burst(origin + Vector3.UP * .1, Color("#e8fbff"), 30, .5, Vector2(3, 6), 80, Vector3(0, -2, 0), Vector2(.6, 1.2), .3)

## Wirbelsturm: a blood-red tornado of blades around the berserker for the three whirls.
func _berserker(at: Vector3, radius: float, color: Color) -> void:
	var root: Node3D = fx._root(at)
	var funnel := CylinderMesh.new()
	funnel.top_radius = radius * 1.0
	funnel.bottom_radius = radius * .55
	funnel.height = 2.6
	funnel.radial_segments = 28
	funnel.cap_top = false
	funnel.cap_bottom = false
	var material: ShaderMaterial = fx._material(color, 1.2, 16.0)
	var wind: MeshInstance3D = fx._mesh(root, funnel, material, Vector3.UP * 1.3)
	var blades: Array = []
	var blade_material: ShaderMaterial = fx._material(color.lightened(.4))
	for i in range(3):
		var arc: MeshInstance3D = fx._mesh(root, _arc_mesh(radius * .8, .3, 0, 2.2), blade_material, Vector3.UP * (.6 + i * .5))
		blades.append(arc)
	fx._add(root, 1.25, func(node: Node3D, t: float) -> void:
		node.position = game.player.position
		wind.rotation.y = -t * 24.0
		for i in range(blades.size()): blades[i].rotation.y = -t * (22.0 + i * 5.0) + i * 2.0
		var f := clampf(t * 8.0, 0, 1) * (1.0 - clampf((t - .85) / .15, 0, 1))
		material.set_shader_parameter("fade", f * .6)
		blade_material.set_shader_parameter("fade", f))
	_burst(at + Vector3.UP * .3, Color("#8a2a1a"), 50, 1.2, Vector2(3, 6), 20, Vector3(0, -3, 0), Vector2(.5, 1.0), radius * .6)

## Heiliges Gericht: a golden lance of light from the sky, a cross glyph burnt into the ground, a halo.
func _paladin(at: Vector3, radius: float, color: Color) -> void:
	_pillar(at, 1.3, 14.0, color.lightened(.2), 1.2)
	var root: Node3D = fx._root(at + Vector3.UP * .05)
	var material: ShaderMaterial = fx._material(color, .2, 3.0)
	_rod(root, Vector3(0, 0, -radius * .8), Vector3(0, 0, radius * .8), .18, material)
	_rod(root, Vector3(-radius * .55, 0, radius * .15), Vector3(radius * .55, 0, radius * .15), .18, material)
	fx._mesh(root, _torus(.92, 1.0), material).scale = Vector3(radius, 1, radius)
	var halo: MeshInstance3D = fx._mesh(root, _torus(.85, 1.0), material, Vector3.UP * 2.3)
	halo.scale = Vector3(.45, 1, .45)
	fx._add(root, 1.6, func(_n: Node3D, t: float) -> void:
		halo.scale = Vector3(.45, 1, .45) * (1.0 + t * 1.5)
		material.set_shader_parameter("fade", clampf(t * 8.0, 0, 1) * (1.0 - t)))
	fx._shockwave(at, radius, Color("#fff4c0"), .6, .2)
	_burst(at + Vector3.UP * 2.0, Color("#fff0b0"), 70, 1.2, Vector2(2, 6), 180, Vector3(0, -2, 0), Vector2(.4, .9), .5)

## Todesgriff: skeletal claws erupt under the victims while green souls stream into the necromancer.
func _necromancer(at: Vector3, radius: float, color: Color, targets: Array) -> void:
	var spots: Array = targets if not targets.is_empty() else [at + Vector3(0, 0, 3)]
	for spot in spots.slice(0, 6):
		fx._spikes(spot, 1.0, 5, Color("#d8cfb8"), 2.2, 1.6, int(spot.x * 31 + spot.z * 17), -.55)
		var root: Node3D = fx._root(spot + Vector3.UP * 1.0)
		var souls: CPUParticles3D = fx._particles(root, color, 26, 1.0, Vector2(1, 2), 30, Vector3.ZERO, Vector2(.5, 1.0), .4)
		var to: Vector3 = (at - spot)
		souls.direction = (to + Vector3.UP).normalized()
		souls.initial_velocity_min = to.length() * .8
		souls.initial_velocity_max = to.length() * 1.2
		fx._add(root, 1.2, func(_n: Node3D, _t: float) -> void: pass)
	_sigil(at, radius * .4, color.darkened(.2), 1.4, 5, -2.0)
	_burst(at + Vector3.UP * 1.0, color, 40, 1.0, Vector2(.5, 2), 180, Vector3(0, .5, 0), Vector2(.5, 1.0), .6)

## Elementsturm: fire, frost and lightning orbs fly out one after another and explode in their colours.
func _elementarist(at: Vector3, radius: float, color: Color) -> void:
	var colors := [color, Color("#8fe6ff"), Color("#f4f08a")]
	for i in range(3):
		var delay := .05 + i * .5
		var a := TAU * i / 3.0
		var target := at + Vector3(sin(a), 0, cos(a)) * radius * .5
		var root: Node3D = fx._root(at + Vector3.UP * 1.6)
		var sphere := SphereMesh.new()
		sphere.radius = .28
		sphere.height = .56
		var material: ShaderMaterial = fx._material(colors[i], .5, 8.0)
		var orb: MeshInstance3D = fx._mesh(root, sphere, material)
		var tint: Color = colors[i]
		var done := [false]
		fx._add(root, delay + .45, func(n: Node3D, t: float) -> void:
			var orbit := t * (delay + .45)
			if orbit < delay:
				var spin := a + orbit * 8.0
				n.position = game.player.position + Vector3(sin(spin) * .9, 1.6, cos(spin) * .9)
				return
			var k := clampf((orbit - delay) / .45, 0, 1)
			n.position = (game.player.position + Vector3.UP * 1.6).lerp(target + Vector3.UP * .4, k) + Vector3.UP * sin(k * PI) * 1.2
			orb.scale = Vector3.ONE * (1.0 + k * .5)
			if k >= .99 and not done[0]:
				done[0] = true
				fx._shockwave(target, radius * .55, tint, .5, .22)
				_burst(target + Vector3.UP * .4, tint, 60, .8, Vector2(3, 8), 180, Vector3(0, -3, 0), Vector2(.6, 1.3), .4))

## Schattensprung: a smoke puff where the shadow leaves, a cross of violet slashes where it lands.
func _shadowblade(origin: Vector3, center: Vector3, yaw: float, color: Color) -> void:
	_burst(origin + Vector3.UP * .8, Color("#2a1830"), 40, 1.0, Vector2(.5, 2), 180, Vector3(0, .8, 0), Vector2(1.0, 2.0), .5)
	for i in range(2):
		var root: Node3D = fx._root(center + Vector3.UP * 1.0)
		root.rotation = Vector3(0, yaw, (.8 if i == 0 else -.8))
		var material: ShaderMaterial = fx._material(color.lightened(.25), .0, 9.0)
		var slash: MeshInstance3D = fx._mesh(root, _arc_mesh(1.3, .22, -1.0, 1.0), material)
		slash.rotation.x = PI / 2
		fx._add(root, .5, func(_n: Node3D, t: float) -> void:
			slash.scale = Vector3.ONE * (.6 + ease(clampf(t * 4.0, 0, 1), .4) * .6)
			material.set_shader_parameter("fade", 1.0 - clampf((t - .3) / .7, 0, 1)))
	_burst(center + Vector3.UP * 1.0, color, 30, .5, Vector2(3, 6), 120, Vector3.ZERO, Vector2(.4, .8), .2)

## Pfeilhagel: a volley of glowing arrows falls across the cone in front of the ranger.
func _ranger(at: Vector3, yaw: float, radius: float, color: Color) -> void:
	var forward := Vector3(sin(yaw), 0, cos(yaw))
	var side := Vector3(forward.z, 0, -forward.x)
	for i in range(16):
		var depth := randf_range(.25, 1.0) * radius
		var land := at + forward * depth + side * randf_range(-.4, .4) * depth
		var delay := randf_range(.1, .7)
		var root: Node3D = fx._root(land)
		var material: ShaderMaterial = fx._material(color.lightened(.2))
		var arrow := _rod(root, Vector3(0, 0, 0), Vector3(-forward.x * .4, 1.2, -forward.z * .4), .025, material)
		var hit := [false]
		fx._add(root, delay + .5, func(_n: Node3D, t: float) -> void:
			var k := clampf((t * (delay + .5) - delay) / .25, 0, 1)
			arrow.visible = k > 0
			arrow.position = Vector3(-forward.x, 1, -forward.z) * (1.0 - k) * 9.0 + Vector3(-forward.x * .2, .6, -forward.z * .2)
			if k >= .99 and not hit[0]:
				hit[0] = true
				_burst(land + Vector3.UP * .1, color, 8, .35, Vector2(1, 3), 70, Vector3(0, -6, 0), Vector2(.3, .6), .1)
			material.set_shader_parameter("fade", 1.0 - clampf((t - .8) / .2, 0, 1)))

## Zeitriss: a great clock face on the ground runs backwards under a rippling dome of slowed time.
func _chronomancer(at: Vector3, radius: float, color: Color) -> void:
	var root: Node3D = fx._root(at + Vector3.UP * .05)
	var material: ShaderMaterial = fx._material(color, .3, 2.0)
	fx._mesh(root, _torus(.95, 1.0, 64), material).scale = Vector3(radius, 1, radius)
	for i in range(12):
		var a := TAU * i / 12.0
		_rod(root, Vector3(sin(a), 0, cos(a)) * radius * .82, Vector3(sin(a), 0, cos(a)) * radius * .95, .06 if i % 3 == 0 else .03, material)
	var hands := Node3D.new()
	root.add_child(hands)
	_rod(hands, Vector3.ZERO, Vector3(0, 0, radius * .75), .07, material)
	var minute := Node3D.new()
	root.add_child(minute)
	_rod(minute, Vector3.ZERO, Vector3(0, 0, radius * .5), .1, material)
	var dome := SphereMesh.new()
	dome.radial_segments = 32
	dome.rings = 12
	var ripple: ShaderMaterial = fx._material(color.lightened(.2), 1.5, 1.0)
	var shell: MeshInstance3D = fx._mesh(root, dome, ripple)
	fx._add(root, 2.2, func(_n: Node3D, t: float) -> void:
		hands.rotation.y = -t * 18.0
		minute.rotation.y = -t * 3.0
		shell.scale = Vector3(1, .55, 1) * radius * ease(clampf(t * 3.0, 0, 1), .4)
		var f := clampf(t * 6.0, 0, 1) * (1.0 - clampf((t - .8) / .2, 0, 1))
		material.set_shader_parameter("fade", f)
		ripple.set_shader_parameter("fade", f * .3))

## Drachenodem: a cone of dragon fire roars out in front of the knight, with embers and scorched ground.
func _dragon_knight(at: Vector3, yaw: float, radius: float, color: Color) -> void:
	var root: Node3D = fx._root(at + Vector3.UP * 1.3)
	root.rotation.y = yaw
	var cone := CylinderMesh.new()
	cone.top_radius = .15
	cone.bottom_radius = radius * .55
	cone.height = radius
	cone.radial_segments = 24
	cone.cap_top = false
	cone.cap_bottom = false
	var material: ShaderMaterial = fx._material(color, 1.4, 14.0)
	var flame: MeshInstance3D = fx._mesh(root, cone, material, Vector3(0, -.4, radius * .5))
	flame.rotation.x = -PI / 2 + .12
	var core: ShaderMaterial = fx._material(Color("#fff0a0"), 1.0, 18.0)
	var inner: MeshInstance3D = fx._mesh(root, cone, core, Vector3(0, -.35, radius * .4))
	inner.rotation.x = -PI / 2 + .12
	inner.scale = Vector3(.45, .8, .45)
	var embers: CPUParticles3D = fx._particles(root, Color("#ff8a2a"), 90, .9, Vector2(6, 12), 18, Vector3(0, 2, 0), Vector2(.6, 1.4), .2)
	embers.direction = Vector3(0, -.1, 1)
	fx._add(root, 1.3, func(_n: Node3D, t: float) -> void:
		var grow := ease(clampf(t / .25, 0, 1), .5)
		flame.scale = Vector3(1, grow, 1)
		flame.position.z = radius * .5 * grow
		var f := 1.0 - clampf((t - .7) / .3, 0, 1)
		material.set_shader_parameter("fade", f * .85)
		core.set_shader_parameter("fade", f))
	var scorch := at + Vector3(sin(yaw), 0, cos(yaw)) * radius * .6
	fx._spikes(scorch, radius * .35, 7, Color("#ff5a1a"), 1.2, .6, int(yaw * 100), .2)

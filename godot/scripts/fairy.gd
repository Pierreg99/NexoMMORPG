extends Node3D
## A fairy: a small winged sprite about 0.45 m tall, built from soft primitives. A face with large dark
## eyes under a crown of hair, a slender body in a petal dress, thin arms and legs, four shimmering
## dragonfly wings that beat fast, a soft glow and a sparkle trail. Rigid parts; fairies.gd moves them.

const WingShader = preload("res://shaders/fairy_wing.gdshader")
const PowerFX = preload("res://scripts/power_fx.gd")

var wings: Array = []
var body: Node3D
var arms: Array = []
var time := 0.0
var beat := 32.0
var palette: Dictionary = {}

func _mat(color: Color, roughness: float = .55, glow: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	material.rim_enabled = true
	material.rim = .4
	return material

func _sphere(parent: Node3D, radius: float, at: Vector3, scale_by: Vector3, material: Material) -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 16
	sphere.rings = 8
	var node := MeshInstance3D.new()
	node.mesh = sphere
	node.material_override = material
	node.position = at
	node.scale = scale_by
	parent.add_child(node)
	return node

func _capsule(parent: Node3D, radius: float, height: float, at: Vector3, rotation_by: Vector3, material: Material) -> MeshInstance3D:
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = height
	capsule.radial_segments = 10
	capsule.rings = 4
	var node := MeshInstance3D.new()
	node.mesh = capsule
	node.material_override = material
	node.position = at
	node.rotation = rotation_by
	parent.add_child(node)
	return node

## `colors`: {skin, hair, dress, wing, glow} as Colors; `quality` adds the light and the sparkle trail.
func setup(colors: Dictionary, quality: int) -> void:
	palette = colors
	set_meta("procedural_actor", true)
	name = "Fairy"
	body = Node3D.new()
	add_child(body)
	var skin := _mat(colors.skin, .45, .15)
	var hair := _mat(colors.hair, .5, .25)
	var dress := _mat(colors.dress, .6, .35)
	var glow: Color = colors.glow
	# Head, face and eyes.
	_sphere(body, .055, Vector3(0, .37, 0), Vector3(1, 1.08, .98), skin)
	for s in [-1.0, 1.0]:
		_sphere(body, .012, Vector3(s * .022, .375, .046), Vector3(1, 1.3, .6), _mat(Color("#1a1530"), .1))
		_sphere(body, .004, Vector3(s * .02, .38, .054), Vector3.ONE, _mat(Color.WHITE, .1, 1.0))
		# Pointed ears.
		_capsule(body, .008, .05, Vector3(s * .058, .38, -.005), Vector3(0, 0, -s * 1.1), skin)
	# Hair: a crown with two long strands and a flower.
	_sphere(body, .062, Vector3(0, .395, -.012), Vector3(1.05, .9, 1.05), hair)
	for s in [-1.0, 1.0]: _capsule(body, .018, .16, Vector3(s * .045, .31, -.03), Vector3(.25, 0, s * .2), hair)
	_sphere(body, .016, Vector3(.04, .43, .02), Vector3(1, .6, 1), _mat(glow, .4, 1.4))
	# Body and petal dress.
	_capsule(body, .028, .14, Vector3(0, .26, 0), Vector3.ZERO, dress)
	for k in range(7):
		var a := TAU * k / 7.0
		var petal := _sphere(body, .045, Vector3(sin(a) * .035, .17, cos(a) * .035), Vector3(.55, 1.4, .25), dress)
		petal.rotation = Vector3(cos(a) * .45, a, 0)
		petal.rotation_order = EULER_ORDER_YXZ
	# Arms and legs.
	for s in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.position = Vector3(s * .032, .3, 0)
		body.add_child(arm)
		_capsule(arm, .009, .11, Vector3(s * .01, -.05, .0), Vector3(0, 0, s * .2), skin)
		arms.append(arm)
		_capsule(body, .011, .15, Vector3(s * .014, .08, .0), Vector3(.15, 0, 0), skin)
	# Four dragonfly wings at the shoulder blades.
	for s in [-1.0, 1.0]:
		for k in range(2):
			var pivot := Node3D.new()
			pivot.position = Vector3(s * .012, .3 - k * .03, -.03)
			body.add_child(pivot)
			var quad := QuadMesh.new()
			var length := .2 if k == 0 else .15
			quad.size = Vector2(.08 if k == 0 else .06, length)
			quad.center_offset = Vector3(0, length * .5, 0)
			var material := ShaderMaterial.new()
			material.shader = WingShader
			material.set_shader_parameter("tint", colors.wing)
			var wing := MeshInstance3D.new()
			wing.mesh = quad
			wing.material_override = material
			wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# The wing reaches out sideways and slightly up; the pivot beats it about the body's vertical.
			wing.rotation = Vector3(0, 0, -s * (1.15 if k == 0 else 1.9))
			pivot.add_child(wing)
			wings.append([pivot, s, k])
	if quality > 0:
		var trail := CPUParticles3D.new()
		trail.amount = 24
		trail.lifetime = 1.2
		trail.local_coords = false
		trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		trail.emission_sphere_radius = .05
		trail.direction = Vector3.DOWN
		trail.spread = 40
		trail.initial_velocity_min = .05
		trail.initial_velocity_max = .25
		trail.gravity = Vector3(0, -.35, 0)
		trail.scale_amount_min = .3
		trail.scale_amount_max = 1.0
		var ramp := Gradient.new()
		ramp.set_color(0, Color(glow.lightened(.4), 1))
		ramp.set_color(1, Color(glow, 0))
		trail.color_ramp = ramp
		var dot := QuadMesh.new()
		dot.size = Vector2(.04, .04)
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.vertex_color_use_as_albedo = true
		material.albedo_texture = PowerFX._soft_dot()
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		trail.mesh = dot
		trail.material_override = material
		trail.position = Vector3(0, .22, 0)
		body.add_child(trail)
	if quality > 1:
		var light := OmniLight3D.new()
		light.light_color = glow
		light.light_energy = .6
		light.omni_range = 1.6
		light.position = Vector3(0, .25, 0)
		body.add_child(light)
	animate(0.0)

## Wings beat, the body bobs and the arms sway; `excited` speeds the wings near the traveler.
func animate(delta: float, excited: bool = false) -> void:
	time += delta
	var rate := beat * (1.35 if excited else 1.0)
	for entry in wings:
		var pivot: Node3D = entry[0]
		var s: float = entry[1]
		var lower: int = entry[2]
		pivot.rotation.y = s * (.55 + .5 * sin(time * rate + lower * 1.4))
	body.position.y = sin(time * 3.1) * .03
	body.rotation.x = .25 + sin(time * 1.7) * .08
	for i in range(arms.size()): (arms[i] as Node3D).rotation.x = sin(time * 2.2 + i * 1.3) * .5 - .3

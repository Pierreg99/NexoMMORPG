extends RefCounted
## Procedural Hypergod, about 9 m tall and floating: a faceted energy core with a white heart, a
## metal mask with glowing eye slits and a crown, a mantle cone with light seams, two floating hands,
## three halo rings on different axes and orbiting shards. `animate` turns the halos, orbits the
## shards, breathes the core and lets the hands drift; `charge` flares the core for telegraphs.

const FxShader = preload("res://shaders/power_fx.gdshader")

static func _energy(color: Color, bands: float = .5, speed: float = 4.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = FxShader
	material.set_shader_parameter("tint", color)
	material.set_shader_parameter("bands", bands)
	material.set_shader_parameter("speed", speed)
	return material

static func _metal(color: Color, metallic: float = .6, roughness: float = .3) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	material.rim_enabled = true
	material.rim = .35
	return material

## Opaque self-lit material: keeps its colour against a bright sky where additive glow washes out.
static func _emissive(color: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	material.roughness = .45
	return material

static func _part(parent: Node3D, mesh: Mesh, material: Material, at: Vector3, scale: Vector3 = Vector3.ONE, rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.scale = scale
	node.rotation = rotation
	parent.add_child(node)
	return node

static func _gem(radius: float, sides: int = 6) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = sides
	mesh.rings = 3
	return mesh

static func _ring(radius: float, thickness: float) -> TorusMesh:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - thickness
	mesh.outer_radius = radius + thickness
	mesh.rings = 64
	mesh.ring_segments = 6
	return mesh

static func build(spec: Dictionary) -> Dictionary:
	var core_color := Color(str(spec.core))
	var halo_color := Color(str(spec.halo))
	var root := Node3D.new()
	root.name = "Hypergod_" + str(spec.id)
	var body := Node3D.new()
	body.position.y = 2.2
	root.add_child(body)
	var mask_metal := _metal(Color(str(spec.mask)).darkened(.12))
	var dark := _metal(Color("#14141c"), .85, .22)
	var visor := _metal(Color("#07070c"), .9, .12)
	var core_glow := _emissive(core_color.lerp(halo_color, .5), 1.0)
	var halo_glow := _emissive(halo_color, 2.0)
	var shell := _energy(halo_color, .6, 6.0)
	shell.set_shader_parameter("fade", .18)
	# Mantle: an inverted cone with light seams, tapering to a point near the floor.
	var mantle := CylinderMesh.new()
	mantle.top_radius = 1.9
	mantle.bottom_radius = .08
	mantle.height = 4.2
	mantle.radial_segments = 8
	mantle.rings = 1
	_part(body, mantle, dark, Vector3(0, 2.1, 0))
	for k in range(8):
		var a := k * TAU / 8 + TAU / 16
		var seam := _part(body, BoxMesh.new(), halo_glow, Vector3(cos(a) * 1.0, 2.2, sin(a) * 1.0), Vector3(.06, 4.0, .06))
		seam.rotation = Vector3(sin(a) * .42, 0, -cos(a) * .42)
	# Core: faceted gem around a white heart.
	var core := Node3D.new()
	core.position.y = 5.1
	body.add_child(core)
	_part(core, _gem(1.05, 8), core_glow, Vector3.ZERO, Vector3(1, 1.25, 1))
	_part(core, _gem(1.4, 8), shell, Vector3.ZERO, Vector3(1, 1.25, 1))
	_part(core, _gem(.42, 12), _emissive(Color.WHITE, 4.0), Vector3(0, 0, .75))
	# Collar plates that tie the core to the mantle.
	for k in range(6):
		var a := k * TAU / 6
		_part(body, BoxMesh.new(), mask_metal, Vector3(cos(a) * 1.55, 4.35, sin(a) * 1.55), Vector3(.9, .18, .45), Vector3(0, -a, .35))
	# Mask with eye slits and a crown of spires.
	var head := Node3D.new()
	head.position.y = 7.1
	body.add_child(head)
	var face := SphereMesh.new()
	face.radius = .9
	face.height = 1.8
	face.radial_segments = 16
	face.rings = 10
	face.is_hemisphere = false
	_part(head, face, mask_metal, Vector3.ZERO, Vector3(.95, 1.15, .8))
	_part(head, BoxMesh.new(), visor, Vector3(0, .08, .5), Vector3(1.45, .4, .36))
	for side in [-1.0, 1.0]:
		_part(head, BoxMesh.new(), _emissive(halo_color.lightened(.3), 4.0), Vector3(side * .32, .1, .7), Vector3(.38, .08, .05), Vector3(0, side * .25, side * -.12))
	_part(head, BoxMesh.new(), halo_glow, Vector3(0, .62, .64), Vector3(.07, .32, .05))
	for k in range(5):
		var a := (k - 2) * .38
		var spire := CylinderMesh.new()
		spire.top_radius = 0.0
		spire.bottom_radius = .12
		spire.height = .9 + (.5 if k == 2 else 0.0) - absf(k - 2) * .15
		spire.radial_segments = 6
		_part(head, spire, mask_metal, Vector3(sin(a) * .7, .95 + spire.height * .35, -cos(a) * .15), Vector3.ONE, Vector3(0, 0, -a * .6))
	# Halos behind the head and around the core.
	var halos: Array = []
	for k in range(3):
		var halo := Node3D.new()
		halo.position = Vector3(0, 6.0 + k * .5, -.6)
		body.add_child(halo)
		_part(halo, _ring(2.6 + k * .75, .09 + k * .02), halo_glow if k != 1 else core_glow, Vector3.ZERO, Vector3.ONE, Vector3(PI / 2, 0, 0))
		halo.rotation = Vector3(k * .45, k * .9, k * .3)
		halos.append(halo)
	# Floating hands.
	var hands: Array = []
	for side in [-1.0, 1.0]:
		var hand := Node3D.new()
		hand.position = Vector3(side * 3.0, 4.2, .6)
		body.add_child(hand)
		_part(hand, _gem(.45, 6), mask_metal, Vector3.ZERO, Vector3(1, 1.4, .7))
		for f in range(3): _part(hand, CylinderMesh.new(), core_glow, Vector3((f - 1) * .18, -.55, 0), Vector3(.06, .45, .06))
		hands.append(hand)
	# Orbiting shards.
	var orbit := Node3D.new()
	orbit.position.y = 5.1
	body.add_child(orbit)
	for k in range(8):
		var a := k * TAU / 8
		_part(orbit, _gem(.32, 4), core_glow if k % 2 == 0 else mask_metal, Vector3(cos(a) * 4.2, sin(k * 1.7) * .8, sin(a) * 4.2), Vector3(.6, 1.6, .6), Vector3(.3, a, .2))
	return {"root": root, "body": body, "core": core, "head": head, "halos": halos, "hands": hands, "orbit": orbit,
		"core_glow": core_glow, "halo_glow": halo_glow, "shell": shell, "halo_color": halo_color}

static func animate(parts: Dictionary, t: float, charge: float, enraged: bool, motion: bool) -> void:
	var m := 1.0 if motion else 0.0
	(parts.body as Node3D).position.y = 2.2 + sin(t * 1.1) * .25 * m
	var core: Node3D = parts.core
	core.scale = Vector3.ONE * (1.0 + sin(t * 3.0) * .04 * m + charge * .35)
	core.rotation.y = t * .6 * m
	var i := 0
	for halo in parts.halos:
		(halo as Node3D).rotation.z = t * (.25 + i * .15) * (1.6 if enraged else 1.0) * m * (1.0 if i % 2 == 0 else -1.0)
		i += 1
	(parts.orbit as Node3D).rotation.y = t * (.5 if not enraged else 1.1) * m
	var j := 0
	for hand in parts.hands:
		var side := -1.0 if j == 0 else 1.0
		(hand as Node3D).position = Vector3(side * (3.0 - charge * .8), 4.2 + sin(t * 1.4 + j) * .3 * m + charge * 1.2, .6 + charge * .8)
		j += 1
	(parts.core_glow as StandardMaterial3D).emission_energy_multiplier = 1.0 + charge * 2.5
	(parts.shell as ShaderMaterial).set_shader_parameter("fade", .18 + charge * .7)
	var tone: Color = Color("#ff3048") if enraged else parts.halo_color
	var halo_glow: StandardMaterial3D = parts.halo_glow
	halo_glow.albedo_color = tone
	halo_glow.emission = tone

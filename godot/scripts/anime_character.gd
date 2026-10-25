extends RefCounted
## Procedural anime characters in the hyperfuture look (1.58 m, feet at y = 0, facing +Z). Cel-shaded
## parts with an ink contour, large layered eyes (sclera, two-tone iris, pupil, two highlights,
## lash arc, brow), blush, a small smile, and four hair styles (twintails, bob, long, ponytail)
## with bangs, side locks and an ahoge. Accessories: cat-ear headphones, scarf, flower, holo visor,
## star clips. `animate` breathes, blinks, tilts the head, sways the hair and waves.

const ToonShader = preload("res://shaders/anime_toon.gdshader")
const OutlineShader = preload("res://shaders/anime_outline.gdshader")
const FxShader = preload("res://shaders/power_fx.gdshader")

static func _outline(width: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = OutlineShader
	material.set_shader_parameter("width", width)
	return material

static func _toon(color: Color, outline: Material, glow: float = 0.0, gloss: float = .3) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = ToonShader
	material.set_shader_parameter("albedo", color)
	material.set_shader_parameter("shade", color.lerp(Color("#b48ad0"), .45))
	material.set_shader_parameter("glow", glow)
	material.set_shader_parameter("gloss", gloss)
	if outline != null: material.next_pass = outline
	return material

static func _flat(color: Color, alpha: float = 1.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(color, alpha)
	if alpha < 1.0: material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material

static func _energy(color: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = FxShader
	material.set_shader_parameter("tint", color)
	material.set_shader_parameter("bands", .5)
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

static func _sphere(radius: float, segments: int = 20, hemisphere: bool = false) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * (1.0 if hemisphere else 2.0)
	mesh.radial_segments = segments
	mesh.rings = maxi(6, segments / 2)
	mesh.is_hemisphere = hemisphere
	return mesh

static func _capsule(radius: float, height: float) -> CapsuleMesh:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	mesh.rings = 6
	return mesh

static func _cone(top: float, bottom: float, height: float, sides: int = 10) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	return mesh

static func _eye(head: Node3D, side: float, iris: Color, lash: Color, quality: int) -> Node3D:
	var eye := Node3D.new()
	eye.position = Vector3(side * .063, .128, .147)
	eye.rotation.y = side * .32
	head.add_child(eye)
	var seg := 16 if quality > 0 else 10
	_part(eye, _sphere(.042, seg), _flat(Color("#fbfbff")), Vector3.ZERO, Vector3(1, 1.32, .16))
	_part(eye, _sphere(.034, seg), _flat(iris.darkened(.25)), Vector3(0, -.002, .004), Vector3(1, 1.32, .18))
	_part(eye, _sphere(.022, seg), _flat(iris.lightened(.25)), Vector3(0, -.016, .007), Vector3(1.1, .8, .18))
	_part(eye, _sphere(.015, seg), _flat(Color("#1b1028")), Vector3(0, .002, .009), Vector3(1, 1.3, .18))
	_part(eye, _sphere(.011, 10), _flat(Color.WHITE), Vector3(-side * .012, .02, .012), Vector3(1, 1.2, .3))
	_part(eye, _sphere(.006, 8), _flat(Color.WHITE), Vector3(side * .013, -.016, .012), Vector3(1, 1, .3))
	# Lash arc thickening toward the outer corner, and the brow.
	_part(eye, BoxMesh.new(), _flat(lash), Vector3(0, .055, .004), Vector3(.09, .011, .012), Vector3(0, 0, -side * .14))
	_part(eye, BoxMesh.new(), _flat(lash), Vector3(side * .045, .047, .004), Vector3(.026, .01, .012), Vector3(0, 0, -side * .7))
	_part(eye, BoxMesh.new(), _flat(lash.lightened(.15)), Vector3(side * .004, .094, -.004), Vector3(.058, .008, .008), Vector3(0, 0, side * .14))
	return eye

static func _strand(parent: Node3D, material: Material, at: Vector3, length: float, width: float, rotation: Vector3) -> void:
	var pivot := Node3D.new()
	pivot.position = at
	pivot.rotation = rotation
	parent.add_child(pivot)
	_part(pivot, _cone(width, .003, length, 8), material, Vector3(0, -length * .5, 0), Vector3(1, 1, .6))

## Hair chain of shrinking spheres from `start` along `step`; returns the pivot for sway.
static func _tail(parent: Node3D, material: Material, start: Vector3, step: Vector3, count: int, radius: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = start
	parent.add_child(pivot)
	for k in range(count):
		var r := radius * (1.0 - float(k) / (count + 1.5))
		_part(pivot, _sphere(r, 14), material, step * k + Vector3(0, -k * k * .004, 0), Vector3(1, 1.25, 1))
	return pivot

static func build(spec: Dictionary, quality: int) -> Dictionary:
	var ink := _outline(.007 if quality > 0 else .005)
	var skin := _toon(Color(str(spec.skin)), ink, .0, .05)
	var hair := _toon(Color(str(spec.hairColor)).darkened(.08), ink, .0, .18)
	var jacket := _toon(Color(str(spec.jacket)), ink)
	var skirt := _toon(Color(str(spec.skirt)), ink)
	var legs := _toon(Color(str(spec.legs)), ink, .0, .3)
	var accent := Color(str(spec.accent))
	var glow := _energy(accent)
	var root := Node3D.new()
	root.name = "Anime_" + str(spec.id)
	# Legs, boots, skirt with a glowing hem.
	for side in [-1.0, 1.0]:
		_part(root, _capsule(.055, .62), legs, Vector3(side * .075, .42, 0))
		_part(root, _capsule(.064, .22), jacket, Vector3(side * .075, .1, .015), Vector3(1, 1, 1.25))
		_part(root, _cone(.066, .066, .02, 16), glow, Vector3(side * .075, .2, .015))
	_part(root, _cone(.13, .245, .3, 18), skirt, Vector3(0, .8, 0))
	var hem := TorusMesh.new()
	hem.inner_radius = .236
	hem.outer_radius = .248
	hem.rings = 32
	hem.ring_segments = 4
	_part(root, hem, glow, Vector3(0, .66, 0))
	# Torso with an emblem, neck.
	var torso := _part(root, _capsule(.12, .42), jacket, Vector3(0, 1.08, 0), Vector3(.9, 1, .74))
	_part(root, _cone(.032, .032, .01, 6), glow, Vector3(0, 1.17, .096), Vector3.ONE, Vector3(PI / 2, 0, 0))
	_part(root, _cone(.034, .036, .1, 12), skin, Vector3(0, 1.3, 0))
	# Arms on shoulder pivots, so they can wave.
	var arms: Array = []
	for side in [-1.0, 1.0]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(side * .15, 1.25, 0)
		shoulder.rotation.z = side * .12
		root.add_child(shoulder)
		_part(shoulder, _sphere(.043, 12), jacket, Vector3.ZERO)
		_part(shoulder, _capsule(.04, .48), jacket, Vector3(0, -.24, 0))
		_part(shoulder, _cone(.044, .044, .02, 12), glow, Vector3(0, -.42, 0))
		_part(shoulder, _sphere(.042, 12), skin, Vector3(0, -.5, 0))
		arms.append(shoulder)
	# Head on a neck pivot.
	var head := Node3D.new()
	head.position = Vector3(0, 1.34, 0)
	root.add_child(head)
	var segments := 28 if quality > 0 else 18
	_part(head, _sphere(.165, segments), skin, Vector3(0, .15, 0), Vector3(1, 1.05, .98))
	var lash := Color(str(spec.hairColor)).darkened(.65)
	var eyes: Array = [_eye(head, -1.0, Color(str(spec.eyeColor)), lash, quality), _eye(head, 1.0, Color(str(spec.eyeColor)), lash, quality)]
	for side in [-1.0, 1.0]:
		_part(head, _sphere(.028, 10), _flat(Color("#ff8fb0"), .55), Vector3(side * .097, .083, .132), Vector3(1.3, .5, .15), Vector3(0, side * .6, 0))
	var mouth := _flat(Color("#c4506e"))
	_part(head, BoxMesh.new(), mouth, Vector3(0, .052, .16), Vector3(.022, .005, .006))
	for side in [-1.0, 1.0]: _part(head, BoxMesh.new(), mouth, Vector3(side * .013, .056, .158), Vector3(.01, .005, .006), Vector3(0, 0, side * .55))
	# Hair: tilted cap leaving the face open, back volume, bangs, side locks, ahoge.
	_part(head, _sphere(.178, segments, true), hair, Vector3(0, .155, -.005), Vector3(1.06, 1.06, 1.08), Vector3(-.38, 0, 0))
	_part(head, _sphere(.17, segments), hair, Vector3(0, .12, -.05), Vector3(1.05, .98, .92))
	for i in range(-3, 4):
		var lean := float(i)
		_strand(head, hair, Vector3(lean * .04, .265 - absf(lean) * .008, .128 - absf(lean) * .014), .13 + (.02 if i % 2 == 0 else 0.0), .03, Vector3(.42, 0, -lean * .09))
	for side in [-1.0, 1.0]: _strand(head, hair, Vector3(side * .148, .2, .05), .27, .034, Vector3(.08, 0, side * .06))
	_strand(head, hair, Vector3(0, .325, .02), .08, .012, Vector3(-.5, 0, 2.4))
	var tails: Array = []
	match str(spec.hair):
		"twintails":
			for side in [-1.0, 1.0]:
				tails.append(_tail(head, hair, Vector3(side * .16, .22, -.06), Vector3(side * .02, -.075, -.018), 8, .065))
				_part(head, _cone(.0, .04, .07, 8), glow, Vector3(side * .17, .25, -.05), Vector3.ONE, Vector3(0, 0, side * 1.2))
				_part(head, _cone(.0, .04, .07, 8), glow, Vector3(side * .19, .2, -.05), Vector3.ONE, Vector3(0, 0, side * 2.0))
		"ponytail":
			tails.append(_tail(head, hair, Vector3(0, .25, -.16), Vector3(0, -.07, -.03), 9, .07))
			_part(head, _cone(.03, .03, .03, 12), glow, Vector3(0, .26, -.16), Vector3.ONE, Vector3(PI / 2.5, 0, 0))
		"bob":
			_part(head, _sphere(.19, segments), hair, Vector3(0, .06, -.035), Vector3(1.08, 1.0, .98))
			for side in [-1.0, 1.0]: _part(head, _sphere(.07, 14), hair, Vector3(side * .135, .03, .03), Vector3(.8, 1.55, .9))
		"long":
			var curtain := Node3D.new()
			curtain.position = Vector3(0, .12, -.08)
			head.add_child(curtain)
			_part(curtain, _capsule(.16, .78), hair, Vector3(0, -.3, -.02), Vector3(1.05, 1, .4))
			tails.append(curtain)
	match str(spec.get("accessory", "")):
		"catphones":
			for side in [-1.0, 1.0]:
				_part(head, _cone(.0, .046, .09, 4), jacket, Vector3(side * .1, .31, -.01), Vector3(1, 1, .6), Vector3(0, 0, -side * .35))
				_part(head, _cone(.0, .026, .055, 4), _flat(Color("#ff8fc8")), Vector3(side * .1, .3, .006), Vector3(1, 1, .4), Vector3(0, 0, -side * .35))
				_part(head, _cone(.052, .052, .035, 16), jacket, Vector3(side * .176, .15, 0), Vector3.ONE, Vector3(0, 0, PI / 2))
				_part(head, _cone(.038, .038, .038, 16), glow, Vector3(side * .18, .15, 0), Vector3.ONE, Vector3(0, 0, PI / 2))
		"scarf":
			var wrap := TorusMesh.new()
			wrap.inner_radius = .05
			wrap.outer_radius = .085
			_part(root, wrap, _toon(accent, ink), Vector3(0, 1.3, 0), Vector3(1, .8, 1))
			_part(root, BoxMesh.new(), _toon(accent, ink), Vector3(.05, 1.17, .07), Vector3(.05, .2, .02), Vector3(0, 0, .15))
		"flower":
			for k in range(5): _part(head, _sphere(.018, 8), _toon(Color("#ffb3d9"), ink), Vector3(.12, .27, .07) + Vector3(cos(k * TAU / 5), sin(k * TAU / 5), 0) * .022)
			_part(head, _sphere(.012, 8), _toon(Color("#ffe066"), ink), Vector3(.12, .27, .078))
		"visor":
			_part(head, BoxMesh.new(), _energy(accent), Vector3(0, .14, .172), Vector3(.3, .05, .008), Vector3(-.08, 0, 0))
			for side in [-1.0, 1.0]: _part(head, BoxMesh.new(), jacket, Vector3(side * .155, .14, .09), Vector3(.02, .045, .11))
		"stars":
			for side in [-1.0, 1.0]:
				for k in range(2): _part(head, BoxMesh.new(), glow, Vector3(side * .13, .27, .07), Vector3(.05, .012, .012), Vector3(0, 0, PI / 4 + k * PI / 2))
	return {"root": root, "head": head, "eyes": eyes, "arms": arms, "tails": tails, "torso": torso, "phase": float(hash(str(spec.id)) % 1000) / 160.0}

## Idle life: breathing, blinking, head tilt, hair sway; `wave` 0..1 raises the right arm.
static func animate(parts: Dictionary, t: float, wave: float, motion: bool) -> void:
	var phase := float(parts.phase)
	var m := 1.0 if motion else 0.0
	(parts.torso as Node3D).scale.y = 1.0 + sin(t * 2.1 + phase) * .012 * m
	var head: Node3D = parts.head
	head.rotation = Vector3(sin(t * .6 + phase) * .03 * m, sin(t * .4 + phase) * .08 * m, sin(t * .8 + phase) * .07 * m)
	var blink := fmod(t + phase * 3.0, 3.7) < .12
	for eye in parts.eyes: (eye as Node3D).scale.y = .12 if blink else 1.0
	var i := 0
	for tail in parts.tails:
		(tail as Node3D).rotation = Vector3(sin(t * 1.3 + i) * .08 * m, 0, sin(t * 1.6 + i + phase) * .12 * m)
		i += 1
	# arms[0] sits at -X, the character's right side (she faces +Z); a negative roll lifts it outward.
	var right: Node3D = parts.arms[0]
	right.rotation.z = lerpf(-.12, -2.5 + sin(t * 8.0) * .25 * m, wave)
	var left: Node3D = parts.arms[1]
	left.rotation.z = .12 + sin(t * 1.1 + phase) * .03 * m

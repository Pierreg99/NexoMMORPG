extends RefCounted
## Procedural hyperfuture weapons, built like the imported weapons: grip at the origin, the weapon
## along +Y, its flat in the X axis. Blades are faceted lofts with a diamond cross-section, a raised
## ridge and a sharpened curve to the tip; their glowing cores, rings and vents use the additive
## energy shader. Plasmaklinge (curved energy katana), Gravhammer (hex head with a gravity ring),
## Pulsspeer (spear with side prongs and pulse rings).

const FxShader = preload("res://shaders/power_fx.gdshader")
const Architecture = preload("res://scripts/architecture.gd")

static func _metal(color: Color, metallic: float = .85, roughness: float = .3) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material

static func _energy(color: Color, bands: float = .4) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = FxShader
	material.set_shader_parameter("tint", color)
	material.set_shader_parameter("bands", bands)
	material.set_shader_parameter("speed", 6.0)
	return material

static func _add(parent: Node3D, mesh: Mesh, material: Material, at: Vector3 = Vector3.ZERO, rotation: Vector3 = Vector3.ZERO, scale: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.rotation = rotation
	node.scale = scale
	parent.add_child(node)
	return node

static func _cylinder(top: float, bottom: float, height: float, sides: int = 16) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	return mesh

static func _torus(radius: float, thickness: float) -> TorusMesh:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - thickness
	mesh.outer_radius = radius + thickness
	mesh.rings = 40
	mesh.ring_segments = 8
	return mesh

## Faceted blade from y = 0 to `length`: diamond section (edges in ±X, ridges in ±Z), width easing
## to a point, the tip swept toward +X by `sweep` metres. Flat-shaded so every facet reads crisply.
static func blade(length: float, width: float, thickness: float, sweep: float, steps: int = 18) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rows: Array = []
	for i in range(steps + 1):
		var t := float(i) / steps
		var w := width * (1.0 - pow(t, 3.2)) * (1.0 - .12 * t)
		var d := thickness * (1.0 - pow(t, 2.4))
		var x := sweep * t * t
		var y := length * t
		rows.append([Vector3(x - w * .5, y, 0), Vector3(x, y, d * .5), Vector3(x + w * .5, y, 0), Vector3(x, y, -d * .5)])
	for i in range(steps):
		for k in range(4):
			var j := (k + 1) % 4
			var a: Vector3 = rows[i][k]
			var b: Vector3 = rows[i][j]
			var c: Vector3 = rows[i + 1][j]
			var e: Vector3 = rows[i + 1][k]
			var mid := (a + c) * .5
			var axis := Vector3((rows[i][0].x + rows[i][2].x) * .5, mid.y, 0)
			var out := mid - axis
			var normal := (a - c).cross(a - b)
			var corners := [a, b, c, e] if normal.dot(out) >= 0 else [a, e, c, b]
			for index in [0, 1, 2, 0, 2, 3]: st.add_vertex(corners[index])
	# Flat base cap so the blade seats cleanly in the guard.
	var base: Array = rows[0]
	for tri in [[base[0], base[3], base[2]], [base[0], base[2], base[1]]]:
		var n: Vector3 = (tri[0] - tri[2]).cross(tri[0] - tri[1])
		var order: Array = tri if n.dot(Vector3.DOWN) >= 0 else [tri[0], tri[2], tri[1]]
		for p in order: st.add_vertex(p)
	st.generate_normals()
	return st.commit()

static func _grip(root: Node3D, length: float, radius: float, wrap: Material, metal: Material, glow: Material) -> void:
	_add(root, _cylinder(radius, radius, length), wrap, Vector3(0, length * .5, 0))
	# Wrap bands and a glowing pommel.
	for k in range(5): _add(root, _cylinder(radius * 1.12, radius * 1.12, .012, 12), metal, Vector3(0, length * (.12 + k * .19), 0))
	_add(root, _cylinder(radius * .8, radius * 1.25, .06, 6), metal, Vector3(0, .0, 0))
	var pommel := SphereMesh.new()
	pommel.radius = radius * .7
	pommel.height = radius * 1.4
	_add(root, pommel, glow, Vector3(0, -.04, 0))

static func build(id: String) -> Node3D:
	var root := Node3D.new()
	root.name = id
	match id:
		"item-plasmablade":
			var steel := _metal(Color("#c9d6e2"), .9, .18)
			var dark := _metal(Color("#141a22"), .7, .4)
			var core := _energy(Color("#4ff3ff"), .6)
			var shell := _energy(Color("#4ff3ff").darkened(.35), .0)
			_grip(root, .26, .022, dark, steel, core)
			# Hexagonal guard with a glowing inlay.
			_add(root, _cylinder(.075, .075, .03, 6), steel, Vector3(0, .29, 0), Vector3(0, 0, 0), Vector3(1.4, 1, .55))
			_add(root, _cylinder(.05, .05, .034, 6), core, Vector3(0, .29, 0), Vector3.ZERO, Vector3(1.4, 1, .6))
			# Steel spine with an energy edge: a slim core blade inside a wider translucent plasma shell.
			_add(root, blade(.98, .05, .018, .07), steel, Vector3(0, .305, 0))
			_add(root, blade(1.0, .085, .008, .075), core, Vector3(0, .3, 0))
			_add(root, blade(1.04, .13, .022, .08), shell, Vector3(0, .29, 0))
		"item-gravhammer":
			var alloy := _metal(Color("#8a93a3"), .85, .32)
			var dark := _metal(Color("#121820"), .7, .45)
			var core := _energy(Color("#9b7bff"), .5)
			_grip(root, .34, .026, dark, alloy, core)
			_add(root, _cylinder(.02, .024, .78, 12), alloy, Vector3(0, .73, 0))
			for k in range(3): _add(root, _cylinder(.032, .032, .02, 12), core, Vector3(0, .5 + k * .18, 0))
			# Hexagonal head across X with chamfered striking faces and glowing vents.
			_add(root, _cylinder(.11, .11, .38, 6), alloy, Vector3(0, 1.2, 0), Vector3(0, 0, PI / 2))
			for side in [-1.0, 1.0]:
				_add(root, _cylinder(.085, .11, .04, 6), dark, Vector3(side * .21, 1.2, 0), Vector3(0, 0, PI / 2 * side))
				_add(root, _cylinder(.047, .047, .01, 6), core, Vector3(side * .232, 1.2, 0), Vector3(0, 0, PI / 2))
			for k in range(3): _add(root, Architecture.beveled_box(Vector3(.24, .014, .04), .005), core, Vector3(0, 1.2 + (k - 1) * .045, .093))
			# The gravity ring orbits the head.
			_add(root, _torus(.19, .011), core, Vector3(0, 1.2, 0), Vector3(PI / 2, 0, .35))
		"item-pulsespear":
			var gold := _metal(Color("#d9b46a"), .9, .25)
			var dark := _metal(Color("#161b22"), .7, .4)
			var core := _energy(Color("#ffd166"), .7)
			_grip(root, .3, .02, dark, gold, core)
			_add(root, _cylinder(.018, .02, 1.4, 12), dark, Vector3(0, 1.0, 0))
			for k in range(3): _add(root, _torus(.035, .006), core, Vector3(0, 1.55 + k * .06, 0))
			_add(root, _cylinder(.03, .045, .08, 8), gold, Vector3(0, 1.72, 0))
			# Main tip and two swept side prongs.
			_add(root, blade(.42, .07, .02, .0), gold, Vector3(0, 1.76, 0))
			_add(root, blade(.38, .03, .006, .0), core, Vector3(0, 1.77, 0))
			for side in [-1.0, 1.0]:
				_add(root, blade(.16, .03, .012, .0), gold, Vector3(side * .03, 1.74, 0), Vector3(0, 0, -side * .55))
	return root

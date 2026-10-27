extends RefCounted
## Procedural hyperfuture weapons, built like the imported weapons: grip at the origin, the weapon
## along +Y, its flat in the X axis. Blades are faceted lofts with a diamond cross-section, a raised
## ridge and a sharpened curve to the tip; their glowing cores, rings and vents use the additive
## energy shader. Plasmaklinge (curved energy katana), Gravhammer (hex head with a gravity ring),
## Pulsspeer (spear with side prongs and pulse rings). Realm weapons: Seelensense (scythe with a soul
## edge), Seraphklinge (golden longsword with a winged guard), Infernoaxt (obsidian axe with lava veins),
## Sternenlanze (silver lance with a star core), Prismaklinge (crystal blade in shifting colours).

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
		"item-soulscythe":
			var bone := _metal(Color("#d8ceb2"), .1, .7)
			var dark := _metal(Color("#14181c"), .7, .35)
			var soul := _energy(Color("#5af0d0"), .6)
			_grip(root, .3, .022, dark, bone, soul)
			_add(root, _cylinder(.019, .022, 1.5, 10), dark, Vector3(0, 1.0, 0))
			for k in range(4): _add(root, _torus(.03, .006), soul, Vector3(0, .45 + k * .32, 0))
			_add(root, _cylinder(.035, .03, .1, 8), bone, Vector3(0, 1.75, 0))
			# The curved blade leaves the shaft sideways and sweeps down.
			_add(root, blade(.85, .14, .018, -.32), dark, Vector3(0, 1.74, 0), Vector3(0, 0, -PI * .5))
			_add(root, blade(.86, .07, .006, -.33), soul, Vector3(0, 1.73, 0), Vector3(0, 0, -PI * .5))
		"item-seraphblade":
			var gold := _metal(Color("#e8c060"), .95, .2)
			var steel := _metal(Color("#f2f0ea"), .9, .12)
			var light := _energy(Color("#ffe08a"), .5)
			_grip(root, .24, .021, _metal(Color("#f4ecd8"), .2, .6), gold, light)
			# Feathered wing guard: four swept vanes per side.
			for side in [-1.0, 1.0]:
				for k in range(4):
					_add(root, blade(.12 + k * .03, .035, .01, .0), gold, Vector3(side * .02, .27 + k * .005, 0), Vector3(0, 0, -side * (1.05 + k * .22)))
			_add(root, blade(1.02, .07, .02, .0), steel, Vector3(0, .29, 0))
			_add(root, blade(.9, .02, .022, .0), light, Vector3(0, .32, 0))
		"item-infernoaxe":
			var obsidian := _metal(Color("#140c10"), .4, .14)
			var iron := _metal(Color("#3a3434"), .85, .4)
			var lava := _energy(Color("#ff4a12"), .7)
			_grip(root, .34, .027, iron, obsidian, lava)
			_add(root, _cylinder(.022, .026, .8, 10), obsidian, Vector3(0, .74, 0))
			for k in range(3): _add(root, _torus(.034, .007), lava, Vector3(0, .5 + k * .16, 0))
			# Double-bitted head: two bits flaring from the haft to a tall edge, the edges glowing.
			for side in [-1.0, 1.0]:
				_add(root, _cylinder(.19, .05, .3, 4), obsidian, Vector3(side * .17, 1.14, 0), Vector3(0, 0, -side * PI * .5), Vector3(1, 1, .2))
				_add(root, Architecture.beveled_box(Vector3(.03, .37, .045), .006), lava, Vector3(side * .325, 1.14, 0))
				_add(root, _cylinder(.1, .03, .2, 4), lava, Vector3(side * .13, 1.14, 0), Vector3(0, 0, -side * PI * .5), Vector3(1, 1, .24))
			_add(root, _cylinder(.05, .05, .18, 8), iron, Vector3(0, 1.14, 0))
			_add(root, blade(.18, .05, .03, .0), obsidian, Vector3(0, 1.22, 0))
		"item-starlance":
			var silver := _metal(Color("#dfe6f0"), .95, .15)
			var deep := _metal(Color("#1a2238"), .7, .35)
			var star := _energy(Color("#a8c8ff"), .7)
			_grip(root, .3, .02, deep, silver, star)
			_add(root, _cylinder(.017, .022, 1.55, 12), silver, Vector3(0, 1.07, 0))
			var core := SphereMesh.new()
			core.radius = .05
			core.height = .1
			_add(root, core, star, Vector3(0, 1.86, 0))
			_add(root, _torus(.07, .008), silver, Vector3(0, 1.86, 0), Vector3(PI * .5, 0, 0))
			_add(root, _torus(.07, .008), silver, Vector3(0, 1.86, 0), Vector3(PI * .5, PI * .5, 0))
			_add(root, blade(.5, .06, .022, .0), silver, Vector3(0, 1.9, 0))
			_add(root, blade(.46, .025, .024, .0), star, Vector3(0, 1.92, 0))
		"item-prismblade":
			var crystal := _energy(Color("#ff8ad8"), .3)
			var facet := _energy(Color("#8ae0ff"), .5)
			var silver := _metal(Color("#e8e0f4"), .85, .2)
			_grip(root, .22, .02, _metal(Color("#5a4ab0"), .4, .4), silver, facet)
			_add(root, _cylinder(.07, .07, .03, 6), silver, Vector3(0, .25, 0), Vector3.ZERO, Vector3(1.3, 1, .6))
			_add(root, blade(.86, .1, .03, .04), crystal, Vector3(0, .26, 0))
			_add(root, blade(.7, .05, .034, .03), facet, Vector3(0, .3, 0))
			for side in [-1.0, 1.0]: _add(root, blade(.16, .03, .015, .0), facet, Vector3(side * .05, .26, 0), Vector3(0, 0, -side * .5))
	return root

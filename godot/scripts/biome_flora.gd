extends RefCounted
## Procedural vegetation and set dressing for all twelve regions.
## Every kind is real geometry with baked vertex color/occlusion, scattered with chunked
## MultiMeshes. Gameplay clearings, trails, water lines and landmark districts stay free.

const FoliageShader = preload("res://shaders/foliage.gdshader")
const SPAN := 78.0
const CHUNK := 32.0
const FLORA_LAYER := 8
# Fractions of authored non-solid instances per Performance / Balanced / Cinematic.
const DENSITY := [.25, .6, 1.0]

# ---------------------------------------------------------------- geometry helpers

static func _vert(st: SurfaceTool, p: Vector3, n: Vector3, c: Color, uv: Vector2 = Vector2.ZERO) -> void:
	st.set_normal(n.normalized())
	st.set_color(c)
	st.set_uv(uv)
	st.add_vertex(p)

static func _flat_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color, interior: Vector3 = Vector3.INF) -> void:
	# The facet normal points away from an interior reference; _commit() then winds it as a front face.
	var n := (b - a).cross(c - a).normalized()
	if interior.is_finite() and n.dot((a + b + c) / 3.0 - interior) < 0: n = -n
	_vert(st, a, n, ca)
	_vert(st, b, n, cb)
	_vert(st, c, n, cc)

static func _commit(st: SurfaceTool, mesh: ArrayMesh = null) -> ArrayMesh:
	# Godot treats clockwise triangles as front faces. Every triangle is reordered to match the
	# normal it was authored with, so lighting, culling and double-sided flipping stay correct.
	var arrays := st.commit_to_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for i in range(0, vertices.size() - 2, 3):
		var facing := (vertices[i + 1] - vertices[i]).cross(vertices[i + 2] - vertices[i])
		if facing.dot(normals[i] + normals[i + 1] + normals[i + 2]) <= 0: continue
		var v := vertices[i + 1]
		vertices[i + 1] = vertices[i + 2]
		vertices[i + 2] = v
		var n := normals[i + 1]
		normals[i + 1] = normals[i + 2]
		normals[i + 2] = n
		var c := colors[i + 1]
		colors[i + 1] = colors[i + 2]
		colors[i + 2] = c
		var uv := uvs[i + 1]
		uvs[i + 1] = uvs[i + 2]
		uvs[i + 2] = uv
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	if mesh == null: mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

static func _shade(color: Color, amount: float) -> Color:
	return Color(color.r * amount, color.g * amount, color.b * amount, 1)

static func _tube(st: SurfaceTool, points: Array, radii: Array, sides: int, bottom: Color, top: Color, rib: float = 1.0, v_scale: float = .5) -> void:
	# Tapered tube along a polyline with parallel-transported frames (no twisting).
	var count := points.size()
	var tangent: Vector3 = (points[1] - points[0]).normalized()
	var u := tangent.cross(Vector3.RIGHT if absf(tangent.y) > .9 else Vector3.UP).normalized()
	var rings: Array = []
	var length := 0.0
	var lengths: Array = []
	for i in range(count):
		if i > 0: length += (points[i] - points[i - 1]).length()
		lengths.append(length)
		var t: Vector3 = (points[mini(i + 1, count - 1)] - points[maxi(i - 1, 0)]).normalized()
		u = (u - t * u.dot(t)).normalized()
		var v := t.cross(u)
		var ring: Array = []
		for s in range(sides + 1):
			var a := TAU * s / sides
			var r: float = radii[i] * (rib if s % 2 == 1 else 1.0)
			var dir := (u * cos(a) + v * sin(a))
			ring.append([points[i] + dir * r, dir])
		rings.append(ring)
	for i in range(count - 1):
		var c0 := bottom.lerp(top, float(i) / (count - 1))
		var c1 := bottom.lerp(top, float(i + 1) / (count - 1))
		for s in range(sides):
			var a0: Array = rings[i][s]
			var a1: Array = rings[i][s + 1]
			var b0: Array = rings[i + 1][s]
			var b1: Array = rings[i + 1][s + 1]
			var u0 := float(s) / sides
			var u1 := float(s + 1) / sides
			_vert(st, a0[0], a0[1], c0, Vector2(u0, lengths[i] * v_scale))
			_vert(st, b0[0], b0[1], c1, Vector2(u0, lengths[i + 1] * v_scale))
			_vert(st, a1[0], a1[1], c0, Vector2(u1, lengths[i] * v_scale))
			_vert(st, a1[0], a1[1], c0, Vector2(u1, lengths[i] * v_scale))
			_vert(st, b0[0], b0[1], c1, Vector2(u0, lengths[i + 1] * v_scale))
			_vert(st, b1[0], b1[1], c1, Vector2(u1, lengths[i + 1] * v_scale))

static func _branch(random: RandomNumberGenerator, start: Vector3, direction: Vector3, length: float, segments: int, curl: float) -> Array:
	var points: Array = [start]
	var dir := direction.normalized()
	var at := start
	for i in range(segments):
		dir = (dir + Vector3(random.randf_range(-curl, curl), random.randf_range(-curl * .3, curl * .5), random.randf_range(-curl, curl))).normalized()
		at += dir * (length / segments)
		points.append(at)
	return points

static func _taper(count: int, base: float, top: float) -> Array:
	var radii: Array = []
	for i in range(count): radii.append(lerpf(base, top, pow(float(i) / (count - 1), .85)))
	return radii

static func _blob(st: SurfaceTool, center: Vector3, size: Vector3, seed_value: int, color: Color, cards: int = 0, card_size: float = .4) -> void:
	# A noise-deformed canopy lump with occlusion toward its underside, plus optional leaf cards.
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 2.1
	var rings := 6
	var radial := 10
	var grid: Array = []
	for r in range(rings + 1):
		var row: Array = []
		var phi := PI * r / rings
		for s in range(radial + 1):
			var theta := TAU * s / radial
			var n := Vector3(sin(phi) * cos(theta), cos(phi), sin(phi) * sin(theta))
			var p := n * (1.0 + noise.get_noise_3dv(n * 1.7) * .35)
			p.y = maxf(p.y, -.55)
			row.append([center + p * size, n, _shade(color, lerpf(.5, 1.12, (n.y + 1) * .5))])
		grid.append(row)
	for r in range(rings):
		for s in range(radial):
			for q in [[r, s], [r + 1, s], [r, s + 1], [r, s + 1], [r + 1, s], [r + 1, s + 1]]:
				var e: Array = grid[q[0]][q[1]]
				_vert(st, e[0], e[1], e[2])
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	for i in range(cards):
		var n := Vector3(random.randf_range(-1, 1), random.randf_range(-.35, 1), random.randf_range(-1, 1)).normalized()
		var at := center + n * size * random.randf_range(.88, 1.12)
		var side := n.cross(Vector3.UP if absf(n.y) < .95 else Vector3.RIGHT).normalized() * card_size
		var up := n.cross(side).normalized() * card_size
		var shade := _shade(color, lerpf(.62, 1.22, (n.y + 1) * .5) * random.randf_range(.85, 1.1))
		var nn := (n + Vector3.UP * .6).normalized()
		_vert(st, at - side - up * .3, nn, shade)
		_vert(st, at + side - up * .3, nn, shade)
		_vert(st, at + up * 1.1, nn, shade.lightened(.08))

static func _blade(st: SurfaceTool, base: Vector3, direction: Vector2, height: float, width: float, bend: float, bottom: Color, top: Color, segments: int = 3) -> void:
	var side := Vector3(-direction.y, 0, direction.x) * width
	var previous_l := base - side
	var previous_r := base + side
	for i in range(1, segments + 1):
		var t := float(i) / segments
		var center := base + Vector3(direction.x * bend * t * t, height * t, direction.y * bend * t * t)
		var w := 1.0 - t * (.92 if i == segments else .55)
		var l := center - side * w
		var r := center + side * w
		var n := (Vector3(direction.x, 0, direction.y) * -.4 + Vector3.UP).normalized()
		var c0 := bottom.lerp(top, float(i - 1) / segments)
		var c1 := bottom.lerp(top, t)
		_vert(st, previous_l, n, c0)
		_vert(st, previous_r, n, c0)
		_vert(st, r, n, c1)
		_vert(st, previous_l, n, c0)
		_vert(st, r, n, c1)
		_vert(st, l, n, c1)
		previous_l = l
		previous_r = r

static func _prism(st: SurfaceTool, base: Vector3, axis: Vector3, radius: float, height: float, tip: float, sides: int, bottom: Color, top: Color) -> void:
	# Faceted prism with an optional pointed tip; flat normals keep crystal and basalt facets crisp.
	axis = axis.normalized()
	var u := axis.cross(Vector3.RIGHT if absf(axis.y) < .9 else Vector3.FORWARD).normalized()
	var v := axis.cross(u)
	var low: Array = []
	var high: Array = []
	for s in range(sides):
		var a := TAU * s / sides
		var d := u * cos(a) + v * sin(a)
		low.append(base + d * radius)
		high.append(base + d * radius * .92 + axis * height)
	var apex := base + axis * (height + tip)
	var mid := bottom.lerp(top, .7)
	var core := base + axis * height * .5
	for s in range(sides):
		var n := (s + 1) % sides
		_flat_tri(st, low[s], high[s], low[n], bottom, mid, bottom, core)
		_flat_tri(st, low[n], high[s], high[n], bottom, mid, mid, core)
		if tip > .001: _flat_tri(st, high[s], apex, high[n], mid, top, mid, core)
		else: _flat_tri(st, high[s], base + axis * height, high[n], top, top, top, core)

# ---------------------------------------------------------------- flora kinds

static func grass(seed_value: int, bottom: Color, top: Color, blades: int = 11, height: float = .55, width: float = .035, spread: float = .28, bend: float = .22) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	for i in range(blades):
		var a := random.randf() * TAU
		var dir := Vector2(cos(a), sin(a))
		var base := Vector3(dir.x, 0, dir.y) * random.randf() * spread
		_blade(st, base, dir, height * random.randf_range(.6, 1.15), width * random.randf_range(.8, 1.2), bend * random.randf_range(.5, 1.4), _shade(bottom, random.randf_range(.85, 1.1)), _shade(top, random.randf_range(.85, 1.12)))
	return _commit(st)

static func flower(seed_value: int, petal: Color, center: Color, stem: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	for f in range(random.randi_range(3, 5)):
		var base := Vector3(random.randf_range(-.18, .18), 0, random.randf_range(-.18, .18))
		var h := random.randf_range(.25, .48)
		var lean := Vector3(random.randf_range(-.06, .06), 0, random.randf_range(-.06, .06))
		_tube(st, [base, base + lean * .5 + Vector3.UP * h * .5, base + lean + Vector3.UP * h], [.012, .01, .008], 4, _shade(stem, .6), stem)
		var head := base + lean + Vector3.UP * h
		var petals := 5 + random.randi_range(0, 2)
		var tint := _shade(petal, random.randf_range(.88, 1.1))
		for p in range(petals):
			var a := TAU * p / petals + random.randf() * .2
			var out := Vector3(cos(a), .28, sin(a)) * .075
			var side := Vector3(-sin(a), 0, cos(a)) * .03
			_flat_tri(st, head, head + out + side, head + out * 1.35, tint.darkened(.15), tint, tint.lightened(.1), head - Vector3.UP)
			_flat_tri(st, head, head + out * 1.35, head + out - side, tint.darkened(.15), tint.lightened(.1), tint, head - Vector3.UP)
		_prism(st, head - Vector3.UP * .01, Vector3.UP, .022, .02, .012, 5, center, center.lightened(.2))
		for leaf in range(2):
			var a := random.randf() * TAU
			_blade(st, base + Vector3.UP * .02, Vector2(cos(a), sin(a)), .14, .02, .08, _shade(stem, .7), stem, 2)
	return _commit(st)

static func shrub(seed_value: int, leaf: Color, lumps: int = 4) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	for i in range(lumps):
		var a := TAU * i / lumps + random.randf() * .6
		var r := random.randf_range(.15, .4)
		var size := random.randf_range(.38, .58)
		_blob(st, Vector3(cos(a) * r, size * .72, sin(a) * r), Vector3(size, size * .8, size), seed_value + i * 31, _shade(leaf, random.randf_range(.88, 1.1)), 16, .16)
	return _commit(st)

static func broadleaf(seed_value: int, bark: Color, leaf: Color, height: float = 6.5) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var canopy := SurfaceTool.new()
	canopy.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trunk := _branch(random, Vector3.ZERO, Vector3.UP, height * .62, 5, .08)
	# Root flare: the first ring is wider and sunk below the terrain line.
	trunk[0] = Vector3(0, -.25, 0)
	var radii := _taper(trunk.size(), .42, .17)
	radii[0] = .55
	_tube(wood, trunk, radii, 9, _shade(bark, .55), bark)
	var crown: Vector3 = trunk[trunk.size() - 1]
	var ends: Array = [crown + Vector3.UP * .6]
	for b in range(4):
		var a := TAU * b / 4 + random.randf() * .7
		var start: Vector3 = trunk[3 + b % 2]
		var limb := _branch(random, start, Vector3(cos(a), .9, sin(a)), height * random.randf_range(.26, .36), 3, .14)
		_tube(wood, limb, _taper(limb.size(), .16, .05), 6, _shade(bark, .7), bark)
		ends.append(limb[limb.size() - 1])
	for i in range(ends.size()):
		var size := height * random.randf_range(.2, .26) * (1.2 if i == 0 else 1.0)
		_blob(canopy, ends[i], Vector3(size, size * .78, size), seed_value + i * 17, _shade(leaf, random.randf_range(.86, 1.08)), 44, .34)
	var mesh := _commit(wood)
	_commit(canopy, mesh)
	return mesh

static func conifer(seed_value: int, bark: Color, needles: Color, snow: bool = false, height: float = 9.0) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var crown := SurfaceTool.new()
	crown.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tube(wood, [Vector3(0, -.3, 0), Vector3(0, height * .3, 0), Vector3(0, height * .95, 0)], [.36, .24, .05], 8, _shade(bark, .55), bark)
	var tiers := 6
	for t in range(tiers):
		var k := float(t) / tiers
		var top := height * lerpf(.42, 1.04, k) + .6
		var bottom := height * lerpf(.18, .78, k)
		var radius := height * lerpf(.3, .07, k) * random.randf_range(.92, 1.08)
		var segments := 12
		var apex := Vector3(random.randf_range(-.05, .05), top, random.randf_range(-.05, .05))
		var rim: Array = []
		for s in range(segments):
			var a := TAU * s / segments + t * .4
			var r := radius * (1.0 if s % 2 == 0 else .74) * random.randf_range(.9, 1.1)
			rim.append(Vector3(cos(a) * r, bottom - (.35 if s % 2 == 0 else 0.0) * radius * .5, sin(a) * r))
		var inner := Vector3(0, bottom + (top - bottom) * .25, 0)
		for s in range(segments):
			var n := (s + 1) % segments
			var c_top := _shade(needles, 1.12)
			if snow: c_top = Color("#e9f1f4")
			var c_rim := _shade(needles, .9)
			if snow and s % 2 == 1: c_rim = Color("#cfdde2")
			_flat_tri(crown, apex, rim[n], rim[s], c_top, c_rim, c_rim, Vector3(0, bottom - radius, 0))
			_flat_tri(crown, inner, rim[s], rim[n], _shade(needles, .38), _shade(needles, .55), _shade(needles, .55), inner + Vector3.UP * radius)
	var mesh := _commit(wood)
	_commit(crown, mesh)
	return mesh

static func dead_tree(seed_value: int, bark: Color, height: float = 5.5) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trunk := _branch(random, Vector3(0, -.25, 0), Vector3(random.randf_range(-.15, .15), 1, random.randf_range(-.15, .15)), height, 6, .12)
	_tube(st, trunk, _taper(trunk.size(), .34, .04), 8, _shade(bark, .5), bark)
	for b in range(5):
		var start: Vector3 = trunk[2 + b % 4]
		var a := random.randf() * TAU
		var limb := _branch(random, start, Vector3(cos(a), random.randf_range(.3, 1.0), sin(a)), height * random.randf_range(.25, .4), 4, .25)
		_tube(st, limb, _taper(limb.size(), .11, .015), 5, _shade(bark, .7), bark)
		var twig := _branch(random, limb[2], Vector3(-sin(a), .8, cos(a)), height * .14, 2, .3)
		_tube(st, twig, _taper(twig.size(), .04, .01), 4, bark, bark)
	return _commit(st)

static func palm(seed_value: int, bark: Color, frond: Color, height: float = 7.0) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaves := SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lean := Vector2(random.randf_range(-1, 1), random.randf_range(-1, 1)).normalized() * height * .22
	var trunk: Array = []
	var radii: Array = []
	for i in range(13):
		var t := i / 12.0
		trunk.append(Vector3(lean.x * t * t, t * height - .25, lean.y * t * t))
		# Alternating ring bulges read as the stacked leaf scars of a palm trunk.
		radii.append(lerpf(.28, .17, t) * (1.08 if i % 2 == 0 else .94))
	_tube(wood, trunk, radii, 8, _shade(bark, .6), bark)
	var crown: Vector3 = trunk[12]
	for f in range(9):
		var a := TAU * f / 9 + random.randf() * .3
		var dir := Vector3(cos(a), 0, sin(a))
		var length := height * random.randf_range(.38, .5)
		var side := dir.cross(Vector3.UP).normalized()
		var previous := crown
		for s in range(1, 9):
			var t := s / 8.0
			var at := crown + dir * length * t + Vector3.UP * (length * (.45 * t - .9 * t * t))
			var w := sin(t * PI) * .42 + .04
			var droop := Vector3.DOWN * w * .35
			var c0 := _shade(frond, lerpf(.7, 1.05, (s - 1) / 8.0))
			var c1 := _shade(frond, lerpf(.7, 1.05, t))
			var n := (Vector3.UP + dir * .2).normalized()
			for sign in [-1, 1]:
				var o0: Vector3 = previous + side * sign * (sin((t - .125) * PI) * .42 + .04) + droop
				var o1: Vector3 = at + side * sign * w + droop
				_vert(leaves, previous, n, c0)
				_vert(leaves, at, n, c1)
				_vert(leaves, o1, n, c1.darkened(.08))
				_vert(leaves, previous, n, c0)
				_vert(leaves, o1, n, c1.darkened(.08))
				_vert(leaves, o0, n, c0.darkened(.08))
			previous = at
	for c in range(3):
		_blob(wood, crown + Vector3(cos(c * 2.1) * .2, -.25, sin(c * 2.1) * .2), Vector3.ONE * .14, seed_value + c, Color("#5a4026"))
	var mesh := _commit(wood)
	_commit(leaves, mesh)
	return mesh

static func cactus(seed_value: int, skin: Color, height: float = 3.2) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body: Array = []
	var radii: Array = []
	for i in range(9):
		var t := i / 8.0
		body.append(Vector3(0, t * height - .2, 0))
		radii.append(.34 * (1.0 if t < .86 else sqrt(maxf(.05, 1.0 - pow((t - .86) / .15, 2)))))
	_tube(st, body, radii, 14, _shade(skin, .6), skin, .84)
	for arm in range(random.randi_range(1, 3)):
		var a := TAU * arm / 3 + random.randf() * .8
		var dir := Vector3(cos(a), 0, sin(a))
		var y := height * random.randf_range(.35, .55)
		var reach := random.randf_range(.55, .8)
		var rise := height * random.randf_range(.22, .34)
		var path: Array = [Vector3(0, y, 0), dir * reach * .6 + Vector3.UP * (y + .05), dir * reach + Vector3.UP * (y + .3), dir * reach + Vector3.UP * (y + rise), dir * reach + Vector3.UP * (y + rise + .2)]
		_tube(st, path, [.2, .2, .19, .17, .04], 10, _shade(skin, .7), skin, .84)
	return _commit(st)

static func reeds(seed_value: int, stalk: Color, head: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	for i in range(14):
		var a := random.randf() * TAU
		var dir := Vector2(cos(a), sin(a))
		var base := Vector3(dir.x, 0, dir.y) * random.randf() * .35
		var h := random.randf_range(.9, 1.6)
		_blade(st, base, dir, h, .022, .18, _shade(stalk, .55), stalk, 4)
		if i % 3 == 0:
			var top := base + Vector3(dir.x * .18, h * .97, dir.y * .18)
			_tube(st, [top, top + Vector3.UP * .2], [.03, .025], 6, head, head.lightened(.08))
	return _commit(st)

static func mushrooms(seed_value: int, cap: Color, stem: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	for m in range(random.randi_range(3, 6)):
		var base := Vector3(random.randf_range(-.3, .3), 0, random.randf_range(-.3, .3))
		var h := random.randf_range(.14, .42)
		var r := h * random.randf_range(.55, .8)
		var top := base + Vector3(random.randf_range(-.04, .04), h, random.randf_range(-.04, .04))
		_tube(st, [base, base.lerp(top, .5), top], [r * .24, r * .2, r * .22], 6, _shade(stem, .7), stem)
		var segments := 10
		var c := _shade(cap, random.randf_range(.88, 1.1))
		for s in range(segments):
			var a0 := TAU * s / segments
			var a1 := TAU * (s + 1) / segments
			var e0 := top + Vector3(cos(a0) * r, -r * .18, sin(a0) * r)
			var e1 := top + Vector3(cos(a1) * r, -r * .18, sin(a1) * r)
			var m0 := top + Vector3(cos(a0) * r * .7, r * .32, sin(a0) * r * .7)
			var m1 := top + Vector3(cos(a1) * r * .7, r * .32, sin(a1) * r * .7)
			var crown := top + Vector3.UP * r * .5
			_flat_tri(st, e0, m1, e1, c.darkened(.1), c, c.darkened(.1), top - Vector3.UP * r)
			_flat_tri(st, e0, m0, m1, c.darkened(.1), c, c, top - Vector3.UP * r)
			_flat_tri(st, m0, crown, m1, c, c.lightened(.12), c, top - Vector3.UP * r)
			_flat_tri(st, e1, top, e0, _shade(stem, .55), _shade(stem, .4), _shade(stem, .55), top + Vector3.UP * r)
	return _commit(st)

static func crystals(seed_value: int, color: Color, count: int = 6, height: float = 1.6, spread: float = .45, tip: float = .35) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	for i in range(count):
		var a := random.randf() * TAU
		var lean := Vector3(cos(a), 0, sin(a)) * random.randf_range(.0, spread)
		var h := height * random.randf_range(.45, 1.0) * (1.25 if i == 0 else 1.0)
		var axis := (Vector3.UP + lean * (0.0 if i == 0 else 1.0)).normalized()
		_prism(st, lean * .25 - Vector3.UP * .1, axis, h * .16, h, h * tip, 6, _shade(color, .45), color.lightened(.25))
	return _commit(st)

static func columns(seed_value: int, color: Color, height: float = 3.6) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var cells: Array = [Vector2.ZERO]
	for i in range(6): cells.append(Vector2(cos(i * PI / 3), sin(i * PI / 3)) * .86)
	for i in range(3): cells.append(Vector2(cos(i * 2.1 + .5), sin(i * 2.1 + .5)) * 1.6)
	for cell in cells:
		var h := height * random.randf_range(.35, 1.0) * (1.0 if cell.length() < .1 else .8)
		_prism(st, Vector3(cell.x, -.3, cell.y), Vector3(random.randf_range(-.04, .04), 1, random.randf_range(-.04, .04)), .48, h, 0.0, 6, _shade(color, .62), _shade(color, 1.05))
	return _commit(st)

static func fallen_log(seed_value: int, bark: Color, moss: Color) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var length := random.randf_range(3.0, 4.6)
	var path := _branch(random, Vector3(-length * .5, .2, 0), Vector3.RIGHT, length, 5, .05)
	_tube(st, path, _taper(path.size(), .32, .24), 9, _shade(bark, .65), bark)
	for i in range(3):
		var at: Vector3 = path[1 + i]
		_blob(st, at + Vector3.UP * .24, Vector3(.42, .12, .3), seed_value + i, moss, 6, .12)
	var stub := _branch(random, path[3], Vector3(0, 1, .4), .7, 2, .2)
	_tube(st, stub, [.1, .07, .03], 5, bark, bark)
	return _commit(st)

static func coral(seed_value: int, color: Color) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in range(7):
		var a := random.randf() * TAU
		var arm := _branch(random, Vector3(0, -.1, 0), Vector3(cos(a) * .5, 1, sin(a) * .5), random.randf_range(.5, .95), 4, .35)
		_tube(st, arm, _taper(arm.size(), .07, .025), 6, _shade(color, .6), color.lightened(.15))
		var fork := _branch(random, arm[2], Vector3(-sin(a), 1, cos(a)), .3, 2, .3)
		_tube(st, fork, _taper(fork.size(), .04, .02), 5, color, color.lightened(.2))
	return _commit(st)

static func pebble(seed_value: int) -> ArrayMesh:
	# A 96-triangle stone for ground scatter; boulders keep the denser shared rock silhouettes.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_blob(st, Vector3.ZERO, Vector3(.5, .38, .44), seed_value, Color("#ffffff"))
	return _commit(st)

# ---------------------------------------------------------------- materials

static func _foliage(texture: Texture2D, sway: float, sway_height: float, translucency: float = .25, roughness: float = .82) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = FoliageShader
	material.set_shader_parameter("sway", sway)
	material.set_shader_parameter("sway_height", sway_height)
	material.set_shader_parameter("translucency", translucency)
	material.set_shader_parameter("roughness", roughness)
	if texture != null:
		material.set_shader_parameter("use_texture", true)
		material.set_shader_parameter("albedo_map", texture)
	return material

static func _crystal_material(glow: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = .14
	material.metallic = .15
	material.emission_enabled = true
	material.emission = glow
	material.emission_energy_multiplier = .45
	material.rim_enabled = true
	material.rim = .4
	return material

static func _stone_material(texture: Texture2D, normal: Texture2D) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.albedo_texture = texture
	material.normal_enabled = normal != null
	material.normal_texture = normal
	material.normal_scale = .6
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * .45
	material.roughness = .88
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return material

# ---------------------------------------------------------------- region kits

static func kit(world_id: String, accent: Color) -> Array:
	# kind: grass/fern/flower/shrub/broadleaf/conifer/dead/palm/cactus/reeds/mushroom/crystal/spike/columns/log/coral/pebble/boulder
	# count is the Cinematic count; non-solid kinds scale with DENSITY, solid kinds stay identical in every profile.
	var c := func(hex: String) -> Color: return Color(hex)
	match world_id:
		"auralis": return [
			{"kind": "grass", "count": 5200, "colors": [c.call("#3b5424"), c.call("#a7c763")], "patch": .45},
			{"kind": "flower", "count": 520, "colors": [accent, c.call("#fff4c9"), c.call("#4c7a2e")], "patch": .55},
			{"kind": "flower", "count": 380, "colors": [c.call("#f2c84b"), c.call("#8a4a1c"), c.call("#4c7a2e")], "patch": .6},
			{"kind": "shrub", "count": 170, "colors": [c.call("#4a6e2d")], "min": 9.0},
			{"kind": "broadleaf", "count": 46, "colors": [c.call("#6a5039"), c.call("#58843a")], "min": 13.0},
			{"kind": "conifer", "count": 22, "colors": [c.call("#4f3d2c"), c.call("#2f5130")], "min": 30.0},
			{"kind": "log", "count": 10, "colors": [c.call("#6b5440"), c.call("#5e7f38")], "min": 10.0},
			{"kind": "boulder", "count": 14, "min": 9.0},
			{"kind": "pebble", "count": 420}]
		"verdant": return [
			{"kind": "grass", "count": 3800, "colors": [c.call("#2c4520"), c.call("#86b450")], "patch": .5},
			{"kind": "fern", "count": 900, "colors": [c.call("#2a4d22"), c.call("#5f9a3c")], "patch": .45},
			{"kind": "conifer", "count": 120, "colors": [c.call("#4a3828"), c.call("#284628")], "min": 11.0, "height": 1.25},
			{"kind": "broadleaf", "count": 34, "colors": [c.call("#5d4633"), c.call("#3f6d2c")], "min": 12.0},
			{"kind": "mushroom", "count": 160, "colors": [c.call("#b0503a"), c.call("#e8dccb")], "min": 6.0},
			{"kind": "log", "count": 18, "colors": [c.call("#5d4633"), c.call("#4f7d33")], "min": 8.0},
			{"kind": "shrub", "count": 140, "colors": [c.call("#36572a")], "min": 8.0},
			{"kind": "boulder", "count": 16, "min": 9.0, "moss": true},
			{"kind": "pebble", "count": 300}]
		"frostspire": return [
			{"kind": "grass", "count": 1600, "colors": [c.call("#59685f"), c.call("#c9d8d0")], "patch": .62, "height": .7},
			{"kind": "conifer", "count": 96, "colors": [c.call("#3e3226"), c.call("#26402e")], "min": 12.0, "snow": true},
			{"kind": "crystal", "count": 40, "colors": [c.call("#bfe9ff")], "min": 10.0, "solid": true},
			{"kind": "shrub", "count": 80, "colors": [c.call("#5b6e66")], "min": 8.0},
			{"kind": "boulder", "count": 18, "min": 9.0},
			{"kind": "pebble", "count": 360}]
		"emberforge": return [
			{"kind": "columns", "count": 30, "colors": [c.call("#3a3433")], "min": 11.0},
			{"kind": "spike", "count": 46, "colors": [c.call("#241a1b")], "glow": accent, "min": 9.0},
			{"kind": "dead", "count": 26, "colors": [c.call("#2a2220")], "min": 10.0},
			{"kind": "crystal", "count": 60, "colors": [c.call("#ff7a2e")], "min": 7.0, "small": true},
			{"kind": "grass", "count": 1100, "colors": [c.call("#4a3d36"), c.call("#a48a72")], "patch": .7, "height": .4},
			{"kind": "boulder", "count": 16, "min": 9.0},
			{"kind": "pebble", "count": 480}]
		"tideglass": return [
			{"kind": "palm", "count": 44, "colors": [c.call("#8a6f52"), c.call("#4f8a3a")], "min": 9.0},
			{"kind": "grass", "count": 2200, "colors": [c.call("#7c7d48"), c.call("#ddd08f")], "patch": .55, "height": .75},
			{"kind": "shrub", "count": 90, "colors": [c.call("#56773a")], "min": 8.0},
			{"kind": "coral", "count": 260, "colors": [c.call("#ff7f8f")], "water": "under"},
			{"kind": "coral", "count": 200, "colors": [c.call("#ffa04d")], "water": "under"},
			{"kind": "coral", "count": 140, "colors": [accent], "water": "under"},
			{"kind": "log", "count": 10, "colors": [c.call("#bba78f"), c.call("#c9b79c")], "min": 9.0},
			{"kind": "boulder", "count": 10, "min": 9.0},
			{"kind": "pebble", "count": 380}]
		"umbral": return [
			{"kind": "dead", "count": 70, "colors": [c.call("#3b3a33")], "min": 10.0},
			{"kind": "reeds", "count": 700, "colors": [c.call("#55613a"), c.call("#5a3a22")], "water": "shore"},
			{"kind": "mushroom", "count": 240, "colors": [accent, c.call("#c7bfa8")], "glow": accent, "min": 5.0},
			{"kind": "grass", "count": 2600, "colors": [c.call("#283424"), c.call("#64744a")], "patch": .5},
			{"kind": "log", "count": 22, "colors": [c.call("#3f3a30"), c.call("#4c6a3a")], "min": 8.0},
			{"kind": "shrub", "count": 110, "colors": [c.call("#33452f")], "min": 8.0},
			{"kind": "boulder", "count": 10, "min": 9.0, "moss": true},
			{"kind": "pebble", "count": 240}]
		"sunscar": return [
			{"kind": "cactus", "count": 60, "colors": [c.call("#5f7d45")], "min": 9.0},
			{"kind": "columns", "count": 16, "colors": [c.call("#c49a68")], "min": 18.0},
			{"kind": "dead", "count": 20, "colors": [c.call("#cdbba0")], "min": 12.0},
			{"kind": "shrub", "count": 150, "colors": [c.call("#8a7550")], "min": 7.0},
			{"kind": "grass", "count": 1500, "colors": [c.call("#8c7a4f"), c.call("#e0c993")], "patch": .66, "height": .5},
			{"kind": "boulder", "count": 18, "min": 9.0},
			{"kind": "pebble", "count": 460}]
		"celestial": return [
			{"kind": "crystal", "count": 70, "colors": [c.call("#c9b8ff")], "min": 10.0, "solid": true},
			{"kind": "broadleaf", "count": 30, "colors": [c.call("#5d586c"), c.call("#7d86c2")], "min": 13.0},
			{"kind": "grass", "count": 3000, "colors": [c.call("#4b4670"), c.call("#c0b2ee")], "patch": .5},
			{"kind": "flower", "count": 520, "colors": [accent, c.call("#ffffff"), c.call("#5c5a86")], "patch": .55},
			{"kind": "shrub", "count": 70, "colors": [c.call("#706d9a")], "min": 8.0},
			{"kind": "boulder", "count": 14, "min": 9.0},
			{"kind": "pebble", "count": 360}]
		"hyper-dimension": return [
			{"kind": "crystal", "count": 64, "colors": [accent], "min": 10.0, "solid": true},
			{"kind": "reeds", "count": 340, "colors": [c.call("#1f4a52"), accent], "glow": accent, "min": 6.0},
			{"kind": "spike", "count": 30, "colors": [c.call("#1a2236")], "glow": accent, "min": 12.0},
			{"kind": "grass", "count": 1200, "colors": [c.call("#24405a"), c.call("#6fc2c4")], "patch": .65},
			{"kind": "pebble", "count": 380}]
		"quantum-realms": return [
			{"kind": "crystal", "count": 46, "colors": [accent], "min": 10.0, "solid": true},
			{"kind": "reeds", "count": 300, "colors": [c.call("#183a44"), accent], "glow": accent, "min": 6.0},
			{"kind": "grass", "count": 1300, "colors": [c.call("#21485a"), c.call("#78c8cf")], "patch": .62},
			{"kind": "boulder", "count": 10, "min": 9.0},
			{"kind": "pebble", "count": 400}]
		"devil-haze-sky": return [
			{"kind": "spike", "count": 60, "colors": [c.call("#1e1416")], "glow": accent, "min": 9.0},
			{"kind": "dead", "count": 36, "colors": [c.call("#22191a")], "min": 10.0},
			{"kind": "crystal", "count": 80, "colors": [accent], "min": 7.0, "small": true},
			{"kind": "grass", "count": 1300, "colors": [c.call("#4a2a2c"), c.call("#a8665a")], "patch": .62, "height": .45},
			{"kind": "boulder", "count": 14, "min": 9.0},
			{"kind": "pebble", "count": 440}]
		"endworld": return [
			{"kind": "crystal", "count": 70, "colors": [accent], "min": 10.0, "solid": true},
			{"kind": "spike", "count": 40, "colors": [c.call("#2b2340")], "glow": c.call("#9d7bff"), "min": 11.0},
			{"kind": "dead", "count": 24, "colors": [c.call("#8f8aa0")], "min": 12.0},
			{"kind": "grass", "count": 1500, "colors": [c.call("#3a3352"), c.call("#a596cf")], "patch": .6},
			{"kind": "flower", "count": 260, "colors": [accent, c.call("#fff1d6"), c.call("#4a4266")], "patch": .6},
			{"kind": "pebble", "count": 380}]
	return []

const SOLID := ["broadleaf", "conifer", "dead", "palm", "cactus", "columns", "boulder", "spike"]
const SMALL := ["grass", "fern", "flower", "pebble", "mushroom", "coral", "reeds"]
# Visibility end distances per profile; 0 keeps the kind visible to the fog line.
const RANGES := {"grass": [30.0, 48.0, 72.0], "fern": [32.0, 52.0, 78.0], "flower": [28.0, 46.0, 68.0], "pebble": [30.0, 52.0, 80.0],
	"mushroom": [36.0, 58.0, 90.0], "coral": [40.0, 60.0, 95.0], "reeds": [40.0, 64.0, 100.0], "shrub": [48.0, 75.0, 0.0]}
# Collision radius and height in mesh units for kinds that physically block movement.
const COLLIDERS := {"broadleaf": [.4, 4.0], "conifer": [.38, 4.0], "dead": [.3, 3.0], "palm": [.28, 3.0], "cactus": [.36, 2.6],
	"columns": [1.25, 2.5], "boulder": [.42, 1.0], "spike": [.42, 2.2], "crystal": [.5, 1.6]}

static func _variants(entry: Dictionary, seed_value: int, game: Node3D) -> Array:
	var kind: String = entry.kind
	var colors: Array = entry.get("colors", [])
	var meshes: Array = []
	var height_scale: float = entry.get("height", 1.0)
	for v in range(3 if kind in ["broadleaf", "conifer", "dead", "palm", "cactus", "crystal", "columns", "spike", "shrub", "coral"] else 2):
		var s := seed_value + v * 7919
		match kind:
			"grass": meshes.append(grass(s, colors[0], colors[1], 11, .55 * height_scale))
			"fern": meshes.append(grass(s, colors[0], colors[1], 8, .5, .085, .08, .55))
			"flower": meshes.append(flower(s, colors[0], colors[1], colors[2]))
			"shrub": meshes.append(shrub(s, colors[0], 3 + v))
			"broadleaf": meshes.append(broadleaf(s, colors[0], colors[1], 6.5 + v * .8))
			"conifer": meshes.append(conifer(s, colors[0], colors[1], entry.get("snow", false), (8.0 + v * 1.4) * height_scale))
			"dead": meshes.append(dead_tree(s, colors[0], 5.0 + v * .9))
			"palm": meshes.append(palm(s, colors[0], colors[1], 6.4 + v * .9))
			"cactus": meshes.append(cactus(s, colors[0], 2.6 + v * .6))
			"reeds": meshes.append(reeds(s, colors[0], colors[1]))
			"mushroom": meshes.append(mushrooms(s, colors[0], colors[1]))
			"crystal":
				if entry.get("small", false): meshes.append(crystals(s, colors[0], 4, .6, .5, .4))
				else: meshes.append(crystals(s, colors[0], 7 + v, 2.2 + v * .5, .4, .32))
			"spike": meshes.append(crystals(s, colors[0], 5 + v, 2.4 + v * .5, .3, .8))
			"columns": meshes.append(columns(s, colors[0], 3.2 + v * .8))
			"log": meshes.append(fallen_log(s, colors[0], colors[1]))
			"coral": meshes.append(coral(s, colors[0]))
			"pebble": meshes.append(pebble(s))
			"boulder": meshes.append(game._rock_mesh(s))
	return meshes

static func _clear(x: float, z: float, zones: Array, paths: Array, small: bool) -> bool:
	for zone in zones:
		var center: Vector2 = zone[0]
		if Vector2(x, z).distance_to(center) < (zone[2] if small else zone[1]): return false
	for path in paths:
		var a: Vector2 = path[0]
		var b: Vector2 = path[1]
		var p := Vector2(x, z)
		var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0, 1)
		if p.distance_to(a.lerp(b, t)) < (path[3] if small else path[2]): return false
	return true

static func build(game: Node3D, world: Dictionary, world_index: int, zones: Array, paths: Array, boxes: Array, water: Dictionary) -> Dictionary:
	var state := {"chunks": [], "materials": [], "solids": 0, "instances": 0, "triangles": 0, "kinds": {}, "positions": []}
	var root := Node3D.new()
	root.name = "Flora"
	game.world_root.add_child(root)
	state.root = root
	var blockers := StaticBody3D.new()
	blockers.name = "FloraColliders"
	blockers.collision_layer = FLORA_LAYER
	blockers.collision_mask = 0
	root.add_child(blockers)
	var accent := Color(world.accent)
	var bark_texture: Texture2D = load("res://Assets/Textures/bark-color.jpg") if ResourceLoader.exists("res://Assets/Textures/bark-color.jpg") else null
	var rock_texture: Texture2D = load("res://Assets/Textures/dark_rock_02-diff.jpg")
	var rock_normal: Texture2D = load("res://Assets/Textures/dark_rock_02-nor_gl.jpg")
	var materials := {
		"bark": _foliage(bark_texture, .05, 9.0, 0.0, .92),
		"leaf": _foliage(null, .22, 9.0, .38),
		"grass": _foliage(null, .16, .7, .32),
		"low": _foliage(null, .08, 1.0, .22),
		"stiff": _foliage(null, .0, 1.0, .08, .7),
		"stone": _stone_material(rock_texture, rock_normal)}
	for key in ["bark", "leaf", "grass", "low", "stiff"]: state.materials.append(materials[key])
	var random := RandomNumberGenerator.new()
	random.seed = 50021 + world_index * 811
	var noise := FastNoiseLite.new()
	noise.seed = 913 + world_index
	noise.frequency = .045
	var entries := kit(str(world.id), accent)
	for e in range(entries.size()):
		var entry: Dictionary = entries[e]
		var kind: String = entry.kind
		var solid: bool = kind in SOLID or entry.get("solid", false)
		var small: bool = kind in SMALL
		var meshes := _variants(entry, random.randi(), game)
		for mesh in meshes: _assign_materials(mesh, kind, entry, materials, state)
		var target: int = entry.count
		var placed: Array = []
		var attempts := 0
		var min_r: float = entry.get("min", 0.0)
		while placed.size() < target and attempts < target * 14:
			attempts += 1
			var r := sqrt(random.randf_range(min_r * min_r, SPAN * SPAN))
			var a := random.randf() * TAU
			var x := cos(a) * r
			var z := sin(a) * r
			if not _clear(x, z, zones, paths, small): continue
			var blocked := false
			for box in boxes:
				if box.has_point(Vector2(x, z)): blocked = true
			if blocked: continue
			var y: float = game._ground(x, z)
			var mode: String = entry.get("water", "land")
			if water.has("level"):
				var level: float = water.level
				var lava_box: Rect2 = water.get("lava", Rect2())
				var wet: bool = lava_box.size == Vector2.ZERO or lava_box.has_point(Vector2(x, z))
				if wet:
					if mode == "land" and y < level + .2: continue
					if mode == "shore" and (y < level - .35 or y > level + .95): continue
					if mode == "under" and (y > level - .25 or y < level - 2.6): continue
			elif mode != "land": continue
			if entry.has("patch") and noise.get_noise_2d(x, z) * .5 + .5 < float(entry.patch) * random.randf(): continue
			var scale := random.randf_range(.75, 1.3)
			if kind == "boulder": scale = random.randf_range(1.2, 2.6)
			elif kind == "pebble": scale = random.randf_range(.18, .55)
			var basis := Basis(Vector3.UP, random.randf() * TAU)
			if kind in ["pebble", "boulder", "log"]: basis = basis * Basis(Vector3(random.randf_range(-1, 1), 0, random.randf_range(-1, 1)).normalized(), random.randf_range(-.25, .25))
			elif not solid: basis = basis * Basis(Vector3.RIGHT, random.randf_range(-.08, .08))
			var squash := Vector3(1, .7, .85) if kind in ["pebble", "boulder"] else Vector3.ONE
			var transform := Transform3D(basis.scaled(squash * scale), Vector3(x, y - (.12 if kind == "boulder" else .04), z))
			placed.append([transform, random.randi() % meshes.size(), random.randf()])
		var counts := {}
		for v in range(meshes.size()):
			var groups := {}
			for item in placed:
				if item[1] != v: continue
				var t: Transform3D = item[0]
				var key := Vector2i(floori((t.origin.x + SPAN) / CHUNK), floori((t.origin.z + SPAN) / CHUNK)) if small else Vector2i.ZERO
				if not groups.has(key): groups[key] = []
				groups[key].append(item)
			for key in groups:
				var list: Array = groups[key]
				var multimesh := MultiMesh.new()
				multimesh.transform_format = MultiMesh.TRANSFORM_3D
				multimesh.use_custom_data = true
				multimesh.use_colors = true
				multimesh.mesh = meshes[v]
				multimesh.instance_count = list.size()
				for i in range(list.size()):
					var t: Transform3D = list[i][0]
					multimesh.set_instance_transform(i, t)
					var jitter: float = list[i][2]
					multimesh.set_instance_color(i, Color.WHITE)
					multimesh.set_instance_custom_data(i, Color(.5 + (jitter - .5) * .14, .5 + (jitter - .5) * .1, .5 - (jitter - .5) * .08, jitter))
				var node := MultiMeshInstance3D.new()
				node.name = "%s_%d_%d_%d" % [kind, e, v, key.x * 10 + key.y]
				node.multimesh = multimesh
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if small else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				root.add_child(node)
				var triangles: int = (meshes[v] as ArrayMesh).get_faces().size() / 3
				state.chunks.append({"node": node, "kind": kind, "total": list.size(), "solid": solid, "triangles": triangles})
				state.triangles += triangles * list.size()
		for item in placed:
			var t: Transform3D = item[0]
			state.positions.append({"kind": kind, "x": t.origin.x, "z": t.origin.z, "solid": solid})
			if solid and COLLIDERS.has(kind) and Vector2(t.origin.x, t.origin.z).length() < 28.0:
				var dims: Array = COLLIDERS[kind]
				var scale := t.basis.get_scale().x
				var shape := CylinderShape3D.new()
				shape.radius = float(dims[0]) * scale
				shape.height = float(dims[1]) * scale
				var collider := CollisionShape3D.new()
				collider.shape = shape
				collider.position = t.origin + Vector3.UP * shape.height * .5
				blockers.add_child(collider)
				state.solids += 1
		state.instances += placed.size()
		state.kinds[kind] = int(state.kinds.get(kind, 0)) + placed.size()
	return state

static func _assign_materials(mesh: ArrayMesh, kind: String, entry: Dictionary, materials: Dictionary, state: Dictionary) -> void:
	var glow: Color = entry.get("glow", Color.BLACK)
	match kind:
		"broadleaf", "conifer", "palm":
			mesh.surface_set_material(0, materials.bark)
			mesh.surface_set_material(1, materials.leaf)
		"dead", "log": mesh.surface_set_material(0, materials.bark)
		"grass", "fern", "flower": mesh.surface_set_material(0, materials.grass)
		"shrub", "coral": mesh.surface_set_material(0, materials.low)
		"cactus": mesh.surface_set_material(0, materials.stiff)
		"reeds", "mushroom":
			if glow != Color.BLACK:
				var material: ShaderMaterial = materials.low.duplicate()
				material.set_shader_parameter("emission_color", glow)
				material.set_shader_parameter("emission_strength", .9 if kind == "mushroom" else .55)
				mesh.surface_set_material(0, material)
				state.materials.append(material)
			else: mesh.surface_set_material(0, materials.grass if kind == "reeds" else materials.low)
		"crystal", "spike":
			var colors: Array = entry.colors
			mesh.surface_set_material(0, _crystal_material(glow if glow != Color.BLACK else Color(colors[0])))
			if kind == "spike":
				var material: StandardMaterial3D = mesh.surface_get_material(0)
				material.roughness = .3
				material.emission_energy_multiplier = .25
		"columns", "pebble", "boulder":
			var material: StandardMaterial3D = materials.stone.duplicate()
			if kind == "columns": material.albedo_color = Color(entry.colors[0]).lightened(.25)
			elif entry.get("moss", false): material.albedo_color = Color("#9fb88a")
			else: material.albedo_color = Color("#d6d0c8")
			if kind != "columns": material.vertex_color_use_as_albedo = false
			mesh.surface_set_material(0, material)

static func apply_quality(state: Dictionary, quality: int, reduced_motion: bool) -> void:
	for chunk in state.get("chunks", []):
		var node: MultiMeshInstance3D = chunk.node
		if not is_instance_valid(node): continue
		var total: int = chunk.total
		node.multimesh.visible_instance_count = total if chunk.solid else maxi(0, int(ceil(total * DENSITY[quality])))
		var ranges: Array = RANGES.get(chunk.kind, [0.0, 0.0, 0.0])
		node.visibility_range_end = ranges[quality]
		if not chunk.solid and chunk.kind not in SMALL:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if quality == 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for material in state.get("materials", []):
		material.set_shader_parameter("motion_enabled", not reduced_motion)

static func animate(state: Dictionary, seconds: float) -> void:
	for material in state.get("materials", []): material.set_shader_parameter("wind_seconds", seconds)

static func visible_triangles(state: Dictionary) -> int:
	# Upper bound before distance culling: every visible instance of every chunk.
	var count := 0
	for chunk in state.get("chunks", []):
		if is_instance_valid(chunk.node): count += chunk.node.multimesh.visible_instance_count * int(chunk.triangles)
	return count

static func visible_instances(state: Dictionary) -> int:
	var count := 0
	for chunk in state.get("chunks", []):
		if is_instance_valid(chunk.node): count += chunk.node.multimesh.visible_instance_count
	return count

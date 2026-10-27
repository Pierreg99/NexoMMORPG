extends RefCounted
## Procedural hover cars. Each hull is lofted from superellipse cross-sections along the length (+Z
## forward, metres, y = 0 at the hover pads' underside). The profiles are monotone Hermite splines, so
## surfaces stay fair without bumps or overshoot, and every section is exactly mirror-symmetric
## (x(-θ) = -x(θ)). Body vertex colors follow hover_car.gdshader: R accent mask, G body mask
## (stripes, seams), B baked occlusion; light geometry carries its tint in RGB and the light channel
## in A (0 side, .25 head, .5 tail, .75 thrust, 1 display). Smooth groups keep the lofted skin smooth
## and the end caps, panels and trim hard-edged.

const CarShader = preload("res://shaders/hover_car.gdshader")
const FxShader = preload("res://shaders/power_fx.gdshader")
const Architecture = preload("res://scripts/architecture.gd")

const SKIN := 1
const CAPS := 2
const FLAT := -1

## Hull keys: [t, value] with t 0 = rear, 1 = nose. "span" maps t onto a slice of the length.
const DESIGNS := {
	"aero-lancer": {
		"hulls": [{"x": 0.0, "span": [0.0, 1.0],
			"width": [[0, .9], [.18, 1.0], [.55, 1.02], [.82, .9], [.95, .62], [1, .36]],
			"top": [[0, .66], [.15, .74], [.45, .78], [.7, .7], [.88, .52], [1, .34]],
			"bottom": [[0, .3], [.12, .22], [.85, .22], [1, .3]],
			"belt": [[0, .46], [.5, .44], [1, .33]],
			"power": [[0, 3.6], [.6, 3.2], [1, 2.6]]}],
		"canopy": {"hull": 0, "from": .3, "to": .68, "width": .66, "height": .34, "power": 2.2},
		"thrusters": [[.55, .46, .17]], "pads": [.62, .3, .32],
		"spoiler": {"t": .05, "height": .26, "half": .88, "chord": .36},
		"intakes": .32, "stripes": .085, "tone": "none",
		"seams": [-1.35, .25, 1.55, 99.0], "seam_u": .78},
	"nova-cruiser": {
		"hulls": [{"x": 0.0, "span": [0.0, 1.0],
			"width": [[0, .62], [.15, .88], [.45, 1.05], [.75, 1.02], [.92, .85], [1, .5]],
			"top": [[0, .58], [.2, .8], [.5, .86], [.78, .8], [.93, .6], [1, .44]],
			"bottom": [[0, .34], [.2, .24], [.85, .24], [1, .32]],
			"belt": [[0, .46], [1, .42]],
			"power": [[0, 2.4], [1, 2.4]]}],
		"canopy": {"hull": 0, "from": .22, "to": .72, "width": .78, "height": .44, "power": 2.0},
		"thrusters": [[.42, .45, .16]], "pads": [.6, .3, .34],
		"intakes": 0.0, "stripes": 0.0, "tone": "lower",
		"seams": [-1.6, .9, 1.9, 99.0], "seam_u": .95},
	"vortex-interceptor": {
		"hulls": [
			{"x": .82, "span": [0.0, 1.0],
				"width": [[0, .3], [.2, .36], [.7, .34], [.92, .22], [1, .1]],
				"top": [[0, .62], [.4, .66], [.85, .5], [1, .3]],
				"bottom": [[0, .24], [.5, .18], [1, .26]],
				"belt": [[0, .42], [1, .32]],
				"power": [[0, 2.4], [1, 2.4]]},
			{"x": -.82, "mirror": 0},
			{"x": 0.0, "span": [.08, .92],
				"width": [[0, .3], [.3, .46], [.7, .44], [1, .12]],
				"top": [[0, .6], [.4, .72], [.8, .6], [1, .36]],
				"bottom": [[0, .3], [1, .3]],
				"belt": [[0, .44], [1, .4]],
				"power": [[0, 2.2], [1, 2.2]]}],
		"canopy": {"hull": 2, "from": .25, "to": .75, "width": .38, "height": .28, "power": 2.0},
		"thrusters": [[.82, .44, .2]], "pads": [.82, .32, .3],
		"spoiler": {"t": .04, "height": .34, "half": 1.15, "chord": .4},
		"wing": true, "fins": true,
		"intakes": 0.0, "stripes": .07, "tone": "none",
		"seams": [-1.4, .4, 1.5, 99.0], "seam_u": .3},
	"atlas-hauler": {
		"hulls": [{"x": 0.0, "span": [0.0, 1.0],
			"width": [[0, 1.16], [.5, 1.2], [.85, 1.16], [1, .98]],
			"top": [[0, 1.0], [.48, 1.0], [.56, 1.62], [.86, 1.62], [.95, 1.3], [1, 1.05]],
			"bottom": [[0, .36], [1, .38]],
			"belt": [[0, .7], [1, .7]],
			"power": [[0, 4.8], [1, 4.2]]}],
		"canopy": {"hull": 0, "from": .58, "to": .93, "width": 1.0, "height": .2, "power": 3.0},
		"thrusters": [[.7, .62, .22]], "pads": [.66, .32, .4],
		"cargo": true, "roofbar": true, "bullbar": true,
		"intakes": .7, "stripes": 0.0, "tone": "lower",
		"seams": [-1.0, .2, 1.9, 99.0], "seam_u": 1.0},
	# Hover bike: one slim hull, a low windshield and an open saddle the rider sits astride.
	"sky-skiff": {
		"hulls": [{"x": 0.0, "span": [0.0, 1.0],
			"width": [[0, .2], [.25, .3], [.55, .28], [.82, .2], [.95, .13], [1, .07]],
			"top": [[0, .74], [.3, .84], [.55, .8], [.72, .92], [.9, .84], [1, .62]],
			"bottom": [[0, .4], [.5, .3], [1, .44]],
			"belt": [[0, .6], [1, .62]],
			"power": [[0, 2.2], [1, 2.2]]}],
		"canopy": {"hull": 0, "from": .7, "to": .88, "width": .2, "height": .2, "power": 2.0},
		"seat": {"t": .44, "lift": .04},
		"thrusters": [[0.0, .52, .2]], "pads": [.6, .32, .2],
		"intakes": 0.0, "stripes": .07, "tone": "none",
		"seams": [-.9, .3, 1.1, 99.0], "seam_u": .5},
	# Armoured hover carrier: a slab-sided hull, a narrow vision slit, roof bar and ram.
	"titan-crawler": {
		"hulls": [{"x": 0.0, "span": [0.0, 1.0],
			"width": [[0, 1.18], [.5, 1.24], [.88, 1.16], [1, .96]],
			"top": [[0, 1.5], [.3, 1.72], [.72, 1.7], [.9, 1.42], [1, 1.08]],
			"bottom": [[0, .36], [1, .42]],
			"belt": [[0, .82], [1, .76]],
			"power": [[0, 5.6], [1, 4.4]]}],
		"canopy": {"hull": 0, "from": .72, "to": .9, "width": .92, "height": .14, "power": 4.0},
		"thrusters": [[.76, .72, .26]], "pads": [.7, .33, .42],
		"roofbar": true, "bullbar": true,
		"intakes": .5, "stripes": 0.0, "tone": "lower",
		"seams": [-1.4, .4, 2.2, 99.0], "seam_u": 1.1},
	# Long luxury liner with a full-length glass roof.
	"nebula-liner": {
		"hulls": [{"x": 0.0, "span": [0.0, 1.0],
			"width": [[0, .74], [.2, .94], [.5, 1.0], [.8, .98], [.95, .8], [1, .5]],
			"top": [[0, .82], [.2, 1.04], [.5, 1.1], [.8, 1.04], [.95, .78], [1, .55]],
			"bottom": [[0, .3], [.5, .24], [1, .3]],
			"belt": [[0, .56], [1, .5]],
			"power": [[0, 2.8], [1, 2.6]]}],
		"canopy": {"hull": 0, "from": .18, "to": .8, "width": .8, "height": .36, "power": 2.2},
		"thrusters": [[.5, .5, .16]], "pads": [.62, .32, .3],
		"intakes": 0.0, "stripes": .05, "tone": "lower",
		"seams": [-2.0, .6, 2.4, 99.0], "seam_u": .9},
	# Dune buggy: high clearance, roll bar, ram and wide stance.
	"dune-strider": {
		"hulls": [{"x": 0.0, "span": [0.0, 1.0],
			"width": [[0, .84], [.4, .95], [.8, .9], [1, .6]],
			"top": [[0, .96], [.35, 1.06], [.7, .96], [1, .7]],
			"bottom": [[0, .46], [1, .52]],
			"belt": [[0, .76], [1, .7]],
			"power": [[0, 3.6], [1, 3.0]]}],
		"canopy": {"hull": 0, "from": .36, "to": .7, "width": .7, "height": .42, "power": 2.6},
		"thrusters": [[.56, .72, .2]], "pads": [.76, .32, .36],
		"roofbar": true, "bullbar": true,
		"intakes": .3, "stripes": .09, "tone": "lower",
		"seams": [-1.2, .3, 1.5, 99.0], "seam_u": .8},
	# Compact city coupe with a tall bubble cabin.
	"pulse-coupe": {
		"hulls": [{"x": 0.0, "span": [0.0, 1.0],
			"width": [[0, .8], [.3, .9], [.7, .88], [1, .6]],
			"top": [[0, .95], [.25, 1.18], [.6, 1.2], [.85, .95], [1, .6]],
			"bottom": [[0, .28], [1, .3]],
			"belt": [[0, .56], [1, .5]],
			"power": [[0, 2.8], [1, 2.4]]}],
		"canopy": {"hull": 0, "from": .25, "to": .78, "width": .72, "height": .38, "power": 2.0},
		"thrusters": [[.45, .5, .15]], "pads": [.62, .3, .28],
		"intakes": 0.0, "stripes": .08, "tone": "none",
		"seams": [-1.0, .3, 1.2, 99.0], "seam_u": .7},
	# Stealth racer: very low and wide, a swept spoiler and twin fins.
	"rift-phantom": {
		"hulls": [{"x": 0.0, "span": [0.0, 1.0],
			"width": [[0, .95], [.3, 1.05], [.7, .95], [.92, .6], [1, .25]],
			"top": [[0, .62], [.3, .7], [.55, .74], [.8, .6], [1, .32]],
			"bottom": [[0, .24], [.5, .18], [1, .26]],
			"belt": [[0, .42], [1, .3]],
			"power": [[0, 4.0], [.6, 3.4], [1, 2.4]]}],
		"canopy": {"hull": 0, "from": .4, "to": .7, "width": .5, "height": .28, "power": 2.0},
		"thrusters": [[.6, .42, .18]], "pads": [.62, .3, .3],
		"spoiler": {"t": .04, "height": .3, "half": 1.05, "chord": .38},
		"fins": true,
		"intakes": .35, "stripes": .06, "tone": "none",
		"seams": [-1.3, .4, 1.5, 99.0], "seam_u": .4},
}

# ---------------------------------------------------------------- profile curves

static func _secant(keys: Array, i: int) -> float:
	return (float(keys[i + 1][1]) - float(keys[i][1])) / maxf(.0001, float(keys[i + 1][0]) - float(keys[i][0]))

## Monotone tangent (Fritsch-Butland): zero at local extrema, harmonic mean elsewhere.
static func _tangent(keys: Array, i: int) -> float:
	var n := keys.size()
	if i == 0: return _secant(keys, 0)
	if i == n - 1: return _secant(keys, n - 2)
	var d0 := _secant(keys, i - 1)
	var d1 := _secant(keys, i)
	if d0 * d1 <= 0: return 0.0
	return 2.0 / (1.0 / d0 + 1.0 / d1)

## The driver's seat under the canopy: hip position in the car's frame and a scale that keeps the
## seated driver's head below the glass.
static func seat(id: String, length: float) -> Dictionary:
	var design: Dictionary = DESIGNS.get(id, DESIGNS["aero-lancer"])
	var canopy: Dictionary = design.canopy
	var hull: Dictionary = design.hulls[int(canopy.hull)]
	if design.has("seat"):
		# Astride an open saddle: full size, hips on the hull top.
		var at := float(design.seat.t)
		var along: Array = hull.span
		return {"position": Vector3(float(hull.x), curve(hull.top, at) + float(design.seat.get("lift", 0.0)) + .06,
			-length * .5 + lerpf(float(along[0]), float(along[1]), at) * length), "scale": 1.0}
	var t := lerpf(float(canopy.from), float(canopy.to), .42)
	var span: Array = hull.span
	var z := -length * .5 + lerpf(float(span[0]), float(span[1]), t) * length
	var hips := curve(hull.bottom, t) + .14
	var roof := curve(hull.top, t) + float(canopy.height) - .05
	return {"position": Vector3(float(hull.x), hips, z), "scale": clampf((roof - hips) / .9, .55, 1.0)}

static func curve(keys: Array, t: float) -> float:
	var n := keys.size()
	if t <= float(keys[0][0]): return float(keys[0][1])
	if t >= float(keys[n - 1][0]): return float(keys[n - 1][1])
	var i := 0
	while i < n - 2 and t > float(keys[i + 1][0]): i += 1
	var x0 := float(keys[i][0])
	var h := float(keys[i + 1][0]) - x0
	var s := (t - x0) / h
	var s2 := s * s
	var s3 := s2 * s
	return (2 * s3 - 3 * s2 + 1) * float(keys[i][1]) + (s3 - 2 * s2 + s) * h * _tangent(keys, i) \
		+ (-2 * s3 + 3 * s2) * float(keys[i + 1][1]) + (s3 - s2) * h * _tangent(keys, i + 1)

## Point on a hull at station t (0 rear, 1 nose) and ring angle θ (0 top centre, ±π bottom centre).
static func point(hull: Dictionary, length: float, t: float, theta: float) -> Vector3:
	var span: Array = hull.span
	var z := -length * .5 + lerpf(float(span[0]), float(span[1]), t) * length
	var w := curve(hull.width, t)
	var top := curve(hull.top, t)
	var bottom := curve(hull.bottom, t)
	var belt := clampf(curve(hull.belt, t), bottom + .04, top - .04)
	var p := 2.0 / curve(hull.power, t)
	var s := sin(theta)
	var c := cos(theta)
	var x := w * signf(s) * pow(absf(s), p)
	var y := belt + (top - belt if c >= 0 else belt - bottom) * signf(c) * pow(absf(c), p)
	return Vector3(float(hull.x) + x, y, z)

static func _resolve(design: Dictionary) -> Array:
	var hulls: Array = []
	for entry in design.hulls:
		if entry.has("mirror"):
			var twin: Dictionary = design.hulls[int(entry.mirror)].duplicate()
			twin.x = float(entry.x)
			hulls.append(twin)
		else: hulls.append(entry)
	return hulls

# ---------------------------------------------------------------- geometry helpers

static func _vertex(st: SurfaceTool, at: Vector3, color: Color, uv: Vector2) -> void:
	st.set_color(color)
	st.set_uv(uv)
	st.add_vertex(at)

## Quad as two triangles, wound so its face normal agrees with `outward`.
static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3, color: Color) -> void:
	var normal := (a - c).cross(a - b)
	var corners := [a, b, c, d] if normal.dot(outward) >= 0 else [a, d, c, b]
	for index in [0, 1, 2, 0, 2, 3]:
		var p: Vector3 = corners[index]
		_vertex(st, p, color, Vector2(p.x + p.z, p.y))

## Closed box from eight corners around `center` with flat faces.
static func _cuboid(st: SurfaceTool, center: Vector3, size: Vector3, color: Color, basis: Basis = Basis()) -> void:
	st.set_smooth_group(FLAT)
	var h := size * .5
	var corner := func(x: float, y: float, z: float) -> Vector3: return center + basis * Vector3(x * h.x, y * h.y, z * h.z)
	var faces := [[Vector3.RIGHT, [1, -1, -1], [1, 1, -1], [1, 1, 1], [1, -1, 1]], [Vector3.LEFT, [-1, -1, 1], [-1, 1, 1], [-1, 1, -1], [-1, -1, -1]],
		[Vector3.UP, [-1, 1, -1], [-1, 1, 1], [1, 1, 1], [1, 1, -1]], [Vector3.DOWN, [-1, -1, 1], [-1, -1, -1], [1, -1, -1], [1, -1, 1]],
		[Vector3.BACK, [-1, -1, 1], [1, -1, 1], [1, 1, 1], [-1, 1, 1]], [Vector3.FORWARD, [1, -1, -1], [-1, -1, -1], [-1, 1, -1], [1, 1, -1]]]
	for face in faces:
		var p: Array = []
		for k in range(1, 5): p.append(corner.call(float(face[k][0]), float(face[k][1]), float(face[k][2])))
		_quad(st, p[0], p[1], p[2], p[3], basis * face[0], color)

## Surface of revolution about the Z axis (thrusters) or Y axis (pads); profile rows are (radius, axial).
## Faces point away from the profile's centroid, or along `hint` (radial, axial) when given.
static func _lathe(st: SurfaceTool, profile: Array, segments: int, origin: Vector3, about_y: bool, color: Color, group: int, hint: Vector2 = Vector2.ZERO) -> void:
	st.set_smooth_group(group)
	var centroid := Vector2.ZERO
	for row in profile: centroid += row
	centroid /= profile.size()
	var axis := Vector3.UP if about_y else Vector3.BACK
	var rings: Array = []
	for row in profile:
		var ring: Array = []
		for k in range(segments + 1):
			var a := k * TAU / segments
			var r := float(row.x)
			ring.append(origin + (Vector3(cos(a) * r, float(row.y), sin(a) * r) if about_y else Vector3(cos(a) * r, sin(a) * r, float(row.y))))
		rings.append(ring)
	for i in range(rings.size() - 1):
		for k in range(segments):
			var a: Vector3 = rings[i][k]
			var b: Vector3 = rings[i][k + 1]
			var c: Vector3 = rings[i + 1][k + 1]
			var d: Vector3 = rings[i + 1][k]
			var mid := (a + c) * .5 - origin
			var radial := (Vector3(mid.x, 0, mid.z) if about_y else Vector3(mid.x, mid.y, 0)).normalized()
			var away: Vector2 = hint if hint != Vector2.ZERO else ((profile[i] + profile[i + 1]) * .5 - centroid)
			_quad(st, a, b, c, d, radial * away.x + axis * away.y, color)

# ---------------------------------------------------------------- hull loft

static func _accent(design: Dictionary, hull: Dictionary, t: float, y: float, length: float) -> float:
	match str(design.tone):
		"lower":
			var belt := curve(hull.belt, t) - .04
			return 1.0 - smoothstep(belt - .015, belt + .015, y)
		"nose": return smoothstep(.84, .9, t)
	return 0.0

static func _loft(mesh: ArrayMesh, design: Dictionary, hull: Dictionary, length: float, stations: int, ring: int, material: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(SKIN)
	var columns := ring + 1
	for s in range(stations + 1):
		var t := float(s) / stations
		# Arc length from the top centre, signed: left side negative, right side positive.
		var arc: Array = []
		arc.resize(columns)
		var half := ring / 2
		arc[half] = 0.0
		for k in range(half + 1, columns):
			arc[k] = float(arc[k - 1]) + point(hull, length, t, -PI + (k - 1) * TAU / ring).distance_to(point(hull, length, t, -PI + k * TAU / ring))
		for k in range(half - 1, -1, -1):
			arc[k] = float(arc[k + 1]) - point(hull, length, t, -PI + (k + 1) * TAU / ring).distance_to(point(hull, length, t, -PI + k * TAU / ring))
		var top := curve(hull.top, t)
		var bottom := curve(hull.bottom, t)
		for k in range(columns):
			var p := point(hull, length, t, -PI + k * TAU / ring)
			var occlusion := clampf(.5 + (p.y - bottom) / maxf(.01, top - bottom) * .8, .5, 1.0)
			_vertex(st, p, Color(_accent(design, hull, t, p.y, length), 1.0, occlusion), Vector2(float(arc[k]), p.z))
	for s in range(stations):
		for k in range(ring):
			var a := s * columns + k
			var b := a + 1
			var d := a + columns
			var c := d + 1
			for index in [a, b, d, b, c, d]: st.add_index(index)
	st.generate_normals()
	st.generate_tangents()
	st.commit(mesh)
	mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	# Rear panel and nose tip: flat caps in their own smooth group (hard edge at the rim).
	var caps := SurfaceTool.new()
	caps.begin(Mesh.PRIMITIVE_TRIANGLES)
	caps.set_smooth_group(CAPS)
	for end in [0.0, 1.0]:
		var center := point(hull, length, end, 0.0)
		center.y = clampf(curve(hull.belt, end), curve(hull.bottom, end) + .04, curve(hull.top, end) - .04)
		var tone := Color(0.0, 0.0, .78)
		for k in range(ring):
			var p0 := point(hull, length, end, -PI + k * TAU / ring)
			var p1 := point(hull, length, end, -PI + (k + 1) * TAU / ring)
			var order := [center, p0, p1] if end > .5 else [center, p1, p0]
			for p in order: _vertex(caps, p, tone, Vector2(p.x, p.y))
	caps.generate_normals()
	caps.generate_tangents()
	caps.commit(mesh)
	mesh.surface_set_material(mesh.get_surface_count() - 1, material)

## Glass canopy: the upper half of a bell-shaped loft seated slightly into the hull top.
static func _canopy(st: SurfaceTool, hull: Dictionary, spec: Dictionary, length: float, stations: int, ring: int) -> void:
	st.set_smooth_group(SKIN)
	var columns := ring + 1
	var t0 := float(spec.from)
	var t1 := float(spec.to)
	for s in range(stations + 1):
		var u := float(s) / stations
		var t := lerpf(t0, t1, u)
		var bell := pow(sin(u * PI), .55)
		var w := float(spec.width) * bell
		var base := curve(hull.top, t) - .035
		var h := float(spec.height) * pow(sin(u * PI), .4)
		var p := 2.0 / float(spec.power)
		var span: Array = hull.span
		var z := -length * .5 + lerpf(float(span[0]), float(span[1]), t) * length
		for k in range(columns):
			var a := -PI * .5 + k * PI / ring
			var x := w * signf(sin(a)) * pow(absf(sin(a)), p)
			var y := base + h * pow(absf(cos(a)), p)
			_vertex(st, Vector3(float(hull.x) + x, y, z), Color.WHITE, Vector2(x, z))
	for s in range(stations):
		for k in range(ring):
			var a := s * columns + k
			var b := a + 1
			var d := a + columns
			var c := d + 1
			for index in [a, b, d, b, c, d]: st.add_index(index)

## Light ribbon offset from the hull along its local outward direction; rows of (t, θ) pairs.
static func _ribbon(st: SurfaceTool, hull: Dictionary, length: float, rows: Array, width: Vector2, color: Color) -> void:
	st.set_smooth_group(FLAT)
	for i in range(rows.size() - 1):
		var a: Vector2 = rows[i]
		var b: Vector2 = rows[i + 1]
		var corners: Array = []
		for q in [a, b, b + width, a + width]:
			var p := point(hull, length, q.x, q.y)
			var center := Vector3(float(hull.x), curve(hull.belt, q.x), p.z)
			corners.append(p + (p - center).normalized() * .012)
		var out: Vector3 = corners[0] - Vector3(float(hull.x), curve(hull.belt, a.x), (corners[0] as Vector3).z)
		_quad(st, corners[0], corners[1], corners[2], corners[3], out, color)

# ---------------------------------------------------------------- assembly

static func _materials(data: Dictionary, design: Dictionary, motion: bool) -> Dictionary:
	var paint := ShaderMaterial.new()
	paint.shader = CarShader
	paint.set_shader_parameter("paint", Color(str(data.get("paint", "#d8e6f0"))))
	paint.set_shader_parameter("accent", Color(str(data.get("accent", "#4ff3ff"))))
	paint.set_shader_parameter("stripe_width", float(design.stripes))
	var seams: Array = design.seams
	paint.set_shader_parameter("seams_z", Vector4(seams[0], seams[1], seams[2], seams[3]))
	paint.set_shader_parameter("seam_u", float(design.seam_u))
	paint.set_shader_parameter("seam_u_range", Vector2(seams[0], seams[2]))
	paint.set_shader_parameter("motion", 1.0 if motion else 0.0)
	var lights := ShaderMaterial.new()
	lights.shader = CarShader
	lights.set_shader_parameter("emissive", true)
	lights.set_shader_parameter("motion", 1.0 if motion else 0.0)
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color("#161b23")
	trim.metallic = .85
	trim.roughness = .32
	trim.vertex_color_use_as_albedo = false
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(.04, .08, .12, .58)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = .3
	glass.roughness = .04
	glass.rim_enabled = true
	glass.rim = .6
	glass.rim_tint = .8
	var plume := ShaderMaterial.new()
	plume.shader = FxShader
	plume.set_shader_parameter("tint", Color(str(data.get("glow", "#4ff3ff"))))
	plume.set_shader_parameter("bands", .6)
	plume.set_shader_parameter("speed", 14.0)
	return {"paint": paint, "lights": lights, "trim": trim, "glass": glass, "plume": plume}

static func _instance(parent: Node3D, mesh: Mesh, material: Material = null, shadows: bool = true) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	if material != null: node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

## Builds a car. Returns {root, paint, lights, plumes, length, width, height}; the root's origin is
## the centre of the pad plane, so the runtime places it at the hover height above the ground.
static func build(id: String, data: Dictionary, quality: int, motion: bool) -> Dictionary:
	var design: Dictionary = DESIGNS.get(id, DESIGNS["aero-lancer"])
	var length := float(data.get("length", 4.7))
	var hulls := _resolve(design)
	var stations: int = [28, 44, 60][clampi(quality, 0, 2)]
	var ring: int = [20, 32, 40][clampi(quality, 0, 2)]
	var materials := _materials(data, design, motion)
	var glow := Color(str(data.get("glow", "#4ff3ff")))
	var root := Node3D.new()
	root.name = id
	# Painted hulls.
	var body := ArrayMesh.new()
	for hull in hulls: _loft(body, design, hull, length, stations, ring, materials.paint)
	_instance(root, body)
	# Glass canopy and the seats beneath it.
	var hull_for_canopy: Dictionary = hulls[int(design.canopy.hull)]
	var glass := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	_canopy(glass, hull_for_canopy, design.canopy, length, maxi(12, stations / 2), maxi(12, ring / 2))
	glass.generate_normals()
	_instance(root, glass.commit(), materials.glass, false)
	var trim := SurfaceTool.new()
	trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cabin := lerpf(float(design.canopy.from), float(design.canopy.to), .5)
	var seat_base := curve(hull_for_canopy.top, cabin) - .05
	var seat_z := point(hull_for_canopy, length, cabin, 0).z
	var seats := 0 if design.has("seat") else (1 if float(design.canopy.width) < .5 else 2)
	if design.has("seat"):
		# The bike's saddle: a padded hump on the hull top.
		var saddle := point(hull_for_canopy, length, float(design.seat.t), 0)
		_cuboid(trim, saddle + Vector3(0, .05, 0), Vector3(.34, .1, .7), Color.WHITE)
		_cuboid(trim, saddle + Vector3(0, .12, -.36), Vector3(.3, .16, .08), Color.WHITE)
	for k in range(seats):
		var x := float(hull_for_canopy.x) + (0.0 if seats == 1 else (k - .5) * .62 * float(design.canopy.width) * 1.2)
		_cuboid(trim, Vector3(x, seat_base + .08, seat_z - .1), Vector3(.42, .14, .46), Color.WHITE)
		_cuboid(trim, Vector3(x, seat_base + .3, seat_z - .34), Vector3(.42, .42, .1), Color.WHITE, Basis(Vector3.RIGHT, -.25))
	# Thruster nacelles (mirrored), each with an open rear lip and a recessed glowing core.
	var lights := SurfaceTool.new()
	lights.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rear := -length * .5
	var plumes: Array = []
	for spec in design.thrusters:
		for side in ([1.0, -1.0] if float(spec[0]) > .01 else [1.0]):
			var r := float(spec[2])
			var origin := Vector3(float(spec[0]) * side, float(spec[1]), rear)
			_lathe(trim, [Vector2(r * .78, .02), Vector2(r, -.06), Vector2(r * 1.08, .3), Vector2(r * .9, .62)], 24, origin, false, Color.WHITE, SKIN + 2)
			_lathe(trim, [Vector2(r * .62, -.04), Vector2(r * .78, .02)], 24, origin, false, Color.WHITE, FLAT, Vector2(0, -1))
			_lathe(lights, [Vector2(r * .62, -.035), Vector2(r * .3, -.1), Vector2(0.0, -.14)], 20, origin, false, Color(glow, .75), FLAT, Vector2(.4, -1))
			var cone := CylinderMesh.new()
			cone.top_radius = r * .55
			cone.bottom_radius = 0.0
			cone.height = 1.0
			cone.radial_segments = 16
			cone.rings = 1
			cone.cap_top = false
			cone.cap_bottom = false
			var plume := _instance(root, cone, materials.plume, false)
			# Wide at the nozzle, tapering backward; the runtime stretches it with throttle.
			plume.rotation.x = PI / 2
			plume.position = origin + Vector3(0, 0, -.6)
			plumes.append(plume)
	# Hover pads under the chassis: dark discs with a glowing ring.
	var pads: Array = design.pads
	var width_half := 0.0
	for hull in hulls: width_half = maxf(width_half, absf(float(hull.x)) + curve(hull.width, .5))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var at := Vector3(sx * width_half * float(pads[0]), 0.0, sz * length * float(pads[1]))
			var pr := float(pads[2])
			_lathe(trim, [Vector2(0.0, .2), Vector2(pr * .85, .2), Vector2(pr, .14), Vector2(pr * .92, .07), Vector2(pr * .7, .06)], 24, at, true, Color.WHITE, SKIN + 3)
			_lathe(lights, [Vector2(pr * .68, .055), Vector2(pr * .4, .055)], 24, at, true, Color(glow, .75), FLAT, Vector2(0, -1))
			_lathe(trim, [Vector2(pr * .4, .055), Vector2(0.0, .06)], 16, at, true, Color.WHITE, FLAT, Vector2(0, -1))
	# Light ribbons: hood light blade, tail bar, side strips (both sides).
	var head := Color("#eaf6ff")
	var tail := Color("#ff2d4a")
	for hull in hulls:
		var rows: Array = []
		for k in range(13): rows.append(Vector2(.965, lerpf(-1.05, 1.05, k / 12.0)))
		_ribbon(lights, hull, length, rows, Vector2(.006, 0), Color(head, .25))
		rows = []
		for k in range(15): rows.append(Vector2(.012, lerpf(-1.35, 1.35, k / 14.0)))
		_ribbon(lights, hull, length, rows, Vector2(.006, 0), Color(tail, .5))
		for side in [-1.0, 1.0]:
			rows = []
			for k in range(17): rows.append(Vector2(lerpf(.14, .86, k / 16.0), side * (PI * .5 + .16)))
			_ribbon(lights, hull, length, rows, Vector2(0, side * .045), Color(glow, 0.0))
	# Headlight eyes at the nose corners.
	var nose_hull: Dictionary = hulls[0] if hulls.size() == 1 else hulls[2]
	for side in [-1.0, 1.0]:
		var eye := point(nose_hull, length, .93, side * (PI * .5 - .25))
		_cuboid(lights, eye + Vector3(-side * .05, 0, 0), Vector3(.2, .05, .06), Color(head, .25), Basis(Vector3.UP, side * .35))
	# Side intakes.
	if float(design.intakes) > 0:
		for side in [-1.0, 1.0]:
			var p := point(hulls[0], length, float(design.intakes), side * (PI * .5 + .05))
			_cuboid(trim, p - Vector3(side * .03, 0, 0), Vector3(.08, .18, .6), Color.WHITE)
			for k in range(3): _cuboid(trim, p + Vector3(side * .01, -.06 + k * .06, 0), Vector3(.02, .015, .56), Color.WHITE)
	# Rear wing on struts.
	if design.has("spoiler"):
		var spoiler: Dictionary = design.spoiler
		var anchor := point(hulls[0] if hulls.size() == 1 else hulls[2], length, float(spoiler.t), 0)
		var y := curve(hulls[0].top, float(spoiler.t)) + float(spoiler.height)
		var wing := Architecture.beveled_box(Vector3(float(spoiler.half) * 2, .05, float(spoiler.chord)), .02)
		var plane := _instance(root, wing, materials.paint)
		plane.position = Vector3(0, y, anchor.z + .05)
		plane.rotation.x = -.06
		for side in [-1.0, 1.0]:
			_cuboid(trim, Vector3(side * float(spoiler.half) * .55, y - float(spoiler.height) * .5, anchor.z + .05), Vector3(.05, float(spoiler.height), .16), Color.WHITE, Basis(Vector3.FORWARD, side * .12))
			_cuboid(trim, Vector3(side * float(spoiler.half), y + .05, anchor.z + .05), Vector3(.03, .16, float(spoiler.chord) * .9), Color.WHITE)
	if design.get("wing", false):
		var deck := _instance(root, Architecture.beveled_box(Vector3(1.3, .06, 1.7), .025), materials.paint)
		deck.position = Vector3(0, .44, -.15)
	if design.get("fins", false):
		for side in [-1.0, 1.0]:
			_cuboid(trim, Vector3(side * .82, .82, rear + .42), Vector3(.04, .36, .46), Color.WHITE, Basis(Vector3.FORWARD, side * -.18))
	if design.get("cargo", false):
		for k in range(3):
			var crate := Vector3((k - 1) * .66, 1.0 + .22, rear + .55 + (k % 2) * .5)
			_cuboid(trim, crate, Vector3(.58, .44, .5), Color.WHITE, Basis(Vector3.UP, (k - 1) * .12))
	if design.get("roofbar", false):
		var roof := point(hulls[0], length, .86, 0)
		_cuboid(trim, roof + Vector3(0, .09, 0), Vector3(1.5, .09, .16), Color.WHITE)
		_cuboid(lights, roof + Vector3(0, .1, .085), Vector3(1.4, .05, .02), Color(head, .25))
	if design.get("bullbar", false):
		var nose := point(hulls[0], length, 1.0, PI * .5)
		for k in range(2): _cuboid(trim, Vector3(0, .62 + k * .26, nose.z + .12), Vector3(1.9, .07, .07), Color.WHITE)
		for side in [-1.0, 1.0]: _cuboid(trim, Vector3(side * .7, .75, nose.z + .08), Vector3(.08, .42, .12), Color.WHITE)
	trim.generate_normals()
	_instance(root, trim.commit(), materials.trim)
	lights.generate_normals()
	_instance(root, lights.commit(), materials.lights, false)
	var height := 0.0
	for hull in hulls: height = maxf(height, curve(hull.top, .5))
	height = maxf(height, curve(hull_for_canopy.top, cabin) + float(design.canopy.height))
	return {"root": root, "paint": materials.paint, "lights": materials.lights, "plumes": plumes, "length": length, "width": width_half * 2.0, "height": height}

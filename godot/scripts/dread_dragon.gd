extends Node3D
## Procedural dread dragon: skinned lofts on a 47-bone skeleton, built once per detail tier and shared.
## A long spined body with ribs and belly plates, a horned skull with brow ridges, deep eye sockets,
## glowing slit eyes and a hinged jaw full of fangs, four clawed legs, and bat wings with four fingers,
## a thumb claw and a torn, veined, translucent membrane. Clips are procedural: Idle (breathing,
## mantled wings, a slow head sweep), Walk/Run (gait), Fly (flapping), Attack_A (rear and lunge with
## the jaw wide), Hit (flinch) and Death (collapse). `game._play_animation` forwards clip names to
## `play_clip`, so the dragon is a drop-in for the imported dragon GLBs. Faces +Z, feet at y = 0.

const HideShader = preload("res://shaders/dragon_hide.gdshader")
const MembraneShader = preload("res://shaders/dragon_membrane.gdshader")
const FireShader = preload("res://shaders/dragon_fire.gdshader")
const PowerFX = preload("res://scripts/power_fx.gd")
const SCALES := "res://Assets/Models/pyrax_nexo-refined-scales-nor.png"
const SCALES_ROUGH := "res://Assets/Models/pyrax_nexo-refined-scales-rough.png"
const KERATIN := "res://Assets/Models/pyrax_nexo-refined-keratin-nor.png"
## Native size relative to the imported dragons the callers' scales were tuned for.
const SIZE := .72
const TAIL_TIP := Vector3(0, .5, -4.65)
## The skull, jaw, horns and teeth are modelled small and scaled up around the head bone.
const HEAD_SCALE := 1.3
const HEAD_AT := Vector3(0, 3.06, 2.3)
const SPINE := ["tail7", "tail6", "tail5", "tail4", "tail3", "tail2", "tail1", "root", "spine1", "spine2",
	"neck0", "neck1", "neck2", "neck3", "neck4", "head"]
# Per spine point (tail tip first): half width, half height, belly drop, dorsal crest, seam glow.
const STATIONS := [
	[.025, .03, 0.0, 0.0, 0.0], [.07, .08, 0.0, .03, 0.0], [.11, .12, 0.0, .04, 0.0], [.15, .17, 0.0, .05, 0.0],
	[.2, .22, 0.0, .06, 0.0], [.26, .28, 0.0, .07, .05], [.33, .36, .02, .08, .1], [.41, .45, .05, .08, .2],
	[.52, .56, .1, .08, .3], [.62, .68, .2, .07, .5], [.6, .66, .14, .1, .7], [.48, .52, .06, .09, .8],
	[.4, .44, .02, .08, .9], [.35, .39, 0.0, .07, .9], [.32, .36, 0.0, .06, .8], [.3, .34, 0.0, .06, .7],
	[.29, .32, 0.0, .05, .6]]
# Skull: z, half width, height above the mouth line, palate depth, mouth line y.
const SKULL := [[2.16, .23, .25, .12, 3.0], [2.32, .3, .3, .08, 2.99], [2.52, .29, .31, .05, 2.97], [2.72, .22, .22, .045, 2.955],
	[2.92, .175, .17, .04, 2.94], [3.08, .145, .14, .04, 2.928], [3.2, .105, .1, .035, 2.918], [3.25, .065, .065, .02, 2.914], [3.28, .008, .01, .004, 2.912]]
# Lower jaw: z, half width, depth, top line y.
const JAW := [[2.28, .2, .12, 2.984], [2.5, .21, .15, 2.964], [2.75, .18, .13, 2.949], [2.96, .15, .11, 2.936],
	[3.1, .115, .085, 2.924], [3.2, .075, .06, 2.914], [3.24, .04, .035, 2.911], [3.26, .006, .006, 2.91]]
# Right wing finger tips at rest (spread); the left side mirrors X.
const FINGER_TIPS := [Vector3(5.4, 2.95, -.3), Vector3(5.0, 2.55, -1.55), Vector3(4.15, 2.2, -2.45), Vector3(2.95, 1.95, -2.85)]
# Wing poses for the right side as directions: humerus, forearm, four fingers.
const WING_SPREAD := [Vector3(1.17, .45, -.45), Vector3(1.3, .3, .4), Vector3(2.55, .2, -.85), Vector3(2.15, -.2, -2.1), Vector3(1.3, -.55, -3.0), Vector3(.1, -.8, -3.4)]
const WING_FOLDED := [Vector3(.3, .8, -.55), Vector3(.12, .3, .95), Vector3(.2, -.22, -1.0), Vector3(.24, -.36, -1.0), Vector3(.26, -.48, -.92), Vector3(.25, -.6, -.82)]
const WING_MANTLE := [Vector3(.7, .7, -.25), Vector3(.75, .55, .35), Vector3(.85, .45, -.3), Vector3(.7, .15, -.7), Vector3(.5, -.15, -.85), Vector3(.28, -.5, -.85)]
const WING_UP := [Vector3(.6, .78, -.15), Vector3(.8, .55, .15), Vector3(.85, .5, -.2), Vector3(.75, .38, -.55), Vector3(.55, .2, -.8), Vector3(.2, -.05, -1.0)]
const WING_DOWN := [Vector3(.82, -.5, -.12), Vector3(.8, -.55, .22), Vector3(.82, -.55, -.1), Vector3(.78, -.5, -.4), Vector3(.6, -.45, -.66), Vector3(.25, -.4, -.88)]

## Where the dragons look: the traveler's head, set by the game every frame.
static var watch := Vector3.INF
static var rig_data := {}
static var mesh_cache := {}
static var texture_cache := {}

var skeleton: Skeleton3D
var species: Dictionary = {}
var hide_material: ShaderMaterial
var membrane_material: ShaderMaterial
var eye_material: StandardMaterial3D
var clip := "Idle"
var clip_start := 0.0
var hit_at := -10.0
var flare_until := -10.0
var time := 0.0
var frozen := false
var rage := false
var base_ember := .2
var frame := 0
var variant := ""
var look := Vector2.ZERO
var look_time := 0.0
var breath_until := -10.0
var breath_start := -10.0
var flames: Node3D
var flame_materials: Array = []

# ---------------------------------------------------------------- rig

static func _rig() -> Dictionary:
	if not rig_data.is_empty(): return rig_data
	var rows: Array = [
		["root", "", Vector3(0, 1.45, -.55)],
		["tail1", "root", Vector3(0, 1.4, -1.15)], ["tail2", "tail1", Vector3(0, 1.28, -1.75)], ["tail3", "tail2", Vector3(0, 1.12, -2.35)],
		["tail4", "tail3", Vector3(0, .95, -2.9)], ["tail5", "tail4", Vector3(0, .8, -3.4)], ["tail6", "tail5", Vector3(0, .68, -3.85)],
		["tail7", "tail6", Vector3(0, .58, -4.25)],
		["spine1", "root", Vector3(0, 1.55, .05)], ["spine2", "spine1", Vector3(0, 1.62, .65)],
		["neck0", "spine2", Vector3(0, 1.8, 1.12)], ["neck1", "neck0", Vector3(0, 2.1, 1.45)], ["neck2", "neck1", Vector3(0, 2.45, 1.7)],
		["neck3", "neck2", Vector3(0, 2.76, 1.9)], ["neck4", "neck3", Vector3(0, 2.98, 2.1)],
		["head", "neck4", HEAD_AT], ["jaw", "head", HEAD_AT + (Vector3(0, 2.97, 2.36) - HEAD_AT) * HEAD_SCALE]]
	var aim := {}
	for side in [["r", 1.0], ["l", -1.0]]:
		var n: String = side[0]
		var s: float = side[1]
		rows.append_array([
			["hip_" + n, "root", Vector3(.42 * s, 1.35, -.55)], ["knee_" + n, "hip_" + n, Vector3(.56 * s, .8, -.12)],
			["ankle_" + n, "knee_" + n, Vector3(.56 * s, .38, -.62)], ["foot_" + n, "ankle_" + n, Vector3(.56 * s, .07, -.42)],
			["shoulder_" + n, "spine2", Vector3(.44 * s, 1.42, .72)], ["elbow_" + n, "shoulder_" + n, Vector3(.55 * s, .92, .45)],
			["wrist_" + n, "elbow_" + n, Vector3(.55 * s, .32, .78)], ["hand_" + n, "wrist_" + n, Vector3(.55 * s, .07, .92)],
			["wing_" + n, "spine2", Vector3(.38 * s, 2.0, .6)], ["wingelbow_" + n, "wing_" + n, Vector3(1.55 * s, 2.45, .15)],
			["wingwrist_" + n, "wingelbow_" + n, Vector3(2.85 * s, 2.75, .55)]])
		for k in range(4): rows.append(["finger%d_%s" % [k, n], "wingwrist_" + n, Vector3(2.85 * s, 2.75, .55)])
	var index := {}
	var pos := {}
	var parent := {}
	for i in range(rows.size()):
		index[rows[i][0]] = i
		pos[rows[i][0]] = rows[i][2]
		parent[rows[i][0]] = rows[i][1]
	for side in [["r", 1.0], ["l", -1.0]]:
		var n: String = side[0]
		var s: float = side[1]
		aim["hip_" + n] = pos["knee_" + n] - pos["hip_" + n]
		aim["knee_" + n] = pos["ankle_" + n] - pos["knee_" + n]
		aim["ankle_" + n] = pos["foot_" + n] - pos["ankle_" + n]
		aim["shoulder_" + n] = pos["elbow_" + n] - pos["shoulder_" + n]
		aim["elbow_" + n] = pos["wrist_" + n] - pos["elbow_" + n]
		aim["wing_" + n] = pos["wingelbow_" + n] - pos["wing_" + n]
		aim["wingelbow_" + n] = pos["wingwrist_" + n] - pos["wingelbow_" + n]
		for k in range(4): aim["finger%d_%s" % [k, n]] = _m(FINGER_TIPS[k], s) - (pos["wingwrist_" + n] as Vector3)
	rig_data = {"rows": rows, "index": index, "pos": pos, "parent": parent, "aim": aim}
	return rig_data

static func _m(v: Vector3, s: float) -> Vector3:
	return Vector3(v.x * s, v.y, v.z)

# ---------------------------------------------------------------- mesh building

## Skinned triangle soup; normals and tangents come from SurfaceTool (smooth across UV seams).
class Surface:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var indices := PackedInt32Array()
	var xf := Transform3D()

	func add(p: Vector3, uv: Vector2, color: Color, w: Dictionary) -> int:
		verts.append(xf * p)
		uvs.append(uv)
		colors.append(color)
		var keys: Array = w.keys()
		keys.sort_custom(func(a: Variant, b: Variant) -> bool: return float(w[a]) > float(w[b]))
		var total := 0.0
		for k in range(mini(4, keys.size())): total += float(w[keys[k]])
		for k in range(4):
			if k < keys.size() and total > 0.0:
				bones.append(int(keys[k]))
				weights.append(float(w[keys[k]]) / total)
			else:
				bones.append(0)
				weights.append(0.0)
		return verts.size() - 1

	func tri(a: int, b: int, c: int) -> void:
		indices.append(a)
		indices.append(b)
		indices.append(c)

	func commit() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		arrays[Mesh.ARRAY_INDEX] = indices
		var tool := SurfaceTool.new()
		tool.create_from_arrays(arrays)
		tool.generate_normals()
		tool.generate_tangents()
		var mesh := tool.commit()
		# Wings and the tail sweep well outside the rest pose.
		mesh.custom_aabb = AABB(Vector3(-7, -2, -7), Vector3(14, 10, 12))
		return mesh

static func _stitch(surface: Surface, a: PackedInt32Array, b: PackedInt32Array) -> void:
	for j in range(a.size() - 1):
		surface.tri(a[j], a[j + 1], b[j])
		surface.tri(a[j + 1], b[j + 1], b[j])

static func _cap(surface: Surface, ring: PackedInt32Array, center: Vector3, color: Color, w: Dictionary, at_start: bool) -> void:
	var middle := surface.add(center, Vector2(.5, .5), color, w)
	for j in range(ring.size() - 1):
		if at_start: surface.tri(middle, ring[j + 1], ring[j])
		else: surface.tri(middle, ring[j], ring[j + 1])

## Tube through `points` with half extents `sizes` (across, up), using parallel-transported frames.
static func _tube(surface: Surface, points: Array, sizes: Array, weights: Array, colors: Array, sides: int, ref: Vector3, uv_scale: float = 1.0) -> Array:
	var rings: Array = []
	var right := Vector3.ZERO
	var v := 0.0
	for i in range(points.size()):
		var p: Vector3 = points[i]
		var tangent: Vector3 = ((points[mini(i + 1, points.size() - 1)] as Vector3) - (points[maxi(i - 1, 0)] as Vector3)).normalized()
		if i == 0:
			right = ref.cross(tangent)
			if right.length() < .01: right = Vector3.RIGHT.cross(tangent)
		right = (right - tangent * right.dot(tangent)).normalized()
		var up := tangent.cross(right)
		var size: Vector2 = sizes[i]
		if i > 0: v += (p - (points[i - 1] as Vector3)).length() / maxf(.02, TAU * (size.x + size.y) * .5) * uv_scale
		var ring := PackedInt32Array()
		for j in range(sides + 1):
			var a := float(j) / sides * TAU
			ring.append(surface.add(p + right * sin(a) * size.x + up * cos(a) * size.y, Vector2(float(j) / sides * uv_scale, v), colors[i], weights[i]))
		rings.append(ring)
	for i in range(rings.size() - 1): _stitch(surface, rings[i], rings[i + 1])
	return rings

## Tapered, curved spike along a quadratic Bezier: horns, teeth, claws, dorsal fins.
static func _horn(surface: Surface, a: Vector3, b: Vector3, c: Vector3, radius: float, w: Dictionary, base: Color, tip: Color,
		sides: int = 7, steps: int = 6, flat: Vector2 = Vector2.ONE, ref: Vector3 = Vector3.UP) -> void:
	var points: Array = []
	var sizes: Array = []
	var weights: Array = []
	var colors: Array = []
	for k in range(steps + 1):
		var f := float(k) / steps
		points.append(a.lerp(b, f).lerp(b.lerp(c, f), f))
		var r := radius * pow(1.0 - f, .85)
		sizes.append(Vector2(r * flat.x, r * flat.y))
		weights.append(w)
		colors.append(base.lerp(tip, pow(f, .7)))
	_tube(surface, points, sizes, weights, colors, sides, ref)

static func _ellipsoid(surface: Surface, center: Vector3, radii: Vector3, basis: Basis, w: Dictionary, color: Color, rings: int = 6, sides: int = 10) -> void:
	var points: Array = []
	var sizes: Array = []
	var weights: Array = []
	var colors: Array = []
	for k in range(rings + 1):
		var phi := float(k) / rings * PI
		points.append(center - basis.z * cos(phi) * radii.z)
		sizes.append(Vector2(radii.x, radii.y) * maxf(sin(phi), .001))
		weights.append(w)
		colors.append(color)
	_tube(surface, points, sizes, weights, colors, sides, basis.y)

static func _catmull(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return .5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t3)

static func _table(table: Array, z: float, column: int) -> float:
	if z <= float(table[0][0]): return float(table[0][column])
	for i in range(table.size() - 1):
		var z0 := float(table[i][0])
		var z1 := float(table[i + 1][0])
		if z <= z1: return lerpf(float(table[i][column]), float(table[i + 1][column]), smoothstep(0.0, 1.0, (z - z0) / (z1 - z0)))
	return float(table[-1][column])

static func _meshes(quality: int, kind: String = "") -> Dictionary:
	var tier := 1 if quality > 0 else 0
	var key := "%d:%s" % [tier, kind]
	if mesh_cache.has(key): return mesh_cache[key]
	var elder := kind == "elder"
	var rig := _rig()
	var hide := Surface.new()
	var horn := Surface.new()
	var membrane := Surface.new()
	var eye := Surface.new()
	_body(hide, horn, rig, tier, elder)
	_head(hide, horn, eye, rig, tier, elder)
	for s in [1.0, -1.0]:
		_legs(hide, horn, rig, s, tier)
		_wing(hide, horn, membrane, rig, s, tier)
	mesh_cache[key] = {"hide": hide.commit(), "horn": horn.commit(), "membrane": membrane.commit(), "eye": eye.commit()}
	return mesh_cache[key]

const HORN_BASE := Color(.11, .09, .08)
const HORN_TIP := Color(.86, .8, .68)
const SPIKE_TIP := Color(.36, .31, .27)
const CLAW := Color(.05, .045, .045)
const CLAW_TIP := Color(.3, .27, .24)
const IVORY := Color(.62, .55, .42)
const IVORY_TIP := Color(.86, .82, .72)

static func _gauss(x: float, width: float) -> float:
	return exp(-x * x / (width * width))

static func _body(hide: Surface, horn: Surface, rig: Dictionary, tier: int, elder: bool) -> void:
	var points: Array = [TAIL_TIP]
	for n in SPINE: points.append(rig.pos[n])
	var count := points.size()
	var ext: Array = [(points[0] as Vector3) * 2.0 - (points[1] as Vector3)]
	ext.append_array(points)
	ext.append((points[count - 1] as Vector3) * 2.0 - (points[count - 2] as Vector3))
	var sides := 26 if tier > 0 else 14
	var step := .085 if tier > 0 else .16
	var rings: Array = []
	var v := 0.0
	var arc := 0.0
	var last := TAIL_TIP
	var spike_arc := -1.0
	for i in range(count - 1):
		var length := ((points[i + 1] as Vector3) - (points[i] as Vector3)).length()
		var steps := maxi(2, ceili(length / step))
		var b0: int = rig.index[SPINE[maxi(i - 1, 0)]]
		var b1: int = rig.index[SPINE[i]]
		for k in range(steps + (1 if i == count - 2 else 0)):
			var f := float(k) / steps
			var p := _catmull(ext[i], ext[i + 1], ext[i + 2], ext[i + 3], f)
			var tangent := (_catmull(ext[i], ext[i + 1], ext[i + 2], ext[i + 3], minf(f + .02, 1.0)) - _catmull(ext[i], ext[i + 1], ext[i + 2], ext[i + 3], maxf(f - .02, 0.0))).normalized()
			var right := Vector3.UP.cross(tangent).normalized()
			var up := tangent.cross(right)
			var e := smoothstep(0.0, 1.0, f)
			var st: Array = []
			for c in range(5): st.append(lerpf(float(STATIONS[i][c]), float(STATIONS[i + 1][c]), e))
			var w: float = st[0]
			var h: float = st[1]
			var drop: float = st[2]
			var crest: float = st[3]
			arc += (p - last).length()
			v += (p - last).length() / maxf(.05, TAU * (w + h) * .5 / 1.6)
			last = p
			var weights := {b0: 1.0 - f, b1: f} if b0 != b1 else {b0: 1.0}
			var torso := i >= 8 and i <= 10
			# Station parameter: 8 is the pelvis, 10 the chest, 11 the base of the neck.
			var station := i + f
			var ring := PackedInt32Array()
			for j in range(sides + 1):
				var a := float(j) / sides * TAU
				var sa := sin(a)
				var ca := cos(a)
				var polar := acos(clampf(ca, -1.0, 1.0))
				var rib := .028 * sin(arc * 15.0) * absf(sa) if torso and ca < .3 else 0.0
				var x := w * signf(sa) * pow(absf(sa), .85) * (1.0 + rib)
				var y := h * pow(ca, .9) + crest * pow(ca, 14.0) if ca >= 0.0 else -h * .92 * pow(-ca, .75)
				# Muscle and bone under the hide: shoulder blades, hip bones and the neck's side muscles.
				var bulge := .075 * _gauss(station - 10.2, .45) * _gauss(polar - .78, .32)
				bulge += .06 * _gauss(station - 8.0, .5) * _gauss(polar - .95, .3)
				bulge += .045 * _gauss(station - 11.6, .8) * _gauss(polar - 1.55, .4)
				var outward := (right * signf(sa) * absf(sa) + up * ca).normalized()
				var belly := smoothstep(-.25, -.75, ca)
				var glow := float(st[4]) * smoothstep(.1, -.5, ca)
				var dorsal := smoothstep(.62, .9, ca)
				ring.append(hide.add(p + right * x + up * (y - drop) + outward * bulge, Vector2(float(j) / sides * 1.6, v), Color(belly, glow, 0, dorsal), weights))
			rings.append(ring)
			# Dorsal spikes from the neck down the tail, tallest over the shoulders and hips.
			var spacing := .2 if i < 7 else .26
			if crest > .02 and i < count - 3 and arc - spike_arc >= spacing:
				spike_arc = arc
				var tall := clampf(w * .62, .05, .38) * (1.15 if i >= 7 and i <= 10 else 1.0) * (1.35 if elder else 1.0)
				var base := p + up * (h + crest - drop - .03)
				var lean := (up * .75 - tangent * .65).normalized()
				_horn(horn, base, base + lean * tall * .55, base + lean * tall - tangent * tall * .3, tall * .34, weights, HORN_BASE, SPIKE_TIP, 5 if tier == 0 else 6, 4, Vector2(.4, 1.0))
	for i in range(rings.size() - 1): _stitch(hide, rings[i], rings[i + 1])
	# Tail blade: a flat arrowhead with two side barbs.
	var tail: Dictionary = {rig.index["tail7"]: 1.0}
	var tip := TAIL_TIP
	var blade := 1.4 if elder else 1.0
	for s in [1.0, -1.0]:
		_horn(horn, tip + Vector3(0, 0, .35), tip + Vector3(.22 * s, .02, .05) * blade, tip + Vector3(.34 * s, 0, -.3) * blade, .07 * blade, tail, HORN_BASE, HORN_TIP, 6, 5, Vector2(1.0, .3), Vector3.FORWARD)
	_horn(horn, tip + Vector3(0, .03, .4), tip + Vector3(0, .25, .05) * blade, tip + Vector3(0, .12, -.35) * blade, .06 * blade, tail, HORN_BASE, HORN_TIP, 6, 5, Vector2(.3, 1.0))

static func _head(hide: Surface, horn: Surface, eye: Surface, rig: Dictionary, tier: int, elder: bool) -> void:
	var grow := Transform3D(Basis().scaled(Vector3.ONE * HEAD_SCALE), HEAD_AT - HEAD_AT * HEAD_SCALE)
	hide.xf = grow
	horn.xf = grow
	eye.xf = grow
	_head_parts(hide, horn, eye, rig, tier, elder)
	hide.xf = Transform3D()
	horn.xf = Transform3D()
	eye.xf = Transform3D()

static func _head_parts(hide: Surface, horn: Surface, eye: Surface, rig: Dictionary, tier: int, elder: bool) -> void:
	var head: Dictionary = {rig.index["head"]: 1.0}
	var jaw: Dictionary = {rig.index["jaw"]: 1.0}
	var sides := 24 if tier > 0 else 12
	var dz := .022 if tier > 0 else .05
	# Upper skull with brow ridges, deep eye sockets, cheekbones, a snout keel and nostrils.
	var rings: Array = []
	var z := float(SKULL[0][0])
	var end_z := float(SKULL[-1][0])
	var v := 0.0
	while z <= end_z + .0001:
		var w := _table(SKULL, z, 1)
		var top := _table(SKULL, z, 2)
		var palate := _table(SKULL, z, 3)
		var mouth_y := _table(SKULL, z, 4)
		var brow := exp(-pow((z - 2.53) / .09, 2.0))
		var nostril_z := exp(-pow((z - 3.16) / .035, 2.0))
		var roof := smoothstep(2.38, 2.55, z)
		var ring := PackedInt32Array()
		for j in range(sides + 1):
			var a := float(j) / sides * TAU
			var sa := sin(a)
			var ca := cos(a)
			var side := absf(sa)
			var polar := acos(clampf(ca, -1.0, 1.0))
			# Flat-sided, angular skull planes rather than a round tube.
			var x := w * pow(side, .55)
			# Behind the mouth the underside is the throat; in the mouth it vaults up into a palate.
			var y := mouth_y + top * pow(ca, .7) if ca >= 0.0 else mouth_y + lerpf(palate * ca, .05 * pow(-ca, 1.4), roof)
			# A sagittal crest behind the brow.
			y += .045 * pow(maxf(ca, 0.0), 24.0) * smoothstep(2.18, 2.3, z) * (1.0 - smoothstep(2.45, 2.6, z))
			if ca > 0.0:
				y += .11 * brow * smoothstep(.25, .75, side)
				x += .045 * brow * smoothstep(.3, .8, side)
			var socket := exp(-pow((z - 2.63) / .06, 2.0)) * exp(-pow((polar - 1.15) / .28, 2.0))
			x -= .045 * socket
			y -= .012 * socket
			x += .03 * exp(-pow((z - 2.45) / .12, 2.0)) * exp(-pow((polar - 1.75) / .3, 2.0))
			y += .016 * pow(maxf(ca, 0.0), 20.0) * smoothstep(2.6, 2.9, z)
			var nostril := nostril_z * exp(-pow((polar - .55) / .18, 2.0))
			y += .02 * nostril
			x += .012 * nostril
			var mouth := smoothstep(-.3, -.65, ca)
			var lip := smoothstep(-.15, -.35, ca) * (1.0 - mouth) * .8
			var plates := smoothstep(.55, .85, ca) * smoothstep(2.25, 2.4, z) * (1.0 - smoothstep(2.85, 3.0, z))
			ring.append(hide.add(Vector3(signf(sa) * x, y, z), Vector2(float(j) / sides * 3.2, v), Color(0, lip, mouth, plates), head))
		rings.append(ring)
		v += dz / maxf(.05, TAU * (w + top) * .5 / 3.2)
		z += dz
	for i in range(rings.size() - 1): _stitch(hide, rings[i], rings[i + 1])
	_cap(hide, rings[0], Vector3(0, 3.02, float(SKULL[0][0])), Color(0, 0, 0, 0), head, true)
	# Lower jaw: flat mouth floor on top, rounded underside.
	rings = []
	z = float(JAW[0][0])
	end_z = float(JAW[-1][0])
	v = 0.0
	while z <= end_z + .0001:
		var w := _table(JAW, z, 1)
		var depth := _table(JAW, z, 2)
		var top_y := _table(JAW, z, 3)
		var ring := PackedInt32Array()
		for j in range(sides + 1):
			var a := float(j) / sides * TAU
			var sa := sin(a)
			var ca := cos(a)
			var trough := smoothstep(2.4, 2.55, z)
			var y := top_y + lerpf(.008 * ca, -.055 * pow(ca, 1.4), trough) if ca >= 0.0 else top_y - depth * pow(-ca, .8)
			var mouth := smoothstep(.3, .6, ca)
			ring.append(hide.add(Vector3(signf(sa) * w * pow(absf(sa), .6), y, z), Vector2(float(j) / sides * 3.2, v), Color(0, 0, mouth, 0), jaw))
		rings.append(ring)
		v += dz / maxf(.05, TAU * (w + depth) * .5 / 3.2)
		z += dz
	for i in range(rings.size() - 1): _stitch(hide, rings[i], rings[i + 1])
	_cap(hide, rings[0], Vector3(0, 2.93, float(JAW[0][0])), Color(0, 0, 0, 0), jaw, true)
	# Tongue in the trough of the jaw, forked at the tip.
	var tongue_points: Array = []
	var tongue_sizes: Array = []
	for k in range(7):
		var tz := 2.45 + k * .09
		tongue_points.append(Vector3(0, _table(JAW, tz, 3) - .035 + sin(k * .9) * .006, tz))
		tongue_sizes.append(Vector2(.07 * (1.0 - k * .1), .02))
	var red := Color(0, 0, 1, 0)
	_tube(hide, tongue_points, tongue_sizes, [jaw, jaw, jaw, jaw, jaw, jaw, jaw], [red, red, red, red, red, red, red], 8, Vector3.UP)
	# Teeth: rows along both lips with long fangs at the front and at the back of the mouth.
	var tooth_sides := 7 if tier > 0 else 4
	for s in [1.0, -1.0]:
		var tz := 2.47
		while tz <= 3.18:
			var length := .055
			var radius := .015
			if absf(tz - 3.05) < .03:
				length = .21
				radius = .03
			elif absf(tz - 2.58) < .03: length = .09
			var base := Vector3(s * _table(SKULL, tz, 1) * .84, _table(SKULL, tz, 4) + .012, tz)
			_horn(horn, base, base + Vector3(0, -length * .55, 0), base + Vector3(0, -length, -length * .28), radius, head, IVORY, IVORY_TIP, tooth_sides, 3)
			var lz := tz + .0275
			var low_length := .045
			if absf(lz - 3.1) < .03: low_length = .12
			var low := Vector3(s * _table(JAW, lz, 1) * .82, _table(JAW, lz, 3) - .012, lz)
			_horn(horn, low, low + Vector3(0, low_length * .55, 0), low + Vector3(0, low_length, -low_length * .22), radius * .9, jaw, IVORY, IVORY_TIP, tooth_sides, 3)
			tz += .055
		# Lower fangs that jut up outside the upper lip even with the jaw closed.
		var tusk := Vector3(s * _table(SKULL, 2.98, 1) * .97, _table(JAW, 2.98, 3) - .02, 2.98)
		_horn(horn, tusk, tusk + Vector3(.01 * s, .08, 0), tusk + Vector3(.02 * s, .15, -.04), .026, jaw, IVORY, IVORY_TIP, tooth_sides, 4)
		# Nostrils: two dark slits on top of the snout.
		var nose_basis := Basis.looking_at(-Vector3(.3 * s, .7, .65).normalized(), Vector3.UP)
		_ellipsoid(horn, Vector3(.045 * s, _table(SKULL, 3.17, 4) + _table(SKULL, 3.17, 2) * .9, 3.17), Vector3(.006, .014, .022), nose_basis, head, Color(.06, .02, .02), 3, 8)
		# Eyes: glowing orbs with a vertical slit pupil, deep under the brow.
		var center := Vector3(.198 * s, 3.1, 2.64)
		var out := Vector3(.85 * s, .1, .5).normalized()
		var basis := Basis.looking_at(-out, Vector3.UP).rotated(out, -.25 * s)
		_ellipsoid(eye, center, Vector3(.052, .022, .045), basis, head, Color.WHITE, 6, 12)
		_ellipsoid(horn, center + out * .041, Vector3(.006, .021, .005), basis, head, Color(.01, .01, .01), 3, 6)
		# Horns: a great swept pair, a lower pair, brow spikes, cheek and jaw frills.
		var grand := 1.35 if elder else 1.0
		var root_at := Vector3(.15 * s, 3.2, 2.32)
		_horn(horn, root_at, root_at + (Vector3(.15 * s, .25, -.32)) * grand, root_at + (Vector3(.21 * s, .16, -.94)) * grand, .09 * grand, head, HORN_BASE, HORN_TIP, 9 if tier > 0 else 6, 9)
		_horn(horn, Vector3(.22 * s, 3.08, 2.28), Vector3(.42 * s, 3.08, 2.05), Vector3(.52 * s, 2.92, 1.72), .055, head, HORN_BASE, HORN_TIP, 7, 7)
		# A row of brow spikes over each eye.
		for k in range(3):
			var brow_at := Vector3((.19 + k * .015) * s, 3.2 - k * .01, 2.58 - k * .08)
			_horn(horn, brow_at, brow_at + Vector3(.05 * s, .1, -.08), brow_at + Vector3(.09 * s, .12, -.2), .03 - k * .005, head, HORN_BASE, HORN_TIP, 5, 4)
		if elder:
			# Elders wear a crown: two more horns sweeping up and back from the crest.
			var crown := Vector3(.07 * s, 3.3, 2.26)
			_horn(horn, crown, crown + Vector3(.04 * s, .32, -.12), crown + Vector3(.1 * s, .5, -.5), .06, head, HORN_BASE, HORN_TIP, 7, 7)
		for k in range(3):
			var cheek := Vector3(.25 * s, 3.0 - k * .06, 2.36 - k * .05)
			_horn(horn, cheek, cheek + Vector3(.09 * s, -.02, -.08), cheek + Vector3(.14 * s, -.06, -.2 + k * .03), .03 - k * .006, head, HORN_BASE, HORN_TIP, 5, 4)
		var frill := Vector3(.15 * s, 2.86, 2.58)
		_horn(horn, frill, frill + Vector3(.07 * s, -.06, -.06), frill + Vector3(.12 * s, -.1, -.18), .028, jaw, HORN_BASE, HORN_TIP, 5, 4)
	_horn(horn, Vector3(0, 3.04, 3.08), Vector3(0, 3.11, 3.12), Vector3(0, 3.15, 3.07), .034, head, HORN_BASE, HORN_TIP, 6, 4)
	_horn(horn, Vector3(0, 2.83, 3.0), Vector3(0, 2.75, 2.94), Vector3(0, 2.71, 2.85), .03, jaw, HORN_BASE, HORN_TIP, 5, 4)

## Weights along a limb: the segment's bone, blended half-way with its neighbours near the joints.
static func _limb_weights(bones: Array, segment: int, f: float) -> Dictionary:
	var w := {bones[segment]: 1.0}
	if f < .25 and segment > 0:
		var k := .5 * (1.0 - f / .25)
		w = {bones[segment]: 1.0 - k, bones[segment - 1]: k}
	elif f > .75 and segment < bones.size() - 1:
		var k := .5 * ((f - .75) / .25)
		w = {bones[segment]: 1.0 - k, bones[segment + 1]: k}
	return w

static func _limb(hide: Surface, joints: Array, radii: Array, bones: Array, bulge: float, sides: int, samples: int) -> void:
	var points: Array = []
	var sizes: Array = []
	var weights: Array = []
	var colors: Array = []
	for segment in range(joints.size() - 1):
		for k in range(samples + (1 if segment == joints.size() - 2 else 0)):
			var f := float(k) / samples
			points.append((joints[segment] as Vector3).lerp(joints[segment + 1], f))
			var r: Vector2 = (radii[segment] as Vector2).lerp(radii[segment + 1], f)
			if segment == 0: r *= 1.0 + bulge * sin(f * PI) * (1.0 - f * .4)
			sizes.append(r)
			weights.append(_limb_weights(bones, segment, f))
			colors.append(Color(.15, 0, 0, 0))
	_tube(hide, points, sizes, weights, colors, sides, Vector3.FORWARD, 2.0)

static func _claws(hide: Surface, horn: Surface, at: Vector3, forward: Vector3, w: Dictionary, s: float, toe: float) -> void:
	for k in range(4):
		var turn := [-.42, 0.0, .42, PI][k] as float
		var direction := forward.rotated(Vector3.UP, turn * s)
		direction.y = -.18 if k < 3 else -.1
		direction = direction.normalized()
		var length := toe * (1.0 if k == 1 else .85) * (.5 if k == 3 else 1.0)
		var tip := at + direction * length
		_tube(hide, [at, at.lerp(tip, .5) + Vector3(0, .02, 0), tip], [Vector2(.045, .04), Vector2(.04, .035), Vector2(.03, .025)], [w, w, w],
			[Color(.1, 0, 0, 0), Color(.1, 0, 0, 0), Color(.1, 0, 0, 0)], 6, Vector3.UP)
		_horn(horn, tip - direction * .02, tip + direction * .07 + Vector3(0, .01, 0), tip + direction * .1 + Vector3(0, -.07, 0), .028, w, CLAW, CLAW_TIP, 6, 4)

static func _muscle(hide: Surface, center: Vector3, along: Vector3, radii: Vector3, w: Dictionary, color: Color, tier: int) -> void:
	var basis := Basis.looking_at(-along.normalized(), Vector3.FORWARD if absf(along.normalized().dot(Vector3.UP)) > .9 else Vector3.UP)
	_ellipsoid(hide, center, radii, basis, w, color, 6 if tier > 0 else 4, 12 if tier > 0 else 8)

static func _legs(hide: Surface, horn: Surface, rig: Dictionary, s: float, tier: int) -> void:
	var n := "r" if s > 0 else "l"
	var sides := 14 if tier > 0 else 8
	var samples := 6 if tier > 0 else 3
	var hind: Array = [rig.index["hip_" + n], rig.index["knee_" + n], rig.index["ankle_" + n], rig.index["foot_" + n]]
	_limb(hide, [(rig.pos["hip_" + n] as Vector3) + Vector3(-.05 * s, .1, 0), rig.pos["knee_" + n], rig.pos["ankle_" + n], rig.pos["foot_" + n]],
		[Vector2(.4, .46), Vector2(.22, .24), Vector2(.13, .14), Vector2(.11, .09)], hind, .4, sides, samples)
	_claws(hide, horn, rig.pos["foot_" + n], Vector3.BACK, {rig.index["foot_" + n]: 1.0}, s, .26)
	var front: Array = [rig.index["shoulder_" + n], rig.index["elbow_" + n], rig.index["wrist_" + n], rig.index["hand_" + n]]
	_limb(hide, [(rig.pos["shoulder_" + n] as Vector3) + Vector3(-.06 * s, .12, 0), rig.pos["elbow_" + n], rig.pos["wrist_" + n], rig.pos["hand_" + n]],
		[Vector2(.32, .36), Vector2(.21, .22), Vector2(.14, .15), Vector2(.11, .09)], front, .35, sides, samples)
	_claws(hide, horn, rig.pos["hand_" + n], Vector3.BACK, {rig.index["hand_" + n]: 1.0}, s, .22)
	# Muscle masses: thigh and calf, knee cap, shoulder and forearm, and a heel pad.
	var limb := Color(.12, 0, 0, 0)
	var hip: Vector3 = rig.pos["hip_" + n]
	var knee: Vector3 = rig.pos["knee_" + n]
	var ankle: Vector3 = rig.pos["ankle_" + n]
	_muscle(hide, hip.lerp(knee, .38) + Vector3(.02 * s, 0, .1), knee - hip, Vector3(.3, .34, .5), {rig.index["hip_" + n]: 1.0}, limb, tier)
	_muscle(hide, knee.lerp(ankle, .3) + Vector3(0, .02, -.08), ankle - knee, Vector3(.16, .17, .28), {rig.index["knee_" + n]: 1.0}, limb, tier)
	_muscle(hide, knee + Vector3(0, .02, .1), Vector3.UP, Vector3(.13, .12, .14), {rig.index["knee_" + n]: 1.0}, limb, tier)
	_muscle(hide, ankle + Vector3(0, -.03, -.04), Vector3.UP, Vector3(.11, .1, .12), {rig.index["ankle_" + n]: 1.0}, limb, tier)
	var shoulder: Vector3 = rig.pos["shoulder_" + n]
	var elbow_at: Vector3 = rig.pos["elbow_" + n]
	var wrist: Vector3 = rig.pos["wrist_" + n]
	_muscle(hide, shoulder.lerp(elbow_at, .3) + Vector3(.04 * s, 0, .06), elbow_at - shoulder, Vector3(.24, .26, .36), {rig.index["shoulder_" + n]: 1.0}, limb, tier)
	_muscle(hide, elbow_at.lerp(wrist, .3) + Vector3(0, 0, .04), wrist - elbow_at, Vector3(.14, .15, .27), {rig.index["elbow_" + n]: 1.0}, limb, tier)
	# Elbow spurs on the forelegs.
	var elbow: Vector3 = rig.pos["elbow_" + n]
	_horn(horn, elbow + Vector3(0, .03, -.04), elbow + Vector3(.03 * s, .02, -.16), elbow + Vector3(.05 * s, .1, -.26), .045, {rig.index["elbow_" + n]: 1.0}, HORN_BASE, HORN_TIP, 6, 4)

static func _wing(hide: Surface, horn: Surface, membrane: Surface, rig: Dictionary, s: float, tier: int) -> void:
	var n := "r" if s > 0 else "l"
	var shoulder: Vector3 = rig.pos["wing_" + n]
	var elbow: Vector3 = rig.pos["wingelbow_" + n]
	var wrist: Vector3 = rig.pos["wingwrist_" + n]
	var b_shoulder: int = rig.index["wing_" + n]
	var b_elbow: int = rig.index["wingelbow_" + n]
	var b_wrist: int = rig.index["wingwrist_" + n]
	var fingers: Array = []
	var tips: Array = []
	for k in range(4):
		fingers.append(rig.index["finger%d_%s" % [k, n]])
		tips.append(_m(FINGER_TIPS[k], s))
	var sides := 10 if tier > 0 else 6
	var samples := 5 if tier > 0 else 3
	# Arm bones and the knuckle.
	_limb(hide, [shoulder, elbow, wrist], [Vector2(.14, .16), Vector2(.085, .085), Vector2(.065, .065)], [b_shoulder, b_elbow, b_wrist], .3, sides, samples)
	_ellipsoid(hide, wrist, Vector3(.085, .085, .1), Basis(), {b_wrist: 1.0}, Color(.1, 0, 0, 0), 5, 8)
	var dark := Color(.1, 0, 0, 0)
	for k in range(4):
		var tip: Vector3 = tips[k]
		var fw := {fingers[k]: 1.0}
		_tube(hide, [wrist, wrist.lerp(tip, .5), tip], [Vector2(.05, .05), Vector2(.032, .032), Vector2(.012, .012)], [fw, fw, fw], [dark, dark, dark], 6, Vector3.UP)
		_horn(horn, tip, tip + (tip - wrist).normalized() * .08, tip + (tip - wrist).normalized() * .13 + Vector3(0, -.05, 0), .02, fw, HORN_BASE, HORN_TIP, 5, 3)
	# Thumb claw and an elbow spur.
	_horn(horn, wrist + Vector3(.02 * s, .05, .02), wrist + Vector3(.1 * s, .2, .22), wrist + Vector3(.06 * s, .1, .42), .045, {b_wrist: 1.0}, HORN_BASE, HORN_TIP, 6, 5)
	_horn(horn, elbow + Vector3(0, .04, -.03), elbow + Vector3(.04 * s, .14, -.25), elbow + Vector3(.06 * s, .08, -.45), .05, {b_elbow: 1.0}, HORN_BASE, HORN_TIP, 6, 5)
	# Membrane: Coons patches between the fingers and from the last finger to the flank.
	var nu := 7 if tier > 0 else 4
	var nt := 10 if tier > 0 else 5
	var flank_front := Vector3(.42 * s, 1.95, .38)
	var flank_back := Vector3(.5 * s, 1.62, -1.35)
	var spine2: int = rig.index["spine2"]
	var root: int = rig.index["root"]
	for panel in range(4):
		var grid: Array = []
		for ti in range(nt + 1):
			var t := float(ti) / nt
			var row := PackedInt32Array()
			for ui in range(nu + 1):
				var u := float(ui) / nu
				var p: Vector3
				var w := {}
				if panel < 3:
					var a: Vector3 = tips[panel]
					var b: Vector3 = tips[panel + 1]
					var middle := a.lerp(b, .5)
					var bottom := a.lerp(b, u) + (wrist - middle).normalized() * a.distance_to(b) * .32 * sin(PI * u)
					var left := wrist.lerp(a, t)
					var right := wrist.lerp(b, t)
					p = (1.0 - t) * wrist + t * bottom + (1.0 - u) * left + u * right - ((1.0 - u) * (1.0 - t) * wrist + u * (1.0 - t) * wrist + (1.0 - u) * t * a + u * t * b)
					w = {fingers[panel]: 1.0 - u + .001, fingers[panel + 1]: u + .001}
				else:
					var a: Vector3 = tips[3]
					var top: Vector3
					if u < .45: top = wrist.lerp(elbow, u / .45)
					elif u < .85: top = elbow.lerp(shoulder, (u - .45) / .4)
					else: top = shoulder.lerp(flank_front, (u - .85) / .15)
					var middle := a.lerp(flank_back, .5)
					var centroid := (wrist + a + flank_back + flank_front) * .25
					var bottom := a.lerp(flank_back, u) + (centroid - middle).normalized() * .45 * sin(PI * u)
					var left := wrist.lerp(a, t)
					var right := flank_front.lerp(flank_back, t)
					p = (1.0 - t) * top + t * bottom + (1.0 - u) * left + u * right - ((1.0 - u) * (1.0 - t) * wrist + u * (1.0 - t) * flank_front + (1.0 - u) * t * a + u * t * flank_back)
					var arm := {}
					if u < .5: arm = {b_wrist: 1.0 - u * 2.0, b_elbow: u * 2.0}
					else: arm = {b_elbow: 2.0 - u * 2.0, b_shoulder: u * 2.0 - 1.0}
					for key in arm: w[key] = float(w.get(key, 0.0)) + float(arm[key]) * (1.0 - t) * (1.0 - u * .5)
					w[fingers[3]] = float(w.get(fingers[3], 0.0)) + (1.0 - u) * (t + .15)
					var body_w := u * (t + .2)
					w[spine2] = float(w.get(spine2, 0.0)) + body_w * (1.0 - t)
					w[root] = float(w.get(root, 0.0)) + body_w * t
				# The membrane sags a little between its bones.
				p += Vector3.DOWN * .1 * sin(PI * u) * sin(PI * t)
				row.append(membrane.add(p, Vector2((panel + u) / 4.0, t), Color.WHITE, w))
			grid.append(row)
		for ti in range(nt):
			for ui in range(nu):
				var a: int = grid[ti][ui]
				var b: int = grid[ti][ui + 1]
				var c: int = grid[ti + 1][ui]
				var d: int = grid[ti + 1][ui + 1]
				if s > 0:
					membrane.tri(a, b, c)
					membrane.tri(b, d, c)
				else:
					membrane.tri(a, c, b)
					membrane.tri(b, c, d)

# ---------------------------------------------------------------- materials

static func _texture(path: String) -> Texture2D:
	if not texture_cache.has(path): texture_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return texture_cache[path]

func _make_materials(spec: Dictionary, quality: int) -> void:
	var look: Dictionary = spec.get("look", {})
	var ember := Color(str(spec.get("breath", "#ff6a1a")))
	hide_material = ShaderMaterial.new()
	hide_material.shader = HideShader
	hide_material.set_shader_parameter("procedural", quality > 0)
	hide_material.set_shader_parameter("hide_color", Color(str(look.get("hide", "#1a1414"))))
	hide_material.set_shader_parameter("belly_color", Color(str(look.get("belly", "#4a3a30"))))
	hide_material.set_shader_parameter("ember_color", ember)
	hide_material.set_shader_parameter("scale_normal", _texture(SCALES))
	hide_material.set_shader_parameter("scale_rough", _texture(SCALES_ROUGH))
	base_ember = float(look.get("ember", .25)) + (.15 if variant == "elder" else 0.0)
	hide_material.set_shader_parameter("ember", base_ember)
	membrane_material = ShaderMaterial.new()
	membrane_material.shader = MembraneShader
	membrane_material.set_shader_parameter("membrane_color", Color(str(look.get("membrane", "#3a1210"))))
	membrane_material.set_shader_parameter("vein_color", Color(str(look.get("membrane", "#3a1210"))).darkened(.65))
	membrane_material.set_shader_parameter("ember_color", ember)
	# Elders' wings are torn ragged by old battles.
	membrane_material.set_shader_parameter("tatter", 1.8 if variant == "elder" else 1.0)
	eye_material = StandardMaterial3D.new()
	eye_material.albedo_color = ember
	eye_material.emission_enabled = true
	eye_material.emission = ember
	eye_material.emission_energy_multiplier = 2.6
	eye_material.roughness = .15

static func _horn_material() -> StandardMaterial3D:
	if texture_cache.has("horn_material"): return texture_cache["horn_material"]
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = .42
	material.metallic_specular = .6
	var keratin := _texture(KERATIN)
	if keratin != null:
		material.normal_enabled = true
		material.normal_texture = keratin
		material.normal_scale = .6
	texture_cache["horn_material"] = material
	return material

# ---------------------------------------------------------------- setup

## `kind` "elder" builds the boss form: a horn crown, larger horns, spikes and tail blade, torn wings.
func setup(spec: Dictionary, quality: int, kind: String = "") -> void:
	species = spec
	variant = kind
	name = "Dragon_" + str(spec.get("id", "dread"))
	set_meta("dread_dragon", true)
	var rig := _rig()
	skeleton = Skeleton3D.new()
	skeleton.name = "Skeleton3D"
	skeleton.scale = Vector3.ONE * SIZE
	for row in rig.rows:
		var bone := skeleton.add_bone(str(row[0]))
		var parent := str(row[1])
		var origin: Vector3 = row[2]
		if not parent.is_empty():
			skeleton.set_bone_parent(bone, int(rig.index[parent]))
			origin -= rig.pos[parent] as Vector3
		skeleton.set_bone_rest(bone, Transform3D(Basis(), origin))
	skeleton.reset_bone_poses()
	add_child(skeleton)
	_make_materials(spec, quality)
	var meshes := _meshes(quality, kind)
	for key in ["hide", "membrane", "horn", "eye"]:
		var instance := MeshInstance3D.new()
		instance.name = key.capitalize()
		instance.mesh = meshes[key]
		instance.skeleton = NodePath("..")
		instance.material_override = {"hide": hide_material, "membrane": membrane_material, "horn": _horn_material(), "eye": eye_material}[key]
		if key == "eye": instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		skeleton.add_child(instance)
	if quality > 0: _nostril_smoke(Color(str(spec.get("breath", "#ff6a1a"))))
	if quality > 1 and kind == "elder":
		# The eyes light the brow and snout from within.
		var attach := BoneAttachment3D.new()
		attach.bone_name = "head"
		skeleton.add_child(attach)
		var glow := OmniLight3D.new()
		glow.light_color = Color(str(spec.get("breath", "#ff6a1a")))
		glow.light_energy = 1.6
		glow.omni_range = 1.4
		glow.shadow_enabled = false
		glow.position = Vector3(0, .1, .55) * HEAD_SCALE
		attach.add_child(glow)
	_evaluate()

## Slow smoke curling from the nostrils, with embers for fire-born dragons.
func _nostril_smoke(ember: Color) -> void:
	var attach := BoneAttachment3D.new()
	attach.bone_name = "head"
	skeleton.add_child(attach)
	var smoke := CPUParticles3D.new()
	smoke.amount = 10
	smoke.lifetime = 2.4
	smoke.position = Vector3(0, 0, .86) * HEAD_SCALE
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = .05
	smoke.direction = Vector3(0, .6, .8)
	smoke.spread = 20
	smoke.initial_velocity_min = .2
	smoke.initial_velocity_max = .5
	smoke.gravity = Vector3(0, .35, 0)
	smoke.scale_amount_min = 1.0
	smoke.scale_amount_max = 2.6
	var ramp := Gradient.new()
	ramp.set_color(0, Color(ember.r * .4 + .1, ember.g * .3 + .1, ember.b * .3 + .1, .55))
	ramp.set_color(1, Color(.12, .12, .13, 0))
	smoke.color_ramp = ramp
	var quad := QuadMesh.new()
	quad.size = Vector2(.16, .16)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = PowerFX._soft_dot()
	smoke.mesh = quad
	smoke.material_override = material
	attach.add_child(smoke)

# ---------------------------------------------------------------- control

func play_clip(next: String) -> void:
	if next == "Hit":
		hit_at = time
		return
	if next == clip: return
	clip = next
	clip_start = time

## Captures: freeze on a clip at `seconds` into it.
func pose_at(next: String, seconds: float) -> void:
	clip = next
	clip_start = 0.0
	time = seconds
	frozen = true
	_evaluate()
	_update_flames()

## A roaring cone of fire from the jaws for `seconds`; renewed while the breath goes on.
func breathe(seconds: float) -> void:
	if flames == null: _build_flames()
	if time > breath_until: breath_start = time - (1.0 if frozen else 0.0)
	breath_until = maxf(breath_until, time + seconds)
	flare(seconds)
	if frozen:
		_evaluate()
		_update_flames()

static func _flame_mesh(length: float, near: float, far: float) -> ArrayMesh:
	var key := "flame%.1f" % length
	if texture_cache.has(key): return texture_cache[key]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 20
	var rings := 10
	for i in range(rings):
		for j in range(sides):
			for corner in [[0, 0], [0, 1], [1, 0], [0, 1], [1, 1], [1, 0]]:
				var f := float(i + corner[0]) / rings
				var a := float(j + corner[1]) / sides * TAU
				var r := lerpf(near, far, pow(f, .7))
				tool.set_uv(Vector2(float(j + corner[1]) / sides, f))
				tool.add_vertex(Vector3(cos(a) * r, sin(a) * r, f * length))
	tool.generate_normals()
	var mesh := tool.commit()
	texture_cache[key] = mesh
	return mesh

func _build_flames() -> void:
	var attach := BoneAttachment3D.new()
	attach.bone_name = "head"
	skeleton.add_child(attach)
	flames = Node3D.new()
	flames.position = Vector3(0, -.12, .92) * HEAD_SCALE
	# Out of the open jaws and a little downward.
	flames.rotation.x = .3
	attach.add_child(flames)
	var ember := Color(str(species.get("breath", "#ff6a1a")))
	for layer in range(2):
		var node := MeshInstance3D.new()
		node.mesh = _flame_mesh(7.0 if layer == 0 else 5.5, .14 if layer == 0 else .07, 1.6 if layer == 0 else .75)
		var material := ShaderMaterial.new()
		material.shader = FireShader
		material.set_shader_parameter("ember_color", ember)
		material.set_shader_parameter("speed", 5.0 if layer == 0 else 7.5)
		material.set_shader_parameter("heat", 1.2 if layer == 0 else 2.2)
		material.set_shader_parameter("life", 0.0)
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flames.add_child(node)
		flame_materials.append(material)
	flames.visible = false

func _update_flames() -> void:
	if flames == null: return
	var life := clampf((time - breath_start) / .12, 0.0, 1.0) if time < breath_until else clampf(1.0 - (time - breath_until) / .25, 0.0, 1.0)
	flames.visible = life > .001
	if not flames.visible: return
	for material in flame_materials: (material as ShaderMaterial).set_shader_parameter("life", life)
	flames.scale = Vector3(1, 1, lerpf(.3, 1.0, ease(clampf((time - breath_start) / .3, 0.0, 1.0), .5)))

## Brightens the throat, seams and veins (breath and charges) for `seconds`.
func flare(seconds: float) -> void:
	flare_until = time + seconds

func set_rage(on: bool) -> void:
	rage = on
	eye_material.emission_energy_multiplier = 4.2 if on else 2.6

func _head_pose() -> Transform3D:
	return skeleton.global_transform * skeleton.get_bone_global_pose(int(_rig().index["head"]))

func mouth_position() -> Vector3:
	return _head_pose() * (Vector3(0, -.12, .92) * HEAD_SCALE)

func mouth_direction() -> Vector3:
	return (_head_pose().basis * Vector3(0, -.25, 1)).normalized()

func _process(delta: float) -> void:
	if frozen: return
	time += delta
	_update_flames()
	# Far dragons update their pose every third frame.
	frame += 1
	var camera := get_viewport().get_camera_3d()
	if camera != null and camera.global_position.distance_to(global_position) > 70.0 and frame % 3 != 0: return
	_evaluate()

# ---------------------------------------------------------------- poses

static func _e(x: float, y: float = 0.0, z: float = 0.0) -> Quaternion:
	return Quaternion.from_euler(Vector3(x, y, z))

static func _blend(a: Array, b: Array, k: float) -> Array:
	var out: Array = []
	for i in range(a.size()): out.append((a[i] as Vector3).normalized().lerp((b[i] as Vector3).normalized(), k).normalized())
	return out

func _wing_targets(aims: Dictionary, pose: Array) -> void:
	for side in [["r", 1.0], ["l", -1.0]]:
		var n: String = side[0]
		var s: float = side[1]
		aims["wing_" + n] = _m(pose[0], s)
		aims["wingelbow_" + n] = _m(pose[1], s)
		for k in range(4): aims["finger%d_%s" % [k, n]] = _m(pose[2 + k], s)

func _evaluate() -> void:
	if skeleton == null: return
	var rig := _rig()
	var t := time
	var ct := time - clip_start
	var local := {}
	var aims := {}
	var root_offset := Vector3.ZERO
	var jaw := 0.0
	var ember := base_ember
	var breath := sin(t * 1.3)
	match clip:
		"Fly":
			var phase := ct * TAU / 1.25
			var up := .5 + .5 * sin(phase)
			_wing_targets(aims, _blend(WING_DOWN, WING_UP, up))
			root_offset.y = .14 * (1.0 - up) - .07
			local["spine1"] = _e(.03 * sin(phase + 1.0))
			local["neck0"] = _e(.3)
			local["neck1"] = _e(.18 + .03 * sin(phase))
			local["neck2"] = _e(.05)
			local["neck3"] = _e(-.08)
			local["neck4"] = _e(-.15)
			local["head"] = _e(-.62 + .04 * sin(phase + .5), .1 * sin(t * .5))
			local["tail1"] = _e(-.05)
			for k in range(2, 8): local["tail%d" % k] = _e(-.04, .07 * sin(phase * .5 - k * .6))
			for n in ["r", "l"]:
				local["hip_" + n] = _e(1.05)
				local["knee_" + n] = _e(.35)
				local["ankle_" + n] = _e(.7)
				local["foot_" + n] = _e(.9)
				local["shoulder_" + n] = _e(-.55)
				local["elbow_" + n] = _e(1.6)
				local["wrist_" + n] = _e(-.6)
			jaw = .08 + .06 * maxf(0.0, sin(t * .7)) ** 6
		"Walk", "Run":
			var period := 1.4 if clip == "Walk" else .8
			var p := ct * TAU / period
			_wing_targets(aims, WING_FOLDED)
			root_offset.y = -.035 * absf(sin(p))
			local["root"] = _e(0, 0, .025 * sin(p))
			local["neck0"] = _e(.22)
			local["neck1"] = _e(.12, .04 * sin(p))
			local["neck2"] = _e(.04, .04 * sin(p - .4))
			local["head"] = _e(-.12, .06 * sin(p - .8))
			for k in range(1, 8): local["tail%d" % k] = _e(.04, .12 * sin(p - k * .5))
			var offsets := {"hip_l": 0.0, "shoulder_l": .25, "hip_r": .5, "shoulder_r": .75}
			for key in offsets:
				var lp: float = p + float(offsets[key]) * TAU
				var swing := sin(lp)
				var lift := maxf(0.0, cos(lp))
				var n: String = key.right(1)
				if key.begins_with("hip"):
					local[key] = _e(-.42 * swing)
					local["knee_" + n] = _e(-.25 * lift)
					local["ankle_" + n] = _e(.45 * lift)
					local["foot_" + n] = _e(-.3 * lift + .15 * swing)
				else:
					local[key] = _e(-.38 * swing)
					local["elbow_" + n] = _e(.45 * lift)
					local["wrist_" + n] = _e(-.35 * lift)
					local["hand_" + n] = _e(.25 * lift)
		"Attack_A":
			var k := clampf(ct / .35, 0.0, 1.0)
			var strike := clampf((ct - .35) / .2, 0.0, 1.0)
			var settle := clampf((ct - .9) / .6, 0.0, 1.0)
			var rear := ease(k, -2.0) * (1.0 - strike)
			var lunge := ease(strike, -2.0) * (1.0 - settle)
			_wing_targets(aims, _blend(WING_MANTLE, WING_SPREAD, rear * .6 + lunge * .4))
			root_offset.y = .1 * rear
			local["root"] = _e(-.08 * rear + .04 * lunge)
			local["neck0"] = _e(-.25 * rear + .3 * lunge)
			local["neck1"] = _e(-.2 * rear + .3 * lunge)
			local["neck2"] = _e(-.15 * rear + .2 * lunge)
			local["neck3"] = _e(.08 * lunge)
			local["head"] = _e(-.4 * rear + .12 * lunge)
			jaw = .25 * rear + .8 * lunge + .25 * (1.0 - settle) * strike
			for k2 in range(1, 8): local["tail%d" % k2] = _e(.05 - .06 * rear, .1 * sin(t * 3.0 - k2 * .5) * rear)
			ember = maxf(ember, base_ember + .3 * lunge)
		"Death":
			var k := ease(clampf(ct / 1.4, 0.0, 1.0), -1.8)
			_wing_targets(aims, _blend(WING_FOLDED, WING_DOWN, k))
			root_offset.y = -.95 * k
			local["root"] = _e(.08 * k, 0, .85 * k)
			for i in range(5): local["neck%d" % i] = _e(.32 * k, .06 * k)
			local["head"] = _e(.45 * k)
			jaw = .35 * k
			for n in ["r", "l"]:
				local["hip_" + n] = _e(-.9 * k)
				local["knee_" + n] = _e(1.4 * k)
				local["shoulder_" + n] = _e(-.7 * k)
				local["elbow_" + n] = _e(1.2 * k)
			for i in range(1, 8): local["tail%d" % i] = _e(-.06 * k, .08 * k)
			ember = base_ember * (1.0 - k)
			eye_material.emission_energy_multiplier = lerpf(4.2 if rage else 2.6, 0.0, k)
		_:
			# Idle: breathing, half-mantled wings, a slow head sweep and an occasional growl.
			_wing_targets(aims, _blend(WING_FOLDED, WING_MANTLE, (.55 if rage else .3) + .05 * breath))
			# A stalking crouch: the neck low and forward, the head level and watching.
			root_offset.y = .02 * breath - .05
			local["spine1"] = _e(.015 * breath)
			local["spine2"] = _e(-.02 * breath)
			local["neck0"] = _e(.34 + .02 * sin(t * .7))
			local["neck1"] = _e(.2, .05 * sin(t * .37))
			local["neck2"] = _e(.04, .05 * sin(t * .37 - .3))
			local["neck3"] = _e(-.12, .05 * sin(t * .37 - .6))
			local["neck4"] = _e(-.2, .04 * sin(t * .37 - .9))
			local["head"] = _e(-.12 + .03 * breath, .06 * sin(t * .37 - 1.2), .04 * sin(t * .23))
			for k in range(1, 8): local["tail%d" % k] = _e(.05, .1 * sin(t * .8 - k * .55))
			var growl := pow(maxf(0.0, sin(t * .9)), 8.0)
			jaw = .05 + .22 * growl
			ember = maxf(ember, base_ember + .5 * growl)
	# The head tracks the traveler: the turn spreads down the neck, the head takes most of the tilt.
	var want := Vector2.ZERO
	if watch != Vector3.INF and clip != "Death" and is_inside_tree() and global_position.distance_to(watch) < 55.0:
		var target: Vector3 = global_transform.affine_inverse() * watch
		var to := target - HEAD_AT * SIZE
		var flat := Vector2(to.x, to.z).length()
		var yaw := atan2(to.x, to.z)
		if flat > .3 and absf(yaw) < 1.9: want = Vector2(clampf(yaw, -1.1, 1.1), clampf(atan2(to.y, flat), -.55, .45))
	look = want if frozen else look.lerp(want, clampf((t - look_time) * 2.5, 0.0, 1.0))
	look_time = t
	var shares := {"neck1": .1, "neck2": .15, "neck3": .2, "neck4": .23, "head": .32}
	for bone_name in shares:
		local[bone_name] = (local.get(bone_name, Quaternion.IDENTITY) as Quaternion) * _e(0.0, look.x * float(shares[bone_name]), 0.0)
	local["neck4"] = (local["neck4"] as Quaternion) * _e(-look.y * .35)
	local["head"] = (local["head"] as Quaternion) * _e(-look.y * .65)
	# A hit jerks the head back.
	var hit := clampf(1.0 - (t - hit_at) / .35, 0.0, 1.0)
	if hit > 0.0:
		local["head"] = (local.get("head", Quaternion.IDENTITY) as Quaternion) * _e(-.35 * hit)
		local["neck2"] = (local.get("neck2", Quaternion.IDENTITY) as Quaternion) * _e(-.15 * hit)
		jaw += .3 * hit
	if t < flare_until:
		ember = maxf(ember, 1.6)
		jaw = maxf(jaw, .55)
	local["jaw"] = _e(clampf(jaw, 0.0, .85))
	if rage: ember = maxf(ember, base_ember + .35)
	# Forward kinematics: Euler bones as given, aimed bones turned toward their target direction.
	var global := {}
	for row in rig.rows:
		var bone_name := str(row[0])
		var parent := str(row[1])
		var parent_q: Quaternion = global[parent] if not parent.is_empty() else Quaternion.IDENTITY
		var q: Quaternion = local.get(bone_name, Quaternion.IDENTITY)
		if aims.has(bone_name):
			var rest_dir: Vector3 = (rig.aim[bone_name] as Vector3).normalized()
			var target: Vector3 = (parent_q.inverse() * (aims[bone_name] as Vector3)).normalized()
			if rest_dir.dot(target) > -.98: q = Quaternion(rest_dir, target)
		global[bone_name] = parent_q * q
		var index: int = rig.index[bone_name]
		skeleton.set_bone_pose_rotation(index, q)
	skeleton.set_bone_pose_position(0, (rig.pos["root"] as Vector3) + root_offset)
	hide_material.set_shader_parameter("ember", ember)
	membrane_material.set_shader_parameter("ember", ember * .6)

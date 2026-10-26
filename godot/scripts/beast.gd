extends Node3D
## Procedural animals: skinned lofts on small skeletons built from a species table, in the manner of
## dread_dragon.gd. They replace the imported fox, bird, frog, beetle and both mount models, and add a stag.
## - Quadrupeds (fox, Glutläufer, Gezeitenläufer, stag): spine loft with ribs, belly and tail, a head with
##   a separate lower jaw, ears, eyes and nose, muscled legs with paws, claws or hooves; mane, fins and
##   antlers per species. Fur or wet scaled skin in beast.gdshader.
## - The raptor: a feathered body, hooked beak and layered feather cards on three-bone wings and the tail.
## - The frog: a squat wet body, bulging eyes and folded jumping legs with webbed feet.
## - The beetle: an iridescent shell of two wing cases, a horned head and six jointed legs.
## Clips are procedural: Idle, Walk, Run, Hop, Fly, Jump, Attack_A, Hit and Death (`game._play_animation`
## forwards clip names to `play_clip`). The head turns toward the traveler. Faces +Z, feet at y = 0.

const DD = preload("res://scripts/dread_dragon.gd")
const HideShader = preload("res://shaders/beast.gdshader")
const FeatherShader = preload("res://shaders/beast_feather.gdshader")
const MembraneShader = preload("res://shaders/dragon_membrane.gdshader")

const SPECIES := {
	"fauna-fox": {"kind": "quad", "name": "Fuchs", "length": .42, "hips": .3, "withers": .31, "hip": [.075, .085], "belly": [.07, .085],
		"chest": [.085, .105], "neck": [.13, .09, .055], "head": [.21, .068, .066, .55], "ears": [.09, .042], "tail": [5, .46, .04, .085, .1],
		"front": [.032, .018], "hind": [.045, .02], "foot": "paw", "fur": 1.3, "mode": 0, "density": 70.0,
		"base": "#c4561c", "belly_color": "#f3e9dc", "mark": "#1c1512", "glow_color": "#000000", "glow": 0.0,
		"socks": true, "tail_tip": true, "muzzle": true, "eye": "#3a2410"},
	"mount-emberhound": {"kind": "quad", "name": "Glutläufer", "length": 1.1, "hips": .92, "withers": 1.02, "hip": [.2, .23], "belly": [.19, .24],
		"chest": [.25, .33], "neck": [.42, .32, .16], "head": [.52, .16, .15, .55], "ears": [.16, .07], "tail": [6, 1.05, .075, .1, .4],
		"front": [.1, .06], "hind": [.13, .065], "foot": "claw", "fur": .8, "mode": 0, "density": 45.0,
		"base": "#2b1c18", "belly_color": "#4a2c20", "mark": "#120c0a", "glow_color": "#ff5a1a", "glow": 1.4,
		"socks": true, "mane": true, "cracks": true, "eye": "#ff8a2a", "eye_glow": 2.4},
	"mount-tidestrider": {"kind": "quad", "name": "Gezeitenläufer", "length": 1.15, "hips": .98, "withers": 1.08, "hip": [.19, .2], "belly": [.17, .2],
		"chest": [.21, .24], "neck": [.62, .5, .11], "head": [.44, .11, .1, .62], "ears": [], "tail": [7, 1.55, .14, .07, .25],
		"front": [.08, .05], "hind": [.11, .06], "foot": "claw", "fur": 0.0, "mode": 1, "density": 34.0, "spots": 1.0,
		"base": "#1e6670", "belly_color": "#c4e6d8", "mark": "#0a2c36", "glow_color": "#58f4ec", "glow": 1.0,
		"fins": true, "frill": true, "eye": "#58f4ec", "eye_glow": 1.6},
	"fauna-stag": {"kind": "quad", "name": "Hirsch", "length": 1.08, "hips": .98, "withers": 1.06, "hip": [.17, .24], "belly": [.18, .28],
		"chest": [.2, .31], "neck": [.42, .3, .15], "head": [.44, .1, .115, .5], "ears": [.17, .065], "tail": [3, .16, .05, .045, .08],
		"front": [.065, .035], "hind": [.085, .04], "foot": "hoof", "fur": .6, "mode": 0, "density": 80.0,
		"base": "#7b4a2a", "belly_color": "#eadfca", "mark": "#2a1a10", "glow_color": "#000000", "glow": 0.0,
		"tail_tip": true, "muzzle": true, "antlers": true, "eye": "#1a1008"},
	"fauna-bird": {"kind": "bird", "name": "Greiffalke", "body": .34, "span": 1.5, "base": "#5c3d24", "belly_color": "#efe7d8", "mark": "#21160e",
		"beak": "#e7b546", "head_white": true},
	"fauna-frog": {"kind": "frog", "name": "Juwelfrosch", "length": .22, "base": "#3c9a3c", "belly_color": "#e8e2b4", "mark": "#173b17",
		"glow_color": "#9dff6a", "glow": .35},
	"fauna-beetle": {"kind": "beetle", "name": "Hornkäfer", "length": .3, "base": "#1e6e60", "belly_color": "#0d1a18", "mark": "#0a1412",
		"glow_color": "#000000", "glow": 0.0},
}

static var rig_cache := {}
static var mesh_cache := {}

var id := ""
var spec: Dictionary = {}
var skeleton: Skeleton3D
var rig: Dictionary = {}
var clip := "Idle"
var clip_start := 0.0
var time := 0.0
var hit_at := -10.0
var pace := 1.0
var frozen := false
var look := Vector2.ZERO
var hide_material: ShaderMaterial

static func has_species(key: String) -> bool:
	return SPECIES.has(key)

# ---------------------------------------------------------------- rig

static func _row(rows: Array, name: String, parent: String, at: Vector3) -> void:
	rows.append([name, parent, at])

static func _pack(rows: Array) -> Dictionary:
	var index := {}
	var pos := {}
	var parent := {}
	for i in range(rows.size()):
		index[rows[i][0]] = i
		pos[rows[i][0]] = rows[i][2]
		parent[rows[i][0]] = rows[i][1]
	return {"rows": rows, "index": index, "pos": pos, "parent": parent}

static func _quad_rig(s: Dictionary) -> Dictionary:
	var length: float = s.length
	var hh: float = s.hips
	var ws: float = s.withers
	var hip: Array = s.hip
	var chest: Array = s.chest
	var neck: Array = s.neck
	var head: Array = s.head
	var tail: Array = s.tail
	var rows: Array = []
	var root := Vector3(0, hh, -length * .5)
	_row(rows, "root", "", root)
	_row(rows, "spine1", "root", Vector3(0, (hh + ws) * .5 + .02 * length, 0))
	_row(rows, "chest", "spine1", Vector3(0, ws, length * .5))
	var neck_base := Vector3(0, ws + float(chest[1]) * .3, length * .5 + float(chest[0]) * .55)
	_row(rows, "neck", "chest", neck_base)
	var head_base := neck_base + Vector3(0, float(neck[1]), float(neck[0]))
	_row(rows, "head", "neck", head_base)
	_row(rows, "jaw", "head", head_base + Vector3(0, -float(head[2]) * .45, float(head[0]) * .3))
	var count := int(tail[0])
	var previous := "root"
	for k in range(count):
		var f := float(k + 1) / count
		var name := "tail%d" % (k + 1)
		_row(rows, name, previous, root + Vector3(0, -float(tail[4]) * f * f + .02, -float(hip[0]) * .6 - float(tail[1]) * f))
		previous = name
	for side in [["r", 1.0], ["l", -1.0]]:
		var n: String = side[0]
		var x: float = side[1]
		var hw := float(hip[0]) * .72 * x
		_row(rows, "hip_" + n, "root", Vector3(hw, hh - float(hip[1]) * .25, -length * .5))
		_row(rows, "knee_" + n, "hip_" + n, Vector3(hw * 1.05, hh * .55, -length * .5 + hh * .16))
		_row(rows, "hock_" + n, "knee_" + n, Vector3(hw * 1.05, hh * .26, -length * .5 - hh * .1))
		_row(rows, "hfoot_" + n, "hock_" + n, Vector3(hw * 1.05, .02, -length * .5 - hh * .04))
		var cw := float(chest[0]) * .62 * x
		_row(rows, "shoulder_" + n, "chest", Vector3(cw, ws - float(chest[1]) * .45, length * .5 - .02))
		_row(rows, "elbow_" + n, "shoulder_" + n, Vector3(cw * 1.04, ws * .55, length * .5 - ws * .08))
		_row(rows, "wrist_" + n, "elbow_" + n, Vector3(cw * 1.04, ws * .17, length * .5 - ws * .02))
		_row(rows, "ffoot_" + n, "wrist_" + n, Vector3(cw * 1.04, .02, length * .5 + ws * .05))
	return _pack(rows)

static func _bird_rig(s: Dictionary) -> Dictionary:
	var b: float = s.body
	var span: float = s.span
	var rows: Array = []
	_row(rows, "root", "", Vector3(0, .55 * b, 0))
	_row(rows, "chest", "root", Vector3(0, .6 * b, .3 * b))
	_row(rows, "neck", "chest", Vector3(0, .76 * b, .45 * b))
	_row(rows, "head", "neck", Vector3(0, .9 * b, .56 * b))
	_row(rows, "tail", "root", Vector3(0, .52 * b, -.45 * b))
	for side in [["r", 1.0], ["l", -1.0]]:
		var n: String = side[0]
		var x: float = side[1]
		_row(rows, "wing_" + n, "chest", Vector3(.12 * b * x, .72 * b, .2 * b))
		_row(rows, "fore_" + n, "wing_" + n, Vector3(span * .17 * x, .74 * b, .16 * b))
		_row(rows, "hand_" + n, "fore_" + n, Vector3(span * .31 * x, .74 * b, .08 * b))
		_row(rows, "thigh_" + n, "root", Vector3(.08 * b * x, .42 * b, .02 * b))
		_row(rows, "shin_" + n, "thigh_" + n, Vector3(.09 * b * x, .2 * b, .04 * b))
		_row(rows, "foot_" + n, "shin_" + n, Vector3(.09 * b * x, .02, .07 * b))
	return _pack(rows)

static func _frog_rig(s: Dictionary) -> Dictionary:
	var f: float = s.length
	var rows: Array = []
	_row(rows, "root", "", Vector3(0, .28 * f, -.05 * f))
	_row(rows, "head", "root", Vector3(0, .32 * f, .3 * f))
	for side in [["r", 1.0], ["l", -1.0]]:
		var n: String = side[0]
		var x: float = side[1]
		_row(rows, "hip_" + n, "root", Vector3(.2 * f * x, .25 * f, -.25 * f))
		_row(rows, "knee_" + n, "hip_" + n, Vector3(.42 * f * x, .2 * f, .05 * f))
		_row(rows, "ankle_" + n, "knee_" + n, Vector3(.34 * f * x, .08 * f, -.3 * f))
		_row(rows, "toe_" + n, "ankle_" + n, Vector3(.4 * f * x, .02, .1 * f))
		_row(rows, "arm_" + n, "root", Vector3(.18 * f * x, .22 * f, .22 * f))
		_row(rows, "hand_" + n, "arm_" + n, Vector3(.26 * f * x, .02, .34 * f))
	return _pack(rows)

static func _beetle_rig(s: Dictionary) -> Dictionary:
	var l: float = s.length
	var rows: Array = []
	_row(rows, "root", "", Vector3(0, .26 * l, 0))
	_row(rows, "head", "root", Vector3(0, .22 * l, .38 * l))
	for side in [["r", 1.0], ["l", -1.0]]:
		var n: String = side[0]
		var x: float = side[1]
		_row(rows, "case_" + n, "root", Vector3(.02 * l * x, .32 * l, .12 * l))
		for k in range(3):
			var z := (.22 - k * .2) * l
			_row(rows, "leg%d_%s" % [k, n], "root", Vector3(.12 * l * x, .18 * l, z))
			_row(rows, "shin%d_%s" % [k, n], "leg%d_%s" % [k, n], Vector3(.32 * l * x, .24 * l, z + (.06 - k * .06) * l))
			_row(rows, "tarsus%d_%s" % [k, n], "shin%d_%s" % [k, n], Vector3(.5 * l * x, .01, z + (.12 - k * .12) * l))
		_row(rows, "antenna_" + n, "head", Vector3(.06 * l * x, .3 * l, .48 * l))
	return _pack(rows)

static func _rig_for(key: String) -> Dictionary:
	if rig_cache.has(key): return rig_cache[key]
	var s: Dictionary = SPECIES[key]
	var built := {}
	match str(s.kind):
		"bird": built = _bird_rig(s)
		"frog": built = _frog_rig(s)
		"beetle": built = _beetle_rig(s)
		_: built = _quad_rig(s)
	rig_cache[key] = built
	return built

# ---------------------------------------------------------------- mesh helpers

## A limb tube through joints with per-joint radii and colours (dread_dragon.gd _limb, coloured).
static func _limb(hide: DD.Surface, joints: Array, radii: Array, bones: Array, colors: Array, bulge: float, sides: int, samples: int) -> void:
	var points: Array = []
	var sizes: Array = []
	var weights: Array = []
	var tints: Array = []
	for segment in range(joints.size() - 1):
		for k in range(samples + (1 if segment == joints.size() - 2 else 0)):
			var f := float(k) / samples
			points.append((joints[segment] as Vector3).lerp(joints[segment + 1], f))
			var r: Vector2 = (radii[segment] as Vector2).lerp(radii[segment + 1], f)
			if segment == 0: r *= 1.0 + bulge * sin(f * PI) * (1.0 - f * .4)
			sizes.append(r)
			weights.append(DD._limb_weights(bones, segment, f))
			tints.append((colors[segment] as Color).lerp(colors[segment + 1], f))
	DD._tube(hide, points, sizes, weights, tints, sides, Vector3.FORWARD, 2.0)

static func _quad(surface: DD.Surface, a: Vector3, b: Vector3, c: Vector3, d: Vector3, wa: Dictionary, wb: Dictionary, color_root: Color, color_tip: Color) -> void:
	# a, b at the root (u 0 and 1), c, d at the tip.
	var i0 := surface.add(a, Vector2(0, 0), color_root, wa)
	var i1 := surface.add(b, Vector2(1, 0), color_root, wa)
	var i2 := surface.add(d, Vector2(1, 1), color_tip, wb)
	var i3 := surface.add(c, Vector2(0, 1), color_tip, wb)
	surface.tri(i0, i1, i2)
	surface.tri(i0, i2, i3)

# ---------------------------------------------------------------- quadruped

static func _quad_mesh(key: String, tier: int) -> Dictionary:
	var s: Dictionary = SPECIES[key]
	var r := _rig_for(key)
	var hide := DD.Surface.new()
	var horn := DD.Surface.new()
	var eye := DD.Surface.new()
	var fin := DD.Surface.new()
	var length: float = s.length
	var hip: Array = s.hip
	var belly_s: Array = s.belly
	var chest: Array = s.chest
	var neck: Array = s.neck
	var head: Array = s.head
	var tail: Array = s.tail
	var fur: float = s.fur
	var count := int(tail[0])
	# Spine loft from the tail tip to the back of the head.
	var names: Array = []
	for k in range(count, 0, -1): names.append("tail%d" % k)
	names.append_array(["root", "spine1", "chest", "neck", "head"])
	var points: Array = []
	var stations: Array = []
	var tip: Vector3 = r.pos["tail%d" % count]
	var before: Vector3 = r.pos["tail%d" % (count - 1)] if count > 1 else r.pos.root
	points.append(tip + (tip - before).normalized() * .05 * length)
	stations.append([.004, .004, 0.0, 1.0])
	for k in range(count, 0, -1):
		points.append(r.pos["tail%d" % k])
		var f := float(k) / count
		var radius := lerpf(float(tail[2]), float(tail[3]), smoothstep(0.0, .5, f)) * (1.0 - smoothstep(.65, 1.0, f) * .8)
		stations.append([radius, radius, 0.0, f])
	points.append(r.pos.root)
	stations.append([float(hip[0]), float(hip[1]), 0.0, 0.0])
	points.append(r.pos.spine1)
	stations.append([float(belly_s[0]), float(belly_s[1]), float(belly_s[1]) * .1, 0.0])
	points.append(r.pos.chest)
	stations.append([float(chest[0]), float(chest[1]), float(chest[1]) * .25, 0.0])
	points.append(r.pos.neck)
	stations.append([float(neck[2]), float(neck[2]) * 1.15, 0.0, 0.0])
	points.append(r.pos.head)
	stations.append([float(head[1]) * .8, float(head[2]) * .8, 0.0, 0.0])
	var ext: Array = [(points[0] as Vector3) * 2.0 - points[1]]
	ext.append_array(points)
	ext.append((points[-1] as Vector3) * 2.0 - points[-2])
	var sides := 20 if tier > 0 else 12
	var step := maxf(.012, length * (.05 if tier > 0 else .1))
	var rings: Array = []
	var v := 0.0
	var last: Vector3 = points[0]
	var bone_names: Array = ["tail%d" % count]
	bone_names.append_array(names)
	for i in range(points.size() - 1):
		var seg_length := ((points[i + 1] as Vector3) - (points[i] as Vector3)).length()
		var steps := maxi(2, ceili(seg_length / step))
		var b0: int = r.index[bone_names[i]]
		var b1: int = r.index[bone_names[i + 1]]
		for k in range(steps + (1 if i == points.size() - 2 else 0)):
			var f := float(k) / steps
			var p: Vector3 = DD._catmull(ext[i], ext[i + 1], ext[i + 2], ext[i + 3], f)
			var tangent: Vector3 = (DD._catmull(ext[i], ext[i + 1], ext[i + 2], ext[i + 3], minf(f + .02, 1.0)) - DD._catmull(ext[i], ext[i + 1], ext[i + 2], ext[i + 3], maxf(f - .02, 0.0))).normalized()
			var right := Vector3.UP.cross(tangent).normalized()
			var up := tangent.cross(right)
			var e := smoothstep(0.0, 1.0, f)
			var w := lerpf(float(stations[i][0]), float(stations[i + 1][0]), e)
			var h := lerpf(float(stations[i][1]), float(stations[i + 1][1]), e)
			var drop := lerpf(float(stations[i][2]), float(stations[i + 1][2]), e)
			var tail_f := lerpf(float(stations[i][3]), float(stations[i + 1][3]), e)
			v += (p - last).length() / maxf(.02, TAU * (w + h) * .5)
			last = p
			var weights := {b0: 1.0 - f, b1: f} if b0 != b1 else {b0: 1.0}
			var torso := i >= count and i <= count + 2
			var ring := PackedInt32Array()
			for j in range(sides + 1):
				var a := float(j) / sides * TAU
				var sa := sin(a)
				var ca := cos(a)
				var rib := .02 * sin(v * 9.0) * absf(sa) if torso and ca < .2 and str(s.mode) == "1" else 0.0
				var x := w * signf(sa) * pow(absf(sa), .8) * (1.0 + rib)
				var y := h * pow(ca, .85) if ca >= 0.0 else -h * pow(-ca, .75)
				var belly := smoothstep(-.2, -.7, ca)
				if s.get("tail_tip", false): belly = maxf(belly, smoothstep(.7, .95, tail_f))
				var mark := 0.0
				if s.get("mane", false) and i >= count + 2: mark = smoothstep(.4, .9, ca)
				var glow := absf(sa) * smoothstep(.6, -.2, ca) if s.get("cracks", false) and torso else 0.0
				if str(s.mode) == "1": glow = smoothstep(.1, .8, ca) * .8
				ring.append(hide.add(p + right * x + up * (y - drop * (1.0 - ca) * .5), Vector2(float(j) / sides, v), Color(belly, mark, glow, fur * (1.3 if tail_f > 0 else 1.0)), weights))
			rings.append(ring)
	for i in range(rings.size() - 1): DD._stitch(hide, rings[i], rings[i + 1])
	_quad_head(hide, horn, eye, r, s, tier)
	for side in [1.0, -1.0]: _quad_legs(hide, horn, r, s, side, tier)
	if s.get("fins", false): _fins(fin, r, s, points, bone_names, tier)
	if s.get("antlers", false):
		for side in [1.0, -1.0]: _antlers(horn, r, s, side)
	if s.get("mane", false): _mane(horn, r, s)
	return {"hide": hide, "horn": horn, "eye": eye, "fin": fin}

static func _quad_head(hide: DD.Surface, horn: DD.Surface, eye: DD.Surface, r: Dictionary, s: Dictionary, tier: int) -> void:
	var head: Array = s.head
	var length: float = head[0]
	var w0: float = head[1]
	var h0: float = head[2]
	var snout: float = head[3]
	var base: Vector3 = r.pos.head
	var hw := {r.index.head: 1.0}
	var jw := {r.index.jaw: 1.0}
	var forward := Vector3(0, -.22, 1).normalized()
	var right := Vector3.UP.cross(forward).normalized()
	var up := forward.cross(right)
	var sides := 18 if tier > 0 else 10
	var steps := 14 if tier > 0 else 8
	var start := 1.0 - snout
	# Upper head: cranium, cheeks and snout tapering to the nose; the underside is the mouth line.
	var rings: Array = []
	for k in range(steps + 1):
		var t := float(k) / steps
		var w := w0 * (lerpf(.85, 1.0, smoothstep(0.0, .3, t)) if t < start else lerpf(.62, .2, smoothstep(start, 1.0, t)))
		var top := h0 * (lerpf(.9, 1.0, smoothstep(0.0, .3, t)) if t < start else lerpf(.62, .22, smoothstep(start, 1.0, t)))
		var bottom := h0 * lerpf(.75, .12, smoothstep(.2, 1.0, t))
		var center := base + forward * (t * length)
		var ring := PackedInt32Array()
		for j in range(sides + 1):
			var a := float(j) / sides * TAU
			var sa := sin(a)
			var ca := cos(a)
			var x := w * signf(sa) * pow(absf(sa), .7)
			var y := top * pow(ca, .8) if ca >= 0.0 else -bottom * pow(-ca, .9)
			# Brow over the eyes.
			if ca > 0: y += h0 * .12 * DD._gauss(t - .38, .1) * smoothstep(.2, .7, absf(sa))
			var belly := smoothstep(-.1, -.6, ca) if s.get("muzzle", false) else 0.0
			if s.get("muzzle", false): belly = maxf(belly, smoothstep(start + .1, 1.0, t) * smoothstep(.3, -.5, ca))
			var mark := smoothstep(.92, 1.0, t)
			ring.append(hide.add(center + right * x + up * y, Vector2(float(j) / sides, t * 2.0), Color(belly, mark, .0, float(s.fur) * .6), hw))
		rings.append(ring)
	for i in range(rings.size() - 1): DD._stitch(hide, rings[i], rings[i + 1])
	DD._cap(hide, rings[-1], base + forward * (length * 1.01), Color(0, 1, 0, 0), hw, false)
	# Lower jaw.
	rings = []
	for k in range(steps + 1):
		var t := lerpf(.3, .95, float(k) / steps)
		var w := w0 * lerpf(.62, .15, smoothstep(.3, 1.0, t))
		var depth := h0 * lerpf(.4, .08, smoothstep(.3, 1.0, t))
		var center := base + forward * (t * length) - up * h0 * lerpf(.55, .12, smoothstep(.2, 1.0, t))
		var ring := PackedInt32Array()
		for j in range(sides + 1):
			var a := float(j) / sides * TAU
			var sa := sin(a)
			var ca := cos(a)
			var y := depth * .15 * ca if ca >= 0.0 else -depth * pow(-ca, .8)
			var mouth := smoothstep(.3, .7, ca)
			ring.append(hide.add(center + right * (w * signf(sa) * pow(absf(sa), .7)) + up * y, Vector2(float(j) / sides, t * 2.0),
				Color(1.0 if s.get("muzzle", false) else .3, mouth * .7, 0, float(s.fur) * .5), jw))
		rings.append(ring)
	for i in range(rings.size() - 1): DD._stitch(hide, rings[i], rings[i + 1])
	DD._cap(hide, rings[0], base + forward * (.3 * length) - up * h0 * .5, Color(0, 0, 0, 0), jw, true)
	# Nose, eyes, ears, teeth and the frill.
	var nose := base + forward * (length * .99) + up * h0 * .12
	DD._ellipsoid(horn, nose, Vector3(w0 * .2, h0 * .14, h0 * .1), Basis.looking_at(-forward, Vector3.UP), hw, Color(.04, .035, .035), 4, 8)
	for side in [1.0, -1.0]:
		var at: Vector3 = base + forward * (length * .36) + right * (w0 * .78 * side) + up * (h0 * .38)
		var out: Vector3 = (right * side * .9 + forward * .45).normalized()
		DD._ellipsoid(eye, at, Vector3(w0 * .17, w0 * .15, w0 * .15), Basis.looking_at(-out, Vector3.UP), hw, Color.WHITE, 5, 10)
		var ears: Array = s.ears
		if not ears.is_empty():
			var root_at: Vector3 = base + forward * (length * .12) + right * (w0 * .55 * side) + up * (h0 * .7)
			var ear_length: float = ears[0]
			DD._horn(hide, root_at, root_at + (right * side * .18 + up * .8 - forward * .15) * ear_length * .55, root_at + (right * side * .3 + up * 1.0 - forward * .3) * ear_length,
				float(ears[1]), hw, Color(0, 0, 0, .5), Color(0, 1.0 if s.get("socks", false) else .3, 0, .5), 7, 4, Vector2(.32, 1.0), forward)
		if s.get("jaw_teeth", true) and str(s.foot) == "claw":
			var fang: Vector3 = base + forward * (length * .8) + right * (w0 * .32 * side) - up * (h0 * .1)
			DD._horn(horn, fang, fang - up * h0 * .18, fang - up * h0 * .3 + forward * h0 * .05, w0 * .07, hw, Color(.85, .8, .7), Color(.95, .92, .85), 5, 3)
		if s.get("frill", false):
			for k in range(4):
				var f := k / 3.0
				var spine_root: Vector3 = base + forward * (length * .05) + right * (w0 * .8 * side) + up * (h0 * (.6 - f * .7))
				var spine_tip: Vector3 = spine_root + (right * side * .9 + up * (.4 - f * .6) - forward * .5).normalized() * h0 * 2.2
				DD._horn(horn, spine_root, spine_root.lerp(spine_tip, .5) + up * h0 * .1, spine_tip, h0 * .08, hw, Color(.1, .3, .32), Color(.55, .95, .9), 5, 4)

static func _quad_legs(hide: DD.Surface, horn: DD.Surface, r: Dictionary, s: Dictionary, side: float, tier: int) -> void:
	var n := "r" if side > 0 else "l"
	var sides := 12 if tier > 0 else 7
	var samples := 4 if tier > 0 else 2
	var front: Array = s.front
	var hind: Array = s.hind
	var fur: float = s.fur
	var plain := Color(.0, 0, 0, fur * .7)
	var sock := Color(.0, 1.0 if s.get("socks", false) else 0.0, 0, fur * .5)
	var hip_at: Vector3 = r.pos["hip_" + n]
	var shoulder_at: Vector3 = r.pos["shoulder_" + n]
	var hb: Array = [r.index["hip_" + n], r.index["knee_" + n], r.index["hock_" + n], r.index["hfoot_" + n]]
	var hthick: float = hind[0]
	var hthin: float = hind[1]
	_limb(hide, [hip_at + Vector3(0, hthick * .4, 0), r.pos["knee_" + n], r.pos["hock_" + n], r.pos["hfoot_" + n]],
		[Vector2(hthick * 1.6, hthick * 1.9), Vector2(hthick, hthick * 1.1), Vector2(hthin, hthin * 1.1), Vector2(hthin * .9, hthin)], hb, [plain, plain, sock, sock], .35, sides, samples)
	DD._muscle(hide, hip_at.lerp(r.pos["knee_" + n], .35) + Vector3(0, 0, hthick * .5), (r.pos["knee_" + n] as Vector3) - hip_at,
		Vector3(hthick * 1.5, hthick * 1.6, hthick * 2.6), {hb[0]: 1.0}, plain, tier)
	var fb: Array = [r.index["shoulder_" + n], r.index["elbow_" + n], r.index["wrist_" + n], r.index["ffoot_" + n]]
	var fthick: float = front[0]
	var fthin: float = front[1]
	_limb(hide, [shoulder_at + Vector3(0, fthick * .5, 0), r.pos["elbow_" + n], r.pos["wrist_" + n], r.pos["ffoot_" + n]],
		[Vector2(fthick * 1.5, fthick * 1.8), Vector2(fthick, fthick * 1.05), Vector2(fthin, fthin * 1.05), Vector2(fthin * .9, fthin)], fb, [plain, plain, sock, sock], .3, sides, samples)
	DD._muscle(hide, shoulder_at.lerp(r.pos["elbow_" + n], .3) + Vector3(0, 0, fthick * .4), (r.pos["elbow_" + n] as Vector3) - shoulder_at,
		Vector3(fthick * 1.4, fthick * 1.5, fthick * 2.4), {fb[0]: 1.0}, plain, tier)
	for foot in [["hfoot_", hthin], ["ffoot_", fthin]]:
		var at: Vector3 = r.pos[str(foot[0]) + n]
		var size: float = foot[1]
		var w := {r.index[str(foot[0]) + n]: 1.0}
		match str(s.foot):
			"hoof":
				DD._tube(horn, [at + Vector3(0, size * 1.2, 0), at + Vector3(0, .0, size * .2)], [Vector2(size, size), Vector2(size * 1.15, size * 1.1)], [w, w],
					[Color(.08, .06, .05), Color(.12, .1, .08)], 8, Vector3.FORWARD)
			"claw":
				DD._ellipsoid(hide, at + Vector3(0, size * .6, size * .7), Vector3(size * 1.5, size * .8, size * 2.0), Basis(), w, sock, 4, 8)
				for k in range(3):
					var toe := at + Vector3((k - 1) * size * .8, size * .3, size * 2.2)
					DD._horn(horn, toe, toe + Vector3(0, .0, size * .8), toe + Vector3(0, -size * .5, size * 1.2), size * .35, w, Color(.06, .05, .05), Color(.3, .27, .24), 5, 3)
			_:
				DD._ellipsoid(hide, at + Vector3(0, size * .5, size * .9), Vector3(size * 1.3, size * .7, size * 1.8), Basis(), w, sock, 4, 8)

static func _fins(fin: DD.Surface, r: Dictionary, s: Dictionary, points: Array, bones: Array, tier: int) -> void:
	# A dorsal sail from the neck down the tail: a membrane strip with a scalloped edge on fin rays.
	var chest: Array = s.chest
	var top_h := float(chest[1]) * 1.6
	var steps := 28 if tier > 0 else 14
	var row_a := PackedInt32Array()
	var row_b := PackedInt32Array()
	for k in range(steps + 1):
		var f := float(k) / steps
		var at := (points.size() - 2) * (.15 + f * .7)
		var i := clampi(int(at), 0, points.size() - 2)
		var g := at - i
		var p: Vector3 = (points[i] as Vector3).lerp(points[i + 1], g)
		var height := top_h * sin(f * PI) * (.75 + .25 * absf(sin(f * PI * 7.0)))
		var w := {r.index[bones[i]]: 1.0 - g, r.index[bones[mini(i + 1, bones.size() - 1)]]: g + .001}
		row_a.append(fin.add(p + Vector3.UP * float(chest[1]) * .6, Vector2(f, 0), Color.WHITE, w))
		row_b.append(fin.add(p + Vector3.UP * (float(chest[1]) * .6 + height), Vector2(f, 1), Color.WHITE, w))
	DD._stitch(fin, row_a, row_b)
	DD._stitch(fin, row_b, row_a)

static func _antlers(horn: DD.Surface, r: Dictionary, s: Dictionary, side: float) -> void:
	var head: Array = s.head
	var base: Vector3 = r.pos.head + Vector3(float(head[1]) * .5 * side, float(head[2]) * .8, float(head[0]) * .15)
	var w := {r.index.head: 1.0}
	var size := .95
	var a := base
	var b := base + Vector3(.2 * side, .42, -.16) * size
	var c := base + Vector3(.5 * side, .78, -.36) * size
	var bone := Color(.78, .7, .56)
	var dark := Color(.42, .33, .24)
	DD._horn(horn, a, b, c, .032, w, dark, bone, 7, 8)
	for t in [.28, .5, .72, .9]:
		var p := a.lerp(b, t).lerp(b.lerp(c, t), t)
		var tine: Vector3 = p + Vector3(.04 * side, .22, .14 - t * .1) * size * (1.0 - t * .3)
		DD._horn(horn, p, p.lerp(tine, .5) + Vector3(0, .02, 0), tine, .02 * (1.0 - t * .4), w, dark, bone, 5, 4)
	# The brow tine points forward over the face.
	DD._horn(horn, a + Vector3(0, .05, 0), a + Vector3(.03 * side, .1, .1) * size * 1.6, a + Vector3(.05 * side, .14, .26) * size * 1.6, .018, w, dark, bone, 5, 4)

static func _mane(horn: DD.Surface, r: Dictionary, s: Dictionary) -> void:
	# Obsidian spines along the neck and shoulders, ember-tipped.
	var neck_base: Vector3 = r.pos.neck
	var head_base: Vector3 = r.pos.head
	var chest_at: Vector3 = r.pos.chest
	var neck: Array = s.neck
	for k in range(9):
		var f := k / 8.0
		var at := chest_at.lerp(neck_base, minf(f * 2.0, 1.0)).lerp(head_base, maxf(f * 2.0 - 1.0, 0.0) * .8)
		var bone := "chest" if f < .3 else ("neck" if f < .85 else "head")
		var w := {r.index[bone]: 1.0}
		var root_at := at + Vector3(0, float(neck[2]) * 1.05, -.02)
		var length := float(neck[2]) * (1.4 - absf(f - .4) * 1.2)
		DD._horn(horn, root_at, root_at + Vector3(0, length * .6, -length * .3), root_at + Vector3(0, length, -length * .9), float(neck[2]) * .22, w,
			Color(.05, .04, .04), Color(1.0, .42, .12), 5, 4, Vector2(.4, 1.0))

# ---------------------------------------------------------------- bird, frog, beetle

static func _bird_mesh(key: String, tier: int) -> Dictionary:
	var s: Dictionary = SPECIES[key]
	var r := _rig_for(key)
	var hide := DD.Surface.new()
	var horn := DD.Surface.new()
	var eye := DD.Surface.new()
	var feather := DD.Surface.new()
	var b: float = s.body
	var span: float = s.span
	var white := bool(s.get("head_white", false))
	# Body: a teardrop loft from the tail base through the chest to the crown of the head.
	var points := [Vector3(0, .5 * b, -.5 * b), r.pos.root, r.pos.chest, r.pos.neck, r.pos.head, (r.pos.head as Vector3) + Vector3(0, .02 * b, .1 * b)]
	var sizes := [Vector2(.05, .04) * b, Vector2(.2, .21) * b, Vector2(.2, .23) * b, Vector2(.1, .11) * b, Vector2(.11, .12) * b, Vector2(.03, .03) * b]
	var weights := [{r.index.tail: 1.0}, {r.index.root: 1.0}, {r.index.chest: 1.0}, {r.index.neck: 1.0}, {r.index.head: 1.0}, {r.index.head: 1.0}]
	var colors := [Color(0, .3, 0, 1), Color(.3, 0, 0, 1), Color(.7, 0, 0, 1), Color(1.0 if white else .5, 0, 0, 1), Color(1.0 if white else 0.0, 0, 0, 1), Color(1.0 if white else 0.0, 0, 0, 1)]
	var rings: Array = DD._tube(hide, points, sizes, weights, colors, 16 if tier > 0 else 10, Vector3.UP, 1.0)
	DD._cap(hide, rings[0], points[0] - Vector3(0, 0, .02 * b), colors[0], weights[0], true)
	DD._cap(hide, rings[-1], points[-1] + Vector3(0, 0, .01 * b), colors[-1], weights[-1], false)
	var hw := {r.index.head: 1.0}
	var beak_at: Vector3 = (r.pos.head as Vector3) + Vector3(0, .0, .12 * b)
	var beak := Color(str(s.beak))
	DD._horn(horn, beak_at, beak_at + Vector3(0, .01 * b, .12 * b), beak_at + Vector3(0, -.08 * b, .17 * b), .045 * b, hw, beak, Color(.15, .12, .1), 8, 6, Vector2(.8, 1.0))
	for side in [1.0, -1.0]:
		var eye_at: Vector3 = (r.pos.head as Vector3) + Vector3(.085 * b * side, .03 * b, .06 * b)
		DD._ellipsoid(eye, eye_at, Vector3(.028, .028, .022) * b, Basis.looking_at(-Vector3(side, 0, .4).normalized(), Vector3.UP), hw, Color.WHITE, 4, 8)
		var n := "r" if side > 0 else "l"
		# Legs with yellow scales and dark talons.
		var lw := [{r.index["thigh_" + n]: 1.0}, {r.index["shin_" + n]: 1.0}, {r.index["foot_" + n]: 1.0}]
		DD._tube(horn, [r.pos["thigh_" + n], r.pos["shin_" + n], r.pos["foot_" + n]], [Vector2(.03, .03) * b, Vector2(.02, .02) * b, Vector2(.018, .018) * b], lw, [beak, beak, beak], 6, Vector3.FORWARD)
		for k in range(4):
			var toe: Vector3 = (r.pos["foot_" + n] as Vector3)
			var dir := Vector3((k - 1.5) * .5, 0, 1.0 if k < 3 else -1.0).normalized()
			DD._horn(horn, toe, toe + dir * .08 * b, toe + dir * .13 * b - Vector3(0, .04 * b, 0), .012 * b, lw[2], beak, Color(.08, .07, .06), 5, 3)
		# Feather cards: primaries fan from the hand, secondaries trail the forearm, coverts lie over them.
		var shoulder: Vector3 = r.pos["wing_" + n]
		var elbow: Vector3 = r.pos["fore_" + n]
		var hand: Vector3 = r.pos["hand_" + n]
		var tip := hand + Vector3(span * .19 * side, 0, -.02 * b)
		var bw := {r.index["wing_" + n]: 1.0}
		var fw := {r.index["fore_" + n]: 1.0}
		var hand_w := {r.index["hand_" + n]: 1.0}
		var count := 9 if tier > 0 else 6
		for k in range(count):
			var f := float(k) / (count - 1)
			var at := hand.lerp(tip, f * .8)
			var dir := Vector3(side * lerpf(.15, 1.0, f), 0, -lerpf(1.0, .25, f)).normalized()
			var length := span * lerpf(.18, .23, f)
			var width := .055 * span * .5
			var across: Vector3 = Vector3(-dir.z, 0, dir.x) * width * .5 * side
			_quad(feather, at - across, at + across, at - across * .6 + dir * length, at + across * .6 + dir * length, hand_w, hand_w, Color(0, .2, 0, 1), Color(0, 1, 0, 1))
		for k in range(count + 1):
			var f := float(k) / count
			var at := shoulder.lerp(hand, f)
			var dir := Vector3(side * .12, 0, -1).normalized()
			var length := span * lerpf(.13, .17, f)
			var across := Vector3(span * .03 * side, 0, 0)
			var w := bw if f < .3 else (fw if f < .9 else hand_w)
			_quad(feather, at - across + Vector3(0, -.003, 0), at + across, at - across * .5 + dir * length, at + across * .5 + dir * length, w, w, Color(.2, 0, 0, 1), Color(0, .45, 0, 1))
			_quad(feather, at - across + Vector3(0, .006, .005), at + across + Vector3(0, .006, .005), at + Vector3(0, .006, 0) - across * .5 + dir * length * .5, at + Vector3(0, .006, 0) + across * .5 + dir * length * .5, w, w, Color(.1, 0, 0, 1), Color(.0, .15, 0, 1))
	# Tail fan.
	var tail_at: Vector3 = r.pos.tail
	var tw := {r.index.tail: 1.0}
	for k in range(8):
		var a := lerpf(-.5, .5, k / 7.0)
		var dir := Vector3(sin(a), -.15, -cos(a)).normalized()
		var across := Vector3(cos(a), 0, sin(a)) * .03 * b
		_quad(feather, tail_at - across, tail_at + across, tail_at - across + dir * .55 * b, tail_at + across + dir * .55 * b, tw, tw, Color(.1, 0, 0, 1), Color(0, .6, 0, 1))
	return {"hide": hide, "horn": horn, "eye": eye, "feather": feather}

static func _frog_mesh(key: String, tier: int) -> Dictionary:
	var s: Dictionary = SPECIES[key]
	var r := _rig_for(key)
	var hide := DD.Surface.new()
	var horn := DD.Surface.new()
	var eye := DD.Surface.new()
	var f: float = s.length
	var rw := {r.index.root: 1.0}
	var hw := {r.index.head: 1.0}
	var points := [Vector3(0, .26 * f, -.42 * f), Vector3(0, .3 * f, -.2 * f), Vector3(0, .33 * f, .08 * f), Vector3(0, .32 * f, .3 * f), Vector3(0, .26 * f, .46 * f)]
	var sizes := [Vector2(.12, .1) * f, Vector2(.27, .19) * f, Vector2(.3, .19) * f, Vector2(.26, .15) * f, Vector2(.08, .05) * f]
	var ws := [rw, rw, {r.index.root: .5, r.index.head: .5}, hw, hw]
	var colors := [Color(.3, .4, .6, 0), Color(.3, .4, .6, 0), Color(.3, .4, .6, 0), Color(.3, .2, .4, 0), Color(.4, .2, .2, 0)]
	var rings: Array = DD._tube(hide, points, sizes, ws, colors, 18 if tier > 0 else 10, Vector3.UP, 1.0)
	DD._cap(hide, rings[0], points[0] - Vector3(0, 0, .03 * f), colors[0], rw, true)
	DD._cap(hide, rings[-1], points[-1] + Vector3(0, 0, .02 * f), colors[-1], hw, false)
	for side in [1.0, -1.0]:
		var n := "r" if side > 0 else "l"
		# Bulging eyes on top of the head, gold with a black pupil.
		var at := Vector3(.12 * f * side, .46 * f, .3 * f)
		DD._ellipsoid(hide, at - Vector3(0, .03 * f, 0), Vector3(.075, .06, .075) * f, Basis(), hw, Color(0, 0, 0, 0), 5, 10)
		DD._ellipsoid(eye, at + Vector3(.01 * side, .01, .015) * f, Vector3(.06, .055, .06) * f, Basis.looking_at(-Vector3(side, .3, .5).normalized(), Vector3.UP), hw, Color.WHITE, 5, 10)
		var limb_color := [Color(.1, .5, .3, 0), Color(.0, .6, .3, 0), Color(.0, .6, .3, 0), Color(.0, .3, .3, 0)]
		_limb(hide, [r.pos["hip_" + n], r.pos["knee_" + n], r.pos["ankle_" + n], r.pos["toe_" + n]], [Vector2(.09, .08) * f, Vector2(.06, .055) * f, Vector2(.045, .04) * f, Vector2(.03, .02) * f],
			[r.index["hip_" + n], r.index["knee_" + n], r.index["ankle_" + n], r.index["toe_" + n]], limb_color, .2, 8, 3)
		_limb(hide, [r.pos["arm_" + n], r.pos["hand_" + n]], [Vector2(.05, .045) * f, Vector2(.03, .025) * f], [r.index["arm_" + n], r.index["hand_" + n]], [limb_color[0], limb_color[3]], .1, 7, 3)
		for k in range(4):
			var toe: Vector3 = r.pos["toe_" + n]
			var dir := Vector3((k - 1.5) * .45 * side, 0, 1).normalized()
			DD._horn(hide, toe, toe + dir * .1 * f, toe + dir * .2 * f, .02 * f, {r.index["toe_" + n]: 1.0}, Color(.1, .2, .3, 0), Color(.1, .7, .3, 0), 5, 3, Vector2(1.0, .4))
	return {"hide": hide, "horn": horn, "eye": eye}

static func _beetle_mesh(key: String, tier: int) -> Dictionary:
	var s: Dictionary = SPECIES[key]
	var r := _rig_for(key)
	var hide := DD.Surface.new()
	var horn := DD.Surface.new()
	var eye := DD.Surface.new()
	var l: float = s.length
	var rw := {r.index.root: 1.0}
	var hw := {r.index.head: 1.0}
	var rings := 6 if tier > 0 else 4
	var sides := 16 if tier > 0 else 10
	# Underside, pronotum and head; the two wing cases close over the abdomen.
	DD._ellipsoid(hide, Vector3(0, .22 * l, -.08 * l), Vector3(.2, .1, .34) * l, Basis(), rw, Color(1, 0, 0, 0), rings, sides)
	DD._ellipsoid(hide, Vector3(0, .3 * l, .24 * l), Vector3(.2, .12, .14) * l, Basis(), rw, Color(0, 0, 0, 0), rings, sides)
	DD._ellipsoid(hide, Vector3(0, .24 * l, .4 * l), Vector3(.1, .08, .08) * l, Basis(), hw, Color(.3, 0, 0, 0), rings, sides)
	for side in [1.0, -1.0]:
		var n := "r" if side > 0 else "l"
		DD._ellipsoid(hide, Vector3(.1 * l * side, .32 * l, -.1 * l), Vector3(.11, .13, .34) * l, Basis(), {r.index["case_" + n]: 1.0}, Color(0, 0, 0, 0), rings, sides)
		DD._ellipsoid(eye, Vector3(.08 * l * side, .27 * l, .44 * l), Vector3(.025, .025, .025) * l, Basis(), hw, Color.WHITE, 3, 6)
		for k in range(3):
			var legs := [r.index["leg%d_%s" % [k, n]], r.index["shin%d_%s" % [k, n]], r.index["tarsus%d_%s" % [k, n]]]
			var joints := [r.pos["leg%d_%s" % [k, n]], r.pos["shin%d_%s" % [k, n]], r.pos["tarsus%d_%s" % [k, n]]]
			DD._tube(horn, joints, [Vector2(.025, .025) * l, Vector2(.02, .02) * l, Vector2(.008, .008) * l], [{legs[0]: 1.0}, {legs[1]: 1.0}, {legs[2]: 1.0}],
				[Color(.05, .05, .05), Color(.08, .08, .07), Color(.1, .09, .08)], 6, Vector3.UP)
		var antenna: Vector3 = r.pos["antenna_" + n]
		DD._tube(horn, [antenna, antenna + Vector3(.06 * side, .05, .1) * l, antenna + Vector3(.1 * side, .06, .18) * l], [Vector2(.008, .008) * l, Vector2(.006, .006) * l, Vector2(.016, .016) * l],
			[hw, hw, hw], [Color(.05, .05, .05), Color(.05, .05, .05), Color(.1, .1, .1)], 5, Vector3.UP)
		DD._horn(horn, Vector3(.04 * l * side, .2 * l, .46 * l), Vector3(.06 * l * side, .18 * l, .52 * l), Vector3(.02 * l * side, .17 * l, .56 * l), .02 * l, hw, Color(.06, .05, .04), Color(.2, .15, .1), 5, 3)
	# The great horn curving up from the head and a smaller one from the pronotum.
	DD._horn(horn, Vector3(0, .28 * l, .44 * l), Vector3(0, .4 * l, .58 * l), Vector3(0, .62 * l, .56 * l), .05 * l, hw, Color(.05, .04, .04), Color(.25, .2, .14), 7, 6)
	DD._horn(horn, Vector3(0, .4 * l, .26 * l), Vector3(0, .5 * l, .32 * l), Vector3(0, .54 * l, .4 * l), .035 * l, rw, Color(.05, .04, .04), Color(.25, .2, .14), 6, 4)
	return {"hide": hide, "horn": horn, "eye": eye}

static func _meshes(key: String, tier: int) -> Dictionary:
	var cache_key := "%s:%d" % [key, tier]
	if mesh_cache.has(cache_key): return mesh_cache[cache_key]
	var surfaces := {}
	match str(SPECIES[key].kind):
		"bird": surfaces = _bird_mesh(key, tier)
		"frog": surfaces = _frog_mesh(key, tier)
		"beetle": surfaces = _beetle_mesh(key, tier)
		_: surfaces = _quad_mesh(key, tier)
	var meshes := {}
	for part in surfaces:
		var surface: DD.Surface = surfaces[part]
		if surface.indices.is_empty(): continue
		meshes[part] = surface.commit()
	mesh_cache[cache_key] = meshes
	return meshes

# ---------------------------------------------------------------- setup

func setup(key: String, quality: int) -> void:
	id = key
	spec = SPECIES[key]
	name = "Beast_" + key
	set_meta("procedural_actor", true)
	set_meta("beast", key)
	rig = _rig_for(key)
	skeleton = Skeleton3D.new()
	skeleton.name = "Skeleton3D"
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
	hide_material = ShaderMaterial.new()
	hide_material.shader = HideShader
	var kind := str(spec.kind)
	hide_material.set_shader_parameter("mode", 2 if kind == "beetle" else (1 if kind == "frog" else int(spec.get("mode", 0))))
	hide_material.set_shader_parameter("base_color", Color(str(spec.base)))
	hide_material.set_shader_parameter("belly_color", Color(str(spec.belly_color)))
	hide_material.set_shader_parameter("mark_color", Color(str(spec.mark)))
	hide_material.set_shader_parameter("glow_color", Color(str(spec.get("glow_color", "#000000"))))
	hide_material.set_shader_parameter("glow", float(spec.get("glow", 0.0)))
	hide_material.set_shader_parameter("density", float(spec.get("density", 40.0 if kind != "frog" else 18.0)))
	hide_material.set_shader_parameter("spots", float(spec.get("spots", 1.0 if kind == "frog" else 0.0)))
	var eye_material := StandardMaterial3D.new()
	eye_material.albedo_color = Color(str(spec.get("eye", "#c89a2a" if kind == "frog" else "#120c08")))
	eye_material.roughness = .05
	eye_material.metallic_specular = 1.0
	eye_material.clearcoat_enabled = true
	if spec.has("eye_glow"):
		eye_material.emission_enabled = true
		eye_material.emission = eye_material.albedo_color
		eye_material.emission_energy_multiplier = float(spec.eye_glow)
	var feather_material := ShaderMaterial.new()
	feather_material.shader = FeatherShader
	feather_material.set_shader_parameter("base_color", Color(str(spec.base)))
	feather_material.set_shader_parameter("belly_color", Color(str(spec.belly_color)))
	feather_material.set_shader_parameter("mark_color", Color(str(spec.mark)))
	var fin_material := ShaderMaterial.new()
	fin_material.shader = MembraneShader
	fin_material.set_shader_parameter("membrane_color", Color(str(spec.base)).lightened(.15))
	fin_material.set_shader_parameter("vein_color", Color(str(spec.mark)))
	fin_material.set_shader_parameter("ember_color", Color(str(spec.get("glow_color", "#58f4ec"))))
	fin_material.set_shader_parameter("tatter", 0.0)
	var materials := {"hide": hide_material, "horn": DD._horn_material(), "eye": eye_material, "feather": feather_material, "fin": fin_material}
	var meshes := _meshes(key, 1 if quality > 0 else 0)
	for part in meshes:
		var instance := MeshInstance3D.new()
		instance.name = str(part).capitalize()
		instance.mesh = meshes[part]
		instance.skeleton = NodePath("..")
		instance.material_override = materials[part]
		if part in ["eye", "feather", "fin"]: instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if part == "eye" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		skeleton.add_child(instance)
	_evaluate()

# ---------------------------------------------------------------- control

func play_clip(next: String) -> void:
	if next == "Hit":
		hit_at = time
		return
	if next == clip: return
	clip = next
	clip_start = time

func pose_at(next: String, seconds: float) -> void:
	clip = next
	clip_start = 0.0
	time = seconds
	frozen = true
	_evaluate()

func set_pace(value: float) -> void:
	pace = value

## Ground speed in m/s at which the walk (or run) cycle at pace 1 keeps the feet planted: each foot
## sweeps 2 * leg * sin(swing) back during its half-cycle stance. Zero for the bird.
func natural_speed(running: bool) -> float:
	if str(spec.kind) != "quad":
		return .55 if str(spec.kind) == "frog" else (.25 if str(spec.kind) == "beetle" else 0.0)
	var leg: float = spec.hips
	var period := (.55 if running else 1.0) * sqrt(float(spec.withers) / .6)
	return 2.0 * leg * sin(.38 * (1.35 if running else 1.0)) * 2.0 / period

func _process(delta: float) -> void:
	if frozen: return
	time += delta * pace
	_evaluate()

static func _e(x: float, y: float = 0.0, z: float = 0.0) -> Quaternion:
	return Quaternion.from_euler(Vector3(x, y, z))

func _turn(local: Dictionary, bone: String, q: Quaternion) -> void:
	if rig.index.has(bone): local[bone] = (local.get(bone, Quaternion.IDENTITY) as Quaternion) * q

func _evaluate() -> void:
	if skeleton == null: return
	var t := time
	var ct := time - clip_start
	var local := {}
	var offset := Vector3.ZERO
	match str(spec.kind):
		"bird": offset = _bird_pose(local, t, ct)
		"frog": offset = _frog_pose(local, t, ct)
		"beetle": offset = _beetle_pose(local, t, ct)
		_: offset = _quad_pose(local, t, ct)
	# The head turns toward the traveler when near and calm.
	var want := Vector2.ZERO
	if DD.watch != Vector3.INF and clip in ["Idle", "Walk"] and is_inside_tree() and global_position.distance_to(DD.watch) < 12.0:
		var target: Vector3 = global_transform.affine_inverse() * DD.watch
		var head_at: Vector3 = rig.pos.head
		var to := target - head_at
		var yaw := atan2(to.x, to.z)
		if absf(yaw) < 1.6: want = Vector2(clampf(yaw, -.9, .9), clampf(atan2(to.y, Vector2(to.x, to.z).length()), -.4, .4))
	look = want if frozen else look.lerp(want, .08)
	_turn(local, "neck", _e(0, look.x * .4))
	_turn(local, "head", _e(-look.y, look.x * .6))
	var hit := clampf(1.0 - (t - hit_at) / .3, 0, 1)
	if hit > 0:
		_turn(local, "head", _e(-.4 * hit))
		_turn(local, "root", _e(-.12 * hit))
	for row in rig.rows:
		var bone_name := str(row[0])
		skeleton.set_bone_pose_rotation(int(rig.index[bone_name]), local.get(bone_name, Quaternion.IDENTITY))
	skeleton.set_bone_pose_position(0, (rig.pos.root as Vector3) + offset)

func _quad_pose(local: Dictionary, t: float, ct: float) -> Vector3:
	var offset := Vector3.ZERO
	var ws: float = spec.withers
	var breath := sin(t * 1.6)
	var count := int((spec.tail as Array)[0])
	# Tail sway and a slow breathing rise in every clip.
	for k in range(1, count + 1): _turn(local, "tail%d" % k, _e(.04, .12 * sin(t * 1.3 - k * .5)))
	match clip:
		"Walk", "Run", "Jump":
			var run := clip == "Run"
			var period := (.55 if run else 1.0) * sqrt(ws / .6)
			var p := ct * TAU / period
			var amp := 1.35 if run else 1.0
			# Walk: lateral sequence. Run: a gallop with the hind pair and fore pair close together.
			var offsets := {"hip_l": 0.0, "shoulder_l": .25, "hip_r": .5, "shoulder_r": .75} if not run else {"hip_l": 0.0, "hip_r": .12, "shoulder_l": .5, "shoulder_r": .62}
			for key in offsets:
				var lp: float = p + float(offsets[key]) * TAU
				var swing := sin(lp)
				var lift := maxf(0.0, cos(lp))
				var n: String = key.right(1)
				if key.begins_with("hip"):
					_turn(local, key, _e(-.38 * swing * amp))
					_turn(local, "knee_" + n, _e(-.3 * lift * amp))
					_turn(local, "hock_" + n, _e(.7 * lift * amp))
					_turn(local, "hfoot_" + n, _e(-.4 * lift))
				else:
					_turn(local, key, _e(-.34 * swing * amp))
					_turn(local, "elbow_" + n, _e(.15 * lift))
					_turn(local, "wrist_" + n, _e(.9 * lift * amp))
					_turn(local, "ffoot_" + n, _e(-.3 * lift))
			offset.y = -.04 * ws * absf(sin(p * (1.0 if run else 2.0)))
			if run: _turn(local, "spine1", _e(.12 * sin(p)))
			_turn(local, "neck", _e(.06 * sin(p * 2.0)))
			_turn(local, "head", _e(-.05 * sin(p * 2.0)))
			if clip == "Jump":
				var k := clampf(ct / .8, 0, 1)
				offset.y += sin(k * PI) * ws * .6
		"Attack_A":
			var crouch := clampf(ct / .3, 0, 1)
			var lunge := clampf((ct - .3) / .2, 0, 1)
			var settle := clampf((ct - .7) / .4, 0, 1)
			var down := ease(crouch, -2.0) * (1.0 - lunge)
			var out := ease(lunge, -2.0) * (1.0 - settle)
			offset = Vector3(0, -.12 * ws * down, .25 * ws * out)
			_turn(local, "root", _e(-.1 * down + .08 * out))
			_turn(local, "neck", _e(.25 * down - .2 * out))
			_turn(local, "head", _e(.2 * out))
			_turn(local, "jaw", _e(.6 * out + .2 * down))
			for n in ["l", "r"]:
				_turn(local, "hip_" + n, _e(.3 * down - .3 * out))
				_turn(local, "knee_" + n, _e(-.4 * down))
				_turn(local, "hock_" + n, _e(.6 * down))
				_turn(local, "shoulder_" + n, _e(-.6 * out))
				_turn(local, "wrist_" + n, _e(.5 * out))
		"Death":
			var k := ease(clampf(ct / 1.1, 0, 1), -1.8)
			offset.y = -ws * .6 * k
			_turn(local, "root", _e(0, 0, 1.45 * k))
			_turn(local, "neck", _e(.3 * k))
			_turn(local, "head", _e(.4 * k))
			_turn(local, "jaw", _e(.25 * k))
			for n in ["l", "r"]:
				_turn(local, "hip_" + n, _e(-.4 * k))
				_turn(local, "shoulder_" + n, _e(-.5 * k))
		_:
			# Idle: breathing, a slow look around and the odd sniff at the ground.
			var sniff := pow(maxf(0.0, sin(t * .45)), 10.0)
			offset.y = .006 * ws * breath
			_turn(local, "spine1", _e(.01 * breath))
			_turn(local, "neck", _e(.12 * sniff, .25 * sin(t * .3)))
			_turn(local, "head", _e(.35 * sniff + .04 * breath, .2 * sin(t * .3 - .6)))
			_turn(local, "jaw", _e(.03 + .03 * maxf(0.0, sin(t * 2.0))))
	return offset

func _bird_pose(local: Dictionary, t: float, ct: float) -> Vector3:
	var offset := Vector3.ZERO
	if clip == "Fly":
		var p := ct * TAU / .55
		var up := sin(p)
		for side in [["r", 1.0], ["l", -1.0]]:
			var n: String = side[0]
			var s: float = side[1]
			_turn(local, "wing_" + n, _e(0, 0, s * (.65 * up - .05)))
			_turn(local, "fore_" + n, _e(0, -s * .1 * (1.0 - up), s * .3 * sin(p - .6)))
			_turn(local, "hand_" + n, _e(0, -s * .15 * maxf(0.0, -up), s * .35 * sin(p - 1.1)))
			_turn(local, "thigh_" + n, _e(1.2))
			_turn(local, "shin_" + n, _e(-1.0))
		_turn(local, "tail", _e(.1 * sin(p - 1.0)))
		offset.y = -.04 * up
		_turn(local, "head", _e(.1))
	else:
		# Perched: wings folded along the back, the head jerking about like a hawk's.
		for side in [["r", 1.0], ["l", -1.0]]:
			var n: String = side[0]
			var s: float = side[1]
			_turn(local, "wing_" + n, _e(.1, s * 1.45, -s * .25))
			_turn(local, "fore_" + n, _e(0, -s * 2.6, 0))
			_turn(local, "hand_" + n, _e(0, s * 2.4, 0))
		var jerk := floorf(t * .8)
		_turn(local, "head", _e(.1 * sin(jerk * 2.7), .6 * sin(jerk * 1.9)))
		_turn(local, "tail", _e(.05 * sin(t * 2.0)))
	return offset

func _frog_pose(local: Dictionary, t: float, ct: float) -> Vector3:
	var offset := Vector3.ZERO
	var f: float = spec.length
	if clip in ["Hop", "Walk", "Run", "Attack_A"]:
		var k := fmod(ct, 1.0)
		var jump := clampf((k - .15) / .45, 0, 1)
		var extend := sin(jump * PI)
		offset.y = sin(jump * PI) * f * 1.2
		_turn(local, "root", _e(-.35 * extend))
		for n in ["l", "r"]:
			_turn(local, "hip_" + n, _e(.9 * extend))
			_turn(local, "knee_" + n, _e(-.9 * extend))
			_turn(local, "ankle_" + n, _e(1.2 * extend))
			_turn(local, "arm_" + n, _e(-.6 * extend))
	else:
		# Idle: the throat pulses and the frog shifts its weight now and then.
		offset.y = .01 * f * sin(t * 6.0)
		_turn(local, "head", _e(-.05 * sin(t * .4)))
	return offset

func _beetle_pose(local: Dictionary, t: float, ct: float) -> Vector3:
	var walking := clip in ["Walk", "Run", "Attack_A"]
	var p := ct * TAU / (.5 if clip == "Run" else .8)
	for side in [["r", 1.0], ["l", -1.0]]:
		var n: String = side[0]
		var s: float = side[1]
		for k in range(3):
			# Tripod gait: front and back legs of one side move with the middle leg of the other.
			var group := (k + (0 if s > 0 else 1)) % 2
			var lp := p + group * PI
			var swing := sin(lp) if walking else .05 * sin(t * 2.0 + k)
			var lift := maxf(0.0, cos(lp)) if walking else 0.0
			_turn(local, "leg%d_%s" % [k, n], _e(0, .35 * swing * s, s * .35 * lift))
		_turn(local, "antenna_" + n, _e(.2 * sin(t * 3.0 + s), .15 * sin(t * 2.3)))
		_turn(local, "case_" + n, _e(0, 0, s * (.05 * sin(t * 1.5) if not walking else 0.0)))
	return Vector3(0, .004 * sin(p * 2.0) if walking else 0.0, 0)

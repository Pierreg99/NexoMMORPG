extends Node3D
## Procedural animals: skinned lofts on small skeletons built from a species table, in the manner of
## dread_dragon.gd. They replace the imported fox, bird, frog, beetle and both mount models, and add a stag.
## - Quadrupeds (fox, Glutläufer, Gezeitenläufer, stag): spine loft with ribs, belly and tail, a head with
##   a separate lower jaw, ears, eyes and nose, muscled legs with paws, claws or hooves; mane, fins and
##   antlers per species. Fur or wet scaled skin in beast.gdshader.
## - The raptor: a feathered body, hooked beak and layered feather cards on three-bone wings and the tail.
## - The frog: a squat wet body, bulging eyes and folded jumping legs with webbed feet.
## - The beetle: an iridescent shell of two wing cases, a horned head and six jointed legs.
## Clips are procedural: Idle, Graze, Alert, Walk, Run, Hop, Fly, Jump, Attack_A, Hit and Death (`game._play_animation`
## forwards clip names to `play_clip`). The head turns toward the traveler. Faces +Z, feet at y = 0.

const Gait = preload("res://scripts/animal_gait.gd")
const Falcon = preload("res://scripts/animal_falcon.gd")
const Eye = preload("res://scripts/animal_eye.gd")
const Quad = preload("res://scripts/animal_quadruped.gd")
const DD = preload("res://scripts/dread_dragon.gd")
const HideShader = preload("res://shaders/beast.gdshader")
const FeatherShader = preload("res://shaders/beast_feather.gdshader")
const MembraneShader = preload("res://shaders/dragon_membrane.gdshader")

const SPECIES := {
	"fauna-fox": {"kind": "quad", "name": "Fuchs", "length": .42, "hips": .3, "withers": .31, "hip": [.075, .085], "belly": [.07, .085],
		"chest": [.085, .105], "neck": [.112, .11, .069], "head": [.19, .077, .07, .55], "ears": [.102, .039], "tail": [6, .48, .048, .086, .165],
		"front": [.032, .018], "hind": [.045, .02], "foot": "paw", "fur": 1.3, "mode": 0, "density": 70.0,
		"base": "#a4491b", "belly_color": "#d9c6a9", "mark": "#241a19", "glow_color": "#000000", "glow": 0.0,
		"socks": true, "tail_tip": true, "muzzle": true, "eye": "#af681a", "pupil": Vector2(.25, .6)},
	"mount-emberhound": {"kind": "quad", "name": "Glutläufer", "length": 1.1, "hips": .92, "withers": 1.02, "hip": [.2, .23], "belly": [.19, .24],
		"chest": [.25, .33], "neck": [.36, .34, .217], "head": [.49, .187, .17, .55], "ears": [.16, .07], "tail": [6, 1.05, .075, .1, .4],
		"front": [.1, .06], "hind": [.13, .065], "foot": "claw", "fur": .8, "mode": 0, "density": 45.0,
		"base": "#2b1c18", "belly_color": "#4a2c20", "mark": "#120c0a", "glow_color": "#ff5a1a", "glow": 1.4,
		"socks": true, "mane": true, "cracks": true, "eye": "#ff8a2a", "eye_glow": 2.4},
	"mount-tidestrider": {"kind": "quad", "name": "Gezeitenläufer", "length": 1.15, "hips": .98, "withers": 1.08, "hip": [.19, .2], "belly": [.17, .2],
		"chest": [.21, .24], "neck": [.52, .55, .136], "head": [.44, .13, .123, .62], "ears": [], "tail": [7, 1.55, .14, .07, .25],
		"front": [.08, .05], "hind": [.11, .06], "foot": "claw", "fur": 0.0, "mode": 1, "density": 34.0, "spots": 1.0,
		"base": "#1e6670", "belly_color": "#c4e6d8", "mark": "#0a2c36", "glow_color": "#58f4ec", "glow": 1.0,
		"fins": true, "frill": true, "eye": "#58f4ec", "eye_glow": 1.6},
	"fauna-stag": {"kind": "quad", "name": "Hirsch", "length": 1.08, "hips": .98, "withers": 1.06, "hip": [.17, .24], "belly": [.18, .28],
		"chest": [.2, .31], "neck": [.40, .46, .153], "head": [.418, .134, .143, .5], "ears": [.21, .064], "tail": [3, .16, .05, .045, .08],
		"front": [.065, .035], "hind": [.085, .04], "foot": "hoof", "fur": .6, "mode": 0, "density": 80.0,
		"base": "#784331", "belly_color": "#c8aa82", "mark": "#2a1a10", "glow_color": "#000000", "glow": 0.0,
		"tail_tip": true, "muzzle": true, "antlers": true, "eye": "#704024", "pupil": Vector2(.66, .32)},
	"fauna-bird": {"kind": "bird", "name": "Greiffalke", "body": .38, "span": 1.69, "base": "#5c3d24", "belly_color": "#efe7d8", "mark": "#21160e",
		"eye": "#bd8833", "beak": "#e7b546", "head_white": true},
	"fauna-frog": {"kind": "frog", "name": "Juwelfrosch", "length": .22, "base": "#329047", "belly_color": "#cfbd63", "mark": "#173b17",
		"glow_color": "#b2ed75", "glow": .24, "eye": "#c48d27", "pupil": Vector2(.69, .27)},
	"fauna-beetle": {"kind": "beetle", "name": "Hornkäfer", "length": .3, "eye": "#2b4952", "base": "#195348", "belly_color": "#0d1a18", "mark": "#0a1412",
		"glow_color": "#000000", "glow": 0.0},
}

static var rig_cache := {}
static var mesh_cache := {}
static var horn_material: StandardMaterial3D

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
var coat := ""
var tier := -1
var parts := {}
var blend_from := {}
var blend_offset := Vector3.ZERO
var last_pose := {}
var last_offset := Vector3.ZERO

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
	var neck_base := Vector3(0, ws + float(chest[1]) * .03, length * .5 + float(chest[0]) * .24)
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
		if not s.ears.is_empty(): _row(rows, "ear_" + n, "head", Quad.ear_root(s, head_base, x))
		_row(rows, "eye_" + n, "head", Quad.eye_center(s, head_base, x))
		var hw := float(hip[0]) * .54 * x
		_row(rows, "hip_" + n, "root", Vector3(hw, hh - float(hip[1]) * .25, -length * .5))
		_row(rows, "knee_" + n, "hip_" + n, Vector3(hw * 1.05, hh * .55, -length * .5 + hh * .16))
		_row(rows, "hock_" + n, "knee_" + n, Vector3(hw * 1.05, hh * .26, -length * .5 - hh * .1))
		_row(rows, "hfoot_" + n, "hock_" + n, Vector3(hw * 1.05, float(s.hind[1]) * .62, -length * .5 - hh * .04))
		var cw := float(chest[0]) * .54 * x
		_row(rows, "shoulder_" + n, "chest", Vector3(cw, ws - float(chest[1]) * .45, length * .482))
		_row(rows, "elbow_" + n, "shoulder_" + n, Vector3(cw * 1.04, ws * .55, length * .5 - ws * .08))
		_row(rows, "wrist_" + n, "elbow_" + n, Vector3(cw * 1.04, ws * .17, length * .5 - ws * .02))
		_row(rows, "ffoot_" + n, "wrist_" + n, Vector3(cw * 1.04, float(s.front[1]) * .62, length * .5 + ws * .05))
	var result := _pack(rows)
	result.legs = Gait.legs(result.pos)
	return result

static func _bird_rig(s: Dictionary) -> Dictionary:
	var b: float = s.body
	var span: float = s.span
	var rows: Array = []
	_row(rows, "root", "", Vector3(0, .55 * b, 0))
	_row(rows, "chest", "root", Vector3(0, .6 * b, .3 * b))
	_row(rows, "neck", "chest", Vector3(0, .76 * b, .45 * b))
	_row(rows, "head", "neck", Vector3(0, .764 * b, .567 * b))
	_row(rows, "tail", "root", Vector3(0, .52 * b, -.45 * b))
	for side in [["r", 1.0], ["l", -1.0]]:
		var n: String = side[0]
		var x: float = side[1]
		_row(rows, "eye_" + n, "head", Vector3(.123 * x, .785, .63) * b)
		_row(rows, "wing_" + n, "chest", Vector3(.12 * b * x, .72 * b, .2 * b))
		_row(rows, "fore_" + n, "wing_" + n, Vector3(span * .134 * x, .74 * b, .16 * b))
		_row(rows, "hand_" + n, "fore_" + n, Vector3(span * .25 * x, .74 * b, .08 * b))
		_row(rows, "thigh_" + n, "root", Vector3(.08 * b * x, .42 * b, .02 * b))
		_row(rows, "shin_" + n, "thigh_" + n, Vector3(.09 * b * x, .2 * b, .04 * b))
		_row(rows, "foot_" + n, "shin_" + n, Vector3(.09 * b * x, .02, .07 * b))
	return _pack(rows)

static func _frog_rig(s: Dictionary) -> Dictionary:
	var f: float = s.length
	var rows: Array = []
	_row(rows, "root", "", Vector3(0, .28 * f, -.05 * f))
	_row(rows, "head", "root", Vector3(0, .32 * f, .3 * f))
	_row(rows, "throat", "head", Vector3(0, .191, .261) * f)
	for side in [["r", 1.0], ["l", -1.0]]:
		var n: String = side[0]
		var x: float = side[1]
		_row(rows, "eye_" + n, "head", Vector3(.172 * x, .431, .309) * f)
		_row(rows, "hip_" + n, "root", Vector3(.2 * f * x, .25 * f, -.25 * f))
		_row(rows, "knee_" + n, "hip_" + n, Vector3(.42 * f * x, .2 * f, .05 * f))
		_row(rows, "ankle_" + n, "knee_" + n, Vector3(.34 * f * x, .08 * f, -.3 * f))
		_row(rows, "toe_" + n, "ankle_" + n, Vector3(.433 * x, .026, .057) * f)
		_row(rows, "arm_" + n, "root", Vector3(.18 * f * x, .22 * f, .22 * f))
		_row(rows, "elbow_" + n, "arm_" + n, Vector3(.358 * x, .173, .129) * f)
		_row(rows, "hand_" + n, "elbow_" + n, Vector3(.295 * x, .026, .384) * f)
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
			_row(rows, "tarsus%d_%s" % [k, n], "shin%d_%s" % [k, n], Vector3(.438 * l * x, .016 * l, z + (.182 - k * .182) * l))
		_row(rows, "antenna_" + n, "head", Vector3(.068 * l * x, .28 * l, .44 * l))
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

static func _frog_mesh(key: String, tier: int) -> Dictionary:
	var s: Dictionary = SPECIES[key]
	var r := _rig_for(key)
	var hide := DD.Surface.new()
	var horn := DD.Surface.new()
	var eye := DD.Surface.new()
	var f: float = s.length
	var rw := {r.index.root: 1.0}
	var hw := {r.index.head: 1.0}
	var sides := 20 if tier else 12
	var green := Color(.04, .06, .36, 0)
	var gold := Color(.78, .02, .08, 0)
	var charcoal := Color(.0, .91, .08, 0)
	# Broad, flat snout and a pale belly under a broken dorsolateral stripe.
	var prev := PackedInt32Array()
	for m in [Vector4(-.47, .24, .046, .048), Vector4(-.39, .26, .187, .134), Vector4(-.24, .268, .256, .192),
			Vector4(-.065, .271, .292, .217), Vector4(.118, .281, .287, .211), Vector4(.273, .295, .286, .17),
			Vector4(.396, .285, .235, .12), Vector4(.478, .268, .141, .079), Vector4(.507, .261, .033, .036)]:
		var t := smoothstep(-.01, .31, m.x)
		var weight := {r.index.root: 1.0 - t, r.index.head: t}
		var ring := PackedInt32Array()
		for j in sides + 1:
			var u := float(j) / sides
			var a := u * TAU + PI
			var c := cos(a)
			var p := Vector3(m.z * sin(a), m.y + m.w * c, m.x) * f
			var pale := 1.0 - smoothstep(-.6, -.19, c)
			var stripe := DD._gauss(c - .59, .137)
			var mask := DD._gauss(c - .26, .22)
			ring.append(hide.add(p, Vector2(u, m.x * .75), Color(maxf(.93 * pale, .61 * stripe), .77 * mask, .67, 0), weight))
		if prev.is_empty(): DD._cap(hide, ring, Vector3(0, .24, -.48) * f, green, rw, true)
		else: DD._stitch(hide, prev, ring)
		prev = ring
	DD._cap(hide, prev, Vector3(0, .26, .511) * f, green, hw, false)
	DD._ellipsoid(hide, r.pos.throat, Vector3(.208, .127, .154) * f, Basis(), {r.index.throat: 1.0}, gold, 6, 12)
	var mouth := Color("#392f18")
	for side in [1.0, -1.0]:
		var n := "r" if side > 0 else "l"
		var at: Vector3 = r.pos["eye_" + n]
		var out := Vector3(side * .82, .23, .86).normalized()
		var frame := Basis.looking_at(-out, Vector3.UP)
		DD._ellipsoid(hide, at - out * .041 * f, Vector3(.115, .101, .099) * f, frame, hw, green, 7 if tier else 5, 12 if tier else 8)
		DD._ellipsoid(hide, at - out * .006 * f, Vector3(.086, .077, .074) * f, frame, hw, charcoal, 5, 10)
		Eye.lens(eye, at + out * .048 * f, out, .079 * f, .068 * f, {r.index["eye_" + n]: 1.0}, tier)
		var ear := Vector3(.273 * side, .317, .15) * f
		DD._ellipsoid(hide, ear, Vector3(.068, .063, .021) * f, Basis(Vector3.UP, PI * .5), hw, Color(.25, .68, .0, 0), 4, 9)
		var nose := Vector3(.088 * side, .335, .459) * f
		DD._ellipsoid(horn, nose, Vector3(.018, .012, .02) * f, Basis(), hw, mouth, 3, 6)
		DD._tube(horn, [Vector3(.262 * side, .243, .326) * f, Vector3(.213 * side, .235, .416) * f, Vector3(.132 * side, .234, .478) * f, Vector3(0, .249, .512) * f],
			[Vector2.ONE * .005 * f, Vector2.ONE * .009 * f, Vector2.ONE * .008 * f, Vector2.ONE * .007 * f], [hw, hw, hw, hw], [mouth, mouth, mouth, mouth], 5, Vector3.UP)
		_limb(hide, [r.pos["hip_" + n], r.pos["knee_" + n], r.pos["ankle_" + n], r.pos["toe_" + n]],
			[Vector2(.115, .105) * f, Vector2(.085, .071) * f, Vector2(.056, .05) * f, Vector2(.034, .026) * f],
			[r.index["hip_" + n], r.index["knee_" + n], r.index["ankle_" + n], r.index["toe_" + n]], [green, green, charcoal, green], .24, 10 if tier else 7, 3)
		_limb(hide, [r.pos["arm_" + n], r.pos["elbow_" + n], r.pos["hand_" + n]],
			[Vector2(.067, .06) * f, Vector2(.054, .045) * f, Vector2(.033, .023) * f],
			[r.index["arm_" + n], r.index["elbow_" + n], r.index["hand_" + n]], [green, green, gold], .11, 8 if tier else 6, 3)
		for foot in ["toe_" + n, "hand_" + n]:
			var root: Vector3 = r.pos[foot]
			var w := {r.index[foot]: 1.0}
			DD._ellipsoid(hide, root, Vector3(.042, .027, .046) * f, Basis(), w, green, 4, 7)
			var span := .226 if foot.begins_with("toe") else .146
			var last := -1
			var center := hide.add(root, Vector2(.5, 0), green, w)
			for k in 4:
				var spread: float = (k - 1.5) * .51 * side
				var dir := Vector3(sin(spread), 0, cos(spread))
				var tip := root + dir * f * span * (.82 + .25 * sin(k)) - Vector3.UP * .011 * f
				var middle := root.lerp(tip, .63)
				var idx := hide.add(middle, Vector2(k * .15, .35), gold, w)
				if last >= 0:
					if side > 0: hide.tri(center, idx, last)
					else: hide.tri(center, last, idx)
				last = idx
				DD._tube(hide, [root, middle, tip], [Vector2.ONE * .016 * f, Vector2.ONE * .011 * f, Vector2.ONE * .009 * f],
					[w, w, w], [green, gold, gold], 5 if tier else 4, Vector3.UP)
				if tier: DD._ellipsoid(hide, tip, Vector3(.019, .011, .021) * f, Basis(), w, gold, 3, 5)
	return {"hide": hide,"horn": horn,"eye": eye}

static func _beetle_mesh(key: String, tier: int) -> Dictionary:
	var s: Dictionary = SPECIES[key]
	var r := _rig_for(key)
	var hide := DD.Surface.new()
	var horn := DD.Surface.new()
	var eye := DD.Surface.new()
	var l: float = s.length
	var rw := {r.index.root: 1.0}
	var hw := {r.index.head: 1.0}
	var rings := 9 if tier > 0 else 5
	var sides := 16 if tier > 0 else 10
	# Underside, pronotum and head; the two wing cases close over the abdomen.
	DD._ellipsoid(hide, Vector3(0, .22 * l, -.08 * l), Vector3(.2, .1, .34) * l, Basis(), rw, Color(1, 0, 0, 0), rings, sides)
	DD._ellipsoid(hide, Vector3(0, .3 * l, .24 * l), Vector3(.2, .12, .14) * l, Basis(), rw, Color(0, 0, 0, 0), rings, sides)
	DD._ellipsoid(hide, Vector3(0, .24 * l, .4 * l), Vector3(.1, .08, .08) * l, Basis(), hw, Color(.3, 0, 0, 0), rings, sides)
	for side in [1.0, -1.0]:
		var n := "r" if side > 0 else "l"
		var case_weight := {r.index["case_" + n]: 1.0}
		var seam := Color("#735338")
		var dark := Color("#231c19")
		# Two half-shells share the same curved dome, with fine longitudinal ridges.
		var last := PackedInt32Array()
		var count := 15 if tier else 8
		for i in rings + 1:
			var t := float(i) / rings
			var radius := sqrt(maxf(.003, 1.0 - pow(2.0 * t - 1.0, 2.0)))
			var row := PackedInt32Array()
			for j in count + 1:
				var u := float(j) / count
				var angle := (u if side > 0 else 1.0 - u) * 2.12
				var rib := 1.0 + (.022 * cos(angle * 19.0) if tier else 0.0)
				var p := Vector3((.003 + sin(angle) * radius * .223 * rib) * side, .269 + cos(angle) * radius * .187 * rib, -.46 + .658 * t) * l
				var rim := smoothstep(1.35, 1.82, angle)
				row.append(hide.add(p, Vector2(u, t), Color(rim, .52 if j % 3 == 0 else .03, 0, 0), case_weight))
			if i > 0: DD._stitch(hide, last, row)
			last = row
		var out := Vector3(side, .04, .57).normalized()
		var face := Vector3(.08 * side, .255, .432) * l
		DD._ellipsoid(horn, face, Vector3(.036, .038, .03) * l, Basis.looking_at(-out), hw, dark, 5, 8)
		Eye.lens(eye, face + out * .019 * l, out, .032 * l, .029 * l, hw, tier)
		for k in range(3):
			var leg := {r.index["leg%d_%s" % [k, n]]: 1.0}
			var shin := {r.index["shin%d_%s" % [k, n]]: 1.0}
			var foot := {r.index["tarsus%d_%s" % [k, n]]: 1.0}
			var start: Vector3 = r.pos["leg%d_%s" % [k, n]]
			var knee: Vector3 = r.pos["shin%d_%s" % [k, n]]
			var end: Vector3 = r.pos["tarsus%d_%s" % [k, n]]
			var toe := end + Vector3(.063 * side, -.007, (1 - k) * .034) * l
			DD._tube(horn, [start, start.lerp(knee, .76), knee, end.lerp(knee, .29), end, toe],
				[Vector2.ONE * .029 * l, Vector2(.046, .034) * l, Vector2.ONE * .024 * l, Vector2(.027, .02) * l, Vector2.ONE * .012 * l, Vector2.ONE * .007 * l],
				[leg, leg, shin, shin, foot, foot], [dark, dark, seam, dark, dark, seam], 7 if tier else 5, Vector3.UP)
			if tier:
				DD._ellipsoid(horn, knee, Vector3.ONE * .031 * l, Basis(), shin, seam, 4, 6)
				for tip in [-1, 1]:
					DD._horn(horn, toe, toe + Vector3(.023 * side, .009, .013 * tip) * l, toe + Vector3(.037 * side, -.008, .018 * tip) * l, .008 * l, foot, dark, seam, 4, 2)
		var antenna: Vector3 = r.pos["antenna_" + n]
		var tip := antenna + Vector3(.19 * side, .045, .174) * l
		var aw := {r.index["antenna_" + n]: 1.0}
		DD._tube(horn, [antenna, antenna + Vector3(.083 * side, .072, .089) * l, tip],
			[Vector2.ONE * .012 * l, Vector2.ONE * .008 * l, Vector2.ONE * .006 * l], [aw, aw, aw], [dark, seam, dark], 5, Vector3.UP)
		DD._ellipsoid(horn, tip, Vector3(.021, .017, .031) * l, Basis(Vector3.UP, .76 * side), aw, seam, 4, 7)
		DD._horn(horn, Vector3(.04 * l * side, .2 * l, .46 * l), Vector3(.06 * l * side, .18 * l, .52 * l), Vector3(.02 * l * side, .17 * l, .56 * l), .02 * l, hw, Color(.06, .05, .04), Color(.2, .15, .1), 5, 3)
	# The great horn curving up from the head and a smaller one from the pronotum.
	DD._horn(horn, Vector3(0, .28 * l, .44 * l), Vector3(0, .4 * l, .58 * l), Vector3(0, .62 * l, .56 * l), .05 * l, hw, Color(.05, .04, .04), Color(.25, .2, .14), 7, 6)
	DD._horn(horn, Vector3(0, .4 * l, .26 * l), Vector3(0, .5 * l, .32 * l), Vector3(0, .54 * l, .4 * l), .035 * l, rw, Color(.05, .04, .04), Color(.25, .2, .14), 6, 4)
	return {"hide": hide, "horn": horn, "eye": eye}

## All skinned parts share a motion envelope. The dragon surface builder's
## default 14 m box is much too large for a frog or a beetle.
static func _bounds(s: Dictionary) -> AABB:
	match str(s.kind):
		"bird": return AABB(Vector3(-1.1, -.86, -1.1), Vector3(2.2, 2.25, 2.1))
		"frog": return AABB(Vector3(-.2, -.06, -.36), Vector3(.4, .54, .63))
		"beetle": return AABB(Vector3(-.23, -.05, -.24), Vector3(.46, .33, .51))
	var l: float = s.length
	var reach := maxf(l * 1.65, float(s.tail[1]) + .36 * l)
	return AABB(Vector3(-reach, -l, -reach - .6 * l), Vector3(reach * 2.0, l * 4.5, reach + l * 3.1))

static func _meshes(key: String, level: int, antlers: bool) -> Dictionary:
	var cache_key := "%s:%d:%d" % [key, level, int(antlers)]
	if mesh_cache.has(cache_key): return mesh_cache[cache_key]
	var surfaces := {}
	match str(SPECIES[key].kind):
		"bird": surfaces = Falcon.build(SPECIES[key], _rig_for(key), level)
		"frog": surfaces = _frog_mesh(key, level)
		"beetle": surfaces = _beetle_mesh(key, level)
		_: surfaces = Quad.build(SPECIES[key], _rig_for(key), level, antlers)
	var meshes := {}
	for part in surfaces:
		var surface: DD.Surface = surfaces[part]
		if surface.indices.is_empty(): continue
		meshes[part] = surface.commit()
		meshes[part].custom_aabb = _bounds(SPECIES[key])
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
	hide_material.set_shader_parameter("fine", quality > 0)
	var kind := str(spec.kind)
	hide_material.set_shader_parameter("mode", 2 if kind == "beetle" else (3 if kind == "frog" else int(spec.get("mode", 0))))
	hide_material.set_shader_parameter("base_color", Color(str(spec.base)))
	hide_material.set_shader_parameter("belly_color", Color(str(spec.belly_color)))
	hide_material.set_shader_parameter("mark_color", Color(str(spec.mark)))
	hide_material.set_shader_parameter("glow_color", Color(str(spec.get("glow_color", "#000000"))))
	hide_material.set_shader_parameter("glow", float(spec.get("glow", 0.0)))
	hide_material.set_shader_parameter("density", float(spec.get("density", 40.0 if kind != "frog" else 18.0)))
	hide_material.set_shader_parameter("spots", float(spec.get("spots", 1.0 if kind == "frog" else 0.0)))
	# Keratin on a millimetre-sized nose needs softer highlights than
	# the shared dragon horns. Keep this variant cached and independent.
	if horn_material == null:
		horn_material = DD._horn_material().duplicate()
		horn_material.vertex_color_is_srgb = true
		horn_material.roughness = .62
		horn_material.metallic_specular = .34
		horn_material.normal_scale = .26
	var materials := {"hide": hide_material, "horn": horn_material, "eye": Eye.material(spec)}
	if kind == "bird":
		var feathers := ShaderMaterial.new()
		feathers.shader = FeatherShader
		feathers.set_shader_parameter("base_color", Color(str(spec.base)))
		feathers.set_shader_parameter("belly_color", Color(str(spec.belly_color)))
		feathers.set_shader_parameter("mark_color", Color(str(spec.mark)))
		materials.feather = feathers
	if spec.get("fins", false):
		var fins := ShaderMaterial.new()
		fins.shader = MembraneShader
		fins.set_shader_parameter("membrane_color", Color(str(spec.base)).lightened(.15))
		fins.set_shader_parameter("vein_color", Color(str(spec.mark)))
		fins.set_shader_parameter("ember_color", Color(str(spec.glow_color)))
		fins.set_shader_parameter("tatter", 0.0)
		materials.fin = fins
	tier = 1 if quality > 0 else 0
	var meshes := _meshes(key, tier, spec.get("antlers", false))
	for part in meshes:
		var instance := MeshInstance3D.new()
		instance.name = str(part).capitalize()
		instance.mesh = meshes[part]
		instance.skeleton = NodePath("..")
		instance.material_override = materials[part]
		if part == "eye": instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		skeleton.add_child(instance)
		parts[part] = instance
	_evaluate()

func _swap_meshes() -> void:
	var antlers := id == "fauna-stag" and coat not in ["hind", "fawn"]
	var meshes := _meshes(id, tier, antlers)
	for part in parts: parts[part].mesh = meshes[part]

## Coat colour and markings are instance-specific. Hinds and calves share
## one antler-free mesh and the same skeleton as the stag.
func set_coat(next: String, pattern: float = 0.0) -> void:
	hide_material.set_shader_parameter("seed", pattern)
	if coat == next: return
	coat = next
	var base := Color(str(spec.base))
	var belly := Color(str(spec.belly_color))
	if id == "fauna-stag":
		_swap_meshes()
		hide_material.set_shader_parameter("spots", 1.0 if coat == "fawn" else 0.0)
		if coat == "hind": base = Color("#985e40")
		if coat == "fawn":
			base = Color("#b56934")
			belly = Color("#ffedc7")
	elif id == "mount-tidestrider":
		if coat == "dusk":
			base = Color("#54438d")
			belly = Color("#c3bce9")
		var fins: ShaderMaterial = parts.fin.material_override
		fins.set_shader_parameter("membrane_color", base.lightened(.15))
		fins.set_shader_parameter("vein_color", base.darkened(.44))
	elif id == "fauna-fox" and coat == "winter":
		base = Color("#bfc8cf")
		belly = Color("#efe9dc")
	hide_material.set_shader_parameter("base_color", base)
	hide_material.set_shader_parameter("belly_color", belly)

func set_quality(quality: int, reduced: bool) -> void:
	hide_material.set_shader_parameter("still", reduced)
	var level := 1 if quality > 0 else 0
	if tier == level: return
	tier = level
	hide_material.set_shader_parameter("fine", tier > 0)
	_swap_meshes()

# ---------------------------------------------------------------- control

func display_name() -> String:
	match coat:
		"hind": return "Hirschkuh"
		"fawn": return "Hirschkalb"
		"winter": return "Winterfuchs"
		"dusk": return "Gezeitenläufer · Dämmerung"
	return str(spec.name)

## Aim at the *posed* head, even while grazing or jumping. The second
## distance includes the full silhouette and space for an orbit.
func photo_frame(shot: int) -> Dictionary:
	var head := skeleton.get_bone_global_pose(rig.index.head)
	var lift := skeleton.get_bone_pose_position(0).y - float(rig.pos.root.y)
	var center := Vector3.ZERO
	var profile := Vector2.ZERO
	var angle := .38 if shot == 0 else 1.04
	var pitch := -.14
	match str(spec.kind):
		"bird":
			center = Vector3(0, .23 + lift, -.04)
			profile = Vector2(.42, 2.45)
			angle = .51
			pitch = -.31
		"frog":
			center = Vector3(0, .064 + lift, -.038 if lift > .03 else .012)
			profile = Vector2(.246, .54 if lift > .03 else .415)
			pitch = -.29
		"beetle":
			center = Vector3(0, .085, .012)
			profile = Vector2(.302, .59)
			pitch = -.35
		_:
			center = Vector3(0, float(spec.withers) * .93, .02)
			if id == "fauna-fox": center.z = -.095
			if id == "fauna-stag" and coat == "stag": center.y += .22
			if clip == "Graze": center.y = float(spec.withers) * .67
			profile = Vector2(float(spec.head[0]) * 2.98, float(spec.length) * 3.65)
	if shot == 0:
		center = head.origin
		if spec.kind == "quad": center = head * Vector3(0, 0, float(spec.head[0]) * .48)
		angle += atan2(head.basis.z.x, head.basis.z.z)
		if id == "fauna-stag":
			angle += .67 if clip == "Graze" else .45
			pitch = -.25
	var distance := profile.x if shot == 0 else profile.y
	if shot == 2: distance = maxf(3.2, distance * 1.82)
	return {"at": to_global(center), "length": distance * scale.x, "yaw": rotation.y + angle, "pitch": pitch}

func play_clip(next: String) -> void:
	if next == "Hit":
		hit_at = time
		return
	if next == clip: return
	blend_from = last_pose
	blend_offset = last_offset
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

## Distance per second at pace one, shared by the root and the foot solver.
func natural_speed(running: bool) -> float:
	match str(spec.kind):
		"frog": return .55
		"beetle": return .224 if running else .127
		"bird": return 0.0
		_: return Gait.speed(spec, running)

## One hop per cycle. Ground translation only happens between take-off and landing.
static func hop_progress(seconds: float) -> float:
	return floorf(seconds) + clampf((fposmod(seconds, 1.0) - .15) / .45, 0.0, 1.0)

func step_distance(delta: float) -> float:
	var elapsed := delta * pace
	if clip == "Hop":
		var ct := time - clip_start
		elapsed = hop_progress(ct + elapsed) - hop_progress(ct)
	return natural_speed(clip == "Run") * scale.x * elapsed

func _process(delta: float) -> void:
	advance(delta)

func advance(delta: float, pose: bool = true) -> void:
	if frozen: return
	time += delta * pace
	if pose: _evaluate()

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
	if DD.watch != Vector3.INF and clip in ["Idle", "Walk", "Alert"] and is_inside_tree() and global_position.distance_to(DD.watch) < 12.0:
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
	if not blend_from.is_empty() and not frozen and ct < .14:
		var fade := smoothstep(.0, .14, ct)
		offset = blend_offset.lerp(offset, fade)
		for bone in rig.index:
			var start: Quaternion = blend_from.get(bone, Quaternion.IDENTITY)
			local[bone] = start.slerp(local.get(bone, Quaternion.IDENTITY), fade)
	else:
		blend_from = {}
	last_pose = local
	last_offset = offset
	if rig.index.has("eye_r"):
		var close := 1.0 - smoothstep(.0, .115, absf(fposmod(t, 4.93) - 3.65))
		for n in ["eye_l", "eye_r"]:
			skeleton.set_bone_pose_scale(rig.index[n], Vector3(1, 1.0 - .94 * close, 1))
	for row in rig.rows:
		var bone_name := str(row[0])
		skeleton.set_bone_pose_rotation(int(rig.index[bone_name]), local.get(bone_name, Quaternion.IDENTITY))
	skeleton.set_bone_pose_position(0, (rig.pos.root as Vector3) + offset)

func _quad_pose(local: Dictionary, t: float, ct: float) -> Vector3:
	var offset := Vector3.ZERO
	var ws: float = spec.withers
	var breath := sin(t * 1.6)
	var count := int((spec.tail as Array)[0])
	for k in range(1, count + 1):
		var swing := .078 * sin(t * 1.41 - k * .59)
		_turn(local, "tail%d" % k, _e(.016 + .038 * sin(t * 1.05 - k * .43), swing))
	for n in ["l","r"]:
		var side := 1.0 if n == "r" else -1.0
		var flick := pow(maxf(0.0, sin(t * 1.64 + side * .81)), 34)
		_turn(local, "ear_" + n, _e(-.16 * flick, side * (flick * .43 + .09 * sin(t * 1.06 + side)), -side * .18 * flick))
	match clip:
		"Walk", "Run", "Jump":
			var run := clip == "Run"
			var cycles := ct / Gait.period(spec, run)
			offset.y = Gait.stride(rig.legs, spec, local, cycles, run)
			var p := cycles * TAU
			_turn(local, "neck", _e(.057 * sin(p * 2.0) + (.12 if run else .0)))
			_turn(local, "head", _e(-.048 * sin(p * 2.0)))
			_turn(local, "tail1", _e((.34 if run else .04) + .088 * sin(p)))
			if clip == "Jump":
				offset.y += sin(clampf(ct / .8, 0, 1) * PI) * ws * .6
		"Graze":
			var deer := id == "fauna-stag"
			var feed := smoothstep(.0, .98, ct) * (1.0 - smoothstep(3.66, 4.52, ct))
			var dip := feed * (1.0 - .047 * pow(maxf(0.0, sin(ct * 5.2)), 3.0))
			var lower := dip * (2.07 if deer else 1.66)
			offset.y = -ws * (.029 if deer else .008) * dip
			Gait.crouch(rig.legs, local, -offset.y)
			_turn(local, "neck", _e(lower, .125 * sin(ct * 1.8) * feed))
			_turn(local, "head", _e((.946 if deer else .827) * dip - lower, .12 * sin(ct * 2.7) * feed))
			_turn(local, "jaw", _e(.094 * maxf(0.0, sin(ct * 8.6)) * feed))
		"Alert":
			_turn(local, "neck", _e(-.18 + .04 * breath))
			_turn(local, "head", _e(.11))
			_turn(local, "tail1", _e(.32))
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
		var p := ct * TAU / .61
		# Short bursts of powered flight separated by glides.
		var stroke := smoothstep(-.4, .51, cos(ct * 1.15))
		var up := sin(p) * stroke
		for side in [["r", 1.0], ["l", -1.0]]:
			var n: String = side[0]
			var s: float = side[1]
			_turn(local, "wing_" + n, _e(0, 0, s * (.57 * up + .095)))
			_turn(local, "fore_" + n, _e(0, -s * .1 * (1.0 - up), s * .29 * sin(p - .6) * stroke))
			_turn(local, "hand_" + n, _e(0, -s * .15 * maxf(0.0, -up), s * .33 * sin(p - 1.1) * stroke))
			_turn(local, "thigh_" + n, _e(1.56))
			_turn(local, "shin_" + n, _e(-.28))
		_turn(local, "tail", _e(.10 * sin(p - 1.0) * stroke))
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
	var call := pow(maxf(0.0, sin(t * 2.35)), 5.0) if clip == "Idle" else .0
	skeleton.set_bone_pose_scale(rig.index.throat, Vector3(1.0 + call * .14, 1.0 + call * .32, 1.0 + call * .26))
	if clip in ["Hop", "Walk", "Run", "Attack_A"]:
		var k := fposmod(ct, 1.0)
		var jump := hop_progress(k)
		var extend := sin(jump * PI)
		offset.y = extend * f * 1.2
		_turn(local, "root", _e(-.32 * sin(jump * TAU)))
		for n in ["l", "r"]:
			_turn(local, "hip_" + n, _e(2.03 * extend))
			_turn(local, "knee_" + n, _e(-1.68 * extend))
			_turn(local, "ankle_" + n, _e(2.41 * extend))
			_turn(local, "arm_" + n, _e(-.44 * extend))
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
			var swing := sin(lp) if walking else .0
			var lift := maxf(0.0, cos(lp)) if walking else 0.0
			_turn(local, "leg%d_%s" % [k, n], _e(0, -.33 * swing * s, s * .32 * lift))
		_turn(local, "antenna_" + n, _e(.2 * sin(t * 3.0 + s), .15 * sin(t * 2.3)))
		_turn(local, "case_" + n, _e(0, 0, s * (.024 * sin(t * 1.5) if not walking else 0.0)))
	return Vector3(0, .001 * sin(p * 2.0) if walking else 0.0, 0)

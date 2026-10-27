extends Node3D
## Mythic creatures, procedural and rigged in the manner of dread_dragon.gd and beast.gd: skinned lofts
## along bone chains, ellipsoid heads, horns and claws, membranes, all on small skeletons.
## - Gargoyle: a hunched stone demon with bat wings, horns, claws and a tail; it perches as a statue
##   (clip Perch) until it wakes, then flies (Fly) and dives.
## - Vampirfürst: a gaunt noble in a long coat and a high-collared cape lined in red, pale skin,
##   glowing eyes, fangs and long claws. Clip Cast raises the arms for the life drain.
## - Hydra: a heavy scaled body on four legs, a thick tail and five serpent necks. Heads strike one by
##   one (`strike`), can be severed (`sever`) and grow back (`regrow`).
## - Chimäre: a lion with a mane, a goat's head rising from its back and a serpent for a tail; Cast
##   opens the lion's jaws for fire, `tail_strike` lashes the serpent forward over the back.
## Clips: Idle, Walk, Run, Fly, Perch, Attack_A, Cast, Hit, Death. Faces +Z, feet at y = 0.

const DD = preload("res://scripts/dread_dragon.gd")
const MythicShader = preload("res://shaders/mythic.gdshader")
const MembraneShader = preload("res://shaders/dragon_membrane.gdshader")

const KINDS := {
	"mythic-gargoyle": {"name": "Gargoyle", "mode": 0, "eye": "#ff6a2a", "walk": 1.2, "run": 3.4},
	"mythic-vampire": {"name": "Vampirfürst", "mode": 2, "eye": "#ff2a3a", "walk": 1.3, "run": 3.8},
	"mythic-hydra": {"name": "Hydra", "mode": 1, "eye": "#c6ff5a", "walk": .9, "run": 1.8, "belly": .85, "belly_color": "#cfc58a"},
	"mythic-chimera": {"name": "Chimäre", "mode": 3, "eye": "#ffb03a", "walk": 1.4, "run": 5.0, "belly": .55, "belly_color": "#ead39c"},
	# Realm variants on the same bodies: own colours, glowing veins, a ghostly rim, wings and a halo.
	"mythic-demon": {"name": "Dämon", "base": "mythic-gargoyle", "mode": 2, "eye": "#ffc030", "walk": 1.3, "run": 3.8, "recolor": "#b02418", "amount": .88,
		"veins": 1.0, "vein": "#ff8a1a", "membrane": ["#5a1010", "#1c0404"]},
	"mythic-seraph": {"name": "Seraph", "base": "mythic-vampire", "mode": 2, "eye": "#ffe08a", "walk": 1.3, "run": 3.8, "recolor": "#f2e8d0", "amount": .82, "lift": .7,
		"inner": "#d8a840", "wings": "#fff6e0", "halo": "#ffd66a"},
	"mythic-wraith": {"name": "Seelenwraith", "base": "mythic-vampire", "mode": 2, "eye": "#7affea", "walk": 1.2, "run": 3.6, "recolor": "#28343e", "amount": .9,
		"inner": "#0e4a44", "ghost": 1.0, "ghost_color": "#5af0d0"},
	"mythic-xeno": {"name": "Xenomorph", "base": "mythic-chimera", "mode": 1, "eye": "#7aff6a", "walk": 1.4, "run": 5.2, "recolor": "#4a2e7a", "amount": .8,
		"veins": .6, "vein": "#7aff6a", "belly": .5, "belly_color": "#3a6a4a"},
	"mythic-hydra-infernal": {"name": "Höllenhydra", "base": "mythic-hydra", "mode": 1, "eye": "#ffb020", "walk": .9, "run": 1.8, "recolor": "#7a1c10", "amount": .82,
		"veins": .9, "vein": "#ff6a12", "belly": .8, "belly_color": "#3a1a12"},
	"mythic-hydra-abyss": {"name": "Abgrundhydra", "base": "mythic-hydra", "mode": 1, "eye": "#5af0d0", "walk": .9, "run": 1.8, "recolor": "#1c3a4a", "amount": .85,
		"belly": .85, "belly_color": "#8ab0b0", "ghost": .4, "ghost_color": "#5af0d0"},
	"mythic-hydra-xeno": {"name": "Schwarmhydra", "base": "mythic-hydra", "mode": 1, "eye": "#7aff6a", "walk": .9, "run": 1.8, "recolor": "#4a2a6a", "amount": .8,
		"veins": .5, "vein": "#7aff6a", "belly": .7, "belly_color": "#6a8a5a"},
}
const HEADS := 5

static var rig_cache := {}
static var mesh_cache := {}

var id := ""
var base := ""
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
var awake := 1.0
var eye_material: StandardMaterial3D
var strikes := {}
var severed := {}
var tail_at := -10.0

static func has_kind(key: String) -> bool:
	return KINDS.has(key)

## The body a kind is built on (variants share the four rigs and meshes).
static func base_of(key: String) -> String:
	return str((KINDS.get(key, {}) as Dictionary).get("base", key))

# ---------------------------------------------------------------- rigs

static func _row(rows: Array, name: String, parent: String, at: Vector3) -> void:
	rows.append([name, parent, at])

static func _pack(rows: Array, tips: Dictionary) -> Dictionary:
	var index := {}
	var pos := {}
	var parent := {}
	for i in range(rows.size()):
		index[rows[i][0]] = i
		pos[rows[i][0]] = rows[i][2]
		parent[rows[i][0]] = rows[i][1]
	return {"rows": rows, "index": index, "pos": pos, "parent": parent, "tips": tips}

static func _rig_for(key: String) -> Dictionary:
	if rig_cache.has(key): return rig_cache[key]
	var made: Dictionary
	match key:
		"mythic-gargoyle": made = _gargoyle_rig()
		"mythic-vampire": made = _vampire_rig()
		"mythic-hydra": made = _hydra_rig()
		_: made = _chimera_rig()
	rig_cache[key] = made
	return made

static func _gargoyle_rig() -> Dictionary:
	var r: Array = []
	var tips := {"snout": Vector3(0, 1.48, .68), "tail": Vector3(0, .2, -1.36)}
	_row(r, "root", "", Vector3(0, .92, -.05))
	_row(r, "spine1", "root", Vector3(0, 1.12, .08))
	_row(r, "chest", "spine1", Vector3(0, 1.32, .22))
	_row(r, "neck", "chest", Vector3(0, 1.46, .36))
	_row(r, "head", "neck", Vector3(0, 1.54, .48))
	_row(r, "jaw", "head", Vector3(0, 1.49, .56))
	for side in [["r", 1.0], ["l", -1.0]]:
		var n: String = side[0]
		var s: float = side[1]
		_row(r, "shoulder_" + n, "chest", Vector3(.26 * s, 1.38, .26))
		_row(r, "elbow_" + n, "shoulder_" + n, Vector3(.42 * s, 1.04, .34))
		_row(r, "wrist_" + n, "elbow_" + n, Vector3(.4 * s, .66, .44))
		_row(r, "hip_" + n, "root", Vector3(.17 * s, .88, -.05))
		_row(r, "knee_" + n, "hip_" + n, Vector3(.24 * s, .52, .26))
		_row(r, "ankle_" + n, "knee_" + n, Vector3(.22 * s, .2, -.1))
		_row(r, "wing_" + n, "chest", Vector3(.16 * s, 1.48, .1))
		_row(r, "wingelbow_" + n, "wing_" + n, Vector3(.72 * s, 1.9, -.1))
		_row(r, "wingtip_" + n, "wingelbow_" + n, Vector3(1.55 * s, 2.02, -.36))
		tips["hand_" + n] = Vector3(.4 * s, .5, .52)
		tips["toe_" + n] = Vector3(.22 * s, .03, .14)
		tips["wingend_" + n] = Vector3(1.95 * s, 1.6, -.62)
	var tail := [Vector3(0, .82, -.3), Vector3(0, .62, -.6), Vector3(0, .44, -.88), Vector3(0, .3, -1.12)]
	for k in range(tail.size()): _row(r, "tail%d" % (k + 1), "root" if k == 0 else "tail%d" % k, tail[k])
	return _pack(r, tips)

static func _vampire_rig() -> Dictionary:
	var r: Array = []
	var tips := {"crown": Vector3(0, 1.88, .02)}
	_row(r, "root", "", Vector3(0, 1.0, 0))
	_row(r, "spine1", "root", Vector3(0, 1.2, 0))
	_row(r, "chest", "spine1", Vector3(0, 1.42, 0))
	_row(r, "neck", "chest", Vector3(0, 1.6, 0))
	_row(r, "head", "neck", Vector3(0, 1.72, .02))
	_row(r, "jaw", "head", Vector3(0, 1.66, .07))
	for side in [["r", 1.0], ["l", -1.0]]:
		var n: String = side[0]
		var s: float = side[1]
		_row(r, "shoulder_" + n, "chest", Vector3(.2 * s, 1.52, 0))
		_row(r, "elbow_" + n, "shoulder_" + n, Vector3(.26 * s, 1.22, -.03))
		_row(r, "wrist_" + n, "elbow_" + n, Vector3(.3 * s, .95, .03))
		_row(r, "hip_" + n, "root", Vector3(.11 * s, .98, 0))
		_row(r, "knee_" + n, "hip_" + n, Vector3(.12 * s, .54, .03))
		_row(r, "ankle_" + n, "knee_" + n, Vector3(.12 * s, .09, -.02))
		tips["hand_" + n] = Vector3(.31 * s, .78, .07)
		tips["toe_" + n] = Vector3(.12 * s, .03, .15)
	_row(r, "cape", "chest", Vector3(0, 1.5, -.13))
	for column in [["l", -1.0], ["m", 0.0], ["r", 1.0]]:
		var c: String = column[0]
		var x: float = column[1]
		_row(r, "cape_%s1" % c, "cape", Vector3(x * .26, 1.18, -.2))
		_row(r, "cape_%s2" % c, "cape_%s1" % c, Vector3(x * .33, .74, -.27))
		_row(r, "cape_%s3" % c, "cape_%s2" % c, Vector3(x * .4, .32, -.32))
	return _pack(r, tips)

static func _hydra_rig() -> Dictionary:
	var r: Array = []
	var tips := {"tail": Vector3(0, .35, -4.5)}
	_row(r, "root", "", Vector3(0, 1.5, -1.0))
	_row(r, "spine1", "root", Vector3(0, 1.66, 0))
	_row(r, "chest", "spine1", Vector3(0, 1.76, .9))
	for side in [["r", 1.0], ["l", -1.0]]:
		var n: String = side[0]
		var s: float = side[1]
		_row(r, "hip_" + n, "root", Vector3(.72 * s, 1.35, -1.0))
		_row(r, "knee_" + n, "hip_" + n, Vector3(.95 * s, .78, -.75))
		_row(r, "ankle_" + n, "knee_" + n, Vector3(.95 * s, .12, -.92))
		_row(r, "shoulder_" + n, "chest", Vector3(.78 * s, 1.45, .95))
		_row(r, "elbow_" + n, "shoulder_" + n, Vector3(1.0 * s, .82, 1.18))
		_row(r, "wrist_" + n, "elbow_" + n, Vector3(1.0 * s, .12, 1.05))
		tips["toe_" + n] = Vector3(.95 * s, .04, -.62)
		tips["paw_" + n] = Vector3(1.0 * s, .04, 1.36)
	var tail := [Vector3(0, 1.36, -1.8), Vector3(0, 1.1, -2.6), Vector3(0, .82, -3.3), Vector3(0, .54, -3.95)]
	for k in range(tail.size()): _row(r, "tail%d" % (k + 1), "root" if k == 0 else "tail%d" % k, tail[k])
	for k in range(HEADS):
		var a := (k - 2) * .42
		var out := Vector3(sin(a), 0, cos(a))
		var base := Vector3(sin(a) * .5, 1.95, 1.2)
		var rise := 1.0 + (.18 if k == 2 else 0.0)
		for i in range(6):
			var p := base + out * (.3 * i) + Vector3.UP * (.44 * i - .03 * i * i) * rise
			_row(r, "n%d_%d" % [k, i], "chest" if i == 0 else "n%d_%d" % [k, i - 1], p)
		var head := base + out * 1.8 + Vector3.UP * 1.56 * rise
		_row(r, "head%d" % k, "n%d_5" % k, head)
		_row(r, "jaw%d" % k, "head%d" % k, head + out * .12 + Vector3.DOWN * .1)
		tips["snout%d" % k] = head + out * .58 + Vector3.DOWN * .06
		tips["out%d" % k] = out
	return _pack(r, tips)

static func _chimera_rig() -> Dictionary:
	var r: Array = []
	var tips := {"snout": Vector3(0, 1.26, 1.38), "goat_snout": Vector3(0, 1.62, .56), "snake_snout": Vector3(0, 1.72, -1.22)}
	_row(r, "root", "", Vector3(0, .98, -.55))
	_row(r, "spine1", "root", Vector3(0, 1.02, 0))
	_row(r, "spine2", "spine1", Vector3(0, 1.06, .5))
	_row(r, "neck", "spine2", Vector3(0, 1.22, .82))
	_row(r, "head", "neck", Vector3(0, 1.32, 1.08))
	_row(r, "jaw", "head", Vector3(0, 1.22, 1.18))
	for side in [["r", 1.0], ["l", -1.0]]:
		var n: String = side[0]
		var s: float = side[1]
		_row(r, "hip_" + n, "root", Vector3(.24 * s, .92, -.55))
		_row(r, "knee_" + n, "hip_" + n, Vector3(.27 * s, .56, -.36))
		_row(r, "hock_" + n, "knee_" + n, Vector3(.27 * s, .3, -.7))
		_row(r, "hfoot_" + n, "hock_" + n, Vector3(.27 * s, .05, -.62))
		_row(r, "shoulder_" + n, "spine2", Vector3(.26 * s, .96, .55))
		_row(r, "elbow_" + n, "shoulder_" + n, Vector3(.27 * s, .56, .47))
		_row(r, "wrist_" + n, "elbow_" + n, Vector3(.27 * s, .18, .56))
		_row(r, "ffoot_" + n, "wrist_" + n, Vector3(.27 * s, .05, .62))
		tips["htoe_" + n] = Vector3(.27 * s, .03, -.45)
		tips["ftoe_" + n] = Vector3(.27 * s, .03, .76)
	_row(r, "goatneck", "spine1", Vector3(0, 1.16, .12))
	_row(r, "goathead", "goatneck", Vector3(0, 1.62, .32))
	_row(r, "goatjaw", "goathead", Vector3(0, 1.55, .42))
	var tail := [Vector3(0, 1.0, -.9), Vector3(0, 1.12, -1.25), Vector3(0, 1.32, -1.5), Vector3(0, 1.52, -1.62), Vector3(0, 1.68, -1.58)]
	for k in range(tail.size()): _row(r, "tail%d" % (k + 1), "root" if k == 0 else "tail%d" % k, tail[k])
	_row(r, "snakehead", "tail5", Vector3(0, 1.76, -1.44))
	_row(r, "snakejaw", "snakehead", Vector3(0, 1.71, -1.36))
	return _pack(r, tips)

# ---------------------------------------------------------------- mesh building

static func _w(rig: Dictionary, bone: String) -> Dictionary:
	return {int(rig.index[bone]): 1.0}

static func _mix(a: Dictionary, b: Dictionary, f: float) -> Dictionary:
	var out := {}
	for key in a: out[key] = float(a[key]) * (1.0 - f)
	for key in b: out[key] = float(out.get(key, 0.0)) + float(b[key]) * f
	return out

static func _toward(direction: Vector3, up: Vector3 = Vector3.UP) -> Basis:
	if absf(direction.normalized().dot(up)) > .98: up = Vector3.FORWARD
	return Basis.looking_at(-direction, up)

## Tube along a bone chain through Catmull-Rom points: segment k (joint k to joint k + 1, or to `tip`
## for the last) follows bone k and blends into its neighbours near the joints.
static func _chain(surface: DD.Surface, rig: Dictionary, bones: Array, tip: Vector3, radii: Array, colors: Array,
		sides: int, samples: int, ref: Vector3 = Vector3.UP) -> Array:
	var joints: Array = []
	var ids: Array = []
	for bone in bones:
		joints.append(rig.pos[bone])
		ids.append(int(rig.index[bone]))
	joints.append(tip)
	var points: Array = []
	var sizes: Array = []
	var weights: Array = []
	var tints: Array = []
	for segment in range(joints.size() - 1):
		var last := segment == joints.size() - 2
		for k in range(samples + (1 if last else 0)):
			var f := float(k) / samples
			points.append(DD._catmull(joints[maxi(segment - 1, 0)], joints[segment], joints[segment + 1], joints[mini(segment + 2, joints.size() - 1)], f))
			sizes.append((radii[segment] as Vector2).lerp(radii[segment + 1], f))
			weights.append(DD._limb_weights(ids, segment, f))
			tints.append((colors[segment] as Color).lerp(colors[segment + 1], f))
	return DD._tube(surface, points, sizes, weights, tints, sides, ref, 2.0)

## Even radii and one colour along a chain.
static func _limb(surface: DD.Surface, rig: Dictionary, bones: Array, tip: Vector3, from: float, to: float, color: Color, sides: int, samples: int) -> void:
	var radii: Array = []
	var colors: Array = []
	for k in range(bones.size() + 1):
		var f := float(k) / bones.size()
		var r := lerpf(from, to, f)
		radii.append(Vector2(r, r))
		colors.append(color)
	_chain(surface, rig, bones, tip, radii, colors, sides, samples)

## A membrane or cloth sheet between a leading and a trailing polyline (same point count), with a
## slight billow; UV.x runs along, UV.y from the leading (0) to the trailing edge (1).
static func _sheet(surface: DD.Surface, lead: Array, trail: Array, lead_w: Array, trail_w: Array, cols_per: int, rows: int,
		color: Color, billow: Vector3) -> void:
	var grid: Array = []
	var total := (lead.size() - 1) * cols_per
	for c in range(total + 1):
		var segment := mini(c / cols_per, lead.size() - 2)
		var f := float(c - segment * cols_per) / cols_per
		var a: Vector3 = (lead[segment] as Vector3).lerp(lead[segment + 1], f)
		var b: Vector3 = (trail[segment] as Vector3).lerp(trail[segment + 1], f)
		var wa := _mix(lead_w[segment], lead_w[segment + 1], f)
		var wb := _mix(trail_w[segment], trail_w[segment + 1], f)
		var column := PackedInt32Array()
		for row in range(rows + 1):
			var g := float(row) / rows
			var p := a.lerp(b, g) + billow * sin(g * PI) * a.distance_to(b)
			column.append(surface.add(p, Vector2(float(c) / total, g), color, _mix(wa, wb, g)))
		grid.append(column)
	for c in range(total): DD._stitch(surface, grid[c], grid[c + 1])

static func _eyes(eye: DD.Surface, rig: Dictionary, bone: String, center: Vector3, apart: float, radius: float) -> void:
	for s in [-1.0, 1.0]:
		DD._ellipsoid(eye, center + Vector3(apart * s, 0, 0), Vector3.ONE * radius, Basis(), _w(rig, bone), Color.WHITE, 5, 8)

static func _claw_set(horn: DD.Surface, rig: Dictionary, bone: String, at: Vector3, forward: Vector3, size: float, count: int, color: Color) -> void:
	var side := forward.cross(Vector3.UP).normalized()
	for k in range(count):
		var offset := side * (k - (count - 1) * .5) * size * .9
		var base := at + offset
		DD._horn(horn, base, base + forward * size * 1.1, base + forward * size * 1.6 + Vector3.DOWN * size * .9, size * .28, _w(rig, bone), color.darkened(.3), color.lightened(.4), 6, 5)

static func _meshes(key: String, tier: int) -> Dictionary:
	var cache_key := "%s:%d" % [key, tier]
	if mesh_cache.has(cache_key): return mesh_cache[cache_key]
	var rig := _rig_for(key)
	var parts := {"hide": DD.Surface.new(), "alt": DD.Surface.new(), "horn": DD.Surface.new(), "eye": DD.Surface.new(), "membrane": DD.Surface.new()}
	var sides := 14 if tier > 0 else 9
	var samples := 4 if tier > 0 else 2
	match key:
		"mythic-gargoyle": _gargoyle_mesh(parts, rig, sides, samples)
		"mythic-vampire": _vampire_mesh(parts, rig, sides, samples)
		"mythic-hydra": _hydra_mesh(parts, rig, sides, samples)
		_: _chimera_mesh(parts, rig, sides, samples)
	var meshes := {}
	for part in parts:
		var surface: DD.Surface = parts[part]
		if surface.indices.is_empty(): continue
		var mesh := surface.commit()
		mesh.custom_aabb = AABB(Vector3(-6, -1, -6), Vector3(12, 9, 12))
		meshes[part] = mesh
	mesh_cache[cache_key] = meshes
	return meshes

static func _gargoyle_mesh(parts: Dictionary, rig: Dictionary, sides: int, samples: int) -> void:
	var hide: DD.Surface = parts.hide
	var horn: DD.Surface = parts.horn
	var stone := Color("#77756f")
	var dark := Color("#57554f")
	var pos: Dictionary = rig.pos
	var tips: Dictionary = rig.tips
	# Hunched torso with a heavy chest and a short thick neck.
	_chain(hide, rig, ["root", "spine1", "chest", "neck"], pos.head,
		[Vector2(.2, .17), Vector2(.22, .19), Vector2(.28, .22), Vector2(.12, .12), Vector2(.1, .1)], [dark, stone, stone, stone, stone], sides, samples)
	DD._ellipsoid(hide, pos.root + Vector3(0, -.04, -.02), Vector3(.2, .16, .18), Basis(), _w(rig, "root"), dark, 6, sides)
	# Grotesque head: skull, a broad snout, brow ridge, swept horns, pointed ears, fangs.
	var head: Vector3 = pos.head
	DD._ellipsoid(hide, head + Vector3(0, .02, .02), Vector3(.13, .12, .15), Basis(), _w(rig, "head"), stone, 6, sides)
	DD._ellipsoid(hide, head + Vector3(0, -.05, .14), Vector3(.1, .07, .11), Basis(), _w(rig, "head"), stone, 5, sides)
	DD._ellipsoid(hide, head + Vector3(0, .06, .1), Vector3(.12, .035, .05), Basis(), _w(rig, "head"), dark, 4, sides)
	DD._ellipsoid(hide, pos.jaw + Vector3(0, -.02, .06), Vector3(.085, .04, .1), Basis(), _w(rig, "jaw"), dark, 5, sides)
	for s in [-1.0, 1.0]:
		var base := head + Vector3(.07 * s, .1, .04)
		DD._horn(horn, base, base + Vector3(.1 * s, .14, -.12), base + Vector3(.2 * s, .2, -.32), .045, _w(rig, "head"), Color("#4a4842"), Color("#9a968c"), 7, 6)
		var ear := head + Vector3(.12 * s, .03, -.02)
		DD._horn(horn, ear, ear + Vector3(.1 * s, .06, -.04), ear + Vector3(.17 * s, .12, -.1), .03, _w(rig, "head"), stone, stone.lightened(.2), 5, 4, Vector2(1.0, .35))
		var fang := head + Vector3(.04 * s, -.08, .2)
		DD._horn(horn, fang, fang + Vector3(0, -.03, 0), fang + Vector3(0, -.06, .01), .012, _w(rig, "head"), Color("#d8d2c0"), Color.WHITE, 5, 3)
	_eyes(parts.eye, rig, "head", head + Vector3(0, .02, .15), .055, .024)
	# Spikes along the spine.
	for k in range(5):
		var at: Vector3 = (pos.root as Vector3).lerp(pos.neck, k / 4.0) + Vector3(0, .17, -.02)
		var bone := "root" if k < 2 else ("spine1" if k < 3 else "chest")
		DD._horn(horn, at, at + Vector3(0, .08, -.04), at + Vector3(0, .13, -.12), .03, _w(rig, bone), dark, stone.lightened(.25), 5, 4, Vector2(.4, 1.0))
	for side in ["r", "l"]:
		var s := 1.0 if side == "r" else -1.0
		# Long gnarled arms and digitigrade legs with talons.
		_chain(hide, rig, ["shoulder_" + side, "elbow_" + side, "wrist_" + side], tips["hand_" + side],
			[Vector2(.1, .1), Vector2(.075, .07), Vector2(.055, .05), Vector2(.05, .035)], [stone, stone, stone, dark], sides, samples)
		DD._ellipsoid(hide, pos["shoulder_" + side] + Vector3(.03 * s, .03, 0), Vector3(.12, .1, .12), Basis(), _w(rig, "shoulder_" + side), stone, 5, sides)
		_claw_set(horn, rig, "wrist_" + side, tips["hand_" + side], Vector3(0, -.3, 1).normalized(), .06, 3, Color("#3a3833"))
		_chain(hide, rig, ["hip_" + side, "knee_" + side, "ankle_" + side], tips["toe_" + side],
			[Vector2(.12, .13), Vector2(.085, .085), Vector2(.055, .055), Vector2(.05, .03)], [stone, stone, dark, dark], sides, samples)
		_claw_set(horn, rig, "ankle_" + side, tips["toe_" + side], Vector3(0, -.2, 1).normalized(), .055, 3, Color("#3a3833"))
		# Bat wings: arm bones and a stone-grey membrane down to the back.
		var wing_bones := ["wing_" + side, "wingelbow_" + side, "wingtip_" + side]
		_limb(hide, rig, wing_bones, tips["wingend_" + side], .05, .015, dark, 7, samples)
		var lead := [pos["wing_" + side], pos["wingelbow_" + side], pos["wingtip_" + side], tips["wingend_" + side]]
		var trail := [(pos.spine1 as Vector3) + Vector3(.1 * s, .05, -.12), Vector3(.6 * s, 1.15, -.42), Vector3(1.2 * s, 1.28, -.66), tips["wingend_" + side]]
		var lead_w := [_w(rig, "wing_" + side), _w(rig, "wingelbow_" + side), _w(rig, "wingtip_" + side), _w(rig, "wingtip_" + side)]
		var trail_w := [_mix(_w(rig, "spine1"), _w(rig, "wing_" + side), .3), _w(rig, "wingelbow_" + side), _w(rig, "wingtip_" + side), _w(rig, "wingtip_" + side)]
		_sheet(parts.membrane, lead, trail, lead_w, trail_w, 4, 5, Color.WHITE, Vector3(0, -.05, -.04))
	# Tail with a spade tip.
	_limb(hide, rig, ["tail1", "tail2", "tail3", "tail4"], tips.tail, .075, .02, stone, 8, samples)
	var spade: Vector3 = tips.tail
	DD._horn(horn, spade + Vector3(0, .02, .06), spade, spade + Vector3(0, -.03, -.16), .07, _w(rig, "tail4"), dark, stone, 6, 4, Vector2(1.0, .25))

static func _vampire_mesh(parts: Dictionary, rig: Dictionary, sides: int, samples: int) -> void:
	var hide: DD.Surface = parts.hide
	var cloth: DD.Surface = parts.alt
	var horn: DD.Surface = parts.horn
	var skin := Color("#ddd5cf")
	var coat := Color("#221521")
	var vest := Color("#4a0f1c")
	var trim := Color("#b49352")
	var boots := Color("#141012")
	var pos: Dictionary = rig.pos
	var tips: Dictionary = rig.tips
	# Body in a fitted coat with a crimson waistcoat and gold trim at the chest.
	_chain(cloth, rig, ["root", "spine1", "chest", "neck"], pos.head,
		[Vector2(.16, .12), Vector2(.15, .11), Vector2(.19, .13), Vector2(.065, .065), Vector2(.06, .06)], [coat, vest, vest, coat, skin], sides, samples)
	DD._ellipsoid(cloth, (pos.chest as Vector3) + Vector3(0, .02, .07), Vector3(.13, .1, .06), Basis(), _w(rig, "chest"), vest, 5, sides)
	for k in range(4):
		var stud := (pos.chest as Vector3) + Vector3(0, .07 - k * .09, .125)
		DD._ellipsoid(horn, stud, Vector3.ONE * .014, Basis(), _w(rig, "chest" if k < 2 else "spine1"), trim, 3, 6)
	# Long coat skirt flaring from the waist to below the knees.
	var skirt_points := [(pos.root as Vector3) + Vector3(0, .02, 0), (pos.root as Vector3) + Vector3(0, -.28, -.01), (pos.root as Vector3) + Vector3(0, -.6, -.03)]
	DD._tube(cloth, skirt_points, [Vector2(.17, .13), Vector2(.22, .17), Vector2(.28, .22)], [_w(rig, "root"), _w(rig, "root"), _w(rig, "root")], [coat, coat, coat], sides, Vector3.UP, 2.0)
	# Head: gaunt skull, sharp chin, pointed ears, slicked hair, fangs, glowing eyes.
	var head: Vector3 = pos.head
	DD._ellipsoid(hide, head + Vector3(0, .03, 0), Vector3(.088, .115, .1), Basis(), _w(rig, "head"), skin, 6, sides)
	DD._ellipsoid(hide, (pos.jaw as Vector3) + Vector3(0, -.03, .02), Vector3(.06, .05, .07), Basis(), _w(rig, "jaw"), skin, 5, sides)
	DD._ellipsoid(cloth, head + Vector3(0, .08, -.025), Vector3(.095, .085, .1), Basis(), _w(rig, "head"), Color("#0e0b10"), 5, sides)
	DD._horn(cloth, head + Vector3(0, .15, .05), head + Vector3(0, .12, .12), head + Vector3(0, .08, .14), .03, _w(rig, "head"), Color("#0e0b10"), Color("#1c1620"), 6, 4, Vector2(1.0, .4))
	for s in [-1.0, 1.0]:
		var ear := head + Vector3(.085 * s, .03, -.01)
		DD._horn(hide, ear, ear + Vector3(.04 * s, .04, -.03), ear + Vector3(.06 * s, .1, -.07), .025, _w(rig, "head"), skin, skin.darkened(.1), 5, 4, Vector2(1.0, .3))
		var fang := head + Vector3(.022 * s, -.065, .085)
		DD._horn(horn, fang, fang + Vector3(0, -.02, 0), fang + Vector3(0, -.04, .005), .008, _w(rig, "head"), Color.WHITE, Color.WHITE, 5, 3)
	_eyes(parts.eye, rig, "head", head + Vector3(0, .04, .085), .035, .016)
	# High collar flaring behind the head.
	var collar_lead: Array = []
	var collar_trail: Array = []
	var collar_lw: Array = []
	var collar_tw: Array = []
	for k in range(7):
		var a := lerpf(-PI * .62, PI * .62, k / 6.0)
		collar_lead.append((pos.neck as Vector3) + Vector3(sin(a) * .13, -.04, -cos(a) * .1))
		collar_trail.append((pos.neck as Vector3) + Vector3(sin(a) * .22, .3, -cos(a) * .17 - .03))
		collar_lw.append(_w(rig, "chest"))
		collar_tw.append(_w(rig, "chest"))
	_sheet(parts.membrane, collar_lead, collar_trail, collar_lw, collar_tw, 2, 3, coat, Vector3.ZERO)
	for side in ["r", "l"]:
		# Sleeves, pale hands with long claws, trousers and boots.
		_chain(cloth, rig, ["shoulder_" + side, "elbow_" + side, "wrist_" + side], tips["hand_" + side],
			[Vector2(.065, .065), Vector2(.052, .052), Vector2(.045, .045), Vector2(.035, .03)], [coat, coat, coat, skin], sides, samples)
		DD._ellipsoid(cloth, (pos["shoulder_" + side] as Vector3) + Vector3(0, .02, 0), Vector3(.08, .06, .08), Basis(), _w(rig, "shoulder_" + side), coat, 5, sides)
		DD._ellipsoid(hide, tips["hand_" + side], Vector3(.03, .05, .025), Basis(), _w(rig, "wrist_" + side), skin, 4, 8)
		_claw_set(horn, rig, "wrist_" + side, (tips["hand_" + side] as Vector3) + Vector3(0, -.04, 0), Vector3(0, -1, .25).normalized(), .035, 4, Color("#2a1a20"))
		_chain(cloth, rig, ["hip_" + side, "knee_" + side, "ankle_" + side], tips["toe_" + side],
			[Vector2(.075, .075), Vector2(.06, .06), Vector2(.05, .05), Vector2(.04, .03)], [coat, coat, boots, boots], sides, samples)
	# Cape: a grid on the cape bones, dark outside and lined in crimson.
	var columns := 8
	var rows := 10
	var grid: Array = []
	for c in range(columns + 1):
		var u := lerpf(-1.0, 1.0, float(c) / columns)
		var column := PackedInt32Array()
		for row in range(rows + 1):
			var v := float(row) / rows
			var at := Vector3(u * lerpf(.24, .5, v), lerpf(1.5, .1, v), -.14 - .2 * v - .06 * (1.0 - u * u))
			var side_name := "l" if u < 0 else "r"
			var across := absf(u)
			var level := v * 3.0
			var w := {}
			if level < 1.0:
				w = _mix(_w(rig, "cape"), _mix(_w(rig, "cape_m1"), _w(rig, "cape_%s1" % side_name), across), level)
			else:
				var lower := mini(int(level), 2)
				var f := level - lower
				var upper_w := _mix(_w(rig, "cape_m%d" % lower), _w(rig, "cape_%s%d" % [side_name, lower]), across)
				var next_w := _mix(_w(rig, "cape_m%d" % (lower + 1)), _w(rig, "cape_%s%d" % [side_name, lower + 1]), across)
				w = _mix(upper_w, next_w, f)
			column.append(parts.membrane.add(at, Vector2(float(c) / columns, v), coat, w))
		grid.append(column)
	for c in range(columns): DD._stitch(parts.membrane, grid[c + 1], grid[c])

static func _hydra_mesh(parts: Dictionary, rig: Dictionary, sides: int, samples: int) -> void:
	var hide: DD.Surface = parts.hide
	var horn: DD.Surface = parts.horn
	var green := Color("#3c6b45")
	var deep := Color("#24402b")
	var pos: Dictionary = rig.pos
	var tips: Dictionary = rig.tips
	# Barrel body and a long tail.
	_chain(hide, rig, ["root", "spine1", "chest"], Vector3(0, 1.72, 1.55),
		[Vector2(.72, .62), Vector2(.84, .72), Vector2(.8, .7), Vector2(.52, .48)], [deep, green, green, green], sides + 4, samples)
	_chain(hide, rig, ["tail1", "tail2", "tail3", "tail4"], tips.tail,
		[Vector2(.48, .42), Vector2(.36, .32), Vector2(.24, .21), Vector2(.13, .12), Vector2(.03, .03)], [green, green, green, deep, deep], sides, samples)
	DD._ellipsoid(hide, (pos.root as Vector3) + Vector3(0, -.05, -.45), Vector3(.62, .55, .6), Basis(), _w(rig, "root"), green, 6, sides + 4)
	# Dorsal fin plates along the back and tail.
	for k in range(10):
		var f := k / 9.0
		var at: Vector3 = Vector3(0, 2.25 - f * 1.2, 1.0 - f * 4.4)
		var bone := "chest" if f < .15 else ("spine1" if f < .35 else ("root" if f < .5 else "tail%d" % clampi(int((f - .5) / .5 * 4.0) + 1, 1, 4)))
		DD._horn(horn, at, at + Vector3(0, .22, -.1), at + Vector3(0, .32, -.32), .1, _w(rig, bone), deep, Color("#9ad07a"), 6, 4, Vector2(.25, 1.0))
	for side in ["r", "l"]:
		_chain(hide, rig, ["hip_" + side, "knee_" + side, "ankle_" + side], tips["toe_" + side],
			[Vector2(.34, .36), Vector2(.24, .24), Vector2(.18, .18), Vector2(.16, .1)], [green, green, deep, deep], sides, samples)
		_chain(hide, rig, ["shoulder_" + side, "elbow_" + side, "wrist_" + side], tips["paw_" + side],
			[Vector2(.32, .34), Vector2(.22, .22), Vector2(.17, .17), Vector2(.15, .09)], [green, green, deep, deep], sides, samples)
		_claw_set(horn, rig, "ankle_" + side, tips["toe_" + side], Vector3(0, -.2, 1).normalized(), .1, 3, Color("#1c1a16"))
		_claw_set(horn, rig, "wrist_" + side, tips["paw_" + side], Vector3(0, -.2, 1).normalized(), .1, 3, Color("#1c1a16"))
	# Five serpent necks, each with a horned head, a jaw, teeth and glowing eyes.
	for k in range(HEADS):
		var bones: Array = []
		for i in range(6): bones.append("n%d_%d" % [k, i])
		var head: Vector3 = pos["head%d" % k]
		var out: Vector3 = tips["out%d" % k]
		_chain(hide, rig, bones, head, [Vector2(.3, .3), Vector2(.26, .26), Vector2(.22, .22), Vector2(.19, .19), Vector2(.17, .17), Vector2(.16, .16), Vector2(.15, .15)],
			[green, green, green, green, green, green, green], sides, samples, out)
		var snout: Vector3 = tips["snout%d" % k]
		var along := (snout - head).normalized()
		DD._ellipsoid(hide, head + along * .2 + Vector3.UP * .03, Vector3(.19, .14, .34), _toward(along), _w(rig, "head%d" % k), green, 6, sides)
		DD._ellipsoid(hide, (pos["jaw%d" % k] as Vector3) + along * .18, Vector3(.15, .06, .26), _toward(along), _w(rig, "jaw%d" % k), Color("#b9b07a"), 5, sides)
		var side_axis := along.cross(Vector3.UP).normalized()
		for s in [-1.0, 1.0]:
			var root: Vector3 = head + side_axis * .12 * s + Vector3.UP * .1 - along * .02
			DD._horn(horn, root, root - along * .2 + Vector3.UP * .12 + side_axis * .05 * s, root - along * .42 + Vector3.UP * .1 + side_axis * .1 * s, .045, _w(rig, "head%d" % k), Color("#2a2620"), Color("#d8d0b0"), 6, 5)
			DD._ellipsoid(parts.eye, head + along * .27 + side_axis * .13 * s + Vector3.UP * .07, Vector3.ONE * .035, Basis(), _w(rig, "head%d" % k), Color.WHITE, 4, 8)
			for t in range(3):
				var tooth: Vector3 = head + along * (.3 + t * .1) + side_axis * .09 * s - Vector3.UP * .08
				DD._horn(horn, tooth, tooth - Vector3.UP * .03, tooth - Vector3.UP * .06 + along * .01, .013, _w(rig, "head%d" % k), Color.WHITE, Color.WHITE, 4, 3)
		# Frill of spines behind each head.
		for f in range(3):
			var at := head - along * (.1 + f * .14) + Vector3.UP * .14
			DD._horn(horn, at, at + Vector3.UP * .1 - along * .06, at + Vector3.UP * .16 - along * .18, .04, _w(rig, "head%d" % k if f == 0 else "n%d_5" % k), deep, Color("#9ad07a"), 5, 4, Vector2(.3, 1.0))

static func _chimera_mesh(parts: Dictionary, rig: Dictionary, sides: int, samples: int) -> void:
	var hide: DD.Surface = parts.hide
	var scales: DD.Surface = parts.alt
	var horn: DD.Surface = parts.horn
	var tawny := Color("#c08d4c")
	var shade := Color("#9a6a34")
	var mane := Color("#6a3c1c")
	var goat := Color("#8c8070")
	var snake := Color("#3f6e3c")
	var pos: Dictionary = rig.pos
	var tips: Dictionary = rig.tips
	# Lion: deep chest, narrow waist, strong haunches.
	_chain(hide, rig, ["root", "spine1", "spine2", "neck"], pos.head,
		[Vector2(.24, .27), Vector2(.22, .26), Vector2(.28, .33), Vector2(.2, .21), Vector2(.15, .15)], [shade, tawny, tawny, tawny, tawny], sides, samples)
	DD._ellipsoid(hide, (pos.root as Vector3) + Vector3(0, -.02, -.05), Vector3(.26, .26, .3), Basis(), _w(rig, "root"), tawny, 6, sides)
	var head: Vector3 = pos.head
	DD._ellipsoid(hide, head + Vector3(0, .02, .02), Vector3(.15, .15, .17), Basis(), _w(rig, "head"), tawny, 6, sides)
	DD._ellipsoid(hide, head + Vector3(0, -.05, .17), Vector3(.1, .08, .12), Basis(), _w(rig, "head"), tawny.lightened(.15), 5, sides)
	DD._ellipsoid(hide, (pos.jaw as Vector3) + Vector3(0, -.02, .1), Vector3(.08, .045, .11), Basis(), _w(rig, "jaw"), tawny.lightened(.2), 5, sides)
	DD._ellipsoid(horn, head + Vector3(0, -.02, .3), Vector3(.04, .03, .025), Basis(), _w(rig, "head"), Color("#2a1a14"), 4, 8)
	_eyes(parts.eye, rig, "head", head + Vector3(0, .06, .14), .07, .02)
	for s in [-1.0, 1.0]:
		var ear := head + Vector3(.1 * s, .12, -.02)
		DD._ellipsoid(hide, ear, Vector3(.035, .045, .02), Basis(), _w(rig, "head"), shade, 4, 8)
		var fang := head + Vector3(.04 * s, -.1, .24)
		DD._horn(horn, fang, fang + Vector3(0, -.03, 0), fang + Vector3(0, -.065, .01), .014, _w(rig, "head"), Color.WHITE, Color.WHITE, 5, 3)
	# Mane: a thick ruff around the neck and tufts sweeping back.
	DD._ellipsoid(hide, (pos.neck as Vector3) + Vector3(0, .06, .08), Vector3(.3, .3, .24), Basis(), _mix(_w(rig, "neck"), _w(rig, "head"), .3), mane, 6, sides)
	for k in range(18):
		var a := k * TAU / 18.0
		var at := (pos.neck as Vector3) + Vector3(cos(a) * .24, .06 + sin(a) * .24, .12)
		var out := Vector3(cos(a), sin(a), 0)
		DD._horn(hide, at, at + out * .1 + Vector3(0, 0, -.08), at + out * .14 + Vector3(0, -.04, -.22), .07, _w(rig, "neck"), mane, mane.darkened(.25), 5, 4, Vector2(1.0, .45))
	for side in ["r", "l"]:
		var s := 1.0 if side == "r" else -1.0
		_chain(hide, rig, ["hip_" + side, "knee_" + side, "hock_" + side, "hfoot_" + side], tips["htoe_" + side],
			[Vector2(.13, .17), Vector2(.09, .1), Vector2(.06, .06), Vector2(.055, .055), Vector2(.06, .04)], [tawny, tawny, shade, shade, shade], sides, samples)
		_chain(hide, rig, ["shoulder_" + side, "elbow_" + side, "wrist_" + side, "ffoot_" + side], tips["ftoe_" + side],
			[Vector2(.12, .15), Vector2(.085, .09), Vector2(.065, .065), Vector2(.065, .06), Vector2(.07, .045)], [tawny, tawny, tawny, shade, shade], sides, samples)
		DD._ellipsoid(hide, (pos["hip_" + side] as Vector3) + Vector3(.03 * s, -.06, .02), Vector3(.12, .2, .2), Basis(), _w(rig, "hip_" + side), tawny, 5, sides)
		DD._ellipsoid(hide, (pos["shoulder_" + side] as Vector3) + Vector3(.02 * s, -.08, 0), Vector3(.11, .18, .15), Basis(), _w(rig, "shoulder_" + side), tawny, 5, sides)
		_claw_set(horn, rig, "ffoot_" + side, tips["ftoe_" + side], Vector3(0, -.3, 1).normalized(), .035, 4, Color("#2a2420"))
		_claw_set(horn, rig, "hfoot_" + side, tips["htoe_" + side], Vector3(0, -.3, 1).normalized(), .035, 4, Color("#2a2420"))
	# Goat: a neck rising from the back, a narrow head, ridged horns curling back, a beard.
	_chain(hide, rig, ["goatneck"], pos.goathead, [Vector2(.1, .1), Vector2(.075, .075)], [goat, goat], sides, samples)
	var gh: Vector3 = pos.goathead
	var gs: Vector3 = tips.goat_snout
	var g_along := (gs - gh).normalized()
	DD._ellipsoid(hide, gh + g_along * .1, Vector3(.075, .085, .16), _toward(g_along), _w(rig, "goathead"), goat, 6, sides)
	DD._ellipsoid(hide, (pos.goatjaw as Vector3) + g_along * .08, Vector3(.045, .03, .09), _toward(g_along), _w(rig, "goatjaw"), goat.lightened(.1), 4, 8)
	DD._horn(hide, (pos.goatjaw as Vector3) + Vector3(0, -.03, .02), (pos.goatjaw as Vector3) + Vector3(0, -.1, .03), (pos.goatjaw as Vector3) + Vector3(0, -.16, 0), .03, _w(rig, "goatjaw"), goat.darkened(.3), goat.darkened(.45), 5, 4)
	for s in [-1.0, 1.0]:
		var base := gh + Vector3(.045 * s, .08, -.02)
		DD._horn(horn, base, base + Vector3(.06 * s, .2, -.18), base + Vector3(.16 * s, .02, -.3), .035, _w(rig, "goathead"), Color("#2e2820"), Color("#a89a7c"), 7, 8)
		DD._ellipsoid(parts.eye, gh + g_along * .12 + Vector3(.06 * s, .04, 0), Vector3.ONE * .016, Basis(), _w(rig, "goathead"), Color.WHITE, 4, 8)
	# Serpent tail ending in a snake's head.
	_chain(scales, rig, ["tail1", "tail2", "tail3", "tail4", "tail5"], pos.snakehead,
		[Vector2(.09, .09), Vector2(.08, .08), Vector2(.07, .07), Vector2(.065, .065), Vector2(.06, .06), Vector2(.055, .055)], [snake, snake, snake, snake, snake, snake], sides, samples)
	var sh: Vector3 = pos.snakehead
	var ss: Vector3 = tips.snake_snout
	var s_along := (ss - sh).normalized()
	DD._ellipsoid(scales, sh + s_along * .08, Vector3(.07, .05, .13), _toward(s_along), _w(rig, "snakehead"), snake, 5, sides)
	DD._ellipsoid(scales, (pos.snakejaw as Vector3) + s_along * .06, Vector3(.05, .025, .09), _toward(s_along), _w(rig, "snakejaw"), Color("#c8c48a"), 4, 8)
	for s in [-1.0, 1.0]:
		DD._ellipsoid(parts.eye, sh + s_along * .12 + Vector3(.045 * s, .03, 0), Vector3.ONE * .014, Basis(), _w(rig, "snakehead"), Color.WHITE, 4, 8)
		var fang := sh + s_along * .16 + Vector3(.02 * s, -.03, 0)
		DD._horn(horn, fang, fang + Vector3(0, -.025, 0), fang + Vector3(0, -.05, .01), .008, _w(rig, "snakehead"), Color.WHITE, Color.WHITE, 4, 3)

# ---------------------------------------------------------------- setup

func _materials() -> Dictionary:
	var hide := ShaderMaterial.new()
	hide.shader = MythicShader
	hide.set_shader_parameter("mode", int(spec.mode))
	hide.set_shader_parameter("belly", float(spec.get("belly", 0.0)))
	hide.set_shader_parameter("belly_color", Color(str(spec.get("belly_color", "#c8be86"))))
	var alt := ShaderMaterial.new()
	alt.shader = MythicShader
	match base:
		"mythic-vampire":
			alt.set_shader_parameter("mode", 2)
			alt.set_shader_parameter("sheen", .5)
			alt.set_shader_parameter("two_tone", true)
			alt.set_shader_parameter("inner_color", Color(str(spec.get("inner", "#7a0f22"))))
		"mythic-chimera":
			alt.set_shader_parameter("mode", 1)
			alt.set_shader_parameter("belly", .6)
			alt.set_shader_parameter("belly_color", Color("#d4cf8e"))
		_: alt.set_shader_parameter("mode", int(spec.mode))
	eye_material = StandardMaterial3D.new()
	eye_material.albedo_color = Color(str(spec.eye))
	eye_material.emission_enabled = true
	eye_material.emission = Color(str(spec.eye))
	eye_material.emission_energy_multiplier = 3.0
	var membrane: Material
	if base == "mythic-vampire":
		var cape := ShaderMaterial.new()
		cape.shader = MythicShader
		cape.set_shader_parameter("mode", 2)
		cape.set_shader_parameter("sheen", .3)
		cape.set_shader_parameter("two_tone", true)
		cape.set_shader_parameter("inner_color", Color(str(spec.get("inner", "#8a1026"))))
		membrane = cape
	else:
		var wing := ShaderMaterial.new()
		wing.shader = MembraneShader
		var tones: Array = spec.get("membrane", ["#4e4c47", "#26251f"])
		wing.set_shader_parameter("membrane_color", Color(str(tones[0])))
		wing.set_shader_parameter("vein_color", Color(str(tones[1])))
		wing.set_shader_parameter("ember_color", Color(str(spec.eye)))
		wing.set_shader_parameter("tatter", .55)
		wing.set_shader_parameter("ember", .05)
		wing.set_shader_parameter("translucency", .25)
		membrane = wing
	for material in [hide, alt, membrane]:
		if not (material is ShaderMaterial and (material as ShaderMaterial).shader == MythicShader): continue
		if spec.has("recolor"):
			material.set_shader_parameter("recolor", Color(str(spec.recolor)))
			material.set_shader_parameter("recolor_amount", float(spec.get("amount", .8)) * (.7 if material == alt and base == "mythic-vampire" else 1.0))
			material.set_shader_parameter("recolor_lift", float(spec.get("lift", 0.0)))
		if spec.has("veins"):
			material.set_shader_parameter("veins", float(spec.veins))
			material.set_shader_parameter("vein_glow", Color(str(spec.vein)))
		if spec.has("ghost"):
			material.set_shader_parameter("ghost", float(spec.ghost))
			material.set_shader_parameter("ghost_color", Color(str(spec.ghost_color)))
	return {"hide": hide, "alt": alt, "horn": DD._horn_material(), "eye": eye_material, "membrane": membrane}

func setup(key: String, quality: int) -> void:
	id = key
	base = base_of(key)
	spec = KINDS[key]
	name = "Mythic_" + key.trim_prefix("mythic-")
	set_meta("procedural_actor", true)
	set_meta("mythic", key)
	rig = _rig_for(base)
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
	var materials := _materials()
	var meshes := _meshes(base, 1 if quality > 0 else 0)
	for part in meshes:
		var instance := MeshInstance3D.new()
		instance.name = str(part).capitalize()
		instance.mesh = meshes[part]
		instance.skeleton = NodePath("..")
		instance.material_override = materials[part]
		if part == "eye": instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		skeleton.add_child(instance)
	if spec.has("wings"): _seraph_wings(Color(str(spec.wings)))
	if spec.has("halo"): _halo(Color(str(spec.halo)))
	_evaluate()

## Feathered wings on the chest: two fans of long glowing feathers.
func _seraph_wings(color: Color) -> void:
	var mount := BoneAttachment3D.new()
	mount.bone_name = "chest"
	skeleton.add_child(mount)
	var feather := SphereMesh.new()
	feather.radius = .5
	feather.height = 1.0
	feather.radial_segments = 8
	feather.rings = 4
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = .6
	material.roughness = .5
	for s in [-1.0, 1.0]:
		for k in range(7):
			var a := .25 + k * .2
			var length := .9 - absf(k - 2.5) * .08
			var part := MeshInstance3D.new()
			part.mesh = feather
			part.material_override = material
			var out := Vector3(s * cos(a), sin(a) * .9 + .2, -.25)
			part.transform = Transform3D(Basis(Quaternion(Vector3.UP, out.normalized())) * Basis.from_scale(Vector3(.16, length, .05)), Vector3(s * .1, .02, -.14) + out * length * .5)
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mount.add_child(part)

## A glowing ring above the head.
func _halo(color: Color) -> void:
	var mount := BoneAttachment3D.new()
	mount.bone_name = "head"
	skeleton.add_child(mount)
	var ring := TorusMesh.new()
	ring.inner_radius = .15
	ring.outer_radius = .18
	var halo := MeshInstance3D.new()
	halo.mesh = ring
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 3.0
	halo.material_override = material
	halo.position = Vector3(0, .26, -.04)
	halo.rotation.x = -.25
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mount.add_child(halo)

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

## Ground speed (m/s at scale 1) at which the walk or run cycle at pace 1 keeps the feet planted.
func natural_speed(running: bool) -> float:
	return float(spec.run if running else spec.walk)

## Gargoyle: 0 is a statue of dull stone, 1 is awake with burning eyes.
func set_awake(value: float) -> void:
	awake = clampf(value, 0.0, 1.0)
	if eye_material != null:
		eye_material.emission_energy_multiplier = lerpf(.0, 3.5, awake)
		eye_material.albedo_color = Color("#5a5852").lerp(Color(str(spec.eye)), awake)

## Hydra: head `k` rears back and strikes over the next 1.3 s.
func strike(k: int) -> void:
	strikes[k] = time

func sever(k: int) -> void:
	severed[k] = {"at": time, "regrow": -1.0}

func regrow(k: int) -> void:
	if severed.has(k): severed[k].regrow = time

func head_alive(k: int) -> bool:
	return not severed.has(k) or (float(severed[k].regrow) >= 0.0 and time - float(severed[k].regrow) > 1.2)

## Chimera: the serpent tail lashes forward over the back.
func tail_strike() -> void:
	tail_at = time

func bone_position(bone: String) -> Vector3:
	if skeleton == null or not rig.index.has(bone): return global_position
	return global_transform * skeleton.get_bone_global_pose(int(rig.index[bone])).origin

## World position of a mouth: the lion's (chimera), head `k` (hydra) or the face (others).
func mouth_position(k: int = -1) -> Vector3:
	var bone := "head%d" % k if base == "mythic-hydra" else "head"
	var head := bone_position(bone)
	var basis: Basis = global_transform.basis * skeleton.get_bone_global_pose(int(rig.index[bone])).basis
	var ahead: Vector3 = (rig.tips.get("out%d" % k, Vector3.FORWARD) as Vector3) if base == "mythic-hydra" else Vector3(0, 0, 1)
	return head + basis * ahead.normalized() * (.55 if base == "mythic-hydra" else .3) * global_transform.basis.get_scale().x

func _process(delta: float) -> void:
	if frozen: return
	time += delta * pace
	_evaluate()

# ---------------------------------------------------------------- poses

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
	match base:
		"mythic-gargoyle": offset = _gargoyle_pose(local, t, ct)
		"mythic-vampire": offset = _vampire_pose(local, t, ct)
		"mythic-hydra": offset = _hydra_pose(local, t, ct)
		_: offset = _chimera_pose(local, t, ct)
	# The head turns toward the traveler when near and not mid-action.
	if base != "mythic-hydra":
		var want := Vector2.ZERO
		if DD.watch != Vector3.INF and clip in ["Idle", "Walk", "Fly"] and awake > .5 and is_inside_tree() and global_position.distance_to(DD.watch) < 14.0:
			var target: Vector3 = global_transform.affine_inverse() * DD.watch
			var to := target - (rig.pos.head as Vector3)
			var yaw := atan2(to.x, to.z)
			if absf(yaw) < 1.7: want = Vector2(clampf(yaw, -.9, .9), clampf(atan2(to.y, Vector2(to.x, to.z).length()), -.4, .4))
		look = want if frozen else look.lerp(want, .08)
		_turn(local, "neck", _e(0, look.x * .4))
		_turn(local, "head", _e(-look.y, look.x * .6))
	var hit := clampf(1.0 - (t - hit_at) / .3, 0, 1)
	if hit > 0:
		_turn(local, "chest" if rig.index.has("chest") else "spine2", _e(-.18 * hit))
		_turn(local, "head", _e(-.3 * hit))
	for row in rig.rows:
		var bone_name := str(row[0])
		skeleton.set_bone_pose_rotation(int(rig.index[bone_name]), local.get(bone_name, Quaternion.IDENTITY))
	skeleton.set_bone_pose_position(0, (rig.pos.root as Vector3) + offset)
	if base == "mythic-hydra":
		for k in range(HEADS):
			var size := 1.0
			if severed.has(k):
				var regrow_at := float(severed[k].regrow)
				size = .02 if regrow_at < 0.0 else lerpf(.02, 1.0, ease(clampf((t - regrow_at) / 1.2, 0, 1), .6))
				if regrow_at >= 0.0 and t - regrow_at > 1.2: severed.erase(k)
			skeleton.set_bone_pose_scale(int(rig.index["n%d_4" % k]), Vector3.ONE * size)

func _legs_human(local: Dictionary, p: float, amp: float) -> void:
	for side in [["l", 0.0], ["r", PI]]:
		var n: String = side[0]
		var phase: float = p + float(side[1])
		var swing := sin(phase)
		var lift := maxf(0.0, -cos(phase))
		_turn(local, "hip_" + n, _e(-.45 * swing * amp))
		_turn(local, "knee_" + n, _e(.75 * lift * amp))
		_turn(local, "ankle_" + n, _e(-.25 * lift))
		_turn(local, "shoulder_" + n, _e(.35 * swing * amp))
		_turn(local, "elbow_" + n, _e(-.25 - .25 * maxf(0.0, swing) * amp))

func _gargoyle_pose(local: Dictionary, t: float, ct: float) -> Vector3:
	var offset := Vector3.ZERO
	var breath := sin(t * 1.4) * awake
	var fold := 1.0
	match clip:
		"Fly":
			fold = 0.0
			var p := ct * TAU / .62
			var up := sin(p)
			for side in [["r", 1.0], ["l", -1.0]]:
				var n: String = side[0]
				var s: float = side[1]
				_turn(local, "wing_" + n, _e(0, 0, s * (.6 * up + .05)))
				_turn(local, "wingelbow_" + n, _e(0, -s * .15 * (1.0 - up), s * .3 * sin(p - .7)))
				_turn(local, "hip_" + n, _e(.7))
				_turn(local, "knee_" + n, _e(.6))
				_turn(local, "shoulder_" + n, _e(.3, 0, s * .2))
			_turn(local, "root", _e(.55))
			_turn(local, "neck", _e(-.4))
			for k in range(1, 5): _turn(local, "tail%d" % k, _e(-.12, .12 * sin(t * 2.0 - k * .6)))
			offset.y = .08 * sin(p + PI)
		"Walk", "Run":
			var run := clip == "Run"
			var p := ct * TAU / (.6 if run else 1.0)
			_legs_human(local, p, 1.25 if run else .9)
			for n in ["l", "r"]: _turn(local, "shoulder_" + n, _e(-.25 if run else 0.0))
			_turn(local, "root", _e(.25 if run else .12))
			offset.y = -.05 * absf(sin(p))
			for k in range(1, 5): _turn(local, "tail%d" % k, _e(.04, .15 * sin(p - k * .6)))
		"Attack_A":
			var raise := ease(clampf(ct / .3, 0, 1), -2.0) * (1.0 - clampf((ct - .3) / .15, 0, 1))
			var cut := ease(clampf((ct - .3) / .15, 0, 1), -2.0) * (1.0 - clampf((ct - .6) / .4, 0, 1))
			for side in [["r", 1.0], ["l", -1.0]]:
				var n: String = side[0]
				var s: float = side[1]
				_turn(local, "shoulder_" + n, _e(-1.7 * raise - .5 * cut, 0, s * (.4 * raise - .5 * cut)))
				_turn(local, "elbow_" + n, _e(-.7 * raise))
			_turn(local, "chest", _e(-.25 * raise + .3 * cut))
			_turn(local, "jaw", _e(.5 * maxf(raise, cut)))
			fold = .6
		"Death":
			var k := ease(clampf(ct / 1.2, 0, 1), -1.8)
			offset.y = -.55 * k
			_turn(local, "root", _e(.4 * k, 0, .9 * k))
			_turn(local, "neck", _e(.4 * k))
			fold = .5
		"Perch":
			# A statue: crouched, hands on the stone, head bowed, perfectly still.
			for n in ["l", "r"]:
				_turn(local, "shoulder_" + n, _e(-.35))
				_turn(local, "hip_" + n, _e(-.15))
			_turn(local, "neck", _e(.25))
			_turn(local, "head", _e(-.1))
			breath = 0.0
		_:
			fold = .55
			for n in ["l", "r"]: _turn(local, "shoulder_" + n, _e(-.15 + .03 * breath))
			_turn(local, "chest", _e(.03 * breath))
			_turn(local, "jaw", _e(.05 + .05 * maxf(0.0, sin(t * 1.9))))
			for k in range(1, 5): _turn(local, "tail%d" % k, _e(.03, .1 * sin(t * 1.1 - k * .5) * awake))
	if fold > 0.0:
		for side in [["r", 1.0], ["l", -1.0]]:
			var n: String = side[0]
			var s: float = side[1]
			_turn(local, "wing_" + n, _e(.35 * fold, s * .7 * fold, -s * 1.0 * fold))
			_turn(local, "wingelbow_" + n, _e(0, s * 1.9 * fold, -s * .3 * fold))
			_turn(local, "wingtip_" + n, _e(0, -s * .6 * fold, 0))
	offset.y += .01 * breath
	return offset

func _vampire_pose(local: Dictionary, t: float, ct: float) -> Vector3:
	var offset := Vector3.ZERO
	var breath := sin(t * 1.3)
	var flare := 0.0
	match clip:
		"Walk", "Run":
			var run := clip == "Run"
			var p := ct * TAU / (.62 if run else 1.05)
			_legs_human(local, p, 1.3 if run else 1.0)
			_turn(local, "chest", _e(.08 if run else .02, .08 * sin(p)))
			offset.y = -.03 * absf(sin(p))
			flare = .5 if run else .2
		"Attack_A":
			var raise := ease(clampf(ct / .28, 0, 1), -2.0) * (1.0 - clampf((ct - .28) / .16, 0, 1))
			var cut := ease(clampf((ct - .28) / .16, 0, 1), -2.0) * (1.0 - clampf((ct - .6) / .4, 0, 1))
			_turn(local, "shoulder_r", _e(-1.8 * raise - .5 * cut, 0, .5 * raise - .9 * cut))
			_turn(local, "elbow_r", _e(-.7 * raise))
			_turn(local, "shoulder_l", _e(-.4 * cut, 0, -.2))
			_turn(local, "chest", _e(.12 * cut, .45 * raise - .6 * cut))
			_turn(local, "jaw", _e(.35 * cut))
			flare = .4 * cut
		"Cast":
			var k := ease(clampf(ct / .35, 0, 1), -2.0)
			for side in [["r", 1.0], ["l", -1.0]]:
				var n: String = side[0]
				var s: float = side[1]
				_turn(local, "shoulder_" + n, _e(-1.35 * k, 0, s * .2 * k))
				_turn(local, "elbow_" + n, _e(-.25 * k))
			_turn(local, "chest", _e(-.12 * k))
			_turn(local, "head", _e(-.15 * k))
			_turn(local, "jaw", _e(.3 * k))
			flare = .6 * k + .1 * sin(t * 9.0) * k
		"Death":
			var k := ease(clampf(ct / 1.3, 0, 1), -1.8)
			offset.y = -.85 * k
			_turn(local, "root", _e(-1.2 * k))
			for n in ["l", "r"]:
				_turn(local, "knee_" + n, _e(1.2 * k))
				_turn(local, "shoulder_" + n, _e(-.6 * k))
		_:
			_turn(local, "chest", _e(.015 * breath))
			for side in [["r", 1.0], ["l", -1.0]]:
				var n: String = side[0]
				var s: float = side[1]
				_turn(local, "shoulder_" + n, _e(-.05, 0, s * .06))
				_turn(local, "elbow_" + n, _e(-.35))
	# The cape lags and billows; it flares out behind with speed.
	_turn(local, "cape", _e(.15 * flare))
	for column in [["l", -1.0], ["m", 0.0], ["r", 1.0]]:
		var c: String = column[0]
		var x: float = column[1]
		for level in range(1, 4):
			_turn(local, "cape_%s%d" % [c, level], _e(.05 * sin(t * 1.6 - level * .7 + x) + flare * .22 * level, 0, .03 * sin(t * 1.2 + x * 2.0) + x * flare * .1))
	offset.y += .006 * breath
	return offset

func _hydra_pose(local: Dictionary, t: float, ct: float) -> Vector3:
	var offset := Vector3.ZERO
	var dying := clip == "Death"
	var death := ease(clampf(ct / 1.6, 0, 1), -1.6) if dying else 0.0
	if clip in ["Walk", "Run"]:
		var p := ct * TAU / (1.6 if clip == "Walk" else 1.0)
		var offsets := {"hip_l": 0.0, "shoulder_l": .25, "hip_r": .5, "shoulder_r": .75}
		for key in offsets:
			var lp: float = p + float(offsets[key]) * TAU
			var swing := sin(lp)
			var lift := maxf(0.0, cos(lp))
			var n: String = key.right(1)
			_turn(local, key, _e(-.3 * swing))
			_turn(local, ("knee_" if key.begins_with("hip") else "elbow_") + n, _e((-.35 if key.begins_with("hip") else .3) * lift))
		offset.y = -.05 * absf(sin(p * 2.0))
		_turn(local, "spine1", _e(0, .04 * sin(p)))
	for k in range(1, 5): _turn(local, "tail%d" % k, _e(.03, .12 * sin(t * .9 - k * .5) * (1.0 - death)))
	for k in range(HEADS):
		var phase := k * 1.37
		var rear := 0.0
		var lunge := 0.0
		if strikes.has(k):
			var s: float = t - float(strikes[k])
			rear = ease(clampf(s / .45, 0, 1), -2.0) * (1.0 - clampf((s - .45) / .12, 0, 1))
			lunge = ease(clampf((s - .45) / .14, 0, 1), -2.0) * (1.0 - clampf((s - .8) / .5, 0, 1))
			if s > 1.4: strikes.erase(k)
		if clip == "Cast":
			var c := ease(clampf(ct / .4, 0, 1), -2.0)
			rear = maxf(rear, .6 * c * (1.0 - clampf((ct - .6) / .3, 0, 1)))
			lunge = maxf(lunge, c * clampf((ct - .5) / .2, 0, 1) * (.7 if k == 2 else .4))
		for i in range(6):
			var sway := (1.0 - death) * (1.0 - lunge * .7)
			_turn(local, "n%d_%d" % [k, i], _e(.07 * sin(t * 1.1 + phase - i * .5) * sway - .16 * rear + .2 * lunge + .3 * death,
				.1 * sin(t * .8 + phase - i * .4) * sway))
		_turn(local, "head%d" % k, _e(.25 * rear - .3 * lunge + .4 * death))
		_turn(local, "jaw%d" % k, _e(.12 + .14 * maxf(0.0, sin(t * 1.7 + phase)) + .5 * maxf(rear, lunge) + .3 * death))
	if dying:
		offset.y = -.7 * death
		_turn(local, "root", _e(0, 0, .2 * death))
	else:
		offset.y += .02 * sin(t * 1.1)
	return offset

func _chimera_pose(local: Dictionary, t: float, ct: float) -> Vector3:
	var offset := Vector3.ZERO
	var breath := sin(t * 1.5)
	match clip:
		"Walk", "Run":
			var run := clip == "Run"
			var p := ct * TAU / (.5 if run else .95)
			var amp := 1.35 if run else 1.0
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
				else:
					_turn(local, key, _e(-.34 * swing * amp))
					_turn(local, "elbow_" + n, _e(.15 * lift))
					_turn(local, "wrist_" + n, _e(.9 * lift * amp))
			offset.y = -.04 * absf(sin(p * (1.0 if run else 2.0)))
			if run: _turn(local, "spine1", _e(.12 * sin(p)))
		"Attack_A":
			var crouch := clampf(ct / .3, 0, 1)
			var lunge := clampf((ct - .3) / .2, 0, 1)
			var settle := clampf((ct - .7) / .4, 0, 1)
			var down := ease(crouch, -2.0) * (1.0 - lunge)
			var out := ease(lunge, -2.0) * (1.0 - settle)
			offset = Vector3(0, -.12 * down + .2 * out, .4 * out)
			_turn(local, "root", _e(-.1 * down + .1 * out))
			_turn(local, "neck", _e(.25 * down - .2 * out))
			_turn(local, "jaw", _e(.7 * out + .2 * down))
			for n in ["l", "r"]:
				_turn(local, "hip_" + n, _e(.3 * down - .4 * out))
				_turn(local, "knee_" + n, _e(-.4 * down))
				_turn(local, "hock_" + n, _e(.6 * down))
				_turn(local, "shoulder_" + n, _e(-.8 * out))
				_turn(local, "wrist_" + n, _e(.6 * out))
		"Cast":
			var k := ease(clampf(ct / .3, 0, 1), -2.0)
			_turn(local, "neck", _e(.15 * k))
			_turn(local, "head", _e(-.2 * k))
			_turn(local, "jaw", _e(.75 * k))
			for n in ["l", "r"]: _turn(local, "shoulder_" + n, _e(.15 * k))
			offset.y = -.04 * k
		"Death":
			var k := ease(clampf(ct / 1.1, 0, 1), -1.8)
			offset.y = -.5 * k
			_turn(local, "root", _e(0, 0, 1.4 * k))
			_turn(local, "neck", _e(.3 * k))
			_turn(local, "goatneck", _e(.6 * k))
			for n in ["l", "r"]:
				_turn(local, "hip_" + n, _e(-.4 * k))
				_turn(local, "shoulder_" + n, _e(-.5 * k))
		_:
			offset.y = .008 * breath
			_turn(local, "spine1", _e(.01 * breath))
			_turn(local, "jaw", _e(.04 + .03 * maxf(0.0, sin(t * 2.0))))
	# The goat looks around on its own; the serpent sways, and lashes forward on a tail strike.
	_turn(local, "goatneck", _e(.12 * sin(t * .7), .35 * sin(t * .45)))
	_turn(local, "goathead", _e(-.1 * sin(t * .9), .2 * sin(t * .6 + 1.0)))
	_turn(local, "goatjaw", _e(.25 * pow(maxf(0.0, sin(t * .8)), 12.0)))
	var lash := 0.0
	if t - tail_at < 1.0:
		var s := t - tail_at
		lash = ease(clampf(s / .25, 0, 1), -2.0) * (1.0 - clampf((s - .4) / .5, 0, 1))
	for k in range(1, 6): _turn(local, "tail%d" % k, _e(.08 * sin(t * 1.6 - k * .6) + .28 * lash, .2 * sin(t * 1.2 - k * .7) * (1.0 - lash)))
	_turn(local, "snakehead", _e(-.2 * lash + .1 * sin(t * 2.3)))
	_turn(local, "snakejaw", _e(.1 + .5 * lash))
	return offset

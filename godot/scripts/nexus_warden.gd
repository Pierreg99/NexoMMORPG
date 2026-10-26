extends Node3D
## Procedural Nexus Warden: a towering knight in full plate that replaces the anchor guardians, the
## Nexus-Wächter boss and the rift guards. Parts are rigid meshes on a joint hierarchy, with no
## skinning because plate armor does not stretch. The armor pieces are:
## - a breastplate with a keel ridge and pectoral plates, waist lames and a gorget
## - layered pauldrons, rerebraces, couters, vambraces and gauntlets around a greatsword
## - tassets, cuisses, poleyns, greaves and sabatons
## - a great helm with a glowing T-visor and a crest (horns for the boss), and a cape
## All armor uses the engraved armor shader. Clips are procedural: Idle, Walk, Run, Attack_A (a
## two-handed overhead slam that lands .45 s in, matching the guardian telegraph), Hit and Death
## (kneel and slump). `game._play_animation` forwards clip names to `play_clip`; the helm turns
## toward the traveler. Faces +Z with the feet at y = 0, and stands about 2.7 m tall at scale 1.

const ArmorShader = preload("res://shaders/god_armor.gdshader")
const God = preload("res://scripts/hypergod_mesh.gd")
const DreadDragon = preload("res://scripts/dread_dragon.gd")

static var mesh_cache := {}
## Six armor designs. Each region's guardians wear one (REGION_STYLES); the boss keeps the horned knight.
## knight: great helm with T-visor, layered pauldrons, greatsword and cape
## templar: flat-topped great helm with a cross visor, round pauldron, white tabard, longsword and kite shield
## samurai: lacquered kabuto with crescent crest, menpo mask, o-sode plates, skirt lames and a katana
## gothic: fluted sallet with a spike, fluted spiked pauldrons, black cape and a halberd
## crystal: faceted crystal head and shoulder shards, orbiting crystals and a crystal warhammer
## infernal: horned skull helm, spiked pauldrons smouldering with embers and a greataxe
const STYLES := {
	"knight": {"metal": "#7d8691", "trim": "#a8874a", "engraving": .45, "roughness": .32},
	"templar": {"metal": "#c3c9d2", "trim": "#d6b25a", "engraving": .3, "roughness": .28, "cape": "#ece6d8", "cross": "#b3202a"},
	"samurai": {"metal": "#1d2633", "trim": "#c9a24e", "engraving": .2, "roughness": .22, "lacquer": "#8a1c22"},
	"gothic": {"metal": "#3a3f48", "trim": "#9aa1ab", "engraving": .7, "roughness": .3, "cape": "#17181d"},
	"crystal": {"metal": "#34405e", "trim": "#9fd8ff", "engraving": .2, "roughness": .2, "crystal": "#7fe9ff"},
	"infernal": {"metal": "#2e2522", "trim": "#b8743a", "engraving": .8, "roughness": .36, "cape": "#3a0d08"}}
const REGION_STYLES := ["knight", "gothic", "infernal", "samurai", "templar", "gothic", "samurai", "templar", "crystal", "crystal", "infernal", "knight"]
var style := "knight"
var orbit: Node3D

var joints := {}
var clip := "Idle"
var clip_start := 0.0
var hit_at := -10.0
var time := 0.0
var frozen := false
var look := Vector2.ZERO
var look_time := 0.0
var visor: StandardMaterial3D
var glow_energy := 3.0

# ---------------------------------------------------------------- meshes (shared per kind)

static func _shell(radius: float, depth: float, polar_max: float, sides: int) -> ArrayMesh:
	var m := God.Mesher.new()
	God._vloft(m, God._steps(0.0, 1.0, .125), func(f: float, a: float) -> Vector3:
		var polar := lerpf(polar_max, .02, f)
		return Vector3(-sin(a) * radius * sin(polar), radius * depth * cos(polar), cos(a) * radius * sin(polar)), sides, 2.0, 2.0)
	return m.commit()

static func _limb(length: float, top: Vector2, bottom: Vector2, ridge: float, sides: int) -> ArrayMesh:
	var m := God.Mesher.new()
	var rings := God._vloft(m, God._steps(-length, 0.0, length / 8.0), func(y: float, a: float) -> Vector3:
		var f := -y / length
		var r := top.lerp(bottom, f)
		var front := maxf(cos(a), 0.0)
		# A raised keel down the front of the plate and a slight flare at both ends.
		var keel := ridge * pow(front, 12.0)
		var flare := 1.0 + .08 * (pow(1.0 - f, 8.0) + pow(f, 8.0))
		return Vector3(-sin(a) * r.x * flare, y, cos(a) * (r.y * flare + keel)), sides, 2.0, 3.0)
	m.cap(rings[0], Vector3(0, -length, 0), true)
	m.cap(rings[-1], Vector3.ZERO, false)
	return m.commit()

static func _torso() -> ArrayMesh:
	var m := God.Mesher.new()
	var table := [[0.0, .3, .22], [.15, .33, .24], [.35, .4, .28], [.55, .47, .31], [.7, .46, .27], [.8, .3, .2], [.86, .14, .12]]
	var rings := God._vloft(m, God._steps(0.0, .86, .04), func(y: float, a: float) -> Vector3:
		var w := God._lerp_table(table, y, 1)
		var d := God._lerp_table(table, y, 2)
		var x := -sin(a) * w
		var front := maxf(cos(a), 0.0)
		var z := cos(a) * d
		# A keel ridge down the breastplate, pectoral plates and a channel along the back.
		var keel := .035 * God._gauss(x, .05) * smoothstep(.25, .45, y)
		var pec := .03 * God._gauss(absf(x) - .2, .1) * God._gauss(y - .56, .12)
		z += (keel + pec) * pow(front, 1.5)
		z -= .02 * God._gauss(x, .05) * maxf(-cos(a), 0.0)
		return Vector3(x, y, z), 32, 3.0, 2.5)
	m.cap(rings[0], Vector3.ZERO, true)
	m.cap(rings[-1], Vector3(0, .86, 0), false)
	return m.commit()

static func _helm(boss: bool) -> ArrayMesh:
	var m := God.Mesher.new()
	var table := [[0.0, .12, .13], [.08, .15, .17], [.2, .16, .19], [.3, .155, .18], [.38, .12, .14], [.42, .05, .06], [.435, .005, .005]]
	var rings := God._vloft(m, God._steps(0.0, .435, .02), func(y: float, a: float) -> Vector3:
		var w := God._lerp_table(table, y, 1)
		var d := God._lerp_table(table, y, 2)
		var front := maxf(cos(a), 0.0)
		var x := -sin(a) * w
		# A flat face plate with a ridge down the middle and a crest along the top.
		var z := cos(a) * d * (1.0 - .18 * pow(front, 3.0)) + .03 * God._gauss(x, .03) * pow(front, 4.0) * smoothstep(.04, .12, y)
		var crest := (.05 if not boss else .02) * God._gauss(x, .02) * smoothstep(.3, .42, y)
		return Vector3(x, y + crest, z), 32, 2.0, 3.0)
	m.cap(rings[0], Vector3.ZERO, true)
	if boss:
		# Ram horns curling back from the temples.
		for s in [-1.0, 1.0]:
			var points: Array = []
			var sizes: Array = []
			for k in range(14):
				var f := k / 13.0
				var a := f * 4.2
				points.append(Vector3(s * (.15 + f * .12 + sin(a) * .1), .3 + cos(a) * .12 + f * .05, -.02 - sin(a * .5) * .14 + f * .05))
				sizes.append(Vector2.ONE * .055 * (1.0 - f * .85))
			God._tube(m, points, sizes, 8, Vector3.FORWARD)
	else:
		# A tall crest fin from brow to nape.
		God._spike(m, Vector3(0, .42, .1), Vector3(0, .58, -.02), Vector3(0, .5, -.2), .1, 4, Vector2(.12, 1.0))
	return m.commit()

static func _gauntlet(s: float) -> ArrayMesh:
	var m := God.Mesher.new()
	var palm: Array = [Vector3(0, 0, 0), Vector3(0, -.08, .01), Vector3(0, -.15, .02)]
	God._tube(m, palm, [Vector2(.06, .045), Vector2(.075, .045), Vector2(.07, .04)], 10, Vector3.FORWARD)
	# Fingers curled into a fist around the grip, and the thumb over them.
	for f in range(4):
		var x := lerpf(-.045, .045, f / 3.0) * s
		var points: Array = [Vector3(x, -.15, .03), Vector3(x, -.2, .06), Vector3(x, -.19, .1), Vector3(x, -.14, .1)]
		God._tube(m, points, [Vector2(.02, .02), Vector2(.019, .019), Vector2(.017, .017), Vector2(.014, .014)], 6, Vector3.RIGHT)
	God._tube(m, [Vector3(.06 * s, -.06, .03), Vector3(.06 * s, -.13, .08), Vector3(.03 * s, -.16, .1)], [Vector2(.024, .024), Vector2(.02, .02), Vector2(.016, .016)], 6, Vector3.FORWARD)
	return m.commit()

static func _sword(boss: bool) -> Dictionary:
	var length := 1.55 if boss else 1.35
	var width := .11 if boss else .085
	var blade := God.Mesher.new()
	# A diamond-section blade with a fuller, tapering to the point (built along +Y).
	var rings: Array = []
	for k in range(13):
		var f := k / 12.0
		var y := .17 + f * length
		var half := width * (1.0 - pow(f, 2.2) * .92)
		var thick := .016 * (1.0 - f * .6)
		var ring := PackedInt32Array()
		var profile := [Vector2(0, thick), Vector2(-half * .55, thick * .55), Vector2(-half, 0), Vector2(-half * .55, -thick * .55), Vector2(0, -thick),
			Vector2(half * .55, -thick * .55), Vector2(half, 0), Vector2(half * .55, thick * .55), Vector2(0, thick)]
		for j in range(profile.size()):
			var p: Vector2 = profile[j]
			# The fuller: a shallow groove along the middle of each face.
			if j == 0 or j == 4 or j == 8: p.y *= .45
			ring.append(blade.add(Vector3(p.x, y, p.y), Vector2(float(j) / 8.0, f * 6.0)))
		rings.append(ring)
	for k in range(rings.size() - 1): blade.stitch(rings[k], rings[k + 1])
	var tip := blade.add(Vector3(0, .17 + length + .08, 0), Vector2(.5, 6.0))
	for j in range(8): blade.tri(rings[-1][j], tip, rings[-1][j + 1])
	var hilt := God.Mesher.new()
	God._tube(hilt, [Vector3(-.21 if boss else -.18, .15, 0), Vector3(0, .17, 0), Vector3(.21 if boss else .18, .15, 0)], [Vector2(.025, .02), Vector2(.03, .025), Vector2(.025, .02)], 8, Vector3.FORWARD)
	God._tube(hilt, [Vector3(0, -.16, 0), Vector3(0, .15, 0)], [Vector2(.022, .022), Vector2(.024, .024)], 8, Vector3.FORWARD)
	var pommel := SphereMesh.new()
	pommel.radius = .04
	pommel.height = .08
	var rune := God.Mesher.new()
	God._tube(rune, [Vector3(0, .25, 0), Vector3(0, .17 + length * .8, 0)], [Vector2(.008, .018), Vector2(.004, .01)], 4, Vector3.FORWARD)
	return {"blade": blade.commit(), "hilt": hilt.commit(), "pommel": pommel, "rune": rune.commit()}

static func _cape() -> ArrayMesh:
	var m := God.Mesher.new()
	var rows := 12
	var cols := 10
	var grid: Array = []
	for i in range(rows + 1):
		var v := float(i) / rows
		var row := PackedInt32Array()
		for j in range(cols + 1):
			var u := float(j) / cols
			var half := lerpf(.38, .62, pow(v, .8))
			var z := -.24 - .25 * pow(v, 1.3) - .06 * (1.0 - pow(2.0 * u - 1.0, 2.0)) * v + .04 * sin(u * TAU * 2.5 + v * 2.0) * v
			row.append(m.add(Vector3(lerpf(-half, half, u), lerpf(.8, -1.15, v), z), Vector2(u, v)))
		grid.append(row)
	for i in range(rows):
		for j in range(cols):
			m.tri(grid[i][j], grid[i][j + 1], grid[i + 1][j])
			m.tri(grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j])
	return m.commit()

# ---------------------------------------------------------------- style parts

## Flat-topped great helm of the templar (cross visor added as parts).
static func _helm_templar() -> ArrayMesh:
	var m := God.Mesher.new()
	var table := [[0.0, .13, .14], [.1, .16, .17], [.3, .165, .175], [.4, .16, .17], [.42, .155, .165]]
	var rings := God._vloft(m, God._steps(0.0, .42, .03), func(y: float, a: float) -> Vector3:
		var w := God._lerp_table(table, y, 1)
		var d := God._lerp_table(table, y, 2)
		var front := maxf(cos(a), 0.0)
		# A vertical ridge down the face and breaths holes as small dents.
		return Vector3(-sin(a) * w, y, cos(a) * d + .012 * God._gauss(sin(a) * w, .02) * pow(front, 6.0)), 28, 2.0, 3.0)
	m.cap(rings[0], Vector3.ZERO, true)
	m.cap(rings[-1], Vector3(0, .42, 0), false)
	return m.commit()

## Kabuto bowl with a flared neck guard (the menpo mask and crest are separate parts).
static func _helm_samurai() -> ArrayMesh:
	var m := God.Mesher.new()
	var rings := God._vloft(m, God._steps(0.0, 1.0, .08), func(f: float, a: float) -> Vector3:
		var polar := lerpf(1.62, .03, f)
		# Ridged bowl: vertical plates show as soft ribs.
		var rib := 1.0 + .03 * pow(absf(cos(a * 12.0)), 6.0)
		return Vector3(-sin(a) * .17 * sin(polar) * rib, .2 + .2 * cos(polar), cos(a) * .18 * sin(polar) * rib), 36, 2.0, 2.0)
	m.cap(rings[-1], Vector3(0, .4, 0), false)
	# Shikoro: three flaring lames around the back and sides of the neck.
	for k in range(3):
		var lame := God._vloft(m, [.0, 1.0], func(f: float, a: float) -> Vector3:
			var spread := (a - PI) * .78 + PI
			var r := .19 + k * .035 + f * .06
			return Vector3(-sin(spread) * r, .2 - k * .06 - f * .06, cos(spread) * r * .95), 20, 2.0, 2.0)
		m.stitch(lame[1], lame[0])
	return m.commit()

## Sallet: a rounded skull that sweeps into a long tail over the nape, with a narrow eye slit and a spike.
static func _helm_gothic() -> ArrayMesh:
	var m := God.Mesher.new()
	var rings := God._vloft(m, God._steps(0.0, 1.0, .07), func(f: float, a: float) -> Vector3:
		var polar := lerpf(1.7, .03, f)
		var back := maxf(-cos(a), 0.0)
		var tail := pow(back, 2.0) * smoothstep(.45, 0.0, f) * .14
		var flute := 1.0 + .04 * pow(absf(sin(a * 7.0)), 8.0)
		return Vector3(-sin(a) * .165 * sin(polar) * flute, .16 + .27 * cos(polar) - tail * .4, cos(a) * .18 * sin(polar) * flute - tail), 32, 2.0, 2.0)
	m.cap(rings[-1], Vector3(0, .43, 0), false)
	God._spike(m, Vector3(0, .42, 0), Vector3(0, .5, -.01), Vector3(0, .62, -.04), .03, 6)
	return m.commit()

## Faceted crystal head: a six-sided gem shell with a crown of shards.
static func _helm_crystal() -> ArrayMesh:
	var m := God.Mesher.new()
	var table := [[0.0, .1, .1], [.12, .16, .17], [.3, .15, .16], [.42, .06, .07], [.47, .005, .005]]
	var rings := God._vloft(m, God._steps(0.0, .47, .06), func(y: float, a: float) -> Vector3:
		return Vector3(-sin(a) * God._lerp_table(table, y, 1), y, cos(a) * God._lerp_table(table, y, 2)), 6, 1.0, 2.0)
	m.cap(rings[0], Vector3.ZERO, true)
	for k in range(5):
		var a := (k - 2) * .45
		var base := Vector3(sin(a) * .1, .36, -cos(a) * .04)
		God._spike(m, base, base + Vector3(sin(a) * .06, .14, -.03), base + Vector3(sin(a) * .12, .3 - absf(k - 2) * .05, -.06), .045, 4)
	return m.commit()

## Horned skull helm: the knight's helm with great curling horns and jaw spikes.
static func _helm_infernal() -> ArrayMesh:
	var m := God.Mesher.new()
	var table := [[0.0, .13, .15], [.1, .16, .18], [.25, .165, .19], [.36, .13, .15], [.42, .05, .06], [.435, .005, .005]]
	var rings := God._vloft(m, God._steps(0.0, .435, .025), func(y: float, a: float) -> Vector3:
		var front := maxf(cos(a), 0.0)
		var x := -sin(a) * God._lerp_table(table, y, 1)
		var z := cos(a) * God._lerp_table(table, y, 2) * (1.0 - .2 * pow(front, 3.0)) + .03 * God._gauss(x, .03) * pow(front, 4.0)
		return Vector3(x, y, z), 30, 2.0, 3.0)
	m.cap(rings[0], Vector3.ZERO, true)
	for s in [-1.0, 1.0]:
		var points: Array = []
		var sizes: Array = []
		for k in range(12):
			var f := k / 11.0
			points.append(Vector3(s * (.14 + f * .32), .32 + sin(f * 2.4) * .26, -.02 - f * .12))
			sizes.append(Vector2.ONE * .06 * (1.0 - f * .9))
		God._tube(m, points, sizes, 8, Vector3.FORWARD)
		God._spike(m, Vector3(s * .1, .03, .1), Vector3(s * .14, -.05, .14), Vector3(s * .15, -.12, .12), .025, 5)
	return m.commit()

static func _katana() -> Dictionary:
	var blade := God.Mesher.new()
	var rings: Array = []
	for k in range(13):
		var f := k / 12.0
		var y := .2 + f * 1.15
		var curve := f * f * .1
		var half := .028 * (1.0 - pow(f, 3.0) * .7)
		var ring := PackedInt32Array()
		# Single edge forward (+Z), thick spine behind.
		for p in [Vector2(0, -half), Vector2(-.008, -half * .5), Vector2(-.006, half * .6), Vector2(0, half * 1.05), Vector2(.006, half * .6), Vector2(.008, -half * .5), Vector2(0, -half)]:
			ring.append(blade.add(Vector3(p.x, y, p.y - curve), Vector2(float(ring.size()) / 6.0, f * 6.0)))
		rings.append(ring)
	for k in range(rings.size() - 1): blade.stitch(rings[k], rings[k + 1])
	var tip := blade.add(Vector3(0, 1.4, -.1), Vector2(.5, 6.0))
	for j in range(6): blade.tri(rings[-1][j], tip, rings[-1][j + 1])
	var hilt := God.Mesher.new()
	God._tube(hilt, [Vector3(0, -.32, 0), Vector3(0, .15, 0)], [Vector2(.022, .026), Vector2(.022, .026)], 8, Vector3.FORWARD)
	God._tube(hilt, [Vector3(0, .15, 0), Vector3(0, .19, 0)], [Vector2(.07, .06), Vector2(.07, .06)], 12, Vector3.FORWARD)
	return {"blade": blade.commit(), "hilt": hilt.commit()}

## Pole weapons along +Y from the grip: a halberd, a crystal warhammer or a greataxe.
static func _polearm(kind: String) -> Dictionary:
	var shaft := God.Mesher.new()
	var length := 1.9 if kind == "halberd" else 1.25
	God._tube(shaft, [Vector3(0, -.55, 0), Vector3(0, length - .55, 0)], [Vector2(.025, .025), Vector2(.022, .022)], 8, Vector3.FORWARD)
	var head := God.Mesher.new()
	var top := length - .55
	match kind:
		"halberd":
			# Axe blade forward, a hook behind and a long spike on top.
			for side in [0, 1]:
				var face := God._vloft(head, [top - .32, top - .05], func(y: float, a: float) -> Vector3:
					var f := (y - top + .32) / .27
					var reach := .24 * sin(f * PI) + .04
					return Vector3((-.008 if side == 0 else .008) * cos(a), y + (f - .5) * .06 * absf(sin(a)), .02 + reach * (.5 + .5 * sin(a))), 8, 1.0, 1.0)
			God._spike(head, Vector3(0, top - .2, -.02), Vector3(0, top - .2, -.12), Vector3(0, top - .28, -.2), .03, 5)
			God._spike(head, Vector3(0, top - .05, 0), Vector3(0, top + .15, 0), Vector3(0, top + .35, 0), .03, 6)
		"hammer":
			# A metal socket holds the two crystal heads.
			God._tube(head, [Vector3(0, top - .14, 0), Vector3(0, top + .04, 0)], [Vector2(.06, .06), Vector2(.06, .06)], 8, Vector3.FORWARD)
			var crystal := God.Mesher.new()
			God._spike(crystal, Vector3(0, top - .05, 0), Vector3(0, top - .05, .14), Vector3(0, top - .05, .3), .11, 4)
			God._spike(crystal, Vector3(0, top - .05, 0), Vector3(0, top - .05, -.1), Vector3(0, top - .05, -.22), .1, 4)
			return {"shaft": shaft.commit(), "head": head.commit(), "crystal": crystal.commit()}
		_:
			# Greataxe: a broad crescent forward and a smaller one behind.
			for spec in [[.36, .02, 1.0], [.2, -.02, -.7]]:
				God._vloft(head, God._steps(top - .45, top - .02, .05), func(y: float, a: float) -> Vector3:
					var f := (y - top + .45) / .43
					var reach := float(spec[0]) * pow(sin(f * PI), .7)
					return Vector3(-.01 * cos(a), y, float(spec[1]) + float(spec[2]) * reach * (.5 + .5 * sin(a))), 6, 1.0, 1.0)
	return {"shaft": shaft.commit(), "head": head.commit()}

## Kite shield, a flat extruded outline worn on the left forearm.
static func _kite() -> ArrayMesh:
	var m := God.Mesher.new()
	var outline: Array = []
	for k in range(20):
		var a := k / 19.0 * PI
		outline.append(Vector2(cos(a) * .24, .12 + sin(a) * .1))
	outline.append(Vector2(-.24, .1))
	outline.append(Vector2(0, -.55))
	outline.append(Vector2(.24, .1))
	for side in [.025, -.025]:
		var center := m.add(Vector3(0, -.05, side), Vector2(.5, .5))
		var ring := PackedInt32Array()
		for p in outline: ring.append(m.add(Vector3(p.x, p.y, side + (.02 if side > 0 else -.0) * (1.0 - absf(p.x) / .24)), Vector2(p.x + .5, p.y + .5)))
		ring.append(ring[0])
		for j in range(ring.size() - 1):
			if side > 0: m.tri(center, ring[j], ring[j + 1])
			else: m.tri(center, ring[j + 1], ring[j])
	return m.commit()

static func _meshes(boss: bool, quality: int) -> Dictionary:
	var key := "%s:%d" % ["boss" if boss else "guard", 1 if quality > 0 else 0]
	if mesh_cache.has(key): return mesh_cache[key]
	var sides := 20 if quality > 0 else 12
	var meshes := {
		"torso": _torso(), "helm": _helm(boss), "cape": _cape(), "sword": _sword(boss),
		"pelvis": _limb(.22, Vector2(.34, .26), Vector2(.31, .23), .0, sides),
		"rerebrace": _limb(.38, Vector2(.11, .1), Vector2(.09, .085), .015, sides),
		"vambrace": _limb(.36, Vector2(.09, .085), Vector2(.075, .07), .015, sides),
		"cuisse": _limb(.56, Vector2(.15, .15), Vector2(.115, .11), .025, sides),
		"greave": _limb(.53, Vector2(.105, .11), Vector2(.075, .08), .03, sides),
		"pauldron": _shell(.24, .75, 1.25, sides), "cop": _shell(.1, .9, 1.4, sides), "tasset": _shell(.24, .25, .95, sides),
		"gauntlet_l": _gauntlet(-1.0), "gauntlet_r": _gauntlet(1.0)}
	var foot := God.Mesher.new()
	var rings := God._vloft(foot, God._steps(-.08, .26, .03), func(z: float, a: float) -> Vector3:
		var f := (z + .08) / .34
		var w := lerpf(.07, .045, f) * (1.0 - pow(f, 6.0) * .8)
		var h := lerpf(.1, .035, f)
		# Theta runs from the top toward +X so the shell faces outward along +Z.
		return Vector3(sin(a) * w, maxf(cos(a), -.2) * h + .03, z), sides, 2.0, 3.0)
	foot.cap(rings[0], Vector3(0, .04, -.08), true)
	meshes["sabaton"] = foot.commit()
	mesh_cache[key] = meshes
	return meshes

# ---------------------------------------------------------------- assembly

func _joint(name: String, parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = name
	node.position = at
	parent.add_child(node)
	joints[name] = node
	return node

func _part(parent: Node3D, mesh: Mesh, material: Material, at: Vector3 = Vector3.ZERO, rotation: Vector3 = Vector3.ZERO, scale: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.rotation = rotation
	node.scale = scale
	parent.add_child(node)
	return node

static func _armor(metal: Color, inlay: Color, glow: Color, engraving: float, roughness: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = ArmorShader
	material.set_shader_parameter("metal_color", metal)
	material.set_shader_parameter("inlay_color", inlay)
	material.set_shader_parameter("glow_color", glow)
	material.set_shader_parameter("engraving", engraving)
	material.set_shader_parameter("roughness", roughness)
	material.set_shader_parameter("plate_normal", God._tex("metal_plate-nor_gl.jpg"))
	material.set_shader_parameter("plate_rough", God._tex("metal_plate-rough.jpg"))
	return material

static func _style_meshes(kind: String) -> Dictionary:
	var key := "style:" + kind
	if mesh_cache.has(key): return mesh_cache[key]
	var meshes := {}
	match kind:
		"templar": meshes = {"helm": _helm_templar(), "shield": _kite()}
		"samurai": meshes = {"helm": _helm_samurai(), "katana": _katana()}
		"gothic": meshes = {"helm": _helm_gothic(), "pole": _polearm("halberd")}
		"crystal": meshes = {"helm": _helm_crystal(), "pole": _polearm("hammer")}
		"infernal": meshes = {"helm": _helm_infernal(), "pole": _polearm("axe")}
	mesh_cache[key] = meshes
	return meshes

func _box(parent: Node3D, material: Material, at: Vector3, size: Vector3, rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := _part(parent, BoxMesh.new(), material, at, rotation, size)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if material == visor else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return node

## `look`: boss (bool), style (STYLES key), accent (Color glow), metal, trim and cape (Colors), engraving (0..1).
func setup(spec: Dictionary, quality: int) -> void:
	var boss: bool = spec.get("boss", false)
	style = "knight" if boss else str(spec.get("style", "knight"))
	if not STYLES.has(style): style = "knight"
	var look: Dictionary = STYLES[style]
	name = "NexusWarden" if boss else "AnchorWarden"
	set_meta("procedural_actor", true)
	set_meta("warden_style", style)
	var accent: Color = spec.get("accent", Color("#ff3a4a"))
	var metal: Color = spec.get("metal", Color("#2b2c33") if boss else Color(str(look.metal)))
	var trim: Color = spec.get("trim", Color("#c9a24e") if boss else Color(str(look.trim)))
	var armor := _armor(metal, trim, accent, float(spec.get("engraving", 1.0 if boss else float(look.engraving))), .26 if boss else float(look.roughness))
	if style in ["crystal", "infernal"]: armor.set_shader_parameter("glow", .9)
	var parts := _style_meshes(style)
	var plain := _armor(metal.darkened(.15), trim, accent, 0.0, .38)
	var gold := God._gold(trim)
	var leather := God._skin(Color("#3a2618"))
	visor = God._emissive(accent, glow_energy)
	var meshes := _meshes(boss, quality)
	var hips := _joint("hips", self, Vector3(0, 1.25, 0))
	_part(hips, meshes.pelvis, plain, Vector3(0, .1, 0))
	for k in range(2):
		var band := TorusMesh.new()
		band.inner_radius = .3 + k * .015
		band.outer_radius = .35 + k * .015
		_part(hips, band, gold if k == 1 else armor, Vector3(0, .08 + k * .08, 0), Vector3.ZERO, Vector3(1, .7, .74))
	var spine := _joint("spine", hips, Vector3(0, .14, 0))
	_part(spine, meshes.torso, armor)
	for k in range(2):
		var lame := TorusMesh.new()
		lame.inner_radius = .29
		lame.outer_radius = .345
		_part(spine, lame, plain, Vector3(0, .03 + k * .09, 0), Vector3.ZERO, Vector3(1, .6, .76))
	var gorget := CylinderMesh.new()
	gorget.top_radius = .13
	gorget.bottom_radius = .2
	gorget.height = .16
	_part(spine, gorget, armor, Vector3(0, .88, 0))
	var neck := _joint("neck", spine, Vector3(0, .93, 0))
	var crystal_glow := God._emissive(Color(str(look.get("crystal", "#7fe9ff"))), 1.6)
	match style:
		"templar":
			# Flat-topped helm with a cross-shaped visor and a gilded brow band.
			_part(neck, parts.helm, armor)
			_box(neck, visor, Vector3(0, .24, .172), Vector3(.22, .024, .02))
			_box(neck, visor, Vector3(0, .17, .18), Vector3(.024, .16, .02))
			_part(neck, TorusMesh.new(), gold, Vector3(0, .33, 0), Vector3.ZERO, Vector3(.33, .25, .35))
		"samurai":
			# Kabuto, a lacquered menpo with glowing eyes and a golden crescent crest.
			_part(neck, parts.helm, armor)
			var lacquer := God._skin(Color(str(look.lacquer)))
			_part(neck, _shell(.12, .7, 1.2, 14), lacquer, Vector3(0, .12, .1), Vector3(-1.55, 0, 0), Vector3(1.1, 1, .9))
			for s in [-1.0, 1.0]:
				_box(neck, visor, Vector3(s * .055, .23, .165), Vector3(.05, .016, .02), Vector3(0, 0, s * .2))
				var crest := God.Mesher.new()
				God._spike(crest, Vector3(s * .02, .36, .15), Vector3(s * .16, .46, .2), Vector3(s * .24, .64, .16), .028, 5, Vector2(1.0, .4))
				_part(neck, crest.commit(), gold)
		"gothic":
			_part(neck, parts.helm, armor)
			_box(neck, visor, Vector3(0, .25, .17), Vector3(.24, .014, .02))
		"crystal":
			_part(neck, parts.helm, crystal_glow)
			_box(neck, visor, Vector3(0, .24, .16), Vector3(.16, .03, .03))
		"infernal":
			_part(neck, parts.helm, armor)
			for s in [-1.0, 1.0]: _box(neck, visor, Vector3(s * .06, .23, .175), Vector3(.05, .025, .02), Vector3(0, 0, -s * .3))
			_box(neck, visor, Vector3(0, .12, .18), Vector3(.1, .014, .02))
		_:
			_part(neck, meshes.helm, armor)
			# T-visor: a horizontal eye slit and a vertical breath slit, glowing from within.
			_box(neck, visor, Vector3(0, .22, .175), Vector3(.2, .022, .02))
			_box(neck, visor, Vector3(0, .15, .182), Vector3(.02, .12, .02))
	# Capes for knights, templars, gothic and infernal wardens; templars add a tabard, samurai skirt lames.
	if style in ["knight", "templar", "gothic", "infernal"]:
		var cape_color: Color = spec.get("cape", Color("#4a0d14") if boss else (Color(str(look.cape)) if look.has("cape") else accent.darkened(.6)))
		_part(spine, meshes.cape, God._cloth(cape_color, trim, .6))
	if style == "templar":
		var cloth := God._cloth(Color(str(look.cape)), trim, .2)
		var cross := God._emissive(Color(str(look.cross)), .4)
		_part(hips, BoxMesh.new(), cloth, Vector3(0, -.2, .27), Vector3(.12, 0, 0), Vector3(.36, .62, .02))
		_box(hips, cross, Vector3(0, -.12, .31), Vector3(.06, .34, .02), Vector3(.12, 0, 0))
		_box(hips, cross, Vector3(0, -.03, .3), Vector3(.24, .06, .02), Vector3(.12, 0, 0))
		_box(spine, cross, Vector3(0, .5, .33), Vector3(.07, .3, .02))
		_box(spine, cross, Vector3(0, .55, .33), Vector3(.24, .07, .02))
	if style == "samurai":
		var lacquer_skirt := God._skin(Color(str(look.lacquer)))
		for k in range(5):
			var a := (k - 2) * .62
			_box(hips, lacquer_skirt if k % 2 == 0 else plain, Vector3(sin(a) * .3, -.12, cos(a) * .27), Vector3(.2, .34, .03), Vector3(-.15, a, 0))
	if style == "crystal":
		# Three shards orbit the warden.
		orbit = Node3D.new()
		orbit.position = Vector3(0, 1.0, 0)
		spine.add_child(orbit)
		for k in range(3):
			var shard := God.Mesher.new()
			God._spike(shard, Vector3(0, -.15, 0), Vector3(0, .05, 0), Vector3(0, .3, 0), .07, 4)
			var a := TAU * k / 3.0
			_part(orbit, shard.commit(), crystal_glow, Vector3(sin(a) * .75, sin(a * 2.0) * .15, cos(a) * .75))
	if style == "infernal" and quality > 0:
		var embers := CPUParticles3D.new()
		embers.amount = 18
		embers.lifetime = 1.6
		embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		embers.emission_sphere_radius = .45
		embers.direction = Vector3.UP
		embers.spread = 25
		embers.initial_velocity_min = .3
		embers.initial_velocity_max = .9
		embers.gravity = Vector3(0, .6, 0)
		embers.color = Color("#ff7a2a")
		var dot := QuadMesh.new()
		dot.size = Vector2(.05, .05)
		var ember_material := StandardMaterial3D.new()
		ember_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ember_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		ember_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		ember_material.albedo_color = Color("#ff7a2a")
		embers.mesh = dot
		embers.material_override = ember_material
		embers.position = Vector3(0, .7, 0)
		spine.add_child(embers)
	for s in [-1.0, 1.0]:
		var side := "r" if s > 0 else "l"
		# Pauldron: four lames stepping down the shoulder, with spikes on the boss; other styles differ below.
		for k in range({"templar": 1, "samurai": 0, "crystal": 1}.get(style, 4)):
			var lame := _part(spine, meshes.pauldron, armor if k == 0 else plain, Vector3(s * (.42 + k * .035), .74 - k * .085, 0),
				Vector3(0, 0, -s * (.35 + k * .2)), Vector3.ONE * (1.0 - k * .1))
			if k == 0:
				var rim := TorusMesh.new()
				rim.inner_radius = .21
				rim.outer_radius = .24
				_part(lame, rim, gold, Vector3(0, .02, 0), Vector3.ZERO, Vector3(1, .4, 1))
		if style == "samurai":
			# O-sode: broad lacquered plates hanging from the shoulder, laced in gold.
			var lacquer_plate := God._skin(Color(str(look.lacquer)))
			for k in range(4):
				_box(spine, lacquer_plate if k % 2 == 0 else plain, Vector3(s * (.5 + k * .012), .74 - k * .07, 0), Vector3(.05, .07, .28), Vector3(0, 0, -s * .22))
				_box(spine, gold, Vector3(s * (.53 + k * .012), .74 - k * .07, 0), Vector3(.012, .012, .29), Vector3(0, 0, -s * .22))
		if style == "crystal":
			for k in range(3):
				var shard := God.Mesher.new()
				var base := Vector3(s * (.4 + k * .05), .78 - k * .05, -.05 + k * .05)
				God._spike(shard, base, base + Vector3(s * .1, .12, 0), base + Vector3(s * .2, .3 - k * .06, -.04), .06, 4)
				_part(spine, shard.commit(), crystal_glow)
		if style in ["gothic", "infernal"]:
			var barbs := God.Mesher.new()
			for k in range(2 if style == "gothic" else 3):
				var base := Vector3(s * (.4 + k * .07), .88 - k * .05, -.04 + k * .04)
				var length := .18 if style == "gothic" else .3
				God._spike(barbs, base, base + Vector3(s * .05, length * .5, -.02), base + Vector3(s * .12, length, -.08), .04, 6)
			_part(spine, barbs.commit(), armor if style == "gothic" else gold)
		if boss:
			var spikes := God.Mesher.new()
			for k in range(3):
				var base := Vector3(s * (.36 + k * .08), .9 - k * .04, -.06 + k * .03)
				God._spike(spikes, base, base + Vector3(s * .04, .14, -.03), base + Vector3(s * .08, .26, -.08), .045, 6)
			_part(spine, spikes.commit(), gold)
		var shoulder := _joint("shoulder_" + side, spine, Vector3(s * .47, .64, 0))
		_part(shoulder, meshes.rerebrace, plain)
		var elbow := _joint("elbow_" + side, shoulder, Vector3(0, -.4, 0))
		_part(elbow, meshes.cop, armor, Vector3(0, 0, -.03), Vector3(-1.5, 0, 0))
		_part(elbow, meshes.vambrace, armor)
		var wrist := _joint("wrist_" + side, elbow, Vector3(0, -.38, 0))
		_part(wrist, meshes["gauntlet_" + side], plain)
		var cuff := TorusMesh.new()
		cuff.inner_radius = .075
		cuff.outer_radius = .1
		_part(wrist, cuff, gold, Vector3(0, .01, 0))
		if s > 0:
			# The weapon sits in the right fist, blade forward: greatsword, longsword, katana or a pole weapon.
			var grip := _joint("weapon", wrist, Vector3(0, -.17, .07))
			grip.rotation.x = PI / 2
			var steel := _armor(Color("#b9c2cc"), trim, accent, 0.0, .15)
			match style:
				"samurai":
					_part(grip, parts.katana.blade, steel)
					_part(grip, parts.katana.hilt, gold)
				"gothic", "infernal", "crystal":
					_part(grip, parts.pole.shaft, God._skin(Color("#2a1d14")) if style != "crystal" else plain)
					_part(grip, parts.pole.head, armor if style != "infernal" else _armor(Color("#3a2a24"), trim, accent, .4, .3))
					if parts.pole.has("crystal"): _part(grip, parts.pole.crystal, crystal_glow)
				_:
					var sword: Dictionary = meshes.sword
					_part(grip, sword.blade, steel, Vector3.ZERO, Vector3.ZERO, Vector3(.85, .85, .85) if style == "templar" else Vector3.ONE)
					_part(grip, sword.hilt, gold)
					_part(grip, sword.pommel, gold, Vector3(0, -.18, 0))
					_part(grip, sword.rune, visor).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif style == "templar":
			# The kite shield rides the left forearm, its cross facing out.
			var shield := _part(elbow, parts.shield, armor, Vector3(-.09, -.22, .06), Vector3(0, -1.35, 0))
			_box(shield, God._emissive(Color(str(look.cross)), .5), Vector3(0, -.1, .05), Vector3(.05, .5, .01))
			_box(shield, God._emissive(Color(str(look.cross)), .5), Vector3(0, .02, .05), Vector3(.32, .05, .01))
		var hip := _joint("hip_" + side, hips, Vector3(s * .15, -.04, 0))
		_part(hip, meshes.cuisse, plain)
		# Tassets hang from the waist over the thigh and swing with it.
		_part(hip, meshes.tasset, armor, Vector3(s * .05, .1, .1), Vector3(-.25, 0, s * .1), Vector3(.8, 1.6, .7))
		var knee := _joint("knee_" + side, hip, Vector3(0, -.58, 0))
		_part(knee, meshes.cop, armor, Vector3(0, 0, .05), Vector3(1.5, 0, 0))
		_part(knee, meshes.greave, armor)
		var ankle := _joint("ankle_" + side, knee, Vector3(0, -.55, 0))
		_part(ankle, meshes.sabaton, plain, Vector3(0, -.07, 0))
	if boss:
		var light := OmniLight3D.new()
		light.light_color = accent
		light.light_energy = 1.4
		light.omni_range = 1.6
		light.position = Vector3(0, .22, .45)
		neck.add_child(light)
	_evaluate()

# ---------------------------------------------------------------- control

func play_clip(next: String) -> void:
	if next == "Hit":
		hit_at = time
		return
	if next == clip and next != "Attack_A": return
	if next == "Attack_A" and clip == "Attack_A" and time - clip_start < .9: return
	clip = next
	clip_start = time

func pose_at(next: String, seconds: float) -> void:
	clip = next
	clip_start = 0.0
	time = seconds
	frozen = true
	_evaluate()

func set_rage(on: bool) -> void:
	glow_energy = 5.0 if on else 3.0
	visor.emission_energy_multiplier = glow_energy

func _process(delta: float) -> void:
	if frozen: return
	time += delta
	_evaluate()

func _turn(joint: String, rotation: Vector3) -> void:
	(joints[joint] as Node3D).rotation = rotation

func _evaluate() -> void:
	if joints.is_empty(): return
	var t := time
	if orbit != null: orbit.rotation.y = t * 1.3
	var ct := time - clip_start
	var pose := {}
	var hips_y := 1.25
	var breath := sin(t * 1.6)
	# Idle stance, then each clip overrides what it moves.
	pose.spine = Vector3(.02 * breath, .04 * sin(t * .5), 0)
	pose.neck = Vector3(-.05, 0, 0)
	# The greatsword rests point-down before the warden.
	pose.shoulder_r = Vector3(-.3, 0, .1)
	pose.elbow_r = Vector3(-.7, 0, 0)
	pose.wrist_r = Vector3(1.35, 0, 0)
	pose.shoulder_l = Vector3(.05, 0, -.14)
	pose.elbow_l = Vector3(-.3, 0, 0)
	pose.wrist_l = Vector3.ZERO
	pose.hip_l = Vector3(-.04, 0, -.06)
	pose.hip_r = Vector3(-.04, 0, .06)
	pose.knee_l = Vector3(.1, 0, 0)
	pose.knee_r = Vector3(.1, 0, 0)
	pose.ankle_l = Vector3(-.06, 0, .06)
	pose.ankle_r = Vector3(-.06, 0, -.06)
	pose.hips = Vector3(0, 0, .015 * sin(t * .8))
	hips_y += .008 * breath - .015
	match clip:
		"Walk", "Run":
			var run := clip == "Run"
			var p := ct * TAU / (.72 if run else 1.15)
			var amp := 1.35 if run else 1.0
			var swing := sin(p)
			pose.hip_l = Vector3(-.42 * amp * swing, 0, -.05)
			pose.hip_r = Vector3(.42 * amp * swing, 0, .05)
			pose.knee_l = Vector3(.15 + .75 * amp * maxf(0.0, cos(p)), 0, 0)
			pose.knee_r = Vector3(.15 + .75 * amp * maxf(0.0, -cos(p)), 0, 0)
			pose.ankle_l = Vector3(-((pose.hip_l as Vector3).x + (pose.knee_l as Vector3).x) * .6, 0, 0)
			pose.ankle_r = Vector3(-((pose.hip_r as Vector3).x + (pose.knee_r as Vector3).x) * .6, 0, 0)
			pose.hips = Vector3(0, .07 * swing, 0)
			pose.spine = Vector3((.16 if run else .05), -.1 * swing, 0)
			pose.shoulder_l = Vector3(.32 * amp * swing, 0, -.12)
			pose.shoulder_r = Vector3(-.35 - .12 * swing, 0, .1)
			hips_y = 1.25 - .045 * amp * (1.0 - absf(swing)) - (.06 if run else .0)
		"Attack_A":
			var wind := ease(clampf(ct / .32, 0.0, 1.0), -1.8)
			var strike := ease(clampf((ct - .32) / .14, 0.0, 1.0), -1.6)
			var recover := ease(clampf((ct - .55) / .45, 0.0, 1.0), -1.5)
			var up := wind * (1.0 - strike)
			var down := strike * (1.0 - recover)
			for side in ["l", "r"]:
				var inward := .32 if side == "l" else -.12
				pose["shoulder_" + side] = Vector3(lerpf((pose["shoulder_" + side] as Vector3).x, -2.6, up) + down * -.55, 0, lerpf((pose["shoulder_" + side] as Vector3).z, inward, maxf(up, down)))
				pose["elbow_" + side] = Vector3(lerpf((pose["elbow_" + side] as Vector3).x, -.55, maxf(up, down * .4)), 0, 0)
			pose.wrist_r = Vector3(lerpf(1.35, -.4, maxf(up, down)) + down * .3, 0, 0)
			pose.spine = Vector3(-.2 * up + .38 * down, .15 * up, 0)
			pose.neck = Vector3(-.05 - .1 * up + .1 * down, 0, 0)
			pose.hip_l = Vector3(-.04 - .4 * down, 0, -.08)
			pose.hip_r = Vector3(-.04 + .2 * down, 0, .08)
			pose.knee_l = Vector3(.1 + .55 * down, 0, 0)
			pose.knee_r = Vector3(.1 + .35 * down, 0, 0)
			hips_y -= .14 * down
		"Death":
			var kneel := ease(clampf(ct / .7, 0.0, 1.0), -1.6)
			var slump := ease(clampf((ct - .6) / .8, 0.0, 1.0), -1.6)
			pose.hip_l = Vector3(-1.45 * kneel, 0, -.1)
			pose.hip_r = Vector3(-.3 * kneel, 0, .1)
			pose.knee_l = Vector3(1.5 * kneel, 0, 0)
			pose.knee_r = Vector3(1.75 * kneel, 0, 0)
			pose.ankle_l = Vector3(-.1 * kneel, 0, 0)
			pose.ankle_r = Vector3(.5 * kneel, 0, 0)
			pose.spine = Vector3(.3 * kneel + .55 * slump, 0, .08 * slump)
			pose.neck = Vector3(.25 * kneel + .35 * slump, 0, 0)
			pose.shoulder_r = Vector3(lerpf(-.35, .25, kneel), 0, .15)
			pose.elbow_r = Vector3(lerpf(-.95, -.2, kneel), 0, 0)
			pose.shoulder_l = Vector3(.2 * kneel, 0, -.12)
			hips_y = 1.25 - .62 * kneel
			visor.emission_energy_multiplier = lerpf(glow_energy, 0.0, slump)
	# The helm turns toward the traveler.
	var want := Vector2.ZERO
	if clip != "Death" and DreadDragon.watch != Vector3.INF and is_inside_tree() and global_position.distance_to(DreadDragon.watch) < 25.0:
		var target: Vector3 = global_transform.affine_inverse() * DreadDragon.watch
		var to := target - Vector3(0, 2.5, 0)
		var yaw := atan2(to.x, to.z)
		if absf(yaw) < 1.7: want = Vector2(clampf(yaw, -.9, .9), clampf(atan2(to.y, Vector2(to.x, to.z).length()), -.4, .4))
	look = want if frozen else look.lerp(want, clampf((t - look_time) * 3.0, 0.0, 1.0))
	look_time = t
	pose.neck = (pose.neck as Vector3) + Vector3(-look.y, look.x * .8, 0)
	pose.spine = (pose.spine as Vector3) + Vector3(0, look.x * .2, 0)
	# A hit rocks the warden back.
	var hit := clampf(1.0 - (t - hit_at) / .35, 0.0, 1.0)
	if hit > 0.0 and clip != "Death":
		pose.spine = (pose.spine as Vector3) + Vector3(-.28 * hit, 0, 0)
		pose.neck = (pose.neck as Vector3) + Vector3(-.3 * hit, 0, 0)
	for joint in pose: _turn(joint, pose[joint])
	(joints.hips as Node3D).position.y = hips_y

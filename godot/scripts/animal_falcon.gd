extends RefCounted
## A solid airfoil from shoulder to wrist carries the overlapping flight feathers.
## Their roots share the airfoil weights, including through the folding joints.
const DD = preload("res://scripts/dread_dragon.gd")
const Eye = preload("res://scripts/animal_eye.gd")

static func build(s: Dictionary, r: Dictionary, tier: int) -> Dictionary:
	var hide := DD.Surface.new()
	var horn := DD.Surface.new()
	var eye := DD.Surface.new()
	var feather := DD.Surface.new()
	var b: float = s.body
	var rw := {r.index.root: 1.0}
	var hw := {r.index.head: 1.0}
	var cw := {r.index.chest: 1.0}
	var nw := {r.index.neck: 1.0}
	var tw := {r.index.tail: 1.0}
	var points := [Vector3(0, .54, -.54) * b, Vector3(0, .54, -.32) * b, r.pos.root, Vector3(0, .58, .21) * b,
		Vector3(0, .61, .345) * b, Vector3(0, .7, .449) * b, Vector3(0, .772, .49) * b]
	var sizes := [Vector2(.065, .046) * b, Vector2(.146, .124) * b, Vector2(.19, .198) * b,
		Vector2(.19, .21) * b, Vector2(.164, .181) * b, Vector2(.122, .132) * b, Vector2(.092, .083) * b]
	var body := Color(.075, .21, 0, .7)
	var breast := Color(.39, .02, 0, .6)
	var crown := Color(.71, 0, 0, .46)
	var rings := DD._tube(hide, points, sizes, [tw, rw, rw, cw, cw, nw, hw], [body, body, body, breast, breast, crown, crown], 16 if tier else 10, Vector3.UP)
	DD._cap(hide, rings[0], points[0], body, tw, true)
	var head: Vector3 = r.pos.head
	var beak := Color(str(s.beak))
	DD._ellipsoid(hide, head, Vector3(.136, .134, .159) * b, Basis(), hw, crown, 9 if tier else 6, 14 if tier else 10)
	# The golden cere flows into the hooked black tip. A shorter mandible fits underneath.
	var bill := head + Vector3(0, -.013, .111) * b
	DD._tube(horn, [bill, bill + Vector3(0, 0, .09) * b, bill + Vector3(0, -.014, .146) * b,
			bill + Vector3(0, -.051, .174) * b, bill + Vector3(0, -.112, .162) * b],
		[Vector2(.074, .05) * b, Vector2(.055, .041) * b, Vector2(.033, .032) * b, Vector2(.019, .024) * b, Vector2.ONE * .002 * b],
		[hw, hw, hw, hw, hw], [beak, beak, Color("#a97932"), Color("#47382c"), Color("#1d1714")], 8, Vector3.UP)
	DD._horn(horn, bill - Vector3.UP * .054 * b, bill + Vector3(0, -.066, .093) * b, bill + Vector3(0, -.043, .164) * b,
		.04 * b, hw, beak, Color("#41261d"), 7, 4, Vector2(1.0, .62))
	for side in [1.0, -1.0]:
		var n := "r" if side > 0 else "l"
		var out := Vector3(side, .06, .52).normalized()
		var at: Vector3 = r.pos["eye_" + n]
		var dark := Color(.055, .84, 0, .34)
		DD._ellipsoid(hide, at - out * .022 * b, Vector3(.068, .045, .032) * b, Basis.looking_at(-out), hw, dark, 5, 8)
		Eye.lens(eye, at, out, .034 * b, .032 * b, {r.index["eye_" + n]: 1.0}, tier)
		DD._horn(hide, at + Vector3(0, .034, .046) * b, at + Vector3(.013 * side, .06, -.018) * b,
			at + Vector3(0, .04, -.15) * b, .021 * b, hw, crown, breast)
		DD._ellipsoid(horn, bill + Vector3(.057 * side, .006, .078) * b, Vector3(.009, .009, .018) * b, Basis(), hw, Color("#512a1b"), 3, 5)
		var leg := [{r.index["thigh_" + n]: 1.0}, {r.index["shin_" + n]: 1.0}, {r.index["foot_" + n]: 1.0}]
		var toe: Vector3 = r.pos["foot_" + n]
		DD._tube(horn, [r.pos["thigh_" + n], r.pos["shin_" + n], toe], [Vector2.ONE * .038 * b, Vector2.ONE * .024 * b, Vector2.ONE * .019 * b],
			leg, [beak.darkened(.32), beak, beak], 6, Vector3.FORWARD)
		for k in 4:
			var dir := Vector3((k - 1) * .52 if k < 3 else 0.0, 0, 1.0 if k < 3 else -1.0).normalized()
			DD._horn(horn, toe, toe + dir * .099 * b, toe + dir * .129 * b - Vector3.UP * .04 * b, .02 * b, leg[2], beak, Color("#261810"), 5, 4)
		_wing(hide, feather, r, s.span, n, side, tier)
	var tail: Vector3 = r.pos.tail
	for k in 9:
		var a := lerpf(-.4, .4, k / 8.0)
		var start := tail + Vector3(.14 * sin(a), .018 * cos(a), .062) * b
		var end := start + Vector3(sin(a), -.14, -cos(a)) * .87 * b
		_vane(feather, start, end, .143 * b, tw, tw, .56)
	return {"hide": hide, "horn": horn, "feather": feather, "eye": eye}

static func _vane(feather: DD.Surface, start: Vector3, end: Vector3, width: float, base: Dictionary, tip: Dictionary, band: float) -> void:
	var across := (end - start).cross(Vector3.UP).normalized() * width * .5
	var i := feather.add(start - across, Vector2(0, 0), Color(.28, .04, 0), base)
	feather.add(start + across, Vector2(1, 0), Color(.28, .04, 0), base)
	feather.add(end + across * .79, Vector2(1, 1), Color(.03, band, 0), tip)
	feather.add(end - across * .79, Vector2(0, 1), Color(.03, band, 0), tip)
	feather.tri(i, i + 1, i + 2)
	feather.tri(i, i + 2, i + 3)

static func _weights(x: float, r: Dictionary, n: String) -> Dictionary:
	var upper: int = r.index["wing_" + n]
	var fore: int = r.index["fore_" + n]
	var hand: int = r.index["hand_" + n]
	if x < .188:
		var blend := smoothstep(.081, .184, x)
		return {upper: 1.0 - blend, fore: blend}
	var t := smoothstep(.215, .284, x)
	return {fore: 1.0 - t, hand: t}

static func _wing(hide: DD.Surface, feather: DD.Surface, r: Dictionary, span: float, n: String, side: float, tier: int) -> void:
	var y: float = r.pos["wing_" + n].y
	var points := []
	var sizes := []
	var bones := []
	var colors := []
	for k in 10:
		var t := float(k) / 9
		var x := .016 + .35 * t
		var chord := .079 * (1.0 - smoothstep(.48, 1.05, t))
		points.append(Vector3(x * span * side, y + sin(t * PI) * .012 * span, span * (.005 + .023 * sin(t * PI) - .015 * t)))
		sizes.append(Vector2(chord, .024 * (1.0 - .9 * t)) * span)
		bones.append(_weights(x, r, n))
		colors.append(Color(.075, .32 - .17 * t, 0, .62))
	var rings := DD._tube(hide, points, sizes, bones, colors, 12 if tier else 7, Vector3.UP)
	DD._cap(hide, rings[-1], points[-1], colors[-1], bones[-1], false)
	# Broad secondaries along the arm. A shorter raised row covers their roots.
	var count := 14 if tier else 10
	for k in count:
		var t := float(k) / (count - 1)
		var x := .041 + .241 * t
		var start := Vector3(x * side, .009 * sin(PI * t), .013) * span + Vector3.UP * y
		var end := start + Vector3(side * (.015 + .05 * t), -.011, -.145 - .036 * sin(t * PI * .86)) * span
		var w := .63 * span / count
		var weight := _weights(x, r, n)
		_vane(feather, start, end, w, weight, weight, .52)
		var raise := Vector3.UP * .016 * span
		_vane(feather, start + raise, start.lerp(end, .64) + raise * .63, w, weight, weight, .22)
	# Overlapping bases. The fingers separate only at the very end.
	var hand := {r.index["hand_" + n]: 1.0}
	var primaries := 10 if tier else 8
	for k in primaries:
		var t := float(k) / (primaries - 1)
		var x := .253 + .067 * t
		var start := Vector3(x * side, .006 * t, .009) * span + Vector3.UP * y
		var tip := Vector3(side * (.345 + .172 * sin(t * 1.72) - .016 * maxf(0.0, cos(k * 3.1))), -.015 + .024 * t, -.16 + .12 * pow(t, 1.6)) * span + Vector3.UP * y
		_vane(feather, start, tip, span * .52 / primaries, _weights(x, r, n), hand, .94)

extends RefCounted
## Skinned anatomy shared by the red fox, red deer and the two fantasy mounts.
## One continuous skin spans the hips, ribs, shoulders and throat. Its rings
## blend the spine, chest and neck bones as the animal turns or feeds.
const DD = preload("res://scripts/dread_dragon.gd")
const Eye = preload("res://scripts/animal_eye.gd")

static func build(s: Dictionary, r: Dictionary, tier: int, antlers: bool) -> Dictionary:
	var hide := DD.Surface.new()
	var horn := DD.Surface.new()
	var eye := DD.Surface.new()
	var fin := DD.Surface.new()
	_trunk(hide, r, s, tier)
	if s.get("mane", false): _mane(horn, r, s, tier)
	_tail(hide, fin, r, s, tier)
	_head(hide, horn, eye, fin, r, s, tier)
	for side in [1.0, -1.0]:
		_legs(hide, horn, r, s, side, tier)
		if antlers: _antler(horn, r, s, side, tier)
	return {"hide": hide, "horn": horn, "eye": eye, "fin": fin}

static func _blend(a: int, b: int, t: float) -> Dictionary:
	if t <= 0.0: return {a: 1.0}
	if t >= 1.0: return {b: 1.0}
	return {a: 1.0 - t, b: t}

static func _trunk(hide: DD.Surface, r: Dictionary, s: Dictionary, tier: int) -> void:
	var l: float = s.length
	var wh: float = s.hip[0]
	var wc: float = s.chest[0]
	var hh: float = s.hip[1]
	var hc: float = s.chest[1]
	var bh: float = s.belly[1]
	var rear: float = s.hips
	var front: float = s.withers
	var mid := (front + rear) * .5
	# Z, half breadth, dorsal line, underside. A tucked flank between hip and rib cage.
	var stations: Array[Vector4] = [
		Vector4(-l * .5 - wh * 1.21, wh * .12, rear + .17 * hh, rear - .11 * hh),
		Vector4(-l * .5 - wh * .99, wh * .6, rear + .69 * hh, rear - .66 * hh),
		Vector4(-l * .5 - wh * .48, wh * .92, rear + .98 * hh, rear - 1.08 * hh),
		Vector4(-l * .46, wh, rear + hh, rear - 1.04 * hh),
		Vector4(-l * .25, wh * .96, rear + .95 * hh, rear - .85 * hh),
		Vector4(-l * .09, float(s.belly[0]), mid + bh * .86, mid - bh),
		Vector4(l * .15, wc, front + hc * .78, front - hc * 1.19),
		Vector4(l * .32, wc * 1.06, front + hc * .91, front - hc * 1.31),
		Vector4(l * .43, wc, front + hc * .95, front - hc * 1.21)]
	# A turn through the chest is wider on the throat side. Trace the two
	# contours separately instead of extruding a tube around the tight bend.
	var back: Array[Vector3] = []
	var throat: Array[Vector3] = []
	var widths := PackedFloat32Array()
	var muscle := PackedFloat32Array()
	for m in stations:
		back.append(Vector3(0, m.z, m.x))
		throat.append(Vector3(0, m.w, m.x))
		widths.append(m.y)
		muscle.append(2.0 * m.x / l)
	var origin: Vector3 = r.pos.neck
	var delta: Vector3 = r.pos.head - origin
	var up := delta.normalized().cross(Vector3.RIGHT)
	var wn: float = s.neck[2]
	var skull: float = s.head[1]
	var shoulder := stations.size() - 1
	# Along the nape, along the throat, width, chest-to-head blend.
	for m in [Vector4(.42, -.14, wc * .98, 1.06), Vector4(.57, .1, wn * 1.09, 1.57),
			Vector4(.77, .44, wn * .99, 2.0), Vector4(.94, .8, skull * .85, 2.52),
			Vector4(1.09, 1.08, skull * .56, 3.0)]:
		var outer: Vector3 = origin + delta * m.x + up * m.z
		var inner: Vector3 = origin + delta * m.y - up * (m.z * 1.02)
		if back.size() == shoulder + 1:
			outer = Vector3(0, front + hc * .99, l * .5)
			inner = Vector3(0, front - hc * .93, l * .5 + wc * .84)
		back.append(outer)
		throat.append(inner)
		widths.append(m.z)
		muscle.append(m.w)
	var sides := 22 if tier else 14
	var steps := 2 if tier else 1
	var prev := PackedInt32Array()
	var last := back.size() - 1
	for k in range(last * steps + 1):
		var i := mini(k / steps, last - 1)
		var t := float(k) / steps - i
		var before := maxi(i - 1, 0)
		var after := mini(i + 2, last)
		var top := back[i].cubic_interpolate(back[i + 1], back[before], back[after], t)
		var bottom := throat[i].cubic_interpolate(throat[i + 1], throat[before], throat[after], t)
		var width := cubic_interpolate(widths[i], widths[i + 1], widths[before], widths[after], t)
		var m := lerpf(muscle[i], muscle[i + 1], t)
		var weights: Dictionary
		if m < 0: weights = _blend(r.index.root, r.index.spine1, m + 1.0)
		elif m < 1: weights = _blend(r.index.spine1, r.index.chest, m)
		elif m < 2: weights = _blend(r.index.chest, r.index.neck, m - 1.0)
		else: weights = _blend(r.index.neck, r.index.head, m - 2.0)
		var row := PackedInt32Array()
		for j in sides + 1:
			var u := float(j) / sides
			var a := u * TAU + PI
			var y := cos(a)
			var p := bottom.lerp(top, y * .5 + .5) + Vector3.RIGHT * (width * sin(a) * (1.0 - .06 * y))
			var bib := smoothstep(.5, 1.65, m)
			var pale := 1.0 - smoothstep(-.86, -.43 + .61 * bib, y)
			var dark := .19 * smoothstep(.7, 1.0, y)
			var glow := 0.0
			if s.foot == "hoof":
				pale = maxf(.54 * pale * (1.0 - bib), 1.0 - smoothstep(-1.26, -.97, m))
				dark += .28 * bib
				# The blue mask is available for dappled flanks on unlit coats.
				glow = smoothstep(-.51, .0, y) * (1.0 - bib) * (1.0 - pale)
			elif s.get("cracks", false):
				glow = absf(sin(a))
			elif s.get("fins", false):
				glow = smoothstep(.04, .8, y)
			row.append(hide.add(p, Vector2(u, (float(i) + t) * .113), Color(pale, dark, glow, s.fur), weights))
		if prev.is_empty() or k == last * steps:
			DD._cap(hide, row, (top + bottom) * .5, Color(.4, 0, 0, s.fur), weights, prev.is_empty())
		if not prev.is_empty(): DD._stitch(hide, prev, row)
		prev = row

static func _mane(horn: DD.Surface, r: Dictionary, s: Dictionary, tier: int) -> void:
	var root: Vector3 = r.pos.neck
	var head: Vector3 = r.pos.head
	var axis := (head - root).normalized()
	var back := axis.cross(Vector3.RIGHT)
	var width: float = s.neck[2]
	for k in 9:
		var t := k * .107
		var weight := _blend(r.index.chest, r.index.neck, smoothstep(.0, .51, t))
		if t > .72: weight = _blend(r.index.neck, r.index.head, smoothstep(.72, 1.02, t))
		var at := root.lerp(head, t) + back * width * .72
		var length := width * (1.43 - absf(t - .45))
		DD._horn(horn, at, at + back * length * .7, at + back * length - axis * length * .58, width * .24, weight,
			Color(.065, .04, .04), Color(1, .38, .09), 7 if tier else 5, 5 if tier else 3, Vector2(.51, 1.0))

static func _tail(hide: DD.Surface, fin: DD.Surface, r: Dictionary, s: Dictionary, tier: int) -> void:
	var tail: Array = s.tail
	var count := int(tail[0])
	var n := count * (3 if tier else 2)
	var prev := PackedInt32Array()
	var lower := PackedInt32Array()
	var upper := PackedInt32Array()
	var sides := 14 if tier else 9
	var root: Vector3 = r.pos.root
	# Start the brush inside the rump. Rings run from tip to root.
	for k in range(n, -1, -1):
		var f := float(k) / n
		var b := mini(int(f * count), count - 1)
		var parent := "root" if b == 0 else "tail%d" % b
		var weight := _blend(r.index[parent], r.index["tail%d" % (b + 1)], f * count - b)
		var p := root + Vector3(0, .02 - float(tail[4]) * f * f, -float(s.hip[0]) * .6 - float(tail[1]) * f)
		var tangent := Vector3(0, 2.0 * float(tail[4]) * f, float(tail[1])).normalized()
		var up := tangent.cross(Vector3.RIGHT)
		var w := lerpf(tail[2], tail[3], smoothstep(.08, .55, f)) * (1.0 - smoothstep(.64, 1.075, f) * .99)
		var row := PackedInt32Array()
		for j in sides + 1:
			var u := float(j) / sides
			var a := u * TAU + PI
			var pale := (1.0 - smoothstep(-1.0, -.2, cos(a))) * .33
			if s.get("tail_tip", false): pale = maxf(pale, smoothstep(.625, .759, f))
			var point := p + up * (cos(a) * w) + Vector3.RIGHT * (sin(a) * w)
			row.append(hide.add(point, Vector2(u, 1.2 * f), Color(pale, .24 * (1.0 - pale), f * .74, s.fur), weight))
		if prev.is_empty(): DD._cap(hide, row, p - tangent * w * 1.36, Color(1, 0, 0, s.fur), weight, true)
		else: DD._stitch(hide, prev, row)
		prev = row
		if s.get("fins", false):
			var sail := float(s.chest[1]) * 1.34 * sin(f * PI) * (.77 + .23 * absf(sin(f * PI * 6.0)))
			lower.append(fin.add(p, Vector2(f, 0), Color.WHITE, weight))
			upper.append(fin.add(p + up * (w + sail), Vector2(f, 1), Color.WHITE, weight))
	if not lower.is_empty(): DD._stitch(fin, lower, upper)

static func _forward(s: Dictionary) -> Vector3:
	return Vector3(0, -.38 if s.foot == "hoof" else -.21, 1.0).normalized()

static func ear_root(s: Dictionary, at: Vector3, side: float) -> Vector3:
	var h: Array = s.head
	var axis := _forward(s)
	return at + axis * (float(h[0]) * .13) + axis.cross(Vector3.RIGHT) * (float(h[2]) * .63) + Vector3.RIGHT * (float(h[1]) * .51 * side)

static func eye_center(s: Dictionary, at: Vector3, side: float) -> Vector3:
	var axis := _forward(s)
	var h: Array = s.head
	var deer: bool = s.foot == "hoof"
	return (at + axis * (float(h[0]) * (.414 if deer else .457))
		+ axis.cross(Vector3.RIGHT) * float(h[2]) * .255
		+ Vector3.RIGHT * (float(h[1]) * (.815 if deer else .694) * side))

static func _head(hide: DD.Surface, horn: DD.Surface, eye: DD.Surface, fin: DD.Surface, r: Dictionary, s: Dictionary, tier: int) -> void:
	var l: float = s.head[0]
	var w: float = s.head[1]
	var h: float = s.head[2]
	var deer: bool = s.foot == "hoof"
	var fox: bool = s.foot == "paw"
	var at: Vector3 = r.pos.head
	var axis := _forward(s)
	var up := axis.cross(Vector3.RIGHT)
	var weight := {r.index.head: 1.0}
	var jaw := {r.index.jaw: 1.0}
	var sides := 24 if tier else 14
	# Muzzle, brow and cheekbones. The nose of a deer stays broad right to the end.
	var tip := .52 if deer else (.294 if fox else .45)
	var profiles: Array[Vector4] = [
		Vector4(-.23, .14, .12, .19), Vector4(-.14, .63, .61, .52), Vector4(.0, .91, .9, .82),
		Vector4(.16, 1.04, 1.01, .93), Vector4(.31, 1.0, .95, .89), Vector4(.42, .85, .77, .71),
		Vector4(.50, .66, .55, .56), Vector4(.58, .60, .46, .54), Vector4(.72, tip + .116, .34, .394),
		Vector4(.87, tip + .05, .25, .298), Vector4(.965, tip, .19, .207), Vector4(1, .14, .12, .09)]
	var prev := PackedInt32Array()
	var steps := 2 if tier else 1
	for k in range((profiles.size() - 1) * steps + 1):
		var i := mini(k / steps, profiles.size() - 2)
		var m := profiles[i].cubic_interpolate(profiles[i + 1], profiles[maxi(i - 1, 0)], profiles[mini(i + 2, profiles.size() - 1)], float(k) / steps - i)
		var center := at + axis * l * m.x
		var row := PackedInt32Array()
		for j in sides + 1:
			var u := float(j) / sides
			var a := u * TAU + PI
			var ca := cos(a)
			var sa := sin(a)
			var x := m.y * w * sa
			var y := (m.z if ca > 0 else m.w) * h * ca
			if deer:
				# Red deer have a deep nasal bridge above a broad, blunt muzzle.
				var bridge := smoothstep(.44, .75, m.x)
				y += h * ca * bridge * (.18 if ca > 0 else .058)
			var orbit := DD._gauss(m.x - .445, .105) * DD._gauss(ca - .31, .29)
			x *= 1.0 - orbit * .092
			var cheek := DD._gauss(m.x - .275, .23)
			var pale := 1.0 - smoothstep(-.47, -.16 + cheek * .26, ca)
			var brow := DD._gauss(m.x - .4, .11) * DD._gauss(ca - .67, .18)
			pale = maxf(pale, brow * .65)
			var tear := smoothstep(.51, .87, absf(sa)) * DD._gauss(m.x - .49, .125) * DD._gauss(ca - .09, .21)
			var stripe := DD._gauss(m.x - .25, .2) * DD._gauss(ca - .17, .13)
			var dark := clampf(orbit * .92 + tear * .73 + stripe * .55, 0, 1)
			if deer: pale *= .65
			var point := center + Vector3.RIGHT * x + up * y
			row.append(hide.add(point, Vector2(u, m.x * .42), Color(pale, dark, brow * .85, float(s.fur) * .47), weight))
		if prev.is_empty(): DD._cap(hide, row, center, Color(0, 0, 0, s.fur), weight, true)
		else: DD._stitch(hide, prev, row)
		prev = row
	DD._cap(hide, prev, at + axis * l, Color(0, 1, 0, 0), weight, false)
	# Separate mandible, half buried in the cheeks at rest. The jaw bone remains free to open.
	var points: Array = []
	var sizes: Array = []
	var tints: Array = []
	var bones: Array = []
	for m in [Vector4(.22, .37, .49, .28), Vector4(.36, .63, .62, .27), Vector4(.52, .51, .51, .21),
			Vector4(.72, tip + .036, .368, .147), Vector4(.9, tip * .89, .252, .14), Vector4(.97, tip * .44, .2, .08)]:
		points.append(at + axis * (m.x * l) - up * (m.z * h))
		sizes.append(Vector2(m.y * w, m.w * h))
		bones.append(jaw)
		tints.append(Color(.91, 0, 0, .4))
	var rings := DD._tube(hide, points, sizes, bones, tints, sides, up)
	DD._cap(hide, rings[-1], points[-1], tints[-1], jaw, false)
	var nose := at + axis * (l * .978) + up * ((.097 if deer else .052) * h)
	var brown := Color("#281c17")
	var basis := Basis.looking_at(-axis, Vector3.UP)
	DD._ellipsoid(horn, nose, Vector3(w * tip * 1.12, h * (.293 if deer else .213), h * .183), basis, weight, Color("#1b1416"), 7 if tier else 4, 12 if tier else 8)
	for side in [1.0, -1.0]:
		var suffix := "r" if side > 0 else "l"
		var right: Vector3 = Vector3.RIGHT * side
		var out := (right + axis * (.32 if deer else 1.18) + up * .11).normalized()
		var socket: Vector3 = r.pos["eye_" + suffix]
		var eye_w := w * (.2 if deer else .187)
		var eye_h := h * (.142 if deer else .145)
		var tilt: float = side * (.11 if deer else .27)
		var eye_frame := Basis.looking_at(-out, Vector3.UP) * Basis(Vector3.BACK, tilt)
		DD._ellipsoid(hide, socket - out * w * .064, Vector3(eye_w * 1.24, eye_h * 1.38, w * .083), eye_frame, weight, Color(0, 1, 0, .3), 5 if tier else 3, 10 if tier else 8)
		Eye.lens(eye, socket + out * (w * .025), out, eye_w, eye_h, {r.index["eye_" + suffix]: 1.0}, tier, tilt)
		if not s.ears.is_empty(): _ear(hide, r, s, suffix, side, tier)
		var nostril := nose + right * (w * tip * .55) + axis * h * .148 + up * h * .017
		DD._ellipsoid(horn, nostril, Vector3(w * tip * .27, h * .07, h * .023), basis, weight, Color("#090706"), 4, 6)
		DD._tube(horn, [at + axis * l * .49 + right * w * .48 - up * h * .437, at + axis * l * .7 + right * w * (tip + .02) - up * h * .303,
				at + axis * l * .905 + right * w * tip * .84 - up * h * .2, at + axis * l * .975 + right * w * tip * .4 - up * h * .17],
				[Vector2.ONE * h * .02, Vector2.ONE * h * .033, Vector2.ONE * h * .035, Vector2.ONE * h * .019],
				[weight, weight, weight, weight], [brown, brown, brown, brown], 5, up)
		if s.foot == "claw":
			var fang := at + axis * l * .788 + right * w * .34 - up * h * .16
			DD._horn(horn, fang, fang - up * h * .27, fang - up * h * .46 - axis * h * .075, w * .075, weight, Color("#a5825a"), Color("#ffecd4"), 6, 4)
		if fox:
			# White cheek ruff and vibrissae swept back from the muzzle.
			for i in (6 if tier else 3):
				var t := float(i) / (6 if tier else 3)
				var root := at + axis * l * (.32 - t * .14) + right * w * (.84 - t * .22) - up * h * (.19 + t * .44)
				var dir := (right * (.26 - t * .09) - axis * (.84 - .18 * sin(i * 2.7)) - up * (.11 + .46 * t)) * w
				DD._horn(hide, root, root + dir * .6 + right * w * .086, root + dir, h * .211, weight,
					Color(.62, .07, 0, .7), Color(.92, .08, 0, .85), 6, 3, Vector2(.92, .88))
			if tier:
				for i in 4:
					var root := at + axis * l * (.73 + i * .035) + right * w * .2 - up * h * (.094 + i * .036)
					DD._horn(horn, root, root + right * w * .71, root + (right * 1.13 - axis * (.79 - i * .19) - up * (.23 - i * .081)) * w, w * .0095, weight, brown, Color("#ddc9ae"), 3, 4)
		if s.get("frill", false): _frill(horn, fin, at, right, axis, up, h, weight)

static func _ear(hide: DD.Surface, r: Dictionary, s: Dictionary, n: String, side: float, tier: int) -> void:
	var l: float = s.ears[0]
	var w: float = s.ears[1]
	var deer: bool = s.foot == "hoof"
	var root: Vector3 = r.pos["ear_" + n]
	var weight := {r.index["ear_" + n]: 1.0}
	var dir := Vector3(side * (1.15 if deer else .41), 1.0, -.26).normalized()
	var right := Vector3(.38 * side, 0, 1).cross(dir).normalized()
	var inside := dir.cross(right)
	var prev := PackedInt32Array()
	var sides := 16 if tier else 12
	for k in 8:
		var t := k / 7.0
		var row := PackedInt32Array()
		var width := w * (.58 + .53 * sin(t * PI) if deer else 1.03 - .25 * t)
		width *= 1.0 - smoothstep(.47 if deer else .22, 1.05, t) * .965
		var center := root + dir * t * l + inside * w * (.15 - (t - .5) * (t - .5) * .64)
		for j in sides + 1:
			var u := float(j) / sides
			var a := u * TAU + PI
			var x := sin(a)
			var y := cos(a)
			var p := center + right * (x * width) + inside * (y * .25 + x * x * .52) * width
			var inner := smoothstep(.08, .53, y) * (1.0 - smoothstep(.57, .89, t))
			var pale := inner * (.34 + .54 * absf(x))
			var dark := .12 + .86 * smoothstep(.38, 1, t) if deer else .47 + .52 * smoothstep(.22, .96, t)
			row.append(hide.add(p, Vector2(u, t * .45), Color(pale, lerpf(dark, .32, inner), 0, .42), weight))
		if not prev.is_empty(): DD._stitch(hide, prev, row)
		prev = row
	DD._cap(hide, prev, root + dir * l * 1.013, Color(0, 1, 0, .4), weight, false)

static func _antler(horn: DD.Surface, r: Dictionary, s: Dictionary, side: float, tier: int) -> void:
	var at: Vector3 = r.pos.head + Vector3(float(s.head[1]) * .43 * side, float(s.head[2]) * .63, .11)
	var w := {r.index.head: 1.0}
	var bone := Color("#d0b181")
	var dark := Color("#452b1c")
	var beam := [at, at + Vector3(.059 * side, .152, -.024), at + Vector3(.16 * side, .29, -.15),
		at + Vector3(.245 * side, .405, -.29), at + Vector3(.31 * side, .54, -.405), at + Vector3(.352 * side, .67, -.448)]
	var radius := [.034, .032, .027, .023, .017, .001]
	var sizes: Array = []
	var colors: Array = []
	var weights: Array = []
	for i in beam.size():
		sizes.append(Vector2.ONE * radius[i])
		colors.append(dark.lerp(bone, i / 5.0))
		weights.append(w)
	DD._tube(horn, beam, sizes, weights, colors, 9 if tier else 6, Vector3.RIGHT)
	DD._ellipsoid(horn, at + Vector3(.024 * side, .061, -.008), Vector3(.048, .038, .045), Basis(), w, dark, 4, 9)
	for i in 4:
		var p: Vector3 = beam[i + 1]
		var tine := Vector3((.025 + i * .019) * side, .21 + .044 * sin(i * 1.6), .224 - i * .041)
		DD._horn(horn, p, p + tine * .48 + Vector3(0, -.037, .041), p + tine, .023 - i * .003, w, colors[i + 1], bone, 7 if tier else 5, 6 if tier else 3)
	var crown: Vector3 = beam[4]
	DD._horn(horn, crown, crown + Vector3(-.03 * side, .075, -.089), crown + Vector3(-.078 * side, .126, -.17), .015, w, colors[4], bone, 6, 4)

static func _frill(horn: DD.Surface, fin: DD.Surface, at: Vector3, right: Vector3, axis: Vector3, up: Vector3, h: float, weight: Dictionary) -> void:
	var base := PackedInt32Array()
	var tips := PackedInt32Array()
	for i in 6:
		var t := i / 5.0
		var root := at + right * h * .66 + up * h * (.73 - t * 1.19) + axis * h * .57
		var tip := root + (right * (1.12 - .46 * t) + up * (1.08 - t * 1.6) - axis * (1.32 + .51 * sin(t * PI))) * h
		DD._horn(horn, root, root.lerp(tip, .5), tip, h * .068, weight, Color("#194349"), Color("#8adaca"), 5, 3)
		base.append(fin.add(root, Vector2(t, 0), Color.WHITE, weight))
		tips.append(fin.add(root.lerp(tip, .88), Vector2(t, 1), Color.WHITE, weight))
	DD._stitch(fin, base, tips)

static func _legs(hide: DD.Surface, horn: DD.Surface, r: Dictionary, s: Dictionary, side: float, tier: int) -> void:
	var n := "r" if side > 0 else "l"
	for front in [true, false]:
		var names := ["shoulder_", "elbow_", "wrist_", "ffoot_"] if front else ["hip_", "knee_", "hock_", "hfoot_"]
		var start: Vector3 = r.pos[names[0] + n]
		var joint: Vector3 = r.pos[names[1] + n]
		var ankle: Vector3 = r.pos[names[2] + n]
		var foot: Vector3 = r.pos[names[3] + n]
		var bones: Array = []
		for key in names: bones.append(r.index[key + n])
		var widths: Array = s.front if front else s.hind
		var thick: float = widths[0]
		var thin: float = widths[1]
		var coat := Color(.0, .04, 0, float(s.fur) * .65)
		var lower := Color(.0, .96 if s.get("socks", false) else .19, 0, float(s.fur) * .46)
		var parent: int = r.index.chest if front else r.index.root
		var top := start + Vector3(0, thick * 1.41, -.15 * thick)
		var points := [top, start.lerp(top, .57), start, start.lerp(joint, .45), start.lerp(joint, .84), joint,
			joint.lerp(ankle, .32), joint.lerp(ankle, .78), ankle, ankle.lerp(foot, .65), foot]
		var shape := [Vector2(.23, .41) * thick, Vector2(.92, 1.27) * thick, Vector2(1.13, 1.61) * thick,
			Vector2(1.18, 1.73 if not front else 1.33) * thick, Vector2(.85, 1.07) * thick, Vector2(.74, .82) * thick,
			Vector2(1.13, 1.29) * thin, Vector2(.82, .96) * thin, Vector2(1.01, 1.14) * thin, Vector2(.81, .95) * thin, Vector2.ONE * thin]
		var weights := [{parent: 1.0}, _blend(parent, bones[0], .46), {bones[0]: 1.0}, {bones[0]: 1.0}, _blend(bones[0], bones[1], .12),
			_blend(bones[0], bones[1], .5), {bones[1]: 1.0}, {bones[1]: 1.0}, _blend(bones[1], bones[2], .54), {bones[2]: 1.0}, _blend(bones[2], bones[3], .61)]
		var colors := [coat, coat, coat, coat, coat, coat.lerp(lower, .27), coat.lerp(lower, .72), lower, lower, lower, lower]
		var rings := DD._tube(hide, points, shape, weights, colors, 12 if tier else 8, Vector3.FORWARD)
		DD._cap(hide, rings[0], top, coat, weights[0], true)
		var fw := {bones[3]: 1.0}
		if s.foot == "hoof":
			for half in [-1, 1]:
				var toe := foot + thin * Vector3(.51 * half, -.62, .45)
				var hoof := [toe + Vector3(0, 1.69, -.61) * thin, toe + Vector3(0, 1.1, -.28) * thin, toe]
				var keratin := Color("#3d302b")
				var shell := DD._tube(horn, hoof, [Vector2(.47, .86) * thin, Vector2(.58, 1.15) * thin, Vector2(.54, 1.36) * thin],
					[fw, fw, fw], [keratin, keratin.lightened(.09), keratin], 8 if tier else 6, Vector3.FORWARD)
				DD._cap(horn, shell[-1], toe, keratin, fw, false)
		else:
			DD._ellipsoid(hide, foot + Vector3(0, .15, .61) * thin, Vector3(1.28, .78, 1.65) * thin, Basis(), fw, lower, 5 if tier else 4, 9 if tier else 7)
			for k in range(-1, 2):
				var toe := foot + Vector3(k * .8, -.13, 1.83 - .22 * absf(k)) * thin
				if tier: DD._ellipsoid(hide, toe, Vector3(.51, .53, .76) * thin, Basis(), fw, lower, 4, 6)
				if s.foot == "claw":
					DD._horn(horn, toe, toe + Vector3(0, .28, .79) * thin, toe + Vector3(0, -.43, 1.46) * thin, thin * .32, fw, Color("#261b15"), Color("#977558"), 5, 3)

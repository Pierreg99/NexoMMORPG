extends RefCounted
## Procedural territory emblems (connections.json "territories"): a shield in the territory's shape and
## field colour, a rim, and its glyph as the charge. Everything is drawn with CanvasItem calls, so the same
## emblem appears in the HUD, on the map, in the identity card and, baked once into a texture, on the
## banners in the world.
## spec: {shape: heater|kite|round|hex|diamond, glyph, colors: [field, charge, rim]}.

const SHAPES := ["heater", "kite", "round", "hex", "diamond"]
const GLYPHS := ["eye", "mountain", "flame", "wave", "tree", "moon", "sun", "star", "cube", "atom", "spiral", "eclipse",
	"gate", "wing", "halo", "horns", "crown", "mushroom", "planet", "claw"]

## The shield outline around the origin, about one unit to each side (y down).
static func shield(shape: String) -> PackedVector2Array:
	var points := PackedVector2Array()
	match shape:
		"kite":
			for k in range(17): points.append(Vector2(cos(PI + k * PI / 16.0) * .84, sin(PI + k * PI / 16.0) * .6) + Vector2(0, -.36))
			points.append(Vector2(.6, .3))
			points.append(Vector2(0, 1.0))
			points.append(Vector2(-.6, .3))
		"round":
			for k in range(48): points.append(Vector2(cos(k * TAU / 48.0), sin(k * TAU / 48.0)) * .96)
		"hex":
			for k in range(6): points.append(Vector2(sin(k * TAU / 6.0), -cos(k * TAU / 6.0)) * .98)
		"diamond":
			points.append_array([Vector2(0, -1.0), Vector2(.86, 0), Vector2(0, 1.0), Vector2(-.86, 0)])
		_:
			# Heater: a flat chief with clipped corners, straight flanks and a curved point.
			points.append_array([Vector2(-.72, -.92), Vector2(.72, -.92), Vector2(.84, -.8), Vector2(.84, -.05)])
			for k in range(1, 12):
				var t := k / 12.0
				points.append(Vector2(.84, -.05).lerp(Vector2(.84, .55), t).lerp(Vector2(.84, .55).lerp(Vector2(0, 1.0), t), t))
			points.append(Vector2(0, 1.0))
			for k in range(1, 12):
				var t := 1.0 - k / 12.0
				var p := Vector2(.84, -.05).lerp(Vector2(.84, .55), t).lerp(Vector2(.84, .55).lerp(Vector2(0, 1.0), t), t)
				points.append(Vector2(-p.x, p.y))
			points.append_array([Vector2(-.84, -.05), Vector2(-.84, -.8)])
	return points

static func _place(points: PackedVector2Array, center: Vector2, scale: float) -> PackedVector2Array:
	var placed := PackedVector2Array()
	for p in points: placed.append(center + p * scale)
	return placed

static func _grey(color: Color) -> Color:
	var v := color.get_luminance()
	return Color(v, v, v, color.a).lerp(color, .18)

## Draws the emblem of `spec` centred at `center`, `size` pixels tall. A claimed territory wears a golden
## halo that breathes with `glow` (0..1); a sealed one is drawn in grey.
static func draw(ci: CanvasItem, center: Vector2, size: float, spec: Dictionary, claimed := false, sealed := false, glow := 0.0) -> void:
	var colors: Array = spec.get("colors", ["#20303a", "#9fe8ff", "#e9d9a6"])
	var field := Color(str(colors[0]))
	var charge := Color(str(colors[1]))
	var rim := Color(str(colors[2]))
	if sealed:
		field = _grey(field).darkened(.2)
		charge = _grey(charge)
		rim = _grey(rim)
	var half := size * .5
	var outline := shield(str(spec.get("shape", "heater")))
	if claimed:
		var gold := Color("#ffd27a")
		ci.draw_circle(center, half * (1.08 + glow * .05), Color(gold, .10 + glow * .10))
		ci.draw_arc(center, half * 1.04, 0, TAU, 64, Color(gold, .55 + glow * .35), maxf(1.5, size * .025), true)
	ci.draw_colored_polygon(_place(outline, center + Vector2(size * .02, size * .035), half), Color(0, 0, 0, .45))
	ci.draw_colored_polygon(_place(outline, center, half), rim)
	ci.draw_colored_polygon(_place(outline, center, half * .9), field)
	var inner := _place(outline, center, half * .8)
	inner.append(inner[0])
	ci.draw_polyline(inner, Color(charge, .35), maxf(1.0, size * .012), true)
	glyph(ci, str(spec.get("glyph", "star")), center + Vector2(0, size * (.06 if str(spec.get("shape", "")) == "kite" else .02)), half * .56, charge, field, rim)

## The territory's charge: one of GLYPHS, about `s` pixels from the centre to its edge.
static func glyph(ci: CanvasItem, kind: String, c: Vector2, s: float, charge: Color, field: Color, rim: Color) -> void:
	if kind.is_empty(): return
	var at := func(x: float, y: float) -> Vector2: return c + Vector2(x, y) * s
	var poly := func(list: Array) -> PackedVector2Array:
		var out := PackedVector2Array()
		for p in list: out.append(c + (p as Vector2) * s)
		return out
	var width := maxf(1.2, s * .14)
	match kind:
		"eye":
			var almond: Array = []
			for k in range(17): almond.append(Vector2(-1.0 + k / 8.0, -.58 * sin(PI * k / 16.0)))
			for k in range(15, 0, -1): almond.append(Vector2(-1.0 + k / 8.0, .58 * sin(PI * k / 16.0)))
			ci.draw_colored_polygon(poly.call(almond), charge)
			ci.draw_circle(at.call(0, 0), s * .42, field)
			ci.draw_circle(at.call(0, 0), s * .26, charge)
			ci.draw_circle(at.call(-.1, -.1), s * .08, rim)
		"mountain":
			ci.draw_colored_polygon(poly.call([Vector2(-1.05, .78), Vector2(-.42, -.2), Vector2(.2, .78)]), charge.lerp(field, .35))
			ci.draw_colored_polygon(poly.call([Vector2(-.75, .78), Vector2(.1, -.88), Vector2(1.0, .78)]), charge)
			ci.draw_colored_polygon(poly.call([Vector2(-.2, -.3), Vector2(.1, -.88), Vector2(.4, -.3), Vector2(.22, -.4), Vector2(.1, -.26), Vector2(-.04, -.42)]), rim)
		"flame":
			var outer := [Vector2(0, -1.0), Vector2(.32, -.5), Vector2(.62, -.05), Vector2(.6, .42), Vector2(.34, .78), Vector2(0, .9), Vector2(-.34, .78),
				Vector2(-.6, .42), Vector2(-.6, 0), Vector2(-.42, -.3), Vector2(-.26, -.06), Vector2(-.18, -.52)]
			ci.draw_colored_polygon(poly.call(outer), charge)
			var core: Array = []
			for p in outer: core.append((p as Vector2) * .5 + Vector2(0, .38))
			ci.draw_colored_polygon(poly.call(core), rim)
		"wave":
			for row in range(3):
				var line: Array = []
				for k in range(25):
					var x := -1.0 + k / 12.0
					line.append(Vector2(x, -.5 + row * .5 + .2 * sin(x * PI * 1.6 + row * .9)))
				ci.draw_polyline(poly.call(line), rim if row == 0 else charge, width, true)
		"tree":
			ci.draw_colored_polygon(poly.call([Vector2(-.13, .15), Vector2(.13, .15), Vector2(.17, .9), Vector2(-.17, .9)]), rim.darkened(.25))
			for blob in [[0, -.42, .5], [-.44, -.1, .38], [.44, -.1, .38], [0, -.02, .42]]:
				ci.draw_circle(at.call(blob[0], blob[1]), s * float(blob[2]), charge)
			ci.draw_circle(at.call(-.16, -.5), s * .12, charge.lightened(.3))
		"moon":
			ci.draw_circle(at.call(0, 0), s * .82, charge)
			ci.draw_circle(at.call(.34, -.2), s * .7, field)
			for star in [[.55, .45], [.72, -.05], [.2, .78]]: ci.draw_circle(at.call(star[0], star[1]), s * .08, rim)
		"sun":
			for k in range(12):
				var a := k * TAU / 12.0
				var reach := .98 if k % 2 == 0 else .78
				ci.draw_colored_polygon(poly.call([Vector2(cos(a - .16), sin(a - .16)) * .5, Vector2(cos(a), sin(a)) * reach, Vector2(cos(a + .16), sin(a + .16)) * .5]), charge)
			ci.draw_circle(at.call(0, 0), s * .5, charge)
			ci.draw_circle(at.call(0, 0), s * .3, rim)
		"star":
			var points: Array = []
			for k in range(16):
				var a := k * TAU / 16.0 - PI * .5
				points.append(Vector2(cos(a), sin(a)) * (.98 if k % 2 == 0 else .36))
			ci.draw_colored_polygon(poly.call(points), charge)
			var small: Array = []
			for p in points: small.append((p as Vector2) * .38)
			ci.draw_colored_polygon(poly.call(small), rim)
		"cube":
			var outer := [Vector2(-.78, -.78), Vector2(.78, -.78), Vector2(.78, .78), Vector2(-.78, .78), Vector2(-.78, -.78)]
			var inner := [Vector2(-.34, -.34), Vector2(.34, -.34), Vector2(.34, .34), Vector2(-.34, .34), Vector2(-.34, -.34)]
			for k in range(4): ci.draw_line(at.call(outer[k].x, outer[k].y), at.call(inner[k].x, inner[k].y), Color(charge, .8), width * .6, true)
			ci.draw_polyline(poly.call(outer), charge, width, true)
			ci.draw_polyline(poly.call(inner), rim, width * .8, true)
		"atom":
			for turn in [0.0, PI / 3.0, -PI / 3.0]:
				var ring: Array = []
				for k in range(41):
					var t := k * TAU / 40.0
					ring.append(Vector2(cos(t) * .95, sin(t) * .32).rotated(turn))
				ci.draw_polyline(poly.call(ring), charge, width * .55, true)
			ci.draw_circle(at.call(0, 0), s * .2, rim)
		"spiral":
			var line: Array = []
			for k in range(73):
				var t := k / 72.0
				line.append(Vector2(cos(t * TAU * 2.6), sin(t * TAU * 2.6)) * (.06 + .9 * t))
			ci.draw_polyline(poly.call(line), charge, width * .8, true)
			ci.draw_circle(at.call(0, 0), s * .12, rim)
		"eclipse":
			ci.draw_circle(at.call(0, 0), s * .9, Color(rim, .55))
			ci.draw_circle(at.call(0, 0), s * .74, charge)
			ci.draw_circle(at.call(.16, -.1), s * .66, field)
		"gate":
			var arch: Array = [Vector2(-.78, .86)]
			for k in range(17): arch.append(Vector2(-cos(k * PI / 16.0) * .78, -.1 - sin(k * PI / 16.0) * .78))
			arch.append(Vector2(.78, .86))
			arch.append(Vector2(.46, .86))
			for k in range(16, -1, -1): arch.append(Vector2(-cos(k * PI / 16.0) * .46, -.1 - sin(k * PI / 16.0) * .46))
			arch.append(Vector2(-.46, .86))
			var opening: Array = [Vector2(-.46, .86)]
			for k in range(17): opening.append(Vector2(-cos(k * PI / 16.0) * .46, -.1 - sin(k * PI / 16.0) * .46))
			opening.append(Vector2(.46, .86))
			ci.draw_colored_polygon(poly.call(opening), Color(rim, .55))
			ci.draw_colored_polygon(poly.call(arch), charge)
			ci.draw_colored_polygon(poly.call([Vector2(-.95, .82), Vector2(.95, .82), Vector2(.95, .98), Vector2(-.95, .98)]), charge.darkened(.2))
		"wing":
			for side in [-1.0, 1.0]:
				for k in range(4):
					var a := -.62 + k * .36
					var root := Vector2(side * .1, -.3 + k * .14)
					var tip := root + Vector2(side * cos(a), sin(a)) * (1.0 - k * .12)
					var normal := (tip - root).orthogonal().normalized() * (.17 - k * .02)
					ci.draw_colored_polygon(poly.call([root + normal, tip, root - normal]), charge if k % 2 == 0 else charge.lerp(rim, .5))
			ci.draw_circle(at.call(0, -.2), s * .16, rim)
		"halo":
			for k in range(5):
				var x := -.6 + k * .3
				ci.draw_colored_polygon(poly.call([Vector2(x * .3, -.1), Vector2(x - .09, .95), Vector2(x + .09, .95)]), Color(charge, .55))
			ci.draw_arc(at.call(0, -.5), s * .42, 0, TAU, 40, rim, width * .9, true)
			ci.draw_arc(at.call(0, -.5), s * .42, 0, TAU, 40, Color(charge, .8), width * .4, true)
		"horns":
			var horn := [Vector2(-.12, .38), Vector2(-.55, .22), Vector2(-.85, -.2), Vector2(-.9, -.62), Vector2(-.74, -.98),
				Vector2(-.68, -.55), Vector2(-.56, -.2), Vector2(-.32, .04), Vector2(-.04, .14)]
			ci.draw_colored_polygon(poly.call(horn), charge)
			var mirrored: Array = []
			for p in horn: mirrored.append(Vector2(-(p as Vector2).x, (p as Vector2).y))
			ci.draw_colored_polygon(poly.call(mirrored), charge)
			ci.draw_colored_polygon(poly.call([Vector2(0, .1), Vector2(.22, .55), Vector2(.12, .86), Vector2(0, .95), Vector2(-.12, .86), Vector2(-.22, .55)]), rim)
		"crown":
			var spikes := [Vector2(-.78, .56), Vector2(.78, .56), Vector2(.78, .2), Vector2(.88, -.48), Vector2(.42, -.06), Vector2(0, -.66),
				Vector2(-.42, -.06), Vector2(-.88, -.48), Vector2(-.78, .2)]
			ci.draw_colored_polygon(poly.call(spikes), charge)
			for tip in [Vector2(.88, -.48), Vector2(0, -.66), Vector2(-.88, -.48)]: ci.draw_circle(at.call(tip.x, tip.y - .08), s * .1, rim)
			ci.draw_circle(at.call(0, .36), s * .13, rim)
			ci.draw_arc(at.call(0, -.9), s * .2, PI * .15, PI * .85, 12, rim, width * .5, true)
		"mushroom":
			var cap: Array = []
			for k in range(25): cap.append(Vector2(cos(PI + k * PI / 24.0) * .9, sin(PI + k * PI / 24.0) * .62 - .02))
			ci.draw_colored_polygon(poly.call([Vector2(-.17, -.04), Vector2(.17, -.04), Vector2(.22, .88), Vector2(-.22, .88)]), rim)
			ci.draw_colored_polygon(poly.call(cap), charge)
			for dot in [[-.45, -.22, .12], [.12, -.42, .14], [.5, -.16, .1]]: ci.draw_circle(at.call(dot[0], dot[1]), s * float(dot[2]), rim)
		"planet":
			var ring: Array = []
			for k in range(41):
				var t := k * TAU / 40.0
				ring.append(Vector2(cos(t) * .98, sin(t) * .3).rotated(-.35))
			ci.draw_polyline(poly.call(ring), rim, width * .6, true)
			ci.draw_circle(at.call(0, 0), s * .55, charge)
			ci.draw_circle(at.call(-.16, -.16), s * .18, charge.lightened(.35))
			var front: Array = []
			for k in range(21):
				var t := k * PI / 20.0
				front.append(Vector2(cos(t) * .98, sin(t) * .3).rotated(-.35))
			ci.draw_polyline(poly.call(front), rim, width * .6, true)
		"claw":
			for i in range(3):
				var x := (i - 1) * .42
				var left: Array = []
				var right: Array = []
				for k in range(11):
					var t := k / 10.0
					var spine := Vector2(x - .22 + t * .44 + sin(t * PI) * .14, -.9 + t * 1.8)
					var w := sin(t * PI) * .11 + .01
					left.append(spine + Vector2(-w, 0))
					right.push_front(spine + Vector2(w, 0))
				ci.draw_colored_polygon(poly.call(left + right), charge if i != 1 else charge.lerp(rim, .4))
		_:
			ci.draw_circle(at.call(0, 0), s * .6, charge)

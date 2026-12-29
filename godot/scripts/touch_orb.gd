extends Control
## Canvas art only. One owner (the game or the editor) handles the pointer,
## including its release outside the disk. Emulated mouse clicks never fire it.
const Holo = preload("res://scripts/holo_theme.gd")
const Widgets = preload("res://scripts/holo_widgets.gd")
const Layout = preload("res://scripts/touch_layout.gd")
const GOLD := Color("#ffd079")
const AQUA := Color("#6effdf")
const LIGHT := Color("#e6f6ff")
const SHORT := {"Rootstrider": "Root", "Sprintimpuls": "Impuls", "Geschützimpuls": "Geschütz",
	"Klingenwirbel": "Wirbel", "Magnetfeld": "Magnet", "Wirbelsturm": "Sturm", "Heiliges Gericht": "Gericht",
	"Schattensprung": "Schatten", "Pfeilhagel": "Pfeile", "Drachenodem": "Odem", "Elementsturm": "Element",
	"Arkannova": "Nova", "Relaisfeld": "Relais", "Heilwelle": "Heilung", "Astralgeist": "Geist", "Todesgriff": "Griff",
	"Aussteigen": "Ausstieg", "Absteigen": "Abstieg", "Feueratem": "Feuer", "Bewegung": "Stick"}
const COLORS := {"attack": GOLD, "dodge": Color("#98cfff"), "heal": Color("#85faae"), "block": Color("#79c7ff"),
	"interact": AQUA, "lock": Color("#ff997e"), "class_skill": Color("#dcb1ff"), "switch": GOLD,
	"dash": Color("#c395ff"), "shield": Color("#78d8ff"), "cast": Color("#ffab6d"), "skill3": AQUA, "skill4": Color("#fd91a3"),
	"stick": Color("#4ff3ff"), "autorun": AQUA}
var action := ""
var text := ""
var pressed := false
var caption := true
var selected := false
var ghost := false
var bright := false
var amount := -1
var mode := -1
var hue := LIGHT
var seconds := 0
var fraction := 0.0
var charge := 0.0

func _init(key: String) -> void:
	action = key
	name = key
	text = Layout.NAMES.get(key, "Reise")
	hue = COLORS.get(key, Color("#acd8e5"))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE

func place(center: Vector2, diameter: float, labels: bool) -> void:
	size = Vector2.ONE * diameter
	position = center - size * .5
	caption = labels
	queue_redraw()

func contains(at: Vector2) -> bool:
	return is_visible_in_tree() and at.distance_squared_to(get_global_rect().get_center()) <= size.x * size.x * .25

func hold(down: bool, value := 0.0) -> void:
	var step := snappedf(value, .025)
	if down == pressed and charge == step: return
	pressed = down
	charge = step
	queue_redraw()

func status(label: String, lit: bool, count := -1) -> void:
	if text == label and bright == lit and amount == count: return
	text = label
	bright = lit
	amount = count
	queue_redraw()

func ability(entry: Dictionary) -> void:
	var wait := ceili(float(entry.wait))
	var progress := snappedf(clampf(float(entry.wait) / maxf(.01, entry.total), 0, 1), .025)
	var tint := Color(entry.color).lerp(Color.WHITE, .24)
	if seconds == wait and fraction == progress and mode == entry.mode and hue == tint and text == entry.name: return
	mode = entry.mode
	hue = tint
	text = entry.name
	seconds = wait
	fraction = progress
	queue_redraw()

func _path(points: Array, color: Color, width := 1.8) -> void:
	draw_polyline(PackedVector2Array(points), color, width, true)

func _icon(ink: Color) -> void:
	if mode >= 0:
		Widgets.Hotbar.glyph(self, mode, Vector2.ZERO, 12, ink)
		return
	match action:
		"attack", "weapon":
			for side in ([-1, 1] if action == "attack" else [1]):
				var blade := PackedVector2Array()
				for p in [Vector2(-6, 3), Vector2(6, -10), Vector2(12, -12), Vector2(10, -6), Vector2(-3, 6)]:
					blade.append(p * Vector2(side, 1))
				draw_colored_polygon(blade, ink)
				draw_line(Vector2(-9 * side, 1), Vector2(-1 * side, 9), ink, 2, true)
				draw_line(Vector2(-5 * side, 5), Vector2(-10 * side, 10), ink, 2.5, true)
				draw_circle(Vector2(-10 * side, 10), 1.8, ink)
		"block", "shield":
			_path([Vector2(0,-12), Vector2(10,-8), Vector2(9,3), Vector2(6,8), Vector2(0,12), Vector2(-6,8), Vector2(-9,3), Vector2(-10,-8), Vector2(0,-12)], ink, 2.1)
			draw_colored_polygon(PackedVector2Array([Vector2(0,-8),Vector2(6,-6),Vector2(5,3),Vector2(0,8)]), ink)
		"heal":
			_path([Vector2(-5,-11),Vector2(5,-11)], ink, 3)
			_path([Vector2(-3,-9),Vector2(-3,-5),Vector2(-9,1),Vector2(-9,7),Vector2(-5,11),Vector2(5,11),Vector2(9,7),Vector2(9,1),Vector2(3,-5),Vector2(3,-9)],ink)
			draw_rect(Rect2(-4,2,8,2),ink)
			draw_rect(Rect2(-1,-1,2,8),ink)
		"lock":
			draw_arc(Vector2.ZERO, 9, 0, TAU, 30, ink, 1.7, true)
			draw_circle(Vector2.ZERO, 2.5, ink)
			for i in 4:
				var dir := Vector2.from_angle(i * PI / 2)
				draw_line(dir * 6, dir * 13, ink, 2)
		"interact":
			_path([Vector2(0,-12),Vector2(11,0),Vector2(0,12),Vector2(-11,0),Vector2(0,-12)],ink,2)
			draw_colored_polygon(PackedVector2Array([Vector2(0,-6),Vector2(5,0),Vector2(0,6),Vector2(-5,0)]),ink)
		"jump":
			_path([Vector2(-10,-1),Vector2(0,-11),Vector2(10,-1)],ink,2.7)
			draw_line(Vector2(0,-10),Vector2(0,7),ink,2.7)
			draw_line(Vector2(-8,11),Vector2(8,11),ink,2)
		"stick":
			draw_circle(Vector2.ZERO, 9.5, Color(ink, .25))
			draw_arc(Vector2.ZERO, 9.5, 0, TAU, 40, ink, 1.2, true)
			for i in 4:
				var d := Vector2.from_angle(i * PI / 2)
				draw_line(d * 12, d * 15, ink, 1.3, true)
		"autorun":
			if bright:
				draw_rect(Rect2(-8,-8,16,16), ink)
			else:
				for y in [-5,5]:
					_path([Vector2(-10,y+5), Vector2(0,y-4), Vector2(10,y+5)],ink,3)
		"sprint":
			draw_circle(Vector2(6,-10), 2.8, ink)
			_path([Vector2(-10,0),Vector2(-6,-6),Vector2(2,-5),Vector2(-3,3),Vector2(-10,10)],ink,2.5)
			_path([Vector2(-3,2),Vector2(5,5),Vector2(6,12)],ink,2.5)
			_path([Vector2(1,-5),Vector2(6,0),Vector2(12,-4)],ink,2)
		"dodge":
			draw_arc(Vector2.ZERO,10,-1.1,3.8,32,ink,2.4,true)
			_path([Vector2(-10,-10),Vector2(-8,-3),Vector2(-2,-7)],ink,2.4)
			draw_circle(Vector2(3,-2),3.7,ink)
		"grapple":
			draw_arc(Vector2(1,3),8,0,PI,20,ink,2.6,true)
			draw_line(Vector2(9,4),Vector2(9,-12),ink,2.4)
			_path([Vector2(-11,5),Vector2(-7,-2),Vector2(-3,5)],ink,2)
		"aircraft":
			draw_colored_polygon(PackedVector2Array([Vector2(0,-13),Vector2(12,9),Vector2(0,4),Vector2(-12,9)]), ink)
			draw_line(Vector2(0,7),Vector2(0,12),ink,2)
		"vehicle":
			_path([Vector2(-11,6),Vector2(-11,-1),Vector2(-6,-8),Vector2(6,-8),Vector2(11,-1),Vector2(11,6),Vector2(-11,6)],ink)
			for side in [-1,1]:
				draw_circle(Vector2(side*6,1),2,ink)
				draw_line(Vector2(side*11,10),Vector2(side*5,10),ink,2.8)
		"dragon":
			for side in [-1,1]:
				var wing := PackedVector2Array()
				for p in [Vector2(0,2),Vector2(6,-10),Vector2(14,-6),Vector2(9,-4),Vector2(7,3),Vector2(4,1),Vector2(0,11)]:
					wing.append(p * Vector2(side,1))
				draw_colored_polygon(wing, ink)
		"switch":
			for side in [-1,1]:
				_path([Vector2(-11*side,-4*side),Vector2(10*side,-4*side),Vector2(4*side,-10*side)],ink,2.5)
		_:
			Widgets.Hotbar.glyph(self, {"dash":4,"class_skill":8,"skill3":1,"skill4":6}.get(action,5), Vector2.ZERO, 12, ink)

func _label_at(label: String, baseline: Vector2, span: float, px: int, color: Color) -> void:
	var font := Holo.body_font if Holo.body_font != null else ThemeDB.fallback_font
	var start := baseline - Vector2(span * .5, 0)
	draw_string_outline(font, start, label, HORIZONTAL_ALIGNMENT_CENTER, span, px, 3, Color("#020b12"))
	draw_string(font, start, label, HORIZONTAL_ALIGNMENT_CENTER, span, px, color)

func _draw() -> void:
	var c := size * .5
	var r := c.x - 3
	var lit := pressed or bright or selected
	var ink := Color.WHITE if pressed else (Holo.GOLD if selected else hue)
	if ghost: ink = Holo.MUTED
	if amount == 0: ink = Holo.MUTED
	draw_circle(c + Vector2(0,2), r+2, Color("#030f1cd0"), true, -1, true)
	draw_circle(c, r, Color("#081625ed"), true, -1, true)
	draw_circle(c, r-2, Color(ink, .34 if pressed else (.21 if lit else .09)), true, -1, true)
	draw_arc(c, r, 0, TAU, 54, Color(ink, 1.0 if lit else .76), 3 if lit else 1.6, true)
	draw_arc(c, r-4, PI*1.12, PI*1.88, 24, Color(ink,.55), 1.4, true)
	if action == "attack" or selected:
		for i in 4:
			var a := PI * .5 * i
			draw_arc(c, r+2, a-.29, a+.29, 10, ink, 2.5, true)
	if action == "class_skill":
		var crest := c - Vector2(0, r)
		draw_colored_polygon(PackedVector2Array([crest + Vector2.UP * 5, crest + Vector2.RIGHT * 7,
			crest + Vector2.DOWN * 5, crest + Vector2.LEFT * 7]), Holo.GOLD)
	var origin := c - Vector2(0, r * .19 if caption else 0)
	var ratio := r / (29 if caption else 23)
	draw_set_transform(origin, 0, Vector2.ONE * ratio)
	_icon(ink)
	draw_set_transform(Vector2.ZERO)
	if caption:
		var short: String = SHORT.get(text, text.get_slice(" ", 0))
		if short.length() > 8: short = short.left(7) + "…"
		var px := clampi(int(r * .42), 12, 16)
		var font := Holo.body_font if Holo.body_font != null else ThemeDB.fallback_font
		while px > 10 and font.get_string_size(short, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > r * 1.84: px -= 1
		_label_at(short, c + Vector2(0, r*.64), r*2.05, px, LIGHT)
	if ghost:
		draw_line(c + Vector2(-1,1) * r*.72, c + Vector2(1,-1) * r*.72, Holo.DANGER, 3, true)
	if amount >= 0:
		var badge := c + Vector2(.76,-.76) * r
		draw_circle(badge, 12, Color("#07121e"))
		_label_at(str(mini(99,amount)), badge + Vector2(0,5), 28, 14, Holo.STAMINA if amount else Holo.DANGER)
	if seconds > 0:
		draw_circle(c, r, Color("#030b1bc4"), true, -1, true)
		draw_arc(c, r-2, -PI*.5, -PI*.5 + TAU * fraction, 48, hue, 4, true)
		_label_at(str(seconds), c + Vector2(0,9), r*2, 26, Color.WHITE)
	if charge > 0:
		draw_arc(c, r - 6, -PI*.5, -PI*.5 + TAU * charge, 48, Holo.GOLD if charge >= .3 else AQUA, 5, true)

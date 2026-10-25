extends Control
## Overdrive HUD in the holo_widgets style: a segmented charge ring, four chamfered ultimate slots with
## vector glyphs, keys, cost bars and cooldown sweeps, plus the Nexus Eye energy gauge. Touch: tap a
## slot to cast, tap the eye gauge to toggle. Set `ultimates`, `eye` and `game` after creating it.

const Holo = preload("res://scripts/holo_theme.gd")
const SIZE := Vector2(372, 78)
const RING := 34.0
const SLOT := 50.0
const GAP := 8.0

var game: Node3D
var ultimates: RefCounted
var eye: RefCounted
var signature := ""
var slot_rects: Array = []
var eye_rect := Rect2()

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = SIZE
	size = SIZE

## Bottom right on desktop, above the action pad on touch layouts.
func place(view: Vector2, touch: bool, pad_height: float = 0.0) -> void:
	size = SIZE
	var bottom := view.y - 16 - (pad_height + 12 if touch else 0.0)
	position = Vector2(view.x - 16 - SIZE.x, bottom - SIZE.y)

func _process(_delta: float) -> void:
	if game != null: visible = not game.photo and not game.menu_open
	if not visible or ultimates == null: return
	var slots: Array = ultimates.slots()
	var full: bool = ultimates.charge_ratio() >= 1.0
	var parts := [JSON.stringify(slots), snappedf(ultimates.charge(), .5)]
	if eye != null: parts.append_array([snappedf(eye.energy_ratio(), .01), eye.active(), ceilf(eye.cooldown_left())])
	if (full or (eye != null and eye.active())) and not game.reduced_motion: parts.append(Time.get_ticks_msec() / 50)
	var next := str(parts)
	if next != signature:
		signature = next
		queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventScreenTouch or not event.pressed: return
	var local: Vector2 = event.position - global_position
	for i in range(slot_rects.size()):
		if (slot_rects[i] as Rect2).has_point(local):
			ultimates.cast(i)
			get_viewport().set_input_as_handled()
			return
	if eye != null and eye_rect.has_point(local):
		eye.toggle()
		get_viewport().set_input_as_handled()

func _draw() -> void:
	if ultimates == null: return
	var font := Holo.body_font if Holo.body_font != null else ThemeDB.fallback_font
	var t := Time.get_ticks_msec() / 1000.0
	var motion := 0.0 if game != null and game.reduced_motion else 1.0
	# Charge ring.
	var center := Vector2(RING + 4, RING + 4)
	var ratio: float = ultimates.charge_ratio()
	var full := ratio >= 1.0
	var accent := Holo.GOLD if full else Holo.VIOLET
	draw_circle(center, RING + 2, Color(.012, .04, .066, .86))
	var ticks := 40
	for k in range(ticks):
		var a0 := -PI * .5 + TAU * k / ticks + .03
		var a1 := -PI * .5 + TAU * (k + 1) / ticks - .03
		var lit := float(k) / ticks < ratio
		draw_arc(center, RING - 4, a0, a1, 3, Color(accent, .95) if lit else Color(Holo.MUTED, .18), 6.0)
	draw_arc(center, RING + 1, 0, TAU, 48, Color(accent, .55), 1.2)
	if full:
		var glow := .5 + .5 * sin(t * 5.0 * motion)
		for k in range(3):
			var a := t * 1.4 * motion + k * TAU / 3
			draw_arc(center, RING + 5, a, a + .7, 10, Color(Holo.GOLD, .5 + .5 * glow), 2.0)
	var percent := "%d" % int(ratio * 100)
	draw_string(font, center + Vector2(-RING, 1), percent, HORIZONTAL_ALIGNMENT_CENTER, RING * 2, 17, Color.WHITE)
	draw_string(font, center + Vector2(-RING, 14), "OVERDRIVE" if not full else "BEREIT", HORIZONTAL_ALIGNMENT_CENTER, RING * 2, 8, Color(accent, .95))
	# Ultimate slots.
	var slots: Array = ultimates.slots()
	slot_rects.clear()
	var x0 := RING * 2 + 16
	for i in range(slots.size()):
		var slot: Dictionary = slots[i]
		var origin := Vector2(x0 + i * (SLOT + GAP), 2)
		slot_rects.append(Rect2(origin, Vector2(SLOT, SLOT + 16)))
		var color := Color(str(slot.color))
		var ready: bool = slot.ready
		var active: bool = slot.active
		var cut := SLOT * .18
		var outline := PackedVector2Array([origin + Vector2(cut, 0), origin + Vector2(SLOT, 0), origin + Vector2(SLOT, SLOT - cut), origin + Vector2(SLOT - cut, SLOT), origin + Vector2(0, SLOT), origin + Vector2(0, cut)])
		draw_colored_polygon(outline, Color(.012, .04, .066, .86))
		if ready or active: draw_colored_polygon(outline, Color(color, .16 + (.1 * sin(t * 6.0 * motion) if active else 0.0)))
		_glyph(int(slot.mode), origin + Vector2(SLOT, SLOT) * .5, SLOT * .28, color if ready or active else Color(color, .38), t * motion)
		var wait := float(slot.wait)
		if wait > 0:
			var fraction := clampf(wait / maxf(.01, float(slot.total)), 0, 1)
			var middle := origin + Vector2(SLOT, SLOT) * .5
			var pie := PackedVector2Array([middle])
			var steps := maxi(2, int(28 * fraction))
			for s in range(steps + 1):
				var a := -PI * .5 + TAU * (1.0 - fraction) + TAU * fraction * s / steps
				pie.append(middle + Vector2(cos(a), sin(a)) * SLOT * .46)
			draw_colored_polygon(pie, Color(0, 0, 0, .55))
			var seconds := str(ceili(wait))
			draw_string_outline(font, Vector2(origin.x, origin.y + SLOT * .62), seconds, HORIZONTAL_ALIGNMENT_CENTER, SLOT, 17, 5, Color(0, 0, 0, .9))
			draw_string(font, Vector2(origin.x, origin.y + SLOT * .62), seconds, HORIZONTAL_ALIGNMENT_CENTER, SLOT, 17, Color.WHITE)
		# Cost bar: how much of this slot's price the meter already covers.
		var cover := clampf(float(ultimates.charge()) / maxf(1.0, float(slot.cost)), 0, 1)
		draw_rect(Rect2(origin + Vector2(4, SLOT - 6), Vector2(SLOT - 8 - cut * .5, 3)), Color(Holo.MUTED, .2))
		draw_rect(Rect2(origin + Vector2(4, SLOT - 6), Vector2((SLOT - 8 - cut * .5) * cover, 3)), Color(color, .9 if cover >= 1.0 else .5))
		var line := outline.duplicate()
		line.append(outline[0])
		draw_polyline(line, Color(color, .95 if ready or active else .45), 2.0 if slot.selected else 1.5)
		if slot.selected: draw_polyline(line, Color.WHITE, 1.0)
		draw_string(font, origin + Vector2(5, 13), str(slot.key), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
		draw_string(font, origin + Vector2(SLOT - 16, 13), str(slot.pad), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(Holo.MUTED, .8))
		var short := str(slot.name).get_slice(" ", 0)
		draw_string_outline(font, Vector2(origin.x - 4, SLOT + 14), short, HORIZONTAL_ALIGNMENT_CENTER, SLOT + 8, 11, 4, Color(0, 0, 0, .85))
		draw_string(font, Vector2(origin.x - 4, SLOT + 14), short, HORIZONTAL_ALIGNMENT_CENTER, SLOT + 8, 11, Holo.TEXT)
	# Nexus Eye gauge.
	if eye == null: return
	var ex := x0 + slots.size() * (SLOT + GAP) + 2
	var ew := SIZE.x - ex - 2
	eye_rect = Rect2(Vector2(ex, 2), Vector2(ew, SLOT + 16))
	var on: bool = eye.active()
	var energy: float = eye.energy_ratio()
	var eye_center := Vector2(ex + ew * .5, 18)
	var lid := 10.0
	var eye_color := Holo.CYAN if on or energy > .2 else Color(Holo.MUTED, .7)
	var shape := PackedVector2Array()
	for k in range(17):
		var a := PI * k / 16
		shape.append(eye_center + Vector2(-cos(a) * lid * 1.6, -sin(a) * lid * .75))
	for k in range(1, 16):
		var a := PI * k / 16
		shape.append(eye_center + Vector2(cos(a) * lid * 1.6, sin(a) * lid * .75))
	shape.append(shape[0])
	draw_polyline(shape, eye_color, 1.6)
	draw_circle(eye_center, lid * (.42 + (.08 * sin(t * 8.0 * motion) if on else 0.0)), Color(eye_color, .9 if on else .5))
	var segments := 8
	var bar_top := 36.0
	var bar_h := 24.0
	var seg_h := (bar_h - (segments - 1) * 2.0) / segments
	for k in range(segments):
		var y := bar_top + bar_h - (k + 1) * seg_h - k * 2.0
		var lit := clampf((energy - float(k) / segments) * segments, 0, 1)
		draw_rect(Rect2(ex + ew * .5 - 7, y, 14, seg_h), Color(.01, .035, .055, .78))
		if lit > 0: draw_rect(Rect2(ex + ew * .5 - 7, y + seg_h * (1.0 - lit), 14, seg_h * lit), Color(Holo.CYAN, .95 if on else .6))
	var caption := "G · AUGE"
	var cooldown: float = eye.cooldown_left()
	if on: caption = "%.0f s" % eye.time_left()
	elif cooldown > 0: caption = "%d s" % ceili(cooldown)
	draw_string_outline(font, Vector2(ex - 4, SLOT + 14), caption, HORIZONTAL_ALIGNMENT_CENTER, ew + 8, 10, 4, Color(0, 0, 0, .85))
	draw_string(font, Vector2(ex - 4, SLOT + 14), caption, HORIZONTAL_ALIGNMENT_CENTER, ew + 8, 10, Holo.CYAN if on else Holo.TEXT)

## Vector glyph per ultimate slot.
func _glyph(mode: int, c: Vector2, r: float, color: Color, t: float) -> void:
	match mode:
		0: # Gravity Well: spiral around a dark core
			var spiral := PackedVector2Array()
			for k in range(40):
				var a := k * .42 + t * 2.0
				spiral.append(c + Vector2(cos(a), sin(a)) * r * (1.0 - k / 44.0))
			draw_polyline(spiral, color, 2.0)
			draw_circle(c, r * .26, Color(0, 0, 0, .9))
			draw_arc(c, r * .3, 0, TAU, 20, color, 1.5)
		1: # Chrono Stasis: clock with backward hand
			draw_arc(c, r, 0, TAU, 32, color, 2.0)
			for k in range(12): draw_line(c + Vector2.from_angle(k * TAU / 12) * r * .78, c + Vector2.from_angle(k * TAU / 12) * r * (.92 if k % 3 else .62), color, 1.5)
			draw_line(c, c + Vector2.from_angle(-PI * .5 - t * 1.5) * r * .7, color, 2.2)
			draw_line(c, c + Vector2.from_angle(-PI * .1) * r * .45, color, 2.2)
		2: # Orbital Lance: beam onto a crosshair
			draw_rect(Rect2(c + Vector2(-r * .14, -r * 1.1), Vector2(r * .28, r * 1.1)), color)
			draw_arc(c + Vector2(0, r * .35), r * .55, 0, TAU, 24, color, 2.0)
			for k in [-1, 1]:
				draw_line(c + Vector2(k * r * .7, r * .35), c + Vector2(k * r * 1.05, r * .35), color, 2.0)
			draw_circle(c + Vector2(0, r * .35), r * .12, color)
		_: # Nexus Wings: two feathered wings
			for side in [-1.0, 1.0]:
				for k in range(3):
					var a := deg_to_rad(-30 + k * 28)
					var tip := c + Vector2(side * cos(a) * r * (1.1 - k * .15), -sin(a) * r * .9 - r * .1)
					draw_line(c + Vector2(side * r * .12, 0), tip, color, 2.4 - k * .4)
			draw_circle(c + Vector2(0, r * .15), r * .18, color)

extends RefCounted
## Custom-drawn holo HUD instruments: segmented neon bars with a trailing damage ghost, the ability
## hotbar with radial cooldown sweeps and vector glyphs, and a heading compass with bearings.

const Holo = preload("res://scripts/holo_theme.gd")

## Segmented bar. `value` and `ghost` are 0..1; the ghost trails behind losses so hits read clearly.
class Bar extends Control:
	var value := 1.0
	var ghost := 1.0
	var color := Color("#4ff3ff")
	var segments := 20
	var caption := ""
	var detail := ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_value(amount: float) -> void:
		amount = clampf(amount, 0, 1)
		if amount > ghost: ghost = amount
		if amount != value:
			value = amount
			queue_redraw()

	func set_text(new_caption: String, new_detail: String) -> void:
		if new_caption == caption and new_detail == detail: return
		caption = new_caption
		detail = new_detail
		queue_redraw()

	func _process(delta: float) -> void:
		if ghost > value:
			ghost = move_toward(ghost, value, delta * .45)
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_rect(Rect2(Vector2.ZERO, size), Color(.01, .035, .055, .78))
		var gap := 2.0 if h >= 6 else 1.0
		var width := (w - gap * (segments - 1)) / segments
		for i in range(segments):
			var x := i * (width + gap)
			var start := float(i) / segments
			var filled := clampf((value - start) * segments, 0, 1)
			var trailing := clampf((ghost - start) * segments, 0, 1)
			if trailing > filled: draw_rect(Rect2(x + width * filled, 0, width * (trailing - filled), h), Color(1, .92, .75, .5))
			if filled > 0:
				draw_rect(Rect2(x, 0, width * filled, h), color)
				draw_rect(Rect2(x, 0, width * filled, maxf(1, h * .28)), color.lightened(.45))
		draw_rect(Rect2(Vector2.ZERO, size), Color(color, .55), false, 1.0)
		if caption.is_empty() or h < 11: return
		var font := Holo.body_font if Holo.body_font != null else ThemeDB.fallback_font
		var text_size := int(h * .8)
		var baseline := h * .5 + text_size * .36
		draw_string_outline(font, Vector2(5, baseline), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, 4, Color(0, 0, 0, .8))
		draw_string(font, Vector2(5, baseline), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, Color.WHITE)
		if not detail.is_empty():
			draw_string_outline(font, Vector2(0, baseline), detail, HORIZONTAL_ALIGNMENT_RIGHT, w - 5, text_size, 4, Color(0, 0, 0, .8))
			draw_string(font, Vector2(0, baseline), detail, HORIZONTAL_ALIGNMENT_RIGHT, w - 5, text_size, Color.WHITE)

## Ability hotbar: one chamfered slot per entry {key, name, mode, color, wait, total}.
class Hotbar extends Control:
	var slots: Array = []
	var signature := ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_slots(entries: Array) -> void:
		var next := JSON.stringify(entries)
		if next == signature: return
		signature = next
		slots = entries
		queue_redraw()

	func _draw() -> void:
		if slots.is_empty(): return
		var font := Holo.body_font if Holo.body_font != null else ThemeDB.fallback_font
		var side := size.y
		var gap := 10.0
		for i in range(slots.size()):
			var slot: Dictionary = slots[i]
			var origin := Vector2(i * (side + gap), 0)
			var color := Color(slot.color)
			var ready: bool = float(slot.wait) <= 0
			var cut := side * .18
			var outline := PackedVector2Array([origin + Vector2(cut, 0), origin + Vector2(side, 0), origin + Vector2(side, side - cut), origin + Vector2(side - cut, side), origin + Vector2(0, side), origin + Vector2(0, cut)])
			draw_colored_polygon(outline, Color(.012, .04, .066, .86))
			if ready: draw_colored_polygon(outline, Color(color, .14))
			glyph(self, int(slot.mode), origin + Vector2(side, side) * .5, side * .3, color if ready else Color(color, .4))
			if not ready:
				# Remaining cooldown as a dark sweep that shrinks clockwise.
				var fraction := clampf(float(slot.wait) / maxf(.01, float(slot.total)), 0, 1)
				var center := origin + Vector2(side, side) * .5
				var pie := PackedVector2Array([center])
				var steps := maxi(2, int(32 * fraction))
				for s in range(steps + 1):
					var a := -PI * .5 + TAU * (1.0 - fraction) + TAU * fraction * s / steps
					pie.append(center + Vector2(cos(a), sin(a)) * side * .46)
				draw_colored_polygon(pie, Color(0, 0, 0, .55))
				var seconds := str(ceili(float(slot.wait)))
				draw_string_outline(font, Vector2(origin.x, origin.y + side * .62), seconds, HORIZONTAL_ALIGNMENT_CENTER, side, int(side * .36), 5, Color(0, 0, 0, .9))
				draw_string(font, Vector2(origin.x, origin.y + side * .62), seconds, HORIZONTAL_ALIGNMENT_CENTER, side, int(side * .36), Color.WHITE)
			outline.append(outline[0])
			draw_polyline(outline, Color(color, .95 if ready else .45), 1.5)
			draw_string(font, origin + Vector2(5, side * .26), str(slot.key), HORIZONTAL_ALIGNMENT_LEFT, -1, int(side * .22), Color.WHITE)
			draw_string_outline(font, Vector2(origin.x - 6, side + 14), str(slot.name), HORIZONTAL_ALIGNMENT_CENTER, side + 12, 12, 4, Color(0, 0, 0, .85))
			draw_string(font, Vector2(origin.x - 6, side + 14), str(slot.name), HORIZONTAL_ALIGNMENT_CENTER, side + 12, 12, Holo.TEXT)

	## Vector glyph per ability mode, drawn at `center` with radius `r`.
	static func glyph(canvas: Control, mode: int, center: Vector2, r: float, color: Color) -> void:
		match mode:
			0: # Magma Forge: flame
				canvas.draw_colored_polygon(PackedVector2Array([center + Vector2(0, -r), center + Vector2(r * .62, r * .25), center + Vector2(r * .3, r), center + Vector2(-r * .3, r), center + Vector2(-r * .62, r * .25)]), color)
				canvas.draw_colored_polygon(PackedVector2Array([center + Vector2(0, -r * .2), center + Vector2(r * .28, r * .55), center + Vector2(0, r * .9), center + Vector2(-r * .28, r * .55)]), Color(0, 0, 0, .45))
			1: # Coral Surge: waves
				for row in range(2):
					var wave := PackedVector2Array()
					for k in range(13):
						var x := -r + 2 * r * k / 12.0
						wave.append(center + Vector2(x, (row - .5) * r * .8 + sin(k * .9) * r * .22))
					canvas.draw_polyline(wave, color, 2.5)
			2: # Rime Barrier: hexagonal shield
				var hexagon := PackedVector2Array()
				for k in range(7): hexagon.append(center + Vector2.from_angle(PI / 6 + k * TAU / 6) * r)
				canvas.draw_polyline(hexagon, color, 2.5)
				canvas.draw_line(center + Vector2(0, -r * .55), center + Vector2(0, r * .55), color, 2)
			3: # Rootstrider Call: branching roots
				canvas.draw_line(center + Vector2(0, -r), center + Vector2(0, r), color, 2.5)
				for k in [-1, 1]:
					canvas.draw_line(center + Vector2(0, -r * .1), center + Vector2(k * r * .8, -r * .7), color, 2)
					canvas.draw_line(center + Vector2(0, r * .35), center + Vector2(k * r * .7, r * .9), color, 2)
			4: # Shade Step: chevrons
				for k in range(2):
					var x := (k - .5) * r * .8
					canvas.draw_polyline(PackedVector2Array([center + Vector2(x - r * .35, -r * .7), center + Vector2(x + r * .35, 0), center + Vector2(x - r * .35, r * .7)]), color, 3)
			5: # Star Rift: four-point star
				var star := PackedVector2Array()
				for k in range(8): star.append(center + Vector2.from_angle(-PI / 2 + k * PI / 4) * (r if k % 2 == 0 else r * .3))
				canvas.draw_colored_polygon(star, color)
			6: # Hyper Fold: nested rotated frames
				for k in range(2):
					var frame := PackedVector2Array()
					var size := r * (1.0 - k * .45)
					for c in range(5): frame.append(center + Vector2.from_angle(PI / 4 * k + c * TAU / 4) * size)
					canvas.draw_polyline(frame, color, 2)
			7: # Quantum Echo: rings
				canvas.draw_arc(center, r, 0, TAU, 32, color, 2)
				canvas.draw_arc(center, r * .55, 0, TAU, 24, color, 2)
				canvas.draw_circle(center, r * .16, color)
			_: # Devil Nova: burst
				for k in range(8):
					var dir := Vector2.from_angle(k * TAU / 8)
					canvas.draw_line(center + dir * r * .3, center + dir * r * (1.0 if k % 2 == 0 else .7), color, 2.5)
				canvas.draw_circle(center, r * .22, color)

## Heading strip: cardinal points, the camera heading and bearings of objectives and places.
class Compass extends Control:
	var heading := 0.0
	var marks: Array = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _x(bearing: float) -> float:
		return size.x * .5 + wrapf(bearing - heading, -PI, PI) / (PI * .55) * size.x * .5

	func _draw() -> void:
		var font := Holo.body_font if Holo.body_font != null else ThemeDB.fallback_font
		var w := size.x
		var h := size.y
		draw_rect(Rect2(Vector2.ZERO, size), Color(.012, .04, .066, .7))
		draw_line(Vector2(0, h - 1), Vector2(w, h - 1), Color(Holo.CYAN, .45), 1)
		var names := ["N", "NO", "O", "SO", "S", "SW", "W", "NW"]
		for k in range(72):
			var bearing := k * TAU / 72
			var x := _x(bearing)
			if x < 2 or x > w - 2: continue
			var major := k % 9 == 0
			draw_line(Vector2(x, h - (9 if major else 4)), Vector2(x, h - 1), Color(Holo.CYAN, .8 if major else .3), 1)
			if major:
				var label: String = names[k / 9]
				draw_string(font, Vector2(x - 20, h * .55), label, HORIZONTAL_ALIGNMENT_CENTER, 40, 13 if label.length() == 1 else 11, Color.WHITE if label == "N" else Color(Holo.TEXT, .85))
		for mark in marks:
			var x := clampf(_x(float(mark[0])), 5, w - 5)
			var color: Color = mark[1]
			draw_colored_polygon(PackedVector2Array([Vector2(x, h - 13), Vector2(x + 5, h - 7), Vector2(x, h - 1), Vector2(x - 5, h - 7)]), color)
		draw_colored_polygon(PackedVector2Array([Vector2(w * .5 - 6, 0), Vector2(w * .5 + 6, 0), Vector2(w * .5, 6)]), Holo.CYAN)

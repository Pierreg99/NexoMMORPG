extends Control
## Full-screen holo world map: a shaded relief of the region generated from the terrain rules
## (contours, water, lava), the explorable boundary, every point of interest with a legend,
## living enemies and the traveler's position and facing. North is up. Fast-travel buttons under
## the legend jump to local destinations including star lifts and discovered waystones.

signal close_requested

const Holo = preload("res://scripts/holo_theme.gd")
const Rules = preload("res://scripts/world_rules.gd")
const Emblem = preload("res://scripts/territory_emblem.gd")
const PIXELS := 220

var relief: ImageTexture
var relief_key := ""
var title := ""
var radius := 24.0
## Metres across the map: 160 m for the former small regions, the whole kilometre region otherwise.
var span := 160.0
var marks: Array = []
var enemies: Array = []
var player := Vector3.ZERO
var facing := Vector3.FORWARD
var legend: Array = []
## The one continent as [layer name, [[Vector2i tile, region name, accent, here, locked, id], ...]].
var continent: Array = []
## Territory identities by region id (connections.json "territories"); tapping one calls `on_territory`.
var specs: Dictionary = {}
var on_territory := Callable()
## The traveler's sigil, marked on every territory they have secured.
var owner_spec: Dictionary = {}
var secured: Array = []
var hits: Array = []
## Half the side of the territory (the tile edge, where neighbours begin); 0 for a region on its own.
var territory_edge := 0.0
## The continent's cell size as laid out, and whether it sits over the map's corner.
var cell_size := CELL
var inset := false
var travel: VBoxContainer
var travel_scroll: ScrollContainer
var close_button: Button

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	travel_scroll = ScrollContainer.new()
	travel_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	travel_scroll.follow_focus = true
	add_child(travel_scroll)
	travel = VBoxContainer.new()
	travel.size_flags_horizontal = SIZE_EXPAND_FILL
	travel.add_theme_constant_override("separation", 6)
	travel_scroll.add_child(travel)
	close_button = Button.new()
	close_button.text = "Karte schließen" if DisplayServer.is_touchscreen_available() else "Karte schließen · Esc"
	close_button.pressed.connect(close_requested.emit)
	add_child(close_button)
	resized.connect(_layout)

## Fast-travel destinations as [label, Vector3]; `jump` is called with the chosen row.
func set_travel(rows: Array, jump: Callable) -> void:
	for child in travel.get_children():
		travel.remove_child(child)
		child.queue_free()
	travel_scroll.scroll_vertical = 0
	var previous := close_button
	for row in rows:
		var button := Button.new()
		button.text = str(row[0])
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size.y = 44
		button.pressed.connect(func() -> void: jump.call(row))
		travel.add_child(button)
		# The nearest control below a clipped row may be the fixed close button.
		# Keep the entire list in order for the D-pad and let focus scroll it.
		previous.focus_neighbor_bottom = previous.get_path_to(button)
		button.focus_neighbor_top = button.get_path_to(previous)
		previous = button
	previous.focus_neighbor_bottom = previous.get_path_to(close_button)
	close_button.focus_neighbor_top = close_button.get_path_to(previous)

func first_travel_button() -> Button:
	for child in travel.get_children():
		if child is Button and not child.is_queued_for_deletion(): return child
	return null

func _legend_step(rect: Rect2) -> float:
	# Reserve space for the heading, at least three destinations and a fixed exit.
	return clampf(floorf((rect.size.y - 306) / maxi(1, legend.size())), 16, 24)

func _layout() -> void:
	var rect := _map_rect()
	var x := rect.end.x + 28
	var width := clampf(size.x - x - 192, 220, 320)
	close_button.position = Vector2(x, rect.end.y - 44)
	close_button.size = Vector2(width, 44)
	travel_scroll.position = Vector2(x, rect.position.y + 102 + legend.size() * _legend_step(rect))
	travel_scroll.size = Vector2(width, maxf(0, close_button.position.y - 12 - travel_scroll.position.y))
	_continent_layout()
	queue_redraw()

## Opens the map for the current region. `markers` rows are [Vector3, Color, size, label].
func show_region(world: Dictionary, explorable: float, markers: Array, foes: Array, at: Vector3, look: Vector3, rows: Array) -> void:
	var key := "%s:%d" % [world.id, int(explorable)]
	span = 160.0 if explorable <= 72.0 else ceilf(explorable * 2.25 / 100.0) * 100.0
	if key != relief_key:
		relief = _relief(int(world.biome), Color(world.accent))
		relief_key = key
	title = str(world.name).to_upper()
	radius = explorable
	marks = markers
	enemies = foes
	player = at
	facing = look
	legend = rows
	visible = true
	_layout()

## Shaded relief: height ramp tinted by the region accent, hillshade from the north-west, contour lines
## (every 1.5 m on the small maps, every 20 m on the kilometre maps), seas, lakes and rivers, and lava.
func _relief(biome: int, accent: Color) -> ImageTexture:
	var image := Image.create(PIXELS, PIXELS, false, Image.FORMAT_RGB8)
	var low := Color("#18323a").lerp(accent, .15)
	var high := Color("#c9d8cf").lerp(accent, .22)
	var light := Vector3(-.6, .7, -.4).normalized()
	var field: Rules.TerrainField.Field = Rules.TerrainField.for_biome(biome)
	var pixel := span / PIXELS
	var bottom := -3.0
	var range_m := 12.0
	var contour := 1.5
	if field != null:
		bottom = -10.0
		range_m = 420.0
		contour = 20.0
	for j in range(PIXELS):
		for i in range(PIXELS):
			var x := -span * .5 + (i + .5) * pixel
			var z := -span * .5 + (j + .5) * pixel
			var h := Rules.height(biome, x, z)
			var dx := Rules.height(biome, x + pixel * .5, z) - Rules.height(biome, x - pixel * .5, z)
			var dz := Rules.height(biome, x, z + pixel * .5) - Rules.height(biome, x, z - pixel * .5)
			var normal := Vector3(-dx, 2.0 * maxf(pixel * .5, 1.0), -dz).normalized()
			var shade := clampf(normal.dot(light) * .65 + .45, .25, 1.15)
			var color := low.lerp(high, clampf(sqrt(maxf(h - bottom, 0.0) / range_m), 0, 1)) * shade
			if absf(fposmod(h, contour)) < contour * .07: color = color.darkened(.25)
			if field != null:
				if field.water_kind == "water" and h < field.water_level: color = Color("#0f4a5c").lerp(Color("#1d7a8c"), clampf((h - field.water_level + 6.0) / 6.0, 0, 1))
				elif field.water_kind == "lava" and h < field.water_level + .25: color = Color("#ff5a1a").lerp(Color("#ffb347"), clampf(h - field.water_level + 1.0, 0, 1))
			else:
				if biome in [3, 5] and h < -.7: color = Color("#0f4a5c").lerp(Color("#1d7a8c"), clampf((h + 3.0) / 2.3, 0, 1))
				if biome in [2, 9] and x >= 26 and h < .65: color = Color("#ff5a1a").lerp(Color("#ffb347"), clampf(h + .5, 0, 1))
			image.set_pixel(i, j, Color(color.r, color.g, color.b))
	return ImageTexture.create_from_image(image)

func _map_rect() -> Rect2:
	var side := minf(size.x - 300, size.y - 90)
	side = maxf(side, 200)
	return Rect2(Vector2(40, (size.y - side) * .5), Vector2(side, side))

func _to_map(at: Vector3, rect: Rect2) -> Vector2:
	return rect.position + (Vector2(at.x, at.z) + Vector2.ONE * span * .5) / span * rect.size.x

## At this scale even a 50 m walk from camp is only a few pixels. Place labels
## against the actual icon and text bounds, starting with the time anchor and
## gates (the last markers). A crowded site keeps its dot even without a label.
func _marker_labels(font: Font, rect: Rect2) -> Array:
	var labels := []
	var used: Array[Rect2] = [Rect2(_to_map(player, rect), Vector2.ZERO).grow(11)]
	if inset and not hits.is_empty():
		var corner: Rect2 = hits[0][0]
		for hit in hits: corner = corner.merge(hit[0])
		used.append(corner.grow(18))
	for mark in marks:
		used.append(Rect2(_to_map(mark[0], rect), Vector2.ZERO).grow(float(mark[2]) + 4))
	for i in range(marks.size() - 1, -1, -1):
		var mark: Array = marks[i]
		if mark.size() < 4 or str(mark[3]).is_empty(): continue
		var at := _to_map(mark[0], rect)
		var text := str(mark[3])
		var extent := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).ceil() + Vector2(6, 4)
		var gap := float(mark[2]) + 5.0
		var step := extent * .5 + Vector2.ONE * gap
		for side in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN, Vector2(1, -1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var bounds := Rect2((at + step * side - extent * .5).round(), extent)
			if not rect.encloses(bounds): continue
			var clear := true
			for other in used:
				if other.intersects(bounds):
					clear = false
					break
			if clear:
				labels.append([bounds, text])
				used.append(bounds)
				break
	return labels

func _draw() -> void:
	var font := Holo.body_font if Holo.body_font != null else ThemeDB.fallback_font
	var title_font := Holo.title_font if Holo.title_font != null else font
	draw_rect(Rect2(Vector2.ZERO, size), Color(.005, .02, .035, .88))
	var rect := _map_rect()
	if relief != null: draw_texture_rect(relief, rect, false, Color(1, 1, 1, .92))
	# Chamfered holo frame and a coarse 20 m grid.
	var cut := 18.0
	var frame := PackedVector2Array([rect.position + Vector2(cut, 0), rect.end - Vector2(0, rect.size.y), rect.end - Vector2(0, cut),
		rect.end - Vector2(cut, 0), rect.position + Vector2(0, rect.size.y), rect.position + Vector2(0, cut), rect.position + Vector2(cut, 0)])
	draw_polyline(frame, Holo.CYAN, 2.0)
	for k in range(1, 8):
		var t := k / 8.0
		draw_line(rect.position + Vector2(rect.size.x * t, 0), rect.position + Vector2(rect.size.x * t, rect.size.y), Color(Holo.CYAN, .08), 1)
		draw_line(rect.position + Vector2(0, rect.size.y * t), rect.position + Vector2(rect.size.x, rect.size.y * t), Color(Holo.CYAN, .08), 1)
	var scale := rect.size.x / span
	var center := _to_map(Vector3.ZERO, rect)
	draw_arc(center, radius * scale, 0, TAU, 96, Color("#ff8c5a"), 2.0)
	if territory_edge > 0.0:
		# The territory's own square: past it the neighbours' land begins.
		var corner := _to_map(Vector3(-territory_edge, 0, -territory_edge), rect)
		var side := territory_edge * 2.0 * scale
		var square := PackedVector2Array([corner, corner + Vector2(side, 0), corner + Vector2(side, side), corner + Vector2(0, side), corner])
		for k in range(4):
			var a: Vector2 = square[k]
			var b: Vector2 = square[k + 1]
			for d in range(0, 40, 2): draw_line(a.lerp(b, d / 40.0), a.lerp(b, (d + 1) / 40.0), Color(Holo.GOLD, .75), 2.0)
	draw_arc(center, 24.0 * scale, 0, TAU, 64, Color(Holo.GOLD, .45), 1.0)
	for foe in enemies: draw_circle(_to_map(foe, rect), 3.0, Color("#ff5a4a"))
	for mark in marks:
		var at := _to_map(mark[0], rect)
		var color: Color = mark[1]
		var r := float(mark[2]) + 1.5
		draw_circle(at, r + 2.0, Color(0, 0, 0, .7))
		draw_circle(at, r, color)
	for label in _marker_labels(font, rect):
		var baseline: Vector2 = label[0].position + Vector2(3, 2 + font.get_ascent(12))
		draw_string_outline(font, baseline, label[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color(0, 0, 0, .85))
		draw_string(font, baseline, label[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Holo.TEXT)
	# Traveler arrow, north-up.
	var me := _to_map(player, rect)
	var forward := Vector2(facing.x, facing.z).normalized()
	if forward.length_squared() < .5: forward = Vector2.UP
	var side_dir := Vector2(-forward.y, forward.x)
	draw_colored_polygon(PackedVector2Array([me + forward * 11, me - forward * 6 + side_dir * 7, me - forward * 6 - side_dir * 7]), Color.WHITE)
	draw_string(font, rect.position + Vector2(rect.size.x * .5 - 6, -8), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Holo.CYAN)
	# Side panel: title, scale, legend and controls.
	var x := rect.end.x + 28
	draw_string(title_font, Vector2(x, rect.position.y + 24), title, HORIZONTAL_ALIGNMENT_LEFT, size.x - x - 20, 22, Color.WHITE)
	draw_string(font, Vector2(x, rect.position.y + 50), "Erkundbar bis %d m · Raster %d m" % [int(radius), int(span / 8.0)], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Holo.MUTED)
	var y := rect.position.y + 86
	for row in legend:
		draw_circle(Vector2(x + 7, y - 5), 6, row[0])
		draw_string(font, Vector2(x + 22, y), str(row[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Holo.TEXT)
		y += _legend_step(rect)
	draw_string(font, Vector2(x, y), "SCHNELLREISE · %d Ziele" % travel.get_child_count(), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Holo.GOLD)
	_draw_continent(font, rect, x)

const CELL := Vector2(34, 34)
const GAP := 3.0

## Where the continent goes: [[layer name, label position, [[cell Rect2, tile row], ...]], ...]; empty when
## the side panel has no room. `hits` keeps every cell for taps.
func _continent_layout() -> Array:
	hits.clear()
	var rows: Array = []
	if continent.is_empty(): return rows
	var rect := _map_rect()
	var x := rect.end.x + 28
	var unit := CELL
	var measure := func(c: Vector2) -> float:
		var total := 24.0
		for layer in continent: total += 18.0 + _span(layer[1]).size.y * (c.y + GAP)
		return total
	var cx := x + travel_scroll.size.x + 16
	var cy := rect.position.y + 86.0
	inset = false
	if size.x - cx < 4.0 * (unit.x + GAP) + 10.0 or cy + float(measure.call(unit)) > rect.end.y - 24.0:
		# No room beside the map: a compact continent in the map's top right corner.
		unit = Vector2(24, 24)
		inset = true
		cx = rect.end.x - 4.0 * (unit.x + GAP) - 16.0
		cy = rect.position.y + 14.0
	cell_size = unit
	rows.append(["", Vector2(cx, cy), []])
	cy += 24.0
	for layer in continent:
		var bounds := _span(layer[1])
		var cells: Array = []
		for tile in layer[1]:
			var cell := Rect2(Vector2(cx, cy) + Vector2((tile[0] as Vector2i) - bounds.position) * (unit + Vector2.ONE * GAP), unit)
			cells.append([cell, tile])
			hits.append([cell.grow(1), str(tile[5]) if tile.size() > 5 else ""])
		rows.append([str(layer[0]), Vector2(cx, cy - 4), cells])
		cy += 18.0 + bounds.size.y * (unit.y + GAP)
	return rows

## The continent: every layer as a grid of territory emblems; neighbours share a walkable border.
## Tapping an emblem opens that territory's identity.
func _draw_continent(font: Font, _rect: Rect2, _x: float) -> void:
	var rows := _continent_layout()
	if rows.is_empty(): return
	if inset:
		var last: Array = rows[-1][2]
		var bottom: float = (last[-1][0] as Rect2).end.y if not last.is_empty() else rows[0][1].y + 200.0
		draw_rect(Rect2(rows[0][1] - Vector2(10, 18), Vector2(4.0 * (cell_size.x + GAP) + 20.0, bottom - rows[0][1].y + 30.0)), Color(.005, .02, .035, .82))
	var compact: bool = inset or size.x - rows[0][1].x < 240
	draw_string(font, rows[0][1], "TERRITORIEN" if compact else "TERRITORIEN · TIPPEN FÜR IDENTITÄT", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Holo.GOLD)
	for k in range(1, rows.size()):
		draw_string(font, rows[k][1], str(rows[k][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Holo.MUTED)
		for entry in rows[k][2]:
			var cell: Rect2 = entry[0]
			var tile: Array = entry[1]
			var accent: Color = tile[2]
			var id := str(tile[5]) if tile.size() > 5 else ""
			draw_rect(cell, Color(accent, .10 if tile[4] else .22))
			if specs.has(id): Emblem.draw(self, cell.get_center(), cell_size.y * .92, specs[id], false, bool(tile[4]))
			else: draw_string(font, cell.position + Vector2(3, 18), str(tile[1]).left(4), HORIZONTAL_ALIGNMENT_LEFT, cell_size.x - 4, 10, Color.WHITE)
			if tile[3]: draw_rect(cell.grow(2), Color.WHITE, false, 2.0)
			if not owner_spec.is_empty() and secured.has(id): Emblem.draw(self, cell.end - Vector2.ONE * cell_size.y * .2, cell_size.y * .5, owner_spec)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and on_territory.is_valid():
		if hits.is_empty(): _continent_layout()
		for hit in hits:
			if (hit[0] as Rect2).has_point(event.position) and not str(hit[1]).is_empty():
				accept_event()
				on_territory.call(str(hit[1]))
				return

func _span(tiles: Array) -> Rect2i:
	var low := Vector2i(1 << 20, 1 << 20)
	var high := -low
	for tile in tiles:
		low = Vector2i(mini(low.x, tile[0].x), mini(low.y, tile[0].y))
		high = Vector2i(maxi(high.x, tile[0].x), maxi(high.y, tile[0].y))
	return Rect2i(low, high - low + Vector2i.ONE)

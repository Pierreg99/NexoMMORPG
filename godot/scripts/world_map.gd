extends Control
## Full-screen holo world map: a shaded relief of the region generated from the terrain rules
## (contours, water, lava), the explorable boundary, every point of interest with a legend,
## living enemies and the traveler's position and facing. North is up. Fast-travel buttons under
## the legend jump to the camp, the outpost, the merchant, the rift gate or the portal.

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

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	travel = VBoxContainer.new()
	travel.add_theme_constant_override("separation", 6)
	add_child(travel)

## Fast-travel destinations as [label, Vector3]; `jump` is called with the chosen row.
func set_travel(rows: Array, jump: Callable) -> void:
	for child in travel.get_children(): child.queue_free()
	var caption := Label.new()
	caption.text = "SCHNELLREISE"
	caption.add_theme_color_override("font_color", Holo.GOLD)
	travel.add_child(caption)
	for row in rows:
		var button := Button.new()
		button.text = str(row[0])
		button.custom_minimum_size = Vector2(230, 40)
		button.pressed.connect(func() -> void: jump.call(row))
		travel.add_child(button)

func first_travel_button() -> Button:
	for child in travel.get_children():
		if child is Button and not child.is_queued_for_deletion(): return child
	return null

func _place_travel() -> void:
	var rect := _map_rect()
	travel.position = Vector2(rect.end.x + 28, rect.position.y + 96 + legend.size() * 26)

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
	_place_travel()
	_continent_layout()
	queue_redraw()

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
		if mark.size() > 3 and not str(mark[3]).is_empty():
			draw_string_outline(font, at + Vector2(r + 4, 4), str(mark[3]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color(0, 0, 0, .85))
			draw_string(font, at + Vector2(r + 4, 4), str(mark[3]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Holo.TEXT)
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
		y += 26
	_draw_continent(font, rect, x)
	draw_string(font, Vector2(x, rect.end.y - 6), "M / Esc / B · Karte schließen", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Holo.MUTED)

const CELL := Vector2(30, 30)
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
	var cx := x + 250.0
	var cy := rect.position.y + 86.0
	inset = false
	if size.x - cx < 4.0 * (unit.x + GAP) + 10.0:
		cx = x
		cy = travel.position.y + travel.size.y + 14.0
	if cy + float(measure.call(unit)) > rect.end.y - 24.0:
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
	draw_string(font, rows[0][1], "TERRITORIEN" if inset else "TERRITORIEN · TIPPEN FÜR IDENTITÄT", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Holo.GOLD)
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

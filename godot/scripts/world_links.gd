extends RefCounted
## World links (connections.json): every world is joined to its neighbours by gates. The gate kinds
## are a road arch, a mountain pass, a coast path, a descent into the depths, a stair into the sky, a
## dimensional rift, a fairy ring and a star lift.
## - Travel: using a gate (E / Y, the touch Aktion button) travels to the neighbour, which arrives at
##   its matching gate and faces into that world instead of starting at the camp.
## - Placement: each gate stands 130–280 m from the camp on its bearing, on flat, dry ground that can
##   be reached on foot and is clear of the points of interest, patrol homes and the realms' buildings.
## - Map: gates show on the map, compass and minimap, become fast-travel points and are listed in the
##   journal.
## - Endworld: its gate stays sealed until the three dimensions are secured.
## One world: the regions lie in layers (Oberwelt, Himmelsschicht, Dimensionen, Tiefe, Weltraum) on a
## grid of tiles (connections.json → continent). Neighbours on the grid share a border instead of a
## gate. Walking, driving, flying or riding over the edge of a region toward a neighbour carries the
## traveler across: a short veil, then the neighbour's opposite edge with the same sideways offset,
## heading and speed, still in the car, the plane or on the dragon. Border stones mark the crossings.
## Gates remain only between layers and between regions that are not grid neighbours.

const OW = preload("res://scripts/open_world_rules.gd")
const Rules = preload("res://scripts/world_rules.gd")
const RealmSets = preload("res://scripts/realm_sets.gd")
const STAGED := "res://Data/connections.json"
const SOURCE := "res://../unreal/Content/Data/connections.json"
const REACH := 5.5
const VERB := {"road": "Straße", "pass": "Pass", "coast": "Küstenweg", "descent": "Abstieg", "ascent": "Aufstieg",
	"rift": "Riss", "fairy": "Feenkreis", "starlift": "Sternenaufzug"}

var game: Node3D
var data: Dictionary = {}
## Gates of the current world: {link, to, name, kind, position, front, facing, node}.
var gates: Array = []
## Link to arrive by after the next world build (-1: the camp).
var pending := -1
var arrival_text := ""
## The arrival line of the last gate travel, for the warp's arrival notice.
var last_arrival := ""
var kit: RefCounted
var root: Node3D
## Flora clearings around the gates.
var zones: Array = []
## A border crossing in progress: direction, sideways offset, vehicle and heading to arrive with.
var border: Dictionary = {}
## Border stones of the current world: {to, dir, position}.
var borders: Array = []
## Scripted tests keep the region edge unless they ask for crossings.
var borders_in_tests := false
var crossings := 0
## The territory the last border crossing came from.
var last_from := ""

func _init(owner: Node3D) -> void:
	game = owner
	for path in [STAGED, ProjectSettings.globalize_path(SOURCE)]:
		if not FileAccess.file_exists(path): continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary and parsed.has("links"):
			data = parsed
			break

func reset() -> void:
	gates.clear()
	borders.clear()
	zones.clear()
	root = null

# ---------------------------------------------------------------- the continent

## Every region of `id`'s layer with its tile, {region: [x, y]}; {} off the continent.
func layer_regions(id: String) -> Dictionary:
	for layer in data.get("continent", {}).get("layers", []):
		if (layer.regions as Dictionary).has(id): return layer.regions
	return {}

## The layer id and grid tile of region `id`, or [] when it is not on the continent.
func tile_of(id: String) -> Array:
	for layer in data.get("continent", {}).get("layers", []):
		if (layer.regions as Dictionary).has(id): return [str(layer.id), Vector2i(int(layer.regions[id][0]), int(layer.regions[id][1]))]
	return []

func is_border(a: String, b: String) -> bool:
	var ta := tile_of(a)
	var tb := tile_of(b)
	if ta.is_empty() or tb.is_empty() or ta[0] != tb[0]: return false
	var step: Vector2i = (tb[1] as Vector2i) - (ta[1] as Vector2i)
	return absi(step.x) + absi(step.y) == 1

## Grid neighbours of `id`: [direction on the ground (x east, y = z south), neighbour id, way name].
func neighbours(id: String) -> Array:
	var rows: Array = []
	var here := tile_of(id)
	if here.is_empty(): return rows
	for layer in data.continent.layers:
		if str(layer.id) != str(here[0]): continue
		for other in layer.regions:
			if str(other) == id or not is_border(id, str(other)): continue
			var step := Vector2(int(layer.regions[other][0]), int(layer.regions[other][1])) - Vector2(here[1].x, here[1].y)
			var way := ""
			for link in data.links:
				if (str(link.a) == id and str(link.b) == str(other)) or (str(link.b) == id and str(link.a) == str(other)): way = str(link.name)
			rows.append([step.normalized(), str(other), way])
	return rows

const DIRECTIONS := ["Norden", "Nordosten", "Osten", "Südosten", "Süden", "Südwesten", "Westen", "Nordwesten"]
static func direction_name(dir: Vector2) -> String:
	var bearing := fmod(rad_to_deg(atan2(dir.x, -dir.y)) + 360.0, 360.0)
	return DIRECTIONS[int(round(bearing / 45.0)) % 8]

## Every way out of the current world as text: borders and gates.
func ways(id: String) -> PackedStringArray:
	var rows: PackedStringArray = []
	for row in neighbours(id):
		var to := _index_of(str(row[1]))
		if to >= 0: rows.append("%s nach %s (%s)" % [row[2] if not str(row[2]).is_empty() else "die Grenze", game.worlds[to].name, direction_name(row[0])])
	for row in links_of(id):
		if is_border(id, str(row[1])): continue
		var to := _index_of(str(row[1]))
		if to >= 0: rows.append("%s nach %s" % [data.links[int(row[0])].name, game.worlds[to].name])
	return rows

func _index_of(id: String) -> int:
	for index in range(game.worlds.size()):
		if str(game.worlds[index].id) == id: return index
	return -1

## The links of world `id` as [link index, neighbour id, bearing here in degrees].
func links_of(id: String) -> Array:
	var rows: Array = []
	var links: Array = data.get("links", [])
	for k in range(links.size()):
		var link: Dictionary = links[k]
		if str(link.a) == id: rows.append([k, str(link.b), float(link.bearing[0])])
		elif str(link.b) == id: rows.append([k, str(link.a), float(link.bearing[1])])
	return rows

func locked(to: int) -> bool:
	return to < 0 or (str(game.worlds[to].id) == "endworld" and not Rules.endworld_unlocked(game.progress))

# ---------------------------------------------------------------- building

## Raises the gates of the current world; `points` are its points of interest.
func build(points: Array) -> void:
	reset()
	var world: Dictionary = game.worlds[game.selected_world]
	var here := str(world.id)
	var rows: Array = links_of(here).filter(func(row: Array) -> bool: return not is_border(here, str(row[1])))
	if rows.is_empty() and neighbours(here).is_empty(): return
	root = Node3D.new()
	root.name = "WorldGates"
	game.world_root.add_child(root)
	kit = RealmSets.new(game)
	kit.root = root
	kit.loose = root
	kit.accent = Color(str(world.accent))
	kit.detail = int(game.quality)
	var field: Variant = game.terrain_field
	if field != null and field.has_water(): kit.water = float(field.water_level)
	game.open_world.radius = OW.explorable_radius(int(world.biome))
	kit._blockers(points)
	for taken in game.realm_sets.taken: kit.blockers.append([taken[0] as Vector2, float(taken[1]) + 6.0])
	kit._materials()
	var links: Array = data.links
	for row in rows:
		var to := _index_of(str(row[1]))
		if to < 0: continue
		var link: Dictionary = links[int(row[0])]
		var at: Variant = _site(deg_to_rad(float(row[2])))
		if at == null: continue
		var p: Vector2 = at
		var node := Node3D.new()
		node.name = "Gate_" + str(row[1])
		root.add_child(node)
		node.position = Vector3(p.x, kit._heights(p, 5.0).x - .1, p.y)
		# The gate's front (-Z) faces the camp, so arrivals step out into the world.
		node.rotation.y = atan2(p.x, p.y)
		var tint := Color(str(game.worlds[to].accent))
		_build_kind(node, str(link.kind), tint)
		var label: Label3D = game._new_world_caption()
		label.text = "→ %s\n%s" % [str(game.worlds[to].name).to_upper(), str(link.name)]
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font = game.Holo.body_font
		label.font_size = 40
		label.pixel_size = .012
		label.outline_size = 10
		label.modulate = tint.lightened(.35)
		label.position = Vector3(0, 9.5, 0)
		label.visibility_range_end = 260.0
		node.add_child(label)
		var front := node.transform * Vector3(0, 0, -7.0)
		gates.append({"link": int(row[0]), "to": to, "name": str(link.name), "kind": str(link.kind), "text": str(link.get("text", "")),
			"position": node.position, "front": front, "facing": atan2(-p.x, -p.y), "node": node})
		kit.taken.append([p, 9.0])
		zones.append([p, 11.0, 6.0])
		game._accent_light(node.position + Vector3(0, 3.0, -1.5), tint)
	_build_borders(here)
	game._solidify(root)

## The pass toward `dir`: within ±40° (a little bias toward straight on) the way out whose highest point
## is lowest. On the continent the way runs on over the ridge to the tile edge; otherwise to the region edge.
func _pass(dir: Vector2, edge: float) -> Vector2:
	var best := dir
	var low := INF
	var reach := tile_size() * .5 + 60.0 if seamless() else edge
	for k in range(-40, 41, 4):
		var way := dir.rotated(deg_to_rad(k))
		var top := -INF
		var r := edge - 40.0
		var end := reach / maxf(way.dot(dir), .5)
		while r <= end:
			var p := way * r
			top = maxf(top, float(game._ground(p.x, p.y)))
			r += 25.0
		var score: float = top + absf(k) * .6
		if score < low:
			low = score
			best = way
	return best

## Border stones where the way leads over the edge into a neighbour: two pillars and a sign at the
## pass, and a row of lantern stones leading up to it from inside the region.
func _build_borders(here: String) -> void:
	var edge: float = float(game.open_world.radius) - 22.0
	for row in neighbours(here):
		var to := _index_of(str(row[1]))
		if to < 0: continue
		var dir: Vector2 = _pass(row[0], edge)
		var at := dir * edge
		var node := Node3D.new()
		node.name = "Border_" + str(row[1])
		root.add_child(node)
		node.position = Vector3(at.x, float(game._ground(at.x, at.y)) - .2, at.y)
		node.rotation.y = atan2(dir.x, dir.y)
		var tint := Color(str(game.worlds[to].accent))
		for side in [-1.0, 1.0]:
			kit._cyl(node, Vector3(side * 5.0, 3.4, 0), .7, 7.2, kit.mats.stone, .7, 1.0, 6)
			kit._box(node, Vector3(side * 5.0, 7.1, 0), Vector3(1.9, .4, 1.9), kit.mats.stone)
			kit._ball(node, Vector3(side * 5.0, 7.9, 0), Vector3.ONE * 1.0, kit._glow(tint, 2.6), false, 10)
		for k in range(9): kit._box(node, Vector3(-4.0 + k, .05, 0), Vector3(.5, .06, .5), kit._glow(tint, 1.4))
		# Lantern stones every 20 m on the way in, so the pass is found from afar.
		for k in range(1, 6):
			var p := dir * (edge - k * 20.0)
			var post := Node3D.new()
			root.add_child(post)
			post.position = Vector3(p.x, float(game._ground(p.x, p.y)) - .1, p.y)
			kit._cyl(post, Vector3(0, .8, 0), .22, 1.6, kit.mats.stone, .8, 1.0, 6)
			kit._ball(post, Vector3(0, 1.75, 0), Vector3.ONE * .38, kit._glow(tint, 2.0), false, 8)
		var label: Label3D = game._new_world_caption()
		label.text = "GRENZE · %s\n%s" % [str(game.worlds[to].name).to_upper(), row[2] if not str(row[2]).is_empty() else direction_name(dir)]
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font = game.Holo.body_font
		label.font_size = 40
		label.pixel_size = .012
		label.outline_size = 10
		label.modulate = tint.lightened(.35)
		label.position = Vector3(0, 10.0, 0)
		label.visibility_range_end = 300.0
		node.add_child(label)
		# Trees and rocks keep clear of the pass and of the way in.
		zones.append([at, 14.0, 7.0])
		zones.append([dir * (edge - 60.0), 10.0, 5.0])
		borders.append({"to": to, "dir": dir, "position": node.position, "name": str(row[2])})

# ---------------------------------------------------------------- crossing borders

## True when the layer is one landscape (TerrainField.Continent): borders lie at the tile edges, half a
## tile from each region's centre, and crossing one only moves the origin. Otherwise the region edge.
func seamless() -> bool:
	return game.terrain_field != null and game.terrain_field.has_method("region_at") and not (game.test_mode and not borders_in_tests)

func tile_size() -> float:
	return float(game.terrain_field.TILE) if seamless() else 2200.0

## The grid direction `planar` points along most: east, west, south or north.
static func axis(planar: Vector2) -> Vector2:
	if absf(planar.x) >= absf(planar.y): return Vector2(signf(planar.x) if planar.x != 0.0 else 1.0, 0)
	return Vector2(0, signf(planar.y))

## The neighbour row [direction, id, way] that lies toward `dir`, or [].
func _toward(here: String, dir: Vector2) -> Array:
	for row in neighbours(here):
		if (row[0] as Vector2).dot(dir) > .9: return row
	return []

## Where a traveler may stand: the explorable disc and, toward every open neighbour, the corridor to the
## tile edge (the quarter of the land that faces it). Outside both, the nearest allowed point.
func confine(planar: Vector2) -> Vector2:
	var radius := float(game.open_world.radius)
	if planar.length() <= radius: return planar
	var best := planar.limit_length(radius)
	if not seamless(): return best
	var here := str(game.worlds[game.selected_world].id)
	var gap := planar.distance_to(best)
	for row in neighbours(here):
		var to := _index_of(str(row[1]))
		if to < 0 or locked(to): continue
		var d: Vector2 = row[0]
		var side := Vector2(-d.y, d.x)
		if planar.dot(d) >= absf(planar.dot(side)): return planar
		for e in [(d + side).normalized(), (d - side).normalized()]:
			var p: Vector2 = e * maxf(planar.dot(e), 0.0)
			if p.length() > radius and planar.distance_to(p) < gap:
				gap = planar.distance_to(p)
				best = p
	return best

## What the edge says where the traveler is held back.
func edge_text(planar: Vector2) -> String:
	var row := _toward(str(game.worlds[game.selected_world].id), axis(planar))
	if not row.is_empty():
		var to := _index_of(str(row[1]))
		if to >= 0 and locked(to): return "Die Grenze nach %s ist versiegelt." % game.worlds[to].name
	return "Hier endet die erkundbare Region."

## Called where a traveler goes past the explorable disc at `planar`; `mode` is foot, car, plane or
## dragon. On the continent the border is the tile edge toward a neighbour: there the neighbour becomes
## the active territory and the traveler keeps the very same place on the ground, heading and speed
## (the origin moves by one tile). True when it carried them over.
func cross(planar: Vector2, mode: String) -> bool:
	if not border.is_empty() or (game.test_mode and not borders_in_tests): return false
	var here := str(game.worlds[game.selected_world].id)
	var dir := axis(planar)
	var smooth := seamless()
	var threshold: float = tile_size() * .5 + 4.0 if smooth else float(game.open_world.radius) - 6.0
	if planar.dot(dir) < threshold: return false
	var best := _toward(here, dir)
	if best.is_empty(): return false
	var to := _index_of(str(best[1]))
	if to < 0: return false
	if locked(to):
		game._edge_notice("Die Grenze nach %s ist versiegelt." % game.worlds[to].name)
		return false
	var state := {"dir": dir, "lateral": planar - dir * planar.dot(dir), "mode": mode, "yaw": float(game.visual.rotation.y),
		"camera": float(game.camera_rig.rotation.y), "to": to, "way": str(best[2]), "seamless": smooth,
		"offset": planar - dir * tile_size(), "lift": float(game.player.position.y) - float(game._ground(planar.x, planar.y)),
		"rig": game.camera_rig.position - game.player.position, "from": here}
	match mode:
		"car":
			var car: Dictionary = game.vehicles.current
			state.id = str(car.data.id)
			state.speed = (car.velocity as Vector3).length()
			state.yaw = float(car.yaw)
		"plane":
			var plane: Dictionary = game.aircraft.current
			state.id = str(plane.data.id)
			state.speed = float(plane.speed)
			state.yaw = float(plane.yaw)
			state.height = float(game.aircraft._altitude())
		"dragon":
			var mount: Dictionary = game.riding.mount
			state.id = str(mount.id)
			state.speed = float(mount.speed)
			state.yaw = float(mount.yaw)
			state.height = float(game.riding._altitude())
	border = state
	if not game.warp.cross(to, smooth):
		border = {}
		return false
	return true

## After a world build: the traveler goes on in the new territory; false when no border was crossed.
func arrive_border() -> bool:
	if border.is_empty(): return false
	var state := border
	border = {}
	var dir: Vector2 = state.dir
	var q: Vector2 = state.offset
	if not bool(state.seamless):
		# Separate regions: in at the opposite edge with the same sideways offset.
		var lateral: Vector2 = state.lateral
		var inside: float = float(game.open_world.radius) - 40.0
		q = -dir * sqrt(maxf(inside * inside - lateral.length_squared(), 0.0)) + lateral
	var at := Vector3(q.x, 0, q.y)
	match str(state.mode):
		"car":
			game.vehicles.carry(str(state.id), at if bool(state.seamless) else game.safety.find(at, 30.0, false), float(state.yaw), float(state.speed))
		"plane": game.aircraft.carry(str(state.id), q, float(state.yaw), float(state.height), float(state.speed))
		"dragon": game.riding.carry(str(state.id), q, float(state.yaw), float(state.height), float(state.speed))
		_:
			if bool(state.seamless):
				# The very same spot: only the origin moved.
				game.player.position = Vector3(q.x, float(game._ground(q.x, q.y)) + maxf(float(state.lift), .05), q.y)
				game.visual.rotation.y = float(state.yaw)
				game.safety.protect(2.0)
			else: game.safety.place(at, 2.0, float(state.yaw), 30.0)
	game.camera_rig.rotation.y = float(state.camera)
	if bool(state.seamless): game.camera_rig.position = game.player.position + (state.rig as Vector3)
	if game.terrain_stream != null: game.terrain_stream.complete(game.player.position + Vector3(0, 3, 0), game.player.position)
	crossings += 1
	var way: String = state.way
	game.notice = "Grenze überschritten · %s%s" % [game.worlds[game.selected_world].name, (" · " + way) if not way.is_empty() else ""]
	last_arrival = game.notice
	last_from = str(state.get("from", ""))
	return true

## A flat, dry, reachable spot near `bearing` (radians from north, clockwise), 130–280 m out.
func _site(bearing: float) -> Variant:
	var biome := int(game.worlds[game.selected_world].biome)
	var limit: float = float(game.open_world.radius) - 45.0
	for r in [190.0, 160.0, 220.0, 250.0, 135.0, 280.0]:
		for turn in [0.0, .1, -.1, .2, -.2, .32, -.32, .45, -.45]:
			var a: float = bearing + turn
			var p := Vector2(sin(a), -cos(a)) * minf(r, limit)
			if kit._blocked(p, 7.0): continue
			var span: Vector2 = kit._heights(p, 6.0)
			if span.y - span.x > 2.4 or span.x < kit.water + .6: continue
			if not OW.walkable(biome, p.x, p.y) or OW.in_lava(biome, p.x, p.y) or not OW.connected(biome, p): continue
			return p
	return kit._spot(7.0, 130.0, 300.0, bearing)

## A see-through shimmer in the destination's colour inside a glowing rim.
func _portal(node: Node3D, at: Vector3, radius: float, tint: Color, rot: Vector3 = Vector3(PI * .5, 0, 0)) -> void:
	var film: MeshInstance3D = kit._cyl(node, at, radius, .06, kit._glass(tint.lightened(.25)), 1.0, 1.0, 28, rot)
	film.name = "PortalFilm"
	kit._ring(node, at, radius, .1, kit._glow(tint, 3.2), rot)
	kit._cyl(node, at, radius * .45, .07, game._energy_material(tint), 1.0, 1.0, 20, rot)

func _build_kind(node: Node3D, kind: String, tint: Color) -> void:
	var stone: Material = kit.mats.stone
	var glow: Material = kit._glow(tint, 2.6)
	match kind:
		"road":
			# A stone arch over the road with lanterns and a signpost.
			for side in [-1.0, 1.0]:
				kit._box(node, Vector3(side * 2.7, 2.9, 0), Vector3(1.1, 5.8, 1.1), stone)
				kit._box(node, Vector3(side * 2.7, .2, 0), Vector3(1.6, .5, 1.6), stone)
				kit._cyl(node, Vector3(side * 3.6, 1.6, -.9), .07, 3.2, kit.mats.iron, 1.0, 1.0, 6)
				kit._ball(node, Vector3(side * 3.6, 3.3, -.9), Vector3.ONE * .38, glow, false, 8)
			kit._arc(node, Vector3(0, 5.8, 0), 2.7, 0.0, PI, .5, .5, 10, stone)
			kit._ball(node, Vector3(0, 8.6, 0), Vector3.ONE * .7, glow, false, 10)
			kit._cyl(node, Vector3(4.6, 1.3, -2.0), .09, 2.6, kit.mats.wood, 1.0, 1.0, 6)
			kit._box(node, Vector3(4.6, 2.3, -2.0), Vector3(1.5, .35, .08), kit.mats.wood, Vector3(0, .4, .1))
			_portal(node, Vector3(0, 3.0, 0), 2.35, tint)
		"pass":
			# Two rock spires with prayer flags strung between them and a cairn.
			kit._spire(node, Vector3(-3.0, 0, 0), 9.0, 1.3, stone, null, Vector2(-.5, 0))
			kit._spire(node, Vector3(3.0, 0, 0), 7.5, 1.2, stone, null, Vector2(.5, 0))
			var flags := [Color("#d8323a"), Color("#f0d040"), Color("#40a0e0"), Color("#40c060"), Color("#f4f0e6")]
			for k in range(9):
				var t := (k + 1) / 10.0
				var at := Vector3(lerpf(-2.8, 2.8, t), 6.6 - sin(t * PI) * .9, 0)
				kit._box(node, at, Vector3(.4, .5, .03), kit._color(flags[k % flags.size()].to_html(false), .8))
			for k in range(4): kit._ball(node, Vector3(-4.6, .3 + k * .45, -1.2), Vector3(1.0 - k * .18, .5, .9 - k * .15), stone, false, 8)
			_portal(node, Vector3(0, 2.8, 0), 2.2, tint)
		"coast":
			# A driftwood arch hung with nets beside a small beacon tower.
			for side in [-1.0, 1.0]: kit._cyl(node, Vector3(side * 2.5, 2.8, 0), .28, 5.6, kit.mats.wood, .8, 1.0, 8)
			kit._box(node, Vector3(0, 5.6, 0), Vector3(6.2, .45, .5), kit.mats.wood)
			for k in range(6): kit._box(node, Vector3(-2.0 + k * .8, 4.9, .15), Vector3(.04, 1.2, .04), kit._color("#c8b890", .9))
			kit._cyl(node, Vector3(-5.0, 3.5, 1.0), .9, 7.0, kit._color("#e8e4dc", .6), .7, 1.0, 10)
			kit._box(node, Vector3(-5.0, 2.0, 1.0), Vector3(1.9, .4, 1.9), kit._color("#c83a2a", .6), Vector3(0, .5, 0))
			kit._ball(node, Vector3(-5.0, 7.4, 1.0), Vector3.ONE * .9, glow, false, 10)
			_portal(node, Vector3(0, 2.6, 0), 2.2, tint)
		"descent":
			# A sunken stone ring with steps down into a glowing depth, ringed by spikes.
			kit._cyl(node, Vector3(0, .1, 0), 3.4, .8, stone, 1.0, 1.0, 20)
			kit._cyl(node, Vector3(0, .52, 0), 2.7, .06, kit.mats.dark, 1.0, 1.0, 20)
			for k in range(6): kit._box(node, Vector3(0, .45 - k * .35, -2.2 + k * .55), Vector3(1.6, .2, .6), stone)
			_portal(node, Vector3(0, .58, 0), 2.1, tint, Vector3.ZERO)
			for k in range(8):
				var a := k * TAU / 8.0
				kit._limb(node, Vector3(cos(a) * 3.5, 0, sin(a) * 3.5), Vector3(cos(a) * 3.9, 3.0 + (k % 2) * 1.2, sin(a) * 3.9), .35, 0.0, kit.mats.obsidian, 6)
		"ascent":
			# A glowing pedestal under a ring of light, steps of light rising into it.
			kit._cyl(node, Vector3(0, .2, 0), 2.6, .7, kit.mats.marble, 1.0, 1.0, 20)
			kit._ring(node, Vector3(0, .62, 0), 2.3, .08, glow)
			for k in range(10):
				var step: Node3D = kit._float(node, Vector3(sin(k * .6) * 1.6, 1.0 + k * .7, cos(k * .6) * 1.6))
				kit._box(step, Vector3.ZERO, Vector3(1.2, .14, .7), glow)
			var ring: Node3D = kit._float(node, Vector3(0, 8.6, 0))
			kit._ring(ring, Vector3.ZERO, 2.4, .18, kit.mats.gold, Vector3(PI * .5, 0, 0))
			kit._spin(ring, Vector3(0, 0, 1), .3)
			_portal(node, Vector3(0, 2.4, 0), 1.6, tint)
		"rift":
			# A torn ring of crystal with shards circling it.
			var ring: Node3D = kit._float(node, Vector3(0, 3.2, 0))
			kit._ring(ring, Vector3.ZERO, 2.8, .26, kit._glow(tint.lightened(.2), 1.8), Vector3(PI * .5, 0, 0))
			kit._spin(ring, Vector3(0, 0, 1), .25)
			for k in range(7):
				var a := k * TAU / 7.0
				var shard: Node3D = kit._float(node, Vector3(cos(a) * 4.0, 3.2 + sin(a) * 2.6, .4 * sin(k * 1.3)))
				kit._crystals(shard, Vector3.ZERO, 1.2, glow, 2, 900 + k)
				kit._bob(shard, .3, 1.0 + k * .1)
			kit._cyl(node, Vector3(0, .1, 0), 3.0, .5, kit.mats.obsidian, 1.0, 1.0, 16)
			_portal(node, Vector3(0, 3.2, 0), 2.5, tint)
		"fairy":
			# A ring of glowing mushrooms around a shimmering pool of light.
			for k in range(10):
				var a := k * TAU / 10.0
				var at := Vector3(cos(a) * 3.3, 0, sin(a) * 3.3)
				var height := .7 + (k % 3) * .35
				kit._cyl(node, at + Vector3(0, height * .5, 0), .14, height, kit._color("#f2e6cc", .8), .8, 1.0, 8)
				kit._ball(node, at + Vector3(0, height, 0), Vector3(.8, .45, .8), kit._glow(tint, 1.4), true, 10)
			_portal(node, Vector3(0, .12, 0), 2.6, tint, Vector3.ZERO)
			for k in range(8):
				var mote: Node3D = kit._float(node, Vector3(cos(k * .8) * 1.8, 1.2 + (k % 3) * .6, sin(k * .8) * 1.8))
				kit._ball(mote, Vector3.ZERO, Vector3.ONE * .16, glow, false, 6)
				kit._bob(mote, .3, 1.5)
		_:
			# Star lift: a launch ring on a platform with a beam of light into the sky.
			kit._cyl(node, Vector3(0, .1, 0), 3.6, .7, kit.mats.metal, 1.0, 1.0, 20)
			for k in range(4):
				var a := k * TAU / 4.0 + PI * .25
				kit._box(node, Vector3(cos(a) * 3.2, 2.2, sin(a) * 3.2), Vector3(.4, 4.4, .4), kit.mats.metal)
			kit._ring(node, Vector3(0, 4.4, 0), 3.2, .16, glow)
			var beam: Node3D = kit._float(node, Vector3(0, 40, 0))
			kit._cyl(beam, Vector3.ZERO, 1.4, 80.0, kit._glass(tint), 1.0, 1.0, 12)
			_portal(node, Vector3(0, .5, 0), 2.6, tint, Vector3.ZERO)

# ---------------------------------------------------------------- travel

func nearest() -> Dictionary:
	if not is_instance_valid(game.player): return {}
	for gate in gates:
		var at: Vector3 = gate.position
		if Vector2(at.x - game.player.position.x, at.z - game.player.position.z).length() <= REACH: return gate
	return {}

func prompt() -> String:
	var gate := nearest()
	if gate.is_empty(): return ""
	var to := int(gate.to)
	if locked(to): return "%s · versiegelt · erst Hyper-Dimension, Quantenreiche und Devil Haze Sky sichern" % gate.name
	return "E / Y · %s nach %s" % [str(VERB.get(gate.kind, "Weg")), game.worlds[to].name]

## Uses the gate in reach; true when one was there.
func try_interact() -> bool:
	var gate := nearest()
	if gate.is_empty(): return false
	var to := int(gate.to)
	if locked(to):
		game.notice = "%s ist versiegelt." % gate.name
		return true
	pending = int(gate.link)
	arrival_text = "Ankunft über %s · %s" % [gate.name, game.worlds[to].name]
	if not game.warp.start(to): pending = -1
	return true

## After a world build: the traveler arrives at the gate of the link used; false when none (camp).
func arrive() -> bool:
	if arrive_border(): return true
	if pending < 0: return false
	var link := pending
	pending = -1
	for gate in gates:
		if int(gate.link) != link: continue
		game.safety.place(gate.front, game.safety.GUARD, float(gate.facing), 14.0)
		game.notice = arrival_text
		last_arrival = arrival_text
		arrival_text = ""
		return true
	return false

func update() -> void:
	if kit != null: kit.animate(float(game.clock), bool(game.reduced_motion))

func markers() -> Array:
	var rows: Array = []
	for stone in borders: rows.append([stone.position, Color(str(game.worlds[int(stone.to)].accent)), 5.0, "Grenze → " + str(game.worlds[int(stone.to)].name)])
	for gate in gates:
		rows.append([gate.position, Color(str(game.worlds[int(gate.to)].accent)), 5.0, "→ " + str(game.worlds[int(gate.to)].name)])
	return rows

## Fast-travel destinations: every gate of this world.
func travel_rows() -> Array:
	var rows: Array = []
	for gate in gates: rows.append(["%s → %s" % [gate.name, game.worlds[int(gate.to)].name], gate.position])
	for stone in borders: rows.append(["Grenze → %s" % game.worlds[int(stone.to)].name, stone.position])
	return rows

## The journal's list of the ways out of the current world.
func journal() -> String:
	var rows: PackedStringArray = []
	var here := str(game.worlds[game.selected_world].id)
	for row in neighbours(here):
		var to := _index_of(str(row[1]))
		if to < 0: continue
		rows.append("%s Grenze im %s → %s%s" % ["✗" if locked(to) else "·", direction_name(row[0]), game.worlds[to].name, (" · " + str(row[2])) if not str(row[2]).is_empty() else ""])
	for row in links_of(here):
		if is_border(here, str(row[1])): continue
		var to := _index_of(str(row[1]))
		if to < 0: continue
		var link: Dictionary = data.links[int(row[0])]
		rows.append("%s %s → %s · %s · im %s" % ["✗" if locked(to) else "·", link.name, game.worlds[to].name, data.kinds.get(link.kind, link.kind),
			DIRECTIONS[int(round(fmod(float(row[2]) + 360.0, 360.0) / 45.0)) % 8]])
	return "\n".join(rows)

## The continent for the map: one row per layer, [layer name, [[tile, region name, colour, here, sealed, id], …]].
func continent_rows() -> Array:
	var rows: Array = []
	var here := str(game.worlds[game.selected_world].id)
	for layer in data.get("continent", {}).get("layers", []):
		var tiles: Array = []
		for id in layer.regions:
			var index := _index_of(str(id))
			if index < 0: continue
			tiles.append([Vector2i(int(layer.regions[id][0]), int(layer.regions[id][1])), str(game.worlds[index].name), Color(str(game.worlds[index].accent)), str(id) == here, locked(index), str(id)])
		rows.append([str(layer.name), tiles])
	return rows

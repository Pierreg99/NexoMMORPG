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
	zones.clear()
	root = null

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
	var rows := links_of(here)
	if rows.is_empty(): return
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
		var label := Label3D.new()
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
	game._solidify(root)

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
	for gate in gates:
		rows.append([gate.position, Color(str(game.worlds[int(gate.to)].accent)), 5.0, "→ " + str(game.worlds[int(gate.to)].name)])
	return rows

## Fast-travel destinations: every gate of this world.
func travel_rows() -> Array:
	var rows: Array = []
	for gate in gates: rows.append(["%s → %s" % [gate.name, game.worlds[int(gate.to)].name], gate.position])
	return rows

## The journal's list of the ways out of the current world.
func journal() -> String:
	var rows: PackedStringArray = []
	var directions := ["Norden", "Nordosten", "Osten", "Südosten", "Süden", "Südwesten", "Westen", "Nordwesten"]
	for row in links_of(str(game.worlds[game.selected_world].id)):
		var to := _index_of(str(row[1]))
		if to < 0: continue
		var link: Dictionary = data.links[int(row[0])]
		rows.append("%s %s → %s · %s · im %s" % ["✗" if locked(to) else "·", link.name, game.worlds[to].name, data.kinds.get(link.kind, link.kind),
			directions[int(round(fmod(float(row[2]) + 360.0, 360.0) / 45.0)) % 8]])
	return "\n".join(rows)

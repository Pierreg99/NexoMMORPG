extends RefCounted
## Every world begins differently.
## - Arrival building: next to the expedition camp stands the world's own one, e.g. Bjarne's ice
##   lodge in Frostspire, a forge in Emberforge, a stilt house in the bog, a caravan canopy in the
##   desert, an observatory among the stars, Charon's boathouse in the underworld, a landing capsule
##   on the moon or a research dome on Xeno Prime. Its host stands by the door.
## - Start: the traveler steps out of that door, facing into the world, so no two starts look alike.
## - Greeting: the host names the ways out of the world (world_links.gd) and what to beware of.
## The building stands 10–20 m from the camp, clear of its props, merchant, bounty giver, anchors,
## portal, parked vehicles and the paths. Arrivals through a gate start at that gate instead.

const OW = preload("res://scripts/open_world_rules.gd")
const RealmSets = preload("res://scripts/realm_sets.gd")
const Vehicles = preload("res://scripts/vehicles.gd")

## Per world: [building, wall colour, roof or cloth colour, light colour, host, host title, warning].
const THEMES := {
	"auralis": ["tents", "#e8dcc0", "#3f7ab8", "#ffd27a", "Mira", "Lagerverwalterin", "Die Ankerwächter im Osten schlafen nicht."],
	"frostspire": ["cabin", "#7a5a3e", "#eef4f8", "#ffb060", "Bjarne", "Hüttenwirt", "Bleib auf dem Pfad, die Gletscherspalten sind tief."],
	"emberforge": ["forge", "#3a3434", "#5a2a20", "#ff7a20", "Torgal", "Schmied", "Die Lava frisst Stiefel. Und Füße."],
	"tideglass": ["boathouse", "#c8b48a", "#2a6a8a", "#9fe8ff", "Nerea", "Fährfrau", "Bei Flut verschwinden die Sandbänke."],
	"verdant": ["treehouse", "#7a5a3a", "#3f8a3a", "#ffe08a", "Fenn", "Waldläufer", "Die Wölfe jagen im Rudel. Du nicht."],
	"umbral": ["stilts", "#4a4038", "#3a4a3a", "#9fffd0", "Moira", "Moorhexe", "Folge den Irrlichtern nicht."],
	"sunscar": ["canopy", "#d8b47a", "#c8402a", "#ffd27a", "Rashid", "Karawanenführer", "Trink, bevor du Durst hast."],
	"celestial": ["observatory", "#d8d4e8", "#5a4ab0", "#cfc8ff", "Astra", "Sternkundige", "Hier oben fällt man lange."],
	"hyper-dimension": ["lab", "#3a3456", "#8a6aff", "#b195ff", "Vex", "Phasenforscher", "Was zweimal da ist, ist einmal zu viel."],
	"quantum-realms": ["lab", "#2e4b55", "#4ff3ff", "#4ff3ff", "Quill", "Quantentechnikerin", "Beobachte genau. Dann ändert es sich."],
	"devil-haze-sky": ["bunker", "#4a2a28", "#7a1a1a", "#ff5a2a", "Kael", "Wachhauptmann", "Der Himmel brennt. Halte dich unten."],
	"endworld": ["ruin", "#5a5466", "#2a2436", "#cfa8ff", "Der letzte Wächter", "Hüter", "Hinter diesem Lager gibt es keines mehr."],
	"unterwelt": ["boathouse", "#2a2830", "#141018", "#5af0d0", "Charons Lehrling", "Fährknecht", "Iss nichts, was hier wächst."],
	"ueberwelt": ["windstation", "#f0ece6", "#7fd8ff", "#9fe4ff", "Aeris", "Windwächterin", "Der Wind trägt dich. Meistens."],
	"himmel": ["shrine", "#f3eee4", "#e3b04c", "#fff0c0", "Seraphine", "Pilgerwirtin", "Licht heilt. Zu viel Licht blendet."],
	"hoelle": ["bunker", "#2a1a1a", "#4a1010", "#ff4a12", "Mammons Knecht", "Torwächter", "Feuer ist hier die freundlichste Gefahr."],
	"daemonenwelt": ["darktent", "#2a0a20", "#5a1040", "#e03aff", "Lilith", "Schattenhändlerin", "Versprich hier nichts."],
	"fantasia": ["mushroom", "#f2e6cc", "#e05aa8", "#ffd27a", "Oberon", "Feenkönig", "Alles hier ist ein wenig verzaubert, auch du."],
	"selene": ["lander", "#e8ecf2", "#7fb8ff", "#9fc8ff", "Vega", "Kommandantin", "Spring nicht zu weit. Wirklich nicht."],
	"xeno-prime": ["dome", "#5a3a7a", "#7aff6a", "#7aff6a", "Xa'thul", "Schwarmbote", "Der Schwarm sieht dich, bevor du ihn siehst."],
	"borealis": ["lander", "#bccada", "#335e80", "#79e5df", "Runa", "Eisforscherin", "Der Zeitanker empfängt noch die Stimmen der ersten Expedition."],
	"ferrum": ["forge", "#3b3233", "#9d4929", "#ff9141", "Orun", "Gießer", "Das Kühlventil ist vor dem Ausbruch noch intakt."],
	"thalassa": ["boathouse", "#c5ab86", "#226b75", "#6cedd3", "Marea", "Lotsin", "Wenn du die Linse suchst, reise vor die große Flut zurück."],
	"vespera": ["observatory", "#d4a778", "#6e4071", "#ffd99a", "Senn", "Kartograf", "Die Sonnenuhr wartet seit Jahrhunderten auf ihren Zeiger."],
}

var game: Node3D
var kit: RefCounted
var root: Node3D
## Where the traveler steps out (feet) and which way they face; empty when nothing was built.
var door: Dictionary = {}
var host_name := ""
var zones: Array = []
## Tests start at the camp itself unless they ask for the door.
var use_door := true

func _init(owner: Node3D) -> void:
	game = owner

func reset() -> void:
	door = {}
	zones.clear()
	host_name = ""
	root = null

func theme() -> Array:
	return THEMES.get(str(game.worlds[game.selected_world].id), THEMES.auralis)

## Raises the world's arrival building beside the camp; `points` are the points of interest.
func build(points: Array) -> void:
	reset()
	var spec := theme()
	var at: Variant = _site(points)
	if at == null: return
	var p: Vector2 = at
	root = Node3D.new()
	root.name = "ArrivalCamp"
	game.world_root.add_child(root)
	kit = RealmSets.new(game)
	kit.root = root
	kit.loose = root
	kit.accent = Color(str(game.worlds[game.selected_world].accent))
	kit.detail = int(game.quality)
	kit._materials()
	var node := Node3D.new()
	node.name = str(spec[0])
	root.add_child(node)
	var camp := OW.CAMP
	node.position = Vector3(p.x, kit._heights(p, 3.5).x - .05, p.y)
	# The door (-Z) faces the camp.
	node.rotation.y = atan2(p.x - camp.x, p.y - camp.y)
	_build(node, str(spec[0]), Color(str(spec[1])), Color(str(spec[2])), Color(str(spec[3])))
	game._solidify(root)
	# The host waits beside the door.
	var stand := node.transform * Vector3(2.0, 0, -3.4)
	var host: Node3D = game._model("nexus-scout-mini-pilot" if str(spec[0]) in ["lab", "lander", "dome", "observatory"] else "nexo-explorer-01", root, Vector3(stand.x, game._ground(stand.x, stand.z), stand.z))
	game.ActorLook.apply(game, host, "npc", Color(str(spec[3])))
	host.rotation.y = node.rotation.y + PI
	var label: Label3D = game._new_world_caption()
	label.text = "%s · %s" % [spec[4], spec[5]]
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font = game.Holo.body_font
	label.font_size = 26
	label.pixel_size = .0042
	label.outline_size = 8
	label.modulate = Color(str(spec[3])).lightened(.4)
	label.position = Vector3(0, 2.3, 0)
	host.add_child(label)
	host_name = str(spec[4])
	var step := node.transform * Vector3(0, 0, -3.6)
	door = {"position": Vector3(step.x, 0, step.z), "facing": atan2(camp.x - p.x, camp.y - p.y), "node": node}
	zones.append([p, 7.0, 4.5])

func _blockers(points: Array) -> Array:
	var rows: Array = []
	for poi in points: rows.append([poi.at as Vector2, 5.0 if str(poi.kind) != "camp" else 14.0])
	for spot in Vehicles.CAMP_OBJECTS: rows.append([spot as Vector2, 3.0])
	for anchor in OW.ANCHORS: rows.append([anchor as Vector2, 5.0])
	rows.append([OW.PORTAL, 6.0])
	rows.append([OW.CAMP, 5.0])
	rows.append([Vector2(6, -6), 6.0])
	for spot in game.vehicles._spots(): rows.append([spot[0] as Vector2, 4.5])
	for spot in game.aircraft._spots(2): rows.append([spot[0] as Vector2, 9.0])
	for home in game._patrol_homes(): rows.append([home as Vector2, 6.0])
	for site in game.realm_sets.taken: rows.append([site[0], float(site[1]) + 1.0])
	return rows

## Beside the camp, away from the portal side, on flat dry ground clear of everything around.
func _site(points: Array) -> Variant:
	var biome := int(game.worlds[game.selected_world].biome)
	var rows := _blockers(points)
	var trails: Array = []
	for target in OW.ANCHORS + [OW.PORTAL]: trails.append([OW.CAMP, target as Vector2])
	var field: Variant = game.terrain_field
	var water := float(field.water_level) if field != null and field.has_water() else -INF
	# Use a wider arc on crowded landing sites, keeping every clearance check.
	for r in [13.0, 16.0, 11.0, 19.0, 22.0, 24.0, 27.0, 29.0]:
		for degrees in [180.0, 155.0, 205.0, 130.0, 230.0, 105.0, 255.0, 80.0, 280.0]:
			var a := deg_to_rad(degrees)
			var p: Vector2 = OW.CAMP + Vector2(cos(a), sin(a)) * r
			var clear := true
			for row in rows:
				if p.distance_to(row[0]) < float(row[1]) + 3.5:
					clear = false
					break
			if not clear: continue
			for trail in trails:
				var ab: Vector2 = trail[1] - trail[0]
				var t := clampf((p - (trail[0] as Vector2)).dot(ab) / ab.length_squared(), 0.0, 1.0)
				if p.distance_to((trail[0] as Vector2) + ab * t) < 6.0: clear = false
			if not clear: continue
			var low := INF
			var high := -INF
			for k in range(9):
				var q := p if k == 0 else p + Vector2(cos(k * TAU / 8.0), sin(k * TAU / 8.0)) * 3.5
				var h: float = game._ground(q.x, q.y)
				low = minf(low, h)
				high = maxf(high, h)
			if high - low > 1.6 or low < water + .5 or OW.in_lava(biome, p.x, p.y): continue
			return p
	return null

## The greeting of the host: the ways out of this world and a warning.
func greeting() -> String:
	var spec := theme()
	var ways: PackedStringArray = game.world_links.ways(str(game.worlds[game.selected_world].id))
	var route := (" Von hier: " + ", ".join(ways) + ".") if not ways.is_empty() else ""
	return "%s, %s: Willkommen in %s.%s %s" % [spec[4], spec[5], game.worlds[game.selected_world].name, route, spec[6]]

func _build(node: Node3D, kind: String, wall: Color, roof: Color, light: Color) -> void:
	var walls: Material = kit._color(wall.to_html(false), .8)
	var top: Material = kit._color(roof.to_html(false), .7)
	var glow: Material = kit._glow(light, 2.4)
	var dark: Material = kit.mats.dark
	match kind:
		"tents":
			for side in [-1.0, 1.0]:
				var tent := Node3D.new()
				node.add_child(tent)
				tent.position = Vector3(side * 2.4, 0, .6 if side > 0 else 0.0)
				tent.rotation.y = side * .25
				kit._gable(tent, Vector3.ZERO, Vector3(2.8, 2.2, 3.6), top if side < 0 else walls)
				kit._box(tent, Vector3(0, .6, -1.81), Vector3(.8, 1.2, .04), dark)
			kit._cyl(node, Vector3(0, 2.6, 1.6), .06, 5.2, kit.mats.wood, 1.0, 1.0, 6)
			kit._box(node, Vector3(.55, 4.6, 1.6), Vector3(1.0, .6, .03), kit._color("#d8323a", .8))
			kit._ball(node, Vector3(0, .9, -1.2), Vector3(.5, .5, .5), glow, false, 8)
		"cabin":
			kit._box(node, Vector3(0, 1.3, 0), Vector3(4.4, 2.6, 3.6), walls)
			kit._gable(node, Vector3(0, 2.6, 0), Vector3(5.0, 1.7, 4.2), top)
			kit._box(node, Vector3(0, 1.0, -1.82), Vector3(1.0, 2.0, .08), dark)
			for side in [-1.4, 1.4]: kit._box(node, Vector3(side, 1.5, -1.82), Vector3(.7, .6, .06), glow)
			kit._cyl(node, Vector3(1.5, 3.6, .8), .3, 1.8, kit.mats.stone, 1.0, 1.0, 8)
			kit._crystals(node, Vector3(-3.2, 0, -.6), 1.4, kit._glow(Color("#bfe8ff"), 1.2), 4, 31)
		"forge":
			kit._box(node, Vector3(0, 1.1, .4), Vector3(3.4, 2.2, 2.6), walls)
			kit._box(node, Vector3(0, .8, -.92), Vector3(1.4, .9, .1), glow)
			kit._cyl(node, Vector3(1.1, 3.6, .9), .45, 3.0, kit.mats.stone, .8, 1.0, 8)
			kit._box(node, Vector3(-1.6, .55, -2.2), Vector3(1.0, .5, .5), kit.mats.iron)
			kit._box(node, Vector3(-1.6, .25, -2.2), Vector3(.5, .5, .4), kit.mats.iron)
			kit._box(node, Vector3(2.4, 2.4, -.4), Vector3(.2, 4.8, 4.0), top)
			kit._brazier(node, Vector3(2.0, 0, -2.6), kit.mats.fire)
		"boathouse":
			for k in range(5): kit._box(node, Vector3(0, .3, -2.4 + k * 1.2), Vector3(4.4, .14, 1.1), kit.mats.wood)
			kit._box(node, Vector3(0, 1.6, 1.2), Vector3(3.6, 2.4, 2.8), walls)
			kit._gable(node, Vector3(0, 2.8, 1.2), Vector3(4.2, 1.3, 3.2), top)
			kit._box(node, Vector3(0, 1.3, -.22), Vector3(.9, 1.8, .06), dark)
			kit._box(node, Vector3(3.2, .5, -.6), Vector3(1.3, .5, 4.0), kit.mats.wood)
			kit._cyl(node, Vector3(-2.6, 1.6, -2.6), .07, 3.2, kit.mats.wood, 1.0, 1.0, 6)
			kit._ball(node, Vector3(-2.6, 3.3, -2.6), Vector3.ONE * .35, glow, false, 8)
		"treehouse":
			kit._cyl(node, Vector3(0, 3.0, 1.0), .7, 6.0, kit.mats.wood, .8, 1.0, 10)
			for x in [-1.6, 1.6]:
				for z in [-.6, 2.4]: kit._cyl(node, Vector3(x, 1.4, z), .12, 2.8, kit.mats.wood, 1.0, 1.0, 6)
			kit._box(node, Vector3(0, 2.8, .9), Vector3(4.0, .2, 3.6), kit.mats.wood)
			kit._box(node, Vector3(0, 3.8, 1.4), Vector3(2.4, 1.8, 2.0), walls)
			kit._ball(node, Vector3(0, 6.4, 1.0), Vector3(5.0, 3.0, 5.0), top, false, 12)
			for k in range(6): kit._box(node, Vector3(0, .3 + k * .45, -1.1), Vector3(.7, .06, .08), kit.mats.wood)
			kit._ball(node, Vector3(1.2, 3.3, -.7), Vector3.ONE * .3, glow, false, 8)
		"stilts":
			for x in [-1.5, 1.5]:
				for z in [-1.2, 1.2]: kit._cyl(node, Vector3(x, .9, z), .12, 2.2, kit.mats.wood, 1.0, 1.0, 6)
			kit._box(node, Vector3(0, 1.9, 0), Vector3(3.6, .2, 3.0), kit.mats.wood)
			kit._box(node, Vector3(0, 3.0, .2), Vector3(3.0, 2.0, 2.4), walls)
			kit._gable(node, Vector3(0, 4.0, .2), Vector3(3.6, 1.4, 2.8), top)
			for side in [-1.0, 1.0]:
				var lamp: Node3D = kit._float(node, Vector3(side * 2.2, 2.4, -1.6))
				kit._ball(lamp, Vector3.ZERO, Vector3.ONE * .3, glow, false, 8)
				kit._bob(lamp, .08, 1.2)
		"canopy":
			for x in [-2.2, 2.2]:
				for z in [-1.6, 1.6]: kit._cyl(node, Vector3(x, 1.4 + (.3 if z > 0 else 0.0), z), .07, 2.8 + (.6 if z > 0 else 0.0), kit.mats.wood, 1.0, 1.0, 6)
			kit._box(node, Vector3(0, 3.0, 0), Vector3(4.8, .06, 3.6), top, Vector3(-.12, 0, 0))
			for k in range(3): kit._box(node, Vector3(-1.4 + k * 1.2, .35, .8), Vector3(.8, .7, .8), kit.mats.wood, Vector3(0, k * .4, 0))
			for k in range(3): kit._cyl(node, Vector3(1.6, .45, -.6 + k * .5), .22, .9, walls, .7, 1.0, 10)
			kit._ball(node, Vector3(-1.8, .5, -1.0), Vector3.ONE * .45, glow, false, 8)
		"observatory":
			kit._cyl(node, Vector3(0, 1.3, .6), 2.2, 2.6, walls, 1.0, 1.0, 16)
			kit._ball(node, Vector3(0, 2.6, .6), Vector3(4.4, 2.2, 4.4), top, true, 16)
			kit._cyl(node, Vector3(0, 3.8, -.4), .35, 3.2, kit.mats.metal, .7, 1.0, 10, Vector3(-.9, 0, 0))
			kit._box(node, Vector3(0, 1.0, -1.62), Vector3(.9, 2.0, .08), dark)
			kit._ring(node, Vector3(0, 2.62, .6), 2.2, .07, glow)
		"lab":
			kit._box(node, Vector3(0, 1.2, .6), Vector3(3.6, 2.4, 2.8), walls)
			kit._box(node, Vector3(0, 1.0, -.82), Vector3(1.0, 2.0, .06), glow)
			for k in range(4):
				var cube: Node3D = kit._float(node, Vector3(-2.6 + k * 1.7, 3.4 + (k % 2) * .6, .4))
				kit._box(cube, Vector3.ZERO, Vector3.ONE * .55, kit._glow(roof, 2.0), Vector3(.6, .6, 0))
				kit._spin(cube, Vector3(0, 1, 0), .5 + k * .2)
			kit._box(node, Vector3(2.4, .6, -1.6), Vector3(.9, 1.2, .5), kit.mats.metal)
		"bunker":
			kit._box(node, Vector3(0, 1.1, .6), Vector3(4.6, 2.2, 3.4), walls)
			kit._box(node, Vector3(0, 2.35, .6), Vector3(5.0, .3, 3.8), top)
			kit._box(node, Vector3(0, .9, -1.12), Vector3(1.2, 1.8, .06), dark)
			kit._box(node, Vector3(-1.6, 1.4, -1.12), Vector3(1.2, .25, .06), glow)
			for side in [-1.0, 1.0]: kit._brazier(node, Vector3(side * 2.4, 0, -2.0), kit.mats.fire)
			for k in range(5): kit._limb(node, Vector3(-2.0 + k, 0, -3.0), Vector3(-2.0 + k, 1.2, -3.6), .14, 0.0, kit.mats.iron, 5)
		"ruin":
			for k in range(4):
				var a := PI * (.15 + k * .23)
				kit._cyl(node, Vector3(cos(a) * 3.0, (1.0 + k * .5) * .5, sin(a) * 3.0 + 1.0), .4, 1.0 + k * .5, walls, .9, 1.0, 10)
			kit._box(node, Vector3(0, .25, 1.0), Vector3(4.0, .5, 2.4), walls, Vector3(0, .1, 0))
			kit._ball(node, Vector3(0, .5, -.8), Vector3(.7, .9, .7), kit.mats.fire, false, 8)
			kit._cyl(node, Vector3(-1.8, 2.0, -.4), .06, 4.0, kit.mats.wood, 1.0, 1.0, 6)
			kit._box(node, Vector3(-1.3, 3.5, -.4), Vector3(1.0, 1.2, .03), kit._color(roof.to_html(false), .8))
		"windstation":
			kit._cyl(node, Vector3(0, 2.5, .8), .9, 5.0, walls, .7, 1.0, 10)
			kit._cyl(node, Vector3(0, 5.4, .8), 1.2, .8, top, 0.0, 1.0, 10)
			kit._box(node, Vector3(0, .9, -.12), Vector3(.8, 1.8, .06), dark)
			var sock: Node3D = kit._float(node, Vector3(1.4, 5.0, .8))
			kit._cyl(sock, Vector3(.6, 0, 0), .25, 1.2, kit._color("#f08a2a", .8), .5, 1.0, 8, Vector3(0, 0, PI * .5))
			kit._spin(sock, Vector3(0, 1, 0), .4)
			kit._ring(node, Vector3(0, 3.0, .8), 1.0, .06, glow)
		"shrine":
			kit._box(node, Vector3(0, .2, .6), Vector3(4.4, .4, 3.2), walls)
			for x in [-1.6, 1.6]:
				for z in [-.6, 1.8]: kit._cyl(node, Vector3(x, 1.8, z), .22, 2.8, walls, .9, 1.0, 10)
			kit._gable(node, Vector3(0, 3.2, .6), Vector3(4.0, 1.2, 3.2), top)
			kit._ball(node, Vector3(0, 1.4, .6), Vector3.ONE * .7, glow, false, 12)
		"darktent":
			kit._cyl(node, Vector3(0, 1.6, .6), 2.4, 3.2, top, 0.0, 1.0, 8)
			kit._box(node, Vector3(0, .7, -1.2), Vector3(.9, 1.4, .06), dark)
			for k in range(6):
				var a := k * TAU / 6.0
				kit._box(node, Vector3(cos(a) * 2.9, .05, sin(a) * 2.9 + .6), Vector3(.6, .04, .2), glow, Vector3(0, -a, 0))
			kit._spire(node, Vector3(2.6, 0, 1.6), 3.0, .4, kit.mats.obsidian, glow, Vector2(.4, 0))
		"mushroom":
			kit._mushroom(node, .7, kit._color(roof.to_html(false), .55), glow, false)
			kit._box(node, Vector3(0, .65, -1.12), Vector3(.7, 1.3, .2), kit.mats.wood)
		"lander":
			kit._cyl(node, Vector3(0, 2.0, .6), 1.6, 2.6, walls, .8, 1.0, 12)
			kit._cyl(node, Vector3(0, 3.8, .6), 1.3, 1.0, walls, 0.0, 1.0, 12)
			kit._box(node, Vector3(0, 1.6, -.72), Vector3(.8, 1.4, .06), glow)
			for k in range(4):
				var a := k * TAU / 4.0 + PI * .25
				kit._limb(node, Vector3(cos(a) * 1.3, 1.2, sin(a) * 1.3 + .6), Vector3(cos(a) * 2.4, 0, sin(a) * 2.4 + .6), .1, .08, kit.mats.metal, 5)
			for k in range(5): kit._box(node, Vector3(0, .15 + k * .22, -1.0 - k * .25), Vector3(.8, .06, .3), kit.mats.metal)
		_:
			kit._ball(node, Vector3(0, 0, .6), Vector3(5.0, 3.6, 5.0), walls, true, 14)
			kit._box(node, Vector3(0, 1.0, -1.85), Vector3(1.0, 2.0, .3), glow)
			kit._cyl(node, Vector3(1.6, 4.0, .6), .08, 2.4, kit.mats.metal, 1.0, 1.0, 6)
			kit._ball(node, Vector3(1.6, 5.3, .6), Vector3.ONE * .3, glow, false, 8)
			for k in range(4): kit._ring(node, Vector3(0, .4 + k * .7, .6), 2.4 - k * .35, .08, kit._glow(roof, 1.6))

func update() -> void:
	if kit != null: kit.animate(float(game.clock), bool(game.reduced_motion))

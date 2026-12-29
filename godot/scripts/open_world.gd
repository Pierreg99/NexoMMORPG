extends RefCounted
## Open-world layer for one region: points of interest with real models, interactions (merchant, bounty
## giver, chests, lore shrines), enemy camps with leaders, camp alerts, lava hazards and minimap data.

const OW = preload("res://scripts/open_world_rules.gd")
const Rules = preload("res://scripts/world_rules.gd")
const Architecture = preload("res://scripts/architecture.gd")

var game: Node3D
var pois: Array = []
var radius := 24.0
var camp_alert := {}
var lava_notice_at := -100.0
var layouts := {}

func _init(owner: Node3D) -> void:
	game = owner

func state() -> Dictionary:
	var id := str(game.worlds[game.selected_world].id)
	# Every field the save format knows, so a region round-trips through save and load unchanged.
	if not game.world_state.has(id): game.world_state[id] = {"chests": 0, "camps": 0, "lore": 0, "quest": 0, "tyrant": false, "told": false, "gifts": 0}
	return game.world_state[id]

func _boxes(biome: int) -> Array:
	var boxes: Array = []
	var data: Dictionary = game.worldscale.get("landmarkBoxes", {})
	if data.has(str(biome)):
		var b: Array = data[str(biome)]
		boxes.append(Rect2(b[0], b[1], b[2], b[3]))
	return boxes

func layout_for(world_index: int) -> Array:
	if not layouts.has(world_index):
		var biome := int(game.worlds[world_index].biome)
		# Only the homes this region actually uses are reserved.
		var homes: Array = game._patrol_homes().slice(0, game._patrol_count(world_index))
		layouts[world_index] = OW.layout(biome, world_index, homes, _boxes(biome))
	return layouts[world_index]

## Flora clearings around every point of interest (camps get a wider clearing).
func clearings(world_index: int) -> Array:
	var zones: Array = []
	for poi in layout_for(world_index):
		var camp: bool = poi.kind == "camp"
		zones.append([poi.at, 7.0 if camp else 3.5, 4.0 if camp else 1.4])
	return zones

func build() -> void:
	pois.clear()
	camp_alert.clear()
	var biome := int(game.worlds[game.selected_world].biome)
	radius = OW.explorable_radius(biome)
	var s := state()
	for poi in layout_for(game.selected_world):
		var entry: Dictionary = poi.duplicate()
		var p: Vector2 = poi.at
		entry.position = Vector3(p.x, game._ground(p.x, p.y), p.y)
		match str(poi.kind):
			"merchant":
				entry.node = game._model("nexo-explorer-01", game.world_root, entry.position)
				game.ActorLook.apply(game, entry.node, "npc")
				entry.node.rotation.y = atan2(OW.CAMP.x - p.x, OW.CAMP.y - p.y)
				game._model("prop-crate", game.world_root, entry.position + Vector3(.9, 0, -.6), "")
				game._model("prop-lantern", game.world_root, entry.position + Vector3(.9, .82, -.6), "")
				game._solid_box(entry.position + Vector3(0, .9, 0), Vector3(.7, 1.8, .7))
				entry.title = str(game.worlds[game.selected_world].get("merchant", {}).get("name", "Händlerin Lyra"))
			"quest":
				entry.node = game._model("nexus-scout-mini-pilot", game.world_root, entry.position)
				game.ActorLook.apply(game, entry.node, "npc", Color("#9fc8ff"))
				entry.node.rotation.y = atan2(OW.CAMP.x - p.x, OW.CAMP.y - p.y)
				game._model("prop-signpost", game.world_root, entry.position + Vector3(-1, 0, .5), "")
				game._solid_box(entry.position + Vector3(0, .7, 0), Vector3(.6, 1.4, .6))
				entry.title = "Späherin Ilka"
			"chest":
				entry.node = game._model("prop-chest", game.world_root, entry.position, "")
				entry.node.rotation.y = float(poi.id) * 1.3
				entry.title = "Lagertruhe" if poi.has("camp") else "Truhe"
				if int(s.chests) & (1 << int(poi.id)): _open_visual(entry)
			"shrine":
				entry.node = _shrine(entry.position, int(s.lore) & (1 << int(poi.id)) != 0)
				entry.title = "Erinnerungsstein"
			"camp":
				entry.node = _camp(entry.position)
				entry.title = "Feindlager"
				if not (int(s.camps) & (1 << int(poi.id))): _spawn_camp(entry)
		entry.label = _label(entry)
		pois.append(entry)

func _label(entry: Dictionary) -> Label3D:
	var label: Label3D = game._new_world_caption()
	label.text = str(entry.title)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 30
	label.outline_size = 8
	label.pixel_size = .006
	label.modulate = Color("#ffe8b0")
	label.font = game.Holo.body_font
	label.position = entry.position + Vector3.UP * (2.6 if entry.kind in ["merchant", "quest", "shrine"] else 1.6)
	label.visible = false
	game.world_root.add_child(label)
	return label

func _shrine(at: Vector3, read: bool) -> Node3D:
	var root := Node3D.new()
	game.world_root.add_child(root)
	root.position = at
	var stone: Material = game._texture_material("dark_rock_02")
	game._mesh(root, Architecture.beveled_box(Vector3(.9, 2.2, .9), .08), Vector3(0, 1.0, 0), Vector3.ONE, stone)
	game._mesh(root, Architecture.beveled_box(Vector3(1.4, .3, 1.4), .05), Vector3(0, .1, 0), Vector3.ONE, stone)
	game._solid_box(at + Vector3(0, 1.1, 0), Vector3(.9, 2.2, .9))
	var accent := Color(game.worlds[game.selected_world].accent)
	# A faceted crystal (four-sided bipyramid) hovers above the stone; it dims once read.
	var gem := SphereMesh.new()
	gem.radius = .26
	gem.height = .95
	gem.radial_segments = 4
	gem.rings = 2
	var crystal: MeshInstance3D = game._mesh(root, gem, Vector3(0, 2.75, 0), Vector3.ONE, game._energy_material(accent if not read else accent.darkened(.6)))
	game._animate(crystal, .4)
	return root

func _camp(at: Vector3) -> Node3D:
	var root := Node3D.new()
	game.world_root.add_child(root)
	root.position = at
	game._model("prop-campfire", root, Vector3.ZERO, "Loop")
	game._model("prop-banner", root, Vector3(-2.2, 0, 1.4), "Wave")
	game._model("prop-crate", root, Vector3(2.6, 0, 1.6), "")
	game._model("prop-barrel", root, Vector3(-2.5, 0, -1.8), "")
	# Ridge tents: a triangular prism lying on one face, in weathered canvas.
	var cloth: StandardMaterial3D = game._texture_material("denim_fabric")
	cloth.albedo_color = Color("#a08a66")
	var tent := CylinderMesh.new()
	tent.top_radius = 1.25
	tent.bottom_radius = 1.25
	tent.height = 2.8
	tent.radial_segments = 3
	tent.rings = 1
	for side in [-1, 1]:
		var shelter: MeshInstance3D = game._mesh(root, tent, Vector3(side * 3.6, .62, -2.4), Vector3.ONE, cloth)
		shelter.rotation = Vector3(0, PI / 2 + side * .25, PI / 2)
		game._solid_box(at + Vector3(side * 3.6, 1.0, -2.4), Vector3(1.9, 2.0, 1.9))
	return root

func _spawn_camp(entry: Dictionary) -> void:
	var world := int(game.selected_world)
	var members := 2 if world < 4 else 3
	for i in range(members + 1):
		var elite := i == members
		var a := TAU * i / (members + 1)
		var offset := Vector2(cos(a), sin(a)) * (2.2 if not elite else 0.0)
		var home: Vector3 = entry.position + Vector3(offset.x, .1, offset.y + (-1.5 if elite else 0.0))
		home.y = game._ground(home.x, home.z) + .1
		game._spawn_creature(home, elite, int(entry.id))

func _open_visual(entry: Dictionary) -> void:
	game._play_animation(entry.node, "Open")
	var animator: AnimationPlayer = game._animation_player(entry.node)
	if animator != null and animator.current_animation != "":
		animator.seek(animator.current_animation_length, true)

# ---------------------------------------------------------------- interaction

func nearest(max_distance: float = 2.8) -> Dictionary:
	var best := {}
	var best_distance := max_distance
	for entry in pois:
		if entry.kind == "camp": continue
		var distance: float = game.player.position.distance_to(entry.position)
		if distance <= best_distance:
			best_distance = distance
			best = entry
	return best

func prompt() -> String:
	var entry := nearest()
	if entry.is_empty(): return ""
	var s := state()
	match str(entry.kind):
		"merchant": return "E / Y · Mit %s handeln" % entry.title
		"quest": return "E / Y · Mit %s sprechen" % entry.title
		"shrine":
			if game.watch.target() == entry.position: return "E / Y · Sternwacht"
			return "E / Y · Erinnerungsstein lesen" if not (int(s.lore) & (1 << int(entry.id))) else "Erinnerungsstein · gelesen"
		"chest":
			if int(s.chests) & (1 << int(entry.id)): return "Truhe · leer"
			if entry.has("camp") and not (int(s.camps) & (1 << int(entry.camp))): return "Lagertruhe · erst das Feindlager befreien"
			return "E / Y · Truhe öffnen"
	return ""

func interact() -> bool:
	var entry := nearest()
	if entry.is_empty(): return false
	match str(entry.kind):
		"merchant": game._open_shop()
		"quest": talk_quest()
		"shrine":
			read_shrine(entry)
			game.watch.read(entry)
		"chest": open_chest(entry)
	return true

func open_chest(entry: Dictionary) -> bool:
	var s := state()
	var bit := 1 << int(entry.id)
	if int(s.chests) & bit:
		game.notice = "Diese Truhe ist leer."
		return false
	if entry.has("camp") and not (int(s.camps) & (1 << int(entry.camp))):
		game.notice = "Die Lagerwachen bewachen diese Truhe noch."
		return false
	var loot := OW.chest_loot(game.difficulty(), int(entry.id), game.inventory)
	# Realm chests also hold the realm's own treasure.
	var material := str(game.worlds[game.selected_world].get("material", ""))
	if not material.is_empty(): loot.items[material] = int(loot.items.get(material, 0)) + 1 + int(entry.id) % 3
	s.chests = int(s.chests) | bit
	game.gold += int(loot.gold)
	var names: PackedStringArray = ["%d Gold" % loot.gold]
	for id in loot.items:
		game.inventory[id] = mini(999, int(game.inventory.get(id, 0)) + int(loot.items[id]))
		names.append(game._item_label(id))
	game._play_animation(entry.node, "Open")
	game.combat.damage_number(entry.position + Vector3.UP * 1.6, "+%d Gold" % loot.gold, Color("#ffd166"))
	game.soundscape.cue("glass", .4)
	game.notice = "Truhe geöffnet: " + ", ".join(names)
	game._save_progress()
	return true

func read_shrine(entry: Dictionary) -> bool:
	var s := state()
	var bit := 1 << int(entry.id)
	var lines: Array = OW.LORE.get(str(game.worlds[game.selected_world].id), game.worlds[game.selected_world].get("lore", ["…", "…"]))
	var lore := "„%s“" % lines[int(entry.id) % lines.size()]
	game.notice = lore
	if int(s.lore) & bit: return false
	s.lore = int(s.lore) | bit
	# The lore stays the message even when the discovery completes a level.
	game._grant_xp(30)
	game.notice = lore + " · Entdeckung +30 EP"
	game._save_progress()
	return true

func camp_cleared(camp: int) -> bool:
	return int(state().camps) & (1 << camp) != 0

func talk_quest() -> void:
	var s := state()
	var before := int(s.quest)
	var cleared := camp_cleared(0)
	s.quest = OW.quest_advance(before, cleared, true)
	match int(s.quest):
		1: game.notice = "Ilka: „Feinde haben ein Lager in der Nähe errichtet. Vertreibe sie, dann sehen wir weiter.“ · Kopfgeld angenommen, Lager rot auf der Karte"
		2: game.notice = "Ilka: „Das Lager ist frei? Komm zu mir, ich habe deinen Lohn.“"
		3:
			if before == 2:
				var reward := OW.quest_reward(game.difficulty())
				game.gold += int(reward.gold)
				game._grant_xp(int(reward.xp))
				game.notice = "Ilka: „Gute Arbeit.“ · Kopfgeld: +%d Gold, +%d EP" % [reward.gold, reward.xp]
			else: game.notice = "Ilka: „Die Wege sind dank dir sicherer.“"
	game._save_progress()

# ---------------------------------------------------------------- enemies and hazards

func alert(target: Dictionary) -> void:
	if target.has("camp"): camp_alert[int(target.camp)] = game.clock + 8.0

func alerted(target: Dictionary) -> bool:
	return target.has("camp") and float(camp_alert.get(int(target.camp), -1.0)) > game.clock

## Gold and camp progress for a defeated patrol or camp member; returns experience.
func defeated(target: Dictionary) -> int:
	var elite: bool = target.get("elite", false)
	var gold := OW.patrol_gold(game.difficulty(), elite)
	# Foes in a realm drop its treasure now and then.
	var material := str(game.worlds[game.selected_world].get("material", ""))
	if not material.is_empty() and (elite or randf() < .45):
		game.inventory[material] = mini(999, int(game.inventory.get(material, 0)) + (2 if elite else 1))
		game.combat.damage_number(target.body.position + Vector3.UP * 3.4, "+ " + game._item_label(material), Color("#9fe8ff"))
	game.gold += gold
	game.watch.defeat(target)
	game.combat.damage_number(target.body.position + Vector3.UP * 3.0, "+%d Gold" % gold, Color("#ffd166"))
	if target.has("camp"):
		var camp := int(target.camp)
		var remaining := 0
		for other in game.patrols:
			if other.get("camp", -1) == camp and other.health > 0: remaining += 1
		if remaining == 0 and not camp_cleared(camp):
			var s := state()
			s.camps = int(s.camps) | (1 << camp)
			if camp == 0: s.quest = OW.quest_advance(int(s.quest), true, false)
			game.notice = "Feindlager befreit! Die Lagertruhe ist jetzt zugänglich."
			game._save_progress()
	# Wilderness pack members are worth their role (a Koloss twice a grunt).
	return int(round(Rules.patrol_reward(game.difficulty()) * (3 if elite else 1) * (1 + int(target.get("tier", 0))) * float(target.get("xp_factor", 1.0))))

func update(delta: float) -> void:
	var biome := int(game.worlds[game.selected_world].biome)
	var p: Vector3 = game.player.position
	if OW.in_lava(biome, p.x, p.z) and p.y < 1.3 and game.health > 0 and game.clock >= game.shield_until and not game.safety.guarded() and not game.vehicles.driving() and not game.aircraft.flying():
		game.health = maxf(0, game.health - 22 * delta)
		game.combat.flinch_at = game.clock
		if game.clock - lava_notice_at > 2:
			lava_notice_at = game.clock
			game.notice = "Lava! Zurück auf festen Boden."
		if game.health == 0: game._respawn.call_deferred()
	for entry in pois:
		if is_instance_valid(entry.get("label")): entry.label.visible = not game.photo and p.distance_to(entry.position) < 14

## Minimap markers relative to the player: [position, color, size].
func markers() -> Array:
	var list: Array = []
	var colors := {"merchant": Color("#7fe9a8"), "quest": Color("#9fc8ff"), "chest": Color("#ffd166"), "shrine": Color("#d6a8ff"), "camp": Color("#ff6a5a")}
	var s := state()
	for entry in pois:
		if entry.kind == "chest" and int(s.chests) & (1 << int(entry.id)): continue
		if entry.kind == "camp" and camp_cleared(int(entry.id)): continue
		list.append([entry.position, colors.get(entry.kind, Color.WHITE), 4.0])
	return list

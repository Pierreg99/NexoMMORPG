extends RefCounted
## Engine-light open-world rules in metres: explorable radius from the real terrain, deterministic
## points of interest, chest loot, merchant prices, bounty quests and gold. Runtime and tests share them.

const Rules = preload("res://scripts/world_rules.gd")
const CORE_RADIUS := 24.0
## Large regions (shared heightfields) reach 1 km; the former analytic terrain reached at most 72 m.
const MAX_RADIUS := 1000.0
const LEGACY_RADIUS := 72.0
const MERCHANT := Vector2(-8.5, 4.5)
const QUEST_GIVER := Vector2(-8.5, -2.5)
const CAMP := Vector2(-6, 0)
const ANCHORS := [Vector2(6, 5), Vector2(14, -7), Vector2(-9, -10)]
const PORTAL := Vector2(16, 0)
const ARMOR := ["item-helmet", "item-chestplate", "item-gauntlets", "item-boots"]
# Merchant stock: buy price in gold. Selling returns about 40 %.
const SHOP := {"item-potion": 25, "item-food": 12, "item-scroll": 40, "item-shield": 120, "item-helmet": 90, "item-chestplate": 140,
	"item-gauntlets": 80, "item-boots": 70, "item-amulet": 260, "item-riftblade": 180, "item-hellglaive": 320,
	"item-plasmablade": 260, "item-pulsespear": 300, "item-gravhammer": 340,
	# Taming items (dragons.json `taming`); the Seelensiegel only drops from the Sky Tyrant.
	"tame-lure": 60, "tame-bridle": 220}
const SELL_ONLY := {"item-crystal": 15, "item-artifact": 60}
const LORE := {
	"auralis": ["Neralyth hütet das Becken, seit der erste Nexus hier aufbrach.", "Die Anker summen in drei Tönen; zusammen öffnen sie das Portal.", "Der See im Westen war einst ein Krater; Neralyth füllte ihn mit Regen.", "Wo der Fluss die Hügel teilt, rasteten die ersten Nexus-Pilger.", "Die Gipfel im Norden tragen Schnee, der älter ist als die Anker.", "Jeder Bach hier führt am Ende zurück zum Becken."],
	"frostspire": ["Cryovar schläft im Eis, das niemals schmilzt.", "Die Granitrücken tragen die Spuren einer alten Grenzmauer.", "Die Gletscher haben diese Täler wie Mulden ausgeschabt.", "In den Bergseen spiegelt sich das Nordlicht zweimal.", "Über der Schneegrenze wächst nur, was Cryovar duldet.", "Die Pässe öffnen sich nur im kurzen Sommer."],
	"emberforge": ["Pyrax schmiedete hier die ersten Rissklingen aus Lavaglas.", "Wer die Glut berührt, verliert mehr als nur Leben.", "Die drei Vulkane atmen im Takt der Schmiede.", "Die Lavaseen kühlen nie ganz aus.", "Basalt erzählt, wie oft der Berg schon brach.", "Wer den höchsten Krater erreicht, sieht die ganze Glutkette."],
	"tideglass": ["Die Korallen leuchten, wenn ein Sturm naht.", "Die Inseln waren einst ein einziges Kliffreich.", "Bei Ebbe verbinden Sandbänke die Inseln.", "Die Lagune hält das Licht, wenn die Sonne sinkt.", "Jede Klippe trägt Muscheln aus einem anderen Jahrhundert.", "Draußen hinter dem Riff beginnt das offene Meer."],
	"verdant": ["Sylvara singt den Nadelwald in den Schlaf.", "Unter den Wurzeln liegen die ältesten Pfade des Kontinents.", "Die Schlucht ist älter als der Wald, der sie verbirgt.", "Am stillen See trinken die Hirsche bei Morgengrauen.", "Die höchsten Kämme sehen über das ganze Blätterdach.", "Unter den Farnen fließen Bäche, die niemand kartiert hat."],
	"umbral": ["Nocthyr sieht durch den Nebel, der dich blendet.", "Die toten Stämme waren ein Wald, bevor das Moor kam.", "Die Tümpel sind flach, doch die Rinnen dazwischen nicht.", "Im Nebel klingen die Hügel näher, als sie sind.", "Die toten Stämme markieren alte Uferlinien.", "Wer hier vom Weg abkommt, folgt den Glühpilzen zurück."],
	"sunscar": ["Voltaryn ruft den Sturm über die Dünen.", "Die Sandsteinsäulen zählen die Jahrhunderte.", "Die Dünen wandern jedes Jahr ein Stück nach Osten.", "Die Tafelberge sind Reste eines alten Hochlands.", "In den Wadis fließt Wasser nur nach dem Sturm.", "Von den Mesas aus sieht man die Hitze flimmern."],
	"celestial": ["Astraeon kartierte die Sterne vom Rand dieses Plateaus.", "Der Quarz hier speichert das Licht vergangener Nächte.", "Die Stufen des Plateaus sind Schicht für Schicht gewachsen.", "Die Canyons reichen tiefer, als das Licht fällt.", "Am Rand der Terrassen beginnt der Himmel.", "Astraeons Sterne spiegeln sich im Quarz der Klippen."],
	"hyper-dimension": ["Die Würfelrahmen falten den Raum, in dem du stehst.", "Hier ist jede Richtung zugleich nah und fern.", "Jede Stufe hier ist ein anderer Winkel des Raums.", "Die Türme wachsen in Schritten, nicht in Jahren.", "Wer die höchste Terrasse erreicht, sieht zurück in die Zeit.", "Die Kanten sind scharf, weil die Welt hier neu ist."],
	"quantum-realms": ["Die Forschungsterrassen schweben, seit niemand sie mehr betritt.", "Jeder Puls des Kerns verändert die Wege ein wenig.", "Die Ringe um den Kern zeichnen seine Pulse nach.", "Jede Terrasse speichert einen Zustand der Welt.", "Zwischen den Ringen ist der Boden unentschieden.", "Die Forscher maßen hier die Entfernung zwischen zwei Gedanken."],
	"devil-haze-sky": ["Der Dunst trägt Stimmen aus der Tiefe.", "Die Inseln brennen, aber sie fallen nicht.", "Die Inseln treiben über einem Meer aus Glut.", "Die Felsnadeln sind erstarrte Flammen.", "Wer über den Rand blickt, sieht den Dunst atmen.", "Hier fällt nichts, es versinkt nur langsam."],
	"endworld": ["Am Ende der Welten wartet der letzte Wächter.", "Alle Anker führen hierher zurück.", "Die Krater sind die Spuren gefallener Welten.", "Die Nadeln wachsen dort, wo das Licht endet.", "Jeder Schritt hier wurde schon einmal gegangen.", "Am Horizont steht die Erinnerung an alle Regionen."]}

static var radius_cache := {}
static var reach_cache := {}
const REACH_CELL := 10.0

static func walkable(biome: int, x: float, z: float) -> bool:
	var dx := (Rules.height(biome, x + .1, z) - Rules.height(biome, x - .1, z)) / .2
	var dz := (Rules.height(biome, x, z + .1) - Rules.height(biome, x, z - .1)) / .2
	if Vector2(dx, dz).length() > .95: return false
	var field: Rules.TerrainField.Field = Rules.TerrainField.for_biome(biome)
	if field != null: return field.water_kind != "water" or Rules.height(biome, x, z) >= field.water_level - .6
	if biome in [3, 5] and Rules.height(biome, x, z) < -1.3: return false
	return true

## Dry ground clear of the water or lava line: where points of interest may stand.
static func dry(biome: int, x: float, z: float) -> bool:
	var field: Rules.TerrainField.Field = Rules.TerrainField.for_biome(biome)
	if field == null or not field.has_water(): return true
	return Rules.height(biome, x, z) > field.water_level + .5

## Largest radius where at most 15 % of a ring is too steep or too deep; capped by the terrain size.
static func explorable_radius(biome: int) -> float:
	var field: Rules.TerrainField.Field = Rules.TerrainField.for_biome(biome)
	if field != null: return field.radius
	if radius_cache.has(biome): return radius_cache[biome]
	var result := LEGACY_RADIUS
	for r in range(int(CORE_RADIUS), int(LEGACY_RADIUS) + 1):
		var bad := 0
		for k in range(48):
			var a := k * TAU / 48
			if not walkable(biome, cos(a) * r, sin(a) * r): bad += 1
		if bad > 48 * .15:
			result = maxf(CORE_RADIUS, r - 2.0)
			break
	radius_cache[biome] = result
	return result

## Large regions: the 10 m cells a traveler can reach on foot from the camp, cached per region field.
## Flood fill over cells whose centre is walkable (slope, deep water) and free of lava, with no step
## between neighbours steeper than 42 degrees; open_world_test checks the same map.
static func _reach_map(biome: int) -> Dictionary:
	var field: Rules.TerrainField.Field = Rules.TerrainField.for_biome(biome)
	var key := "%d:%s" % [biome, field.id if field != null else ""]
	if reach_cache.has(key): return reach_cache[key]
	var radius := explorable_radius(biome)
	var start := Vector2i(roundi(CAMP.x / REACH_CELL), roundi(CAMP.y / REACH_CELL))
	var seen := {start: true}
	var open: Array = [start]
	while not open.is_empty():
		var at: Vector2i = open.pop_back()
		var h := Rules.height(biome, at.x * REACH_CELL, at.y * REACH_CELL)
		for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var next: Vector2i = at + step
			if seen.has(next): continue
			var x := next.x * REACH_CELL
			var z := next.y * REACH_CELL
			if Vector2(x, z).length() > radius: continue
			if absf(Rules.height(biome, x, z) - h) > REACH_CELL * .9 or not walkable(biome, x, z) or in_lava(biome, x, z): continue
			seen[next] = true
			open.append(next)
	reach_cache[key] = seen
	return seen

## True where a point and its surroundings are reachable on foot from the camp (always in small regions).
static func connected(biome: int, p: Vector2) -> bool:
	if explorable_radius(biome) <= LEGACY_RADIUS: return true
	var cells := _reach_map(biome)
	var at := Vector2i(roundi(p.x / REACH_CELL), roundi(p.y / REACH_CELL))
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			if not cells.has(at + Vector2i(dx, dz)): return false
	return true

static func in_lava(biome: int, x: float, z: float) -> bool:
	var field: Rules.TerrainField.Field = Rules.TerrainField.for_biome(biome)
	if field != null: return field.water_kind == "lava" and Rules.height(biome, x, z) < field.water_level + .25
	return biome in [2, 9] and x >= 26 and absf(z) <= 70 and Rules.height(biome, x, z) < .9

## Points of interest per region: merchant and quest giver at the camp, enemy camps with a camp chest,
## free chests and lore shrines in the wider world. Deterministic per world.
static func layout(biome: int, world_index: int, patrol_homes: Array, boxes: Array) -> Array:
	var radius := explorable_radius(biome)
	var large := radius > LEGACY_RADIUS
	var pois: Array = [{"kind": "merchant", "id": 0, "at": MERCHANT}, {"kind": "quest", "id": 0, "at": QUEST_GIVER}]
	var random := RandomNumberGenerator.new()
	random.seed = 9001 + world_index * 97
	var taken: Array = [CAMP, PORTAL] + ANCHORS + patrol_homes
	var place := func(min_r: float, spacing: float) -> Variant:
		for attempt in range(400):
			var r := sqrt(random.randf_range(min_r * min_r, maxf(min_r + 1, radius - 3) ** 2))
			var a := random.randf() * TAU
			var p := Vector2(cos(a) * r, sin(a) * r)
			if not walkable(biome, p.x, p.y) or in_lava(biome, p.x, p.y) or not dry(biome, p.x, p.y) or not connected(biome, p): continue
			if not large and biome in [2, 9] and p.x > 22: continue
			var blocked := false
			for box in boxes:
				if box.has_point(p): blocked = true
			for other in taken:
				if p.distance_to(other) < spacing: blocked = true
			if p.distance_to(CAMP) < 13.5: blocked = true
			if blocked: continue
			taken.append(p)
			return p
		return null
	# Large regions spread more camps, chests and shrines across the kilometre; later regions hold more camps.
	var camps := (3 + world_index / 4) if large else (1 if world_index < 4 else 2)
	for i in range(camps):
		# Camp guards stand up to 2.2 m from the fire; 13.5 m keeps them 11 m from the camp and anchors.
		var at: Variant = place.call(90.0 if large else (18.0 if radius < 40 else 30.0), 140.0 if large else 13.5)
		if at == null: continue
		pois.append({"kind": "camp", "id": i, "at": at})
		# The camp chest stands beside the fire on the first walkable side.
		var chest: Vector2 = at + Vector2(2.4, 0)
		for k in range(8):
			var side: Vector2 = at + Vector2(2.4, 0).rotated(k * TAU / 8)
			if walkable(biome, side.x, side.y) and side.length() <= radius - 2.5:
				chest = side
				break
		pois.append({"kind": "chest", "id": 10 + i, "at": chest, "camp": i})
	for i in range(10 if large else 3):
		var at: Variant = place.call(40.0 if large else 18.0, 60.0 if large else 8.0)
		if at != null: pois.append({"kind": "chest", "id": i, "at": at})
	for i in range(6 if large else 2):
		var at: Variant = place.call(60.0 if large else 18.0, 110.0 if large else 8.0)
		if at != null: pois.append({"kind": "shrine", "id": i, "at": at})
	return pois

## Chest contents: gold plus consumables; free chests may hold a weapon not yet owned, camp chests treasure.
static func chest_loot(world_index: int, chest_id: int, owned: Dictionary) -> Dictionary:
	var random := RandomNumberGenerator.new()
	random.seed = 4111 + world_index * 131 + chest_id * 17
	var camp := chest_id >= 10
	var items := {}
	var gold := random.randi_range(20, 55) + world_index * 6 + (60 if camp else 0)
	var consumables := ["item-potion", "item-food", "item-scroll"]
	for i in range(random.randi_range(1, 2)):
		var id: String = consumables[random.randi() % consumables.size()]
		items[id] = int(items.get(id, 0)) + 1
	if camp:
		var treasure: String = ["item-amulet", "item-artifact", "item-shield"][random.randi() % 3]
		items[treasure] = int(items.get(treasure, 0)) + 1
		# Camp chests sometimes hold a rune bridle for taming a dragon.
		if random.randf() < .3: items["tame-bridle"] = 1
	elif random.randf() < .3:
		for weapon in ["item-riftblade", "item-hellglaive"]:
			if int(owned.get(weapon, 0)) == 0:
				items[weapon] = 1
				break
	# Free chests sometimes hold a dragon lure.
	if not camp and random.randf() < .25: items["tame-lure"] = 1
	return {"gold": gold, "items": items}

static func buy_price(id: String) -> int:
	return int(SHOP.get(id, 0))

static func sell_price(id: String) -> int:
	if SELL_ONLY.has(id): return int(SELL_ONLY[id])
	return int(round(buy_price(id) * .4))

static func patrol_gold(world_index: int, elite: bool) -> int:
	return (30 + world_index * 5) if elite else (5 + world_index * 2)

## Damage reduction from owned armor pieces, 4 % each.
static func armor_reduction(inventory: Dictionary) -> float:
	var pieces := 0
	for id in ARMOR:
		if int(inventory.get(id, 0)) > 0: pieces += 1
	return pieces * .04

# Bounty quest: 0 not offered, 1 accepted, 2 target camp cleared, 3 rewarded.
static func quest_reward(world_index: int) -> Dictionary:
	return {"gold": 60 + 25 * world_index, "xp": 80 + 20 * world_index}

static func quest_advance(state: int, camp_cleared: bool, talking: bool) -> int:
	if talking and state == 0: return 2 if camp_cleared else 1
	if state == 1 and camp_cleared: return 2
	if talking and state == 2: return 3
	return state

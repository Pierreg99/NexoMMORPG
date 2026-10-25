extends RefCounted
## Engine-light open-world rules in metres: explorable radius from the real terrain, deterministic
## points of interest, chest loot, merchant prices, bounty quests and gold. Runtime and tests share them.

const Rules = preload("res://scripts/world_rules.gd")
const CORE_RADIUS := 24.0
const MAX_RADIUS := 72.0
const MERCHANT := Vector2(-8.5, 4.5)
const QUEST_GIVER := Vector2(-8.5, -2.5)
const CAMP := Vector2(-6, 0)
const ANCHORS := [Vector2(6, 5), Vector2(14, -7), Vector2(-9, -10)]
const PORTAL := Vector2(16, 0)
const ARMOR := ["item-helmet", "item-chestplate", "item-gauntlets", "item-boots"]
# Merchant stock: buy price in gold. Selling returns about 40 %.
const SHOP := {"item-potion": 25, "item-food": 12, "item-scroll": 40, "item-shield": 120, "item-helmet": 90, "item-chestplate": 140,
	"item-gauntlets": 80, "item-boots": 70, "item-amulet": 260, "item-riftblade": 180, "item-hellglaive": 320,
	"item-plasmablade": 260, "item-pulsespear": 300, "item-gravhammer": 340}
const SELL_ONLY := {"item-crystal": 15, "item-artifact": 60}
const LORE := {
	"auralis": ["Neralyth hütet das Becken, seit der erste Nexus hier aufbrach.", "Die Anker summen in drei Tönen; zusammen öffnen sie das Portal."],
	"frostspire": ["Cryovar schläft im Eis, das niemals schmilzt.", "Die Granitrücken tragen die Spuren einer alten Grenzmauer."],
	"emberforge": ["Pyrax schmiedete hier die ersten Rissklingen aus Lavaglas.", "Wer die Glut berührt, verliert mehr als nur Leben."],
	"tideglass": ["Die Korallen leuchten, wenn ein Sturm naht.", "Die Inseln waren einst ein einziges Kliffreich."],
	"verdant": ["Sylvara singt den Nadelwald in den Schlaf.", "Unter den Wurzeln liegen die ältesten Pfade des Kontinents."],
	"umbral": ["Nocthyr sieht durch den Nebel, der dich blendet.", "Die toten Stämme waren ein Wald, bevor das Moor kam."],
	"sunscar": ["Voltaryn ruft den Sturm über die Dünen.", "Die Sandsteinsäulen zählen die Jahrhunderte."],
	"celestial": ["Astraeon kartierte die Sterne vom Rand dieses Plateaus.", "Der Quarz hier speichert das Licht vergangener Nächte."],
	"hyper-dimension": ["Die Würfelrahmen falten den Raum, in dem du stehst.", "Hier ist jede Richtung zugleich nah und fern."],
	"quantum-realms": ["Die Forschungsterrassen schweben, seit niemand sie mehr betritt.", "Jeder Puls des Kerns verändert die Wege ein wenig."],
	"devil-haze-sky": ["Der Dunst trägt Stimmen aus der Tiefe.", "Die Inseln brennen, aber sie fallen nicht."],
	"endworld": ["Am Ende der Welten wartet der letzte Wächter.", "Alle Anker führen hierher zurück."]}

static var radius_cache := {}

static func walkable(biome: int, x: float, z: float) -> bool:
	var dx := (Rules.height(biome, x + .1, z) - Rules.height(biome, x - .1, z)) / .2
	var dz := (Rules.height(biome, x, z + .1) - Rules.height(biome, x, z - .1)) / .2
	if Vector2(dx, dz).length() > .95: return false
	if biome in [3, 5] and Rules.height(biome, x, z) < -1.3: return false
	return true

## Largest radius where at most 15 % of a ring is too steep or too deep; capped by the terrain size.
static func explorable_radius(biome: int) -> float:
	if radius_cache.has(biome): return radius_cache[biome]
	var result := MAX_RADIUS
	for r in range(int(CORE_RADIUS), int(MAX_RADIUS) + 1):
		var bad := 0
		for k in range(48):
			var a := k * TAU / 48
			if not walkable(biome, cos(a) * r, sin(a) * r): bad += 1
		if bad > 48 * .15:
			result = maxf(CORE_RADIUS, r - 2.0)
			break
	radius_cache[biome] = result
	return result

static func in_lava(biome: int, x: float, z: float) -> bool:
	return biome in [2, 9] and x >= 26 and absf(z) <= 70 and Rules.height(biome, x, z) < .9

## Points of interest per region: merchant and quest giver at the camp, enemy camps with a camp chest,
## free chests and lore shrines in the wider world. Deterministic per world.
static func layout(biome: int, world_index: int, patrol_homes: Array, boxes: Array) -> Array:
	var radius := explorable_radius(biome)
	var pois: Array = [{"kind": "merchant", "id": 0, "at": MERCHANT}, {"kind": "quest", "id": 0, "at": QUEST_GIVER}]
	var random := RandomNumberGenerator.new()
	random.seed = 9001 + world_index * 97
	var taken: Array = [CAMP, PORTAL] + ANCHORS + patrol_homes
	var place := func(min_r: float, spacing: float) -> Variant:
		for attempt in range(400):
			var r := sqrt(random.randf_range(min_r * min_r, maxf(min_r + 1, radius - 3) ** 2))
			var a := random.randf() * TAU
			var p := Vector2(cos(a) * r, sin(a) * r)
			if not walkable(biome, p.x, p.y) or in_lava(biome, p.x, p.y) or (biome in [2, 9] and p.x > 22): continue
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
	var camps := 1 if world_index < 4 else 2
	for i in range(camps):
		# Camp guards stand up to 2.2 m from the fire; 13.5 m keeps them 11 m from the camp and anchors.
		var at: Variant = place.call(18.0 if radius < 40 else 30.0, 13.5)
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
	for i in range(3):
		var at: Variant = place.call(18.0, 8.0)
		if at != null: pois.append({"kind": "chest", "id": i, "at": at})
	for i in range(2):
		var at: Variant = place.call(18.0, 8.0)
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
	elif random.randf() < .3:
		for weapon in ["item-riftblade", "item-hellglaive"]:
			if int(owned.get(weapon, 0)) == 0:
				items[weapon] = 1
				break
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

extends RefCounted
## Canonical coordinates are independent of pixel density, aspect and handedness.
## Each slot is [center x, center y, diameter]. Keep even hidden slots legal so
## they can be revealed safely on a mount, on another screen or after a reset.
const FIELD := Vector2(1200, 420)
const METER := Vector2(600, 256)
const RESERVED := [Rect2(407, 210, 386, 92), Rect2(389, 66, 422, 54)]
const REQUIRED := ["attack", "interact", "jump", "stick", "switch"]
const SPELLS := ["cast", "dash", "shield", "skill3", "skill4"]
const NAMES := {
	"attack": "Angriff", "dodge": "Rolle", "block": "Block", "interact": "Aktion",
	"lock": "Ziel", "weapon": "Waffe", "heal": "Heilen", "jump": "Sprung", "sprint": "Sprint",
	"cast": "Wirken", "dash": "Slot 1", "shield": "Slot 2", "skill3": "Slot 3", "skill4": "Slot 4",
	"class_skill": "Klasse", "grapple": "Haken", "dragon": "Drache", "vehicle": "Gleiter", "aircraft": "Flieger",
	"autorun": "Laufen", "switch": "Layout", "stick": "Bewegung"}
const PLACES := {
	"attack": [1054, 259, 116], "dodge": [939, 338, 86], "block": [922, 221, 80],
	"interact": [1140, 138, 86], "lock": [1025, 116, 72], "weapon": [912, 108, 68],
	"heal": [1141, 359, 78], "jump": [215, 351, 78], "sprint": [225, 202, 72],
	"cast": [815, 356, 84], "class_skill": [719, 356, 78], "dash": [623, 356, 74],
	"shield": [527, 356, 74], "skill3": [431, 356, 74], "skill4": [335, 356, 74],
	"grapple": [336, 83, 72], "dragon": [242, 83, 68], "vehicle": [148, 83, 68], "aircraft": [54, 83, 68],
	"autorun": [90, 166, 68], "switch": [333, 188, 76], "stick": [86, 304, 140]}
const TITLES := ["Reise", "Kampf"]
var safe := Rect2()
var unit := 1.0
var mirrored := false
var scale_factor := 1.0

static func defaults(index: int) -> Dictionary:
	var slots := PLACES.duplicate(true)
	var hidden := []
	if index == 1:
		hidden = ["dragon", "vehicle", "aircraft", "autorun"]
		slots.attack = [1054, 259, 134]
		slots.dodge = [940, 338, 100]
		slots.block = [920, 221, 92]
		slots.heal = [1135, 365, 84]
		slots.grapple = [336, 83, 82]
	return {"slots": slots, "hidden": hidden, "labels": true, "spells": {}, "compact": index == 0}

static func initial() -> Dictionary:
	return {"active": 0, "profiles": [defaults(0), defaults(1)]}

static func point(slot: Array) -> Vector2:
	return Vector2(slot[0], slot[1])

static func clamp_size(key: String, diameter: int) -> int:
	return clampi(diameter, 104, 180) if key == "stick" else clampi(diameter, 60, 148)

static func valid(slots: Dictionary) -> bool:
	for action in PLACES:
		var slot: Variant = slots.get(action)
		if not slot is Array or slot.size() != 3: return false
		for value in slot:
			if not (value is float or value is int) or not is_finite(value): return false
		if slot[2] != clamp_size(action, int(slot[2])): return false
	for action in PLACES:
		var p := point(slots[action])
		var r := float(slots[action][2]) * .5 + 4
		if not Rect2(Vector2.ZERO, FIELD).grow(-r).has_point(p): return false
		if action == "stick" and (p.x > FIELD.x * .4 or p.y < 116): return false
		for area: Rect2 in RESERVED:
			if area.grow(r).has_point(p): return false
		for other in PLACES:
			if action != other and p.distance_to(point(slots[other])) < r + float(slots[other][2]) * .5 + 2: return false
	return true

static func restored(raw: Variant, skills: Array = []) -> Dictionary:
	var clean := initial()
	if not raw is Dictionary: return clean
	if raw.get("active") is float or raw.get("active") is int:
		if raw.active == 1: clean.active = 1
	var profiles: Variant = raw.get("profiles")
	if not profiles is Array or profiles.size() != 2: return clean
	for i in 2:
		var entry: Variant = profiles[i]
		if not entry is Dictionary or not entry.get("slots") is Dictionary or not valid(entry.slots): continue
		var profile: Dictionary = clean.profiles[i]
		for action in PLACES: profile.slots[action] = entry.slots[action].duplicate()
		if entry.get("labels") is bool: profile.labels = entry.labels
		if entry.get("compact") is bool: profile.compact = entry.compact
		if entry.get("spells") is Dictionary:
			for key in SPELLS:
				var id: Variant = entry.spells.get(key)
				if not id is String: continue
				for skill in skills:
					if skill.id == id: profile.spells[key] = id
		if entry.get("hidden") is Array:
			profile.hidden.clear()
			for action in PLACES:
				if action not in REQUIRED and action in entry.hidden: profile.hidden.append(action)
	return clean

func configure(area: Rect2, left_handed: bool, scale_value: float) -> void:
	safe = area
	unit = clampf(minf(area.size.x / FIELD.x, (area.size.y - 270) / FIELD.y), .01, 1.16)
	mirrored = left_handed
	scale_factor = scale_value

func screen(p: Vector2) -> Vector2:
	var x := p.x / FIELD.x
	return Vector2(safe.position.x + (1 - x if mirrored else x) * safe.size.x, safe.end.y + (p.y - FIELD.y) * unit)

func model(p: Vector2) -> Vector2:
	var x := (p.x - safe.position.x) / safe.size.x
	return Vector2((1 - x if mirrored else x) * FIELD.x, FIELD.y + (p.y - safe.end.y) / unit)

## Cap enlarged hit areas at the space available. Each neighbour can use at
## most half of the free gap. Never trade another action's hit target for size.
func diameter(slots: Dictionary, key: String) -> float:
	var p := point(slots[key])
	var base := float(slots[key][2]) * .5
	var limit := minf(minf(p.x, FIELD.x - p.x), minf(p.y, FIELD.y - p.y)) - 3
	for area: Rect2 in RESERVED:
		limit = minf(limit, p.distance_to(p.clamp(area.position, area.end)) - 3)
	for other in PLACES:
		if other == key: continue
		var gap := p.distance_to(point(slots[other])) - base - float(slots[other][2]) * .5
		limit = minf(limit, base + (gap - 4) * .5)
	var scaled := base * (minf(scale_factor, 1.1) if key == "stick" else scale_factor)
	return minf(limit, maxf(29, scaled)) * 2 * unit

func meter_rect() -> Rect2:
	return Rect2(screen(METER) - Vector2(186, 39) * unit, Vector2(372, 78) * unit)

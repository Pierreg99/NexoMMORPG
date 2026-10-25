extends RefCounted
## Superpower tuning shared by the Nexus Eye, traversal and Overdrive ultimates. Read once from the
## staged catalog, else the Unreal source catalog, else built-in defaults; missing keys keep defaults.

const STAGED := "res://Data/superpowers.json"
const SOURCE := "res://../unreal/Content/Data/superpowers.json"
const DEFAULTS := {
	"version": 1,
	"eye": {"duration": 8.0, "cooldown": 4.0, "range": 60.0, "energyPerSecond": 12.0, "rechargePerSecond": 8.0,
		"maxEnergy": 100.0, "minEnergy": 20.0, "pulseSpeed": 45.0, "weakPointBonus": 1.2},
	"traversal": {"doubleJump": 7.0, "airDash": 12.0, "airDashTime": .22, "glideFall": 2.2, "glideSpeed": 9.0,
		"flightSpeed": 11.0, "flightClimb": 6.0, "flightCeiling": 22.0, "coyoteTime": .12},
	"overdrive": {"chargePerDamage": .12, "chargePerKill": 8.0, "max": 100.0},
	"ultimates": [
		{"id": "gravityWell", "name": "Gravity Well", "cost": 100, "cooldown": 12.0, "radius": 9.0, "duration": 3.0, "damage": 60, "lift": 2.4, "color": "#9b7bff",
			"text": "Singularität vor dir: zieht Gegner 3 s an, hebt sie an und schmettert sie zu Boden."},
		{"id": "chronoStasis", "name": "Chrono Stasis", "cost": 80, "cooldown": 14.0, "radius": 13.0, "duration": 5.0, "freeze": 4.0, "damage": 30, "color": "#5ab8ff",
			"text": "Zeitblase: Gegner erstarren 4 s, Bosse werden verlangsamt."},
		{"id": "orbitalLance", "name": "Orbital Lance", "cost": 100, "cooldown": 12.0, "radius": 5.0, "duration": 1.1, "range": 26.0, "damage": 140, "color": "#ffb547",
			"text": "Orbitalstrahl auf das Ziel oder den Boden vor dir."},
		{"id": "nexusWings", "name": "Nexus Wings", "cost": 50, "cooldown": 6.0, "radius": 0.0, "duration": 8.0, "damage": 0, "color": "#4ff3ff",
			"text": "Energieflügel: 8 s freier Flug."}]}

static var cached: Dictionary = {}

static func load_data() -> Dictionary:
	if not cached.is_empty(): return cached
	var result: Dictionary = DEFAULTS.duplicate(true)
	for path in [STAGED, ProjectSettings.globalize_path(SOURCE)]:
		if str(path).is_empty() or not FileAccess.file_exists(path): continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			_merge(result, parsed)
			break
	cached = result
	return cached

static func _merge(base: Dictionary, over: Dictionary) -> void:
	for key in over:
		if key == "ultimates" and over[key] is Array:
			var merged: Array = []
			for entry in over[key]:
				if not entry is Dictionary: continue
				var start: Dictionary = {}
				for fallback in base.ultimates:
					if fallback.id == entry.get("id", ""): start = fallback.duplicate(true)
				start.merge(entry, true)
				merged.append(start)
			# Keep four slots: fill any missing ultimate from the defaults.
			for fallback in base.ultimates:
				if merged.size() >= 4: break
				var known := false
				for entry in merged: known = known or entry.get("id", "") == fallback.id
				if not known: merged.append(fallback.duplicate(true))
			base.ultimates = merged.slice(0, 4)
		elif base.get(key) is Dictionary and over[key] is Dictionary:
			(base[key] as Dictionary).merge(over[key], true)
		else:
			base[key] = over[key]

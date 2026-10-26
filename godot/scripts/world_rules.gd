extends RefCounted
## Engine-light terrain and once-only progression rules, in metres and seconds.

const TerrainField = preload("res://scripts/terrain_field.gd")
const WALK_RADIUS := 24.0

static func hash_value(x: float, y: float) -> float:
	return fposmod(sin(x * 127.1 + y * 311.7) * 43758.5453, 1.0)

static func noise(x: float, y: float) -> float:
	var ix := floorf(x)
	var iy := floorf(y)
	var fx := x - ix
	var fy := y - iy
	var u := fx * fx * (3.0 - 2.0 * fx)
	var v := fy * fy * (3.0 - 2.0 * fy)
	return lerpf(lerpf(hash_value(ix, iy), hash_value(ix + 1, iy), u), lerpf(hash_value(ix, iy + 1), hash_value(ix + 1, iy + 1), u), v)

## Ground height in metres: the region's shared heightfield when staged, else the former analytic terrain.
static func height(biome: int, x: float, y: float) -> float:
	var field: TerrainField.Field = TerrainField.for_biome(biome)
	if field != null: return field.height(x, y)
	return legacy_height(biome, x, y)

static func legacy_height(biome: int, x: float, y: float) -> float:
	var radius := Vector2(x, y).length()
	var n := noise(x * .055 + 17, y * .055 + 9)
	var f := noise(x * .22, y * .22) * .17
	match biome:
		1: return .6 + n * 3 + maxf(0, radius - 29) * (.35 + noise(x * .04, y * .04) * .8) + f
		2: return .1 + n * 1.4 + maxf(0, radius - 28) * .35 - exp(-pow((x - 38) / 8, 2)) * 4 + f
		3: return 1.6 + n * .65 - maxf(0, radius - 18) * .15 + sin(x * .11 + y * .08) * .35 + f
		4: return 1.5 + sin(x * .065 + sin(y * .038)) * 1.5 + sin(x * .16 + y * .025) * .42 + n * 1.6 + f
		5: return -.27 + n * .78 + maxf(0, radius - 38) * .08 + f * .3
		6: return 1.5 + n * 1.4 - maxf(0, radius - 29) * 1.7 + maxf(0, radius - 60) * 1.7 + f
		7: return 1.3 + n * .8 + sin(x * .14) * cos(y * .14) * .45 + maxf(0, radius - 30) * .35
		8: return 1 + n * .65 + sin(radius * .19) * .3 + maxf(0, radius - 32) * .15
		9: return .8 + n * 1.7 + f + maxf(0, radius - 28) * .55
		10: return 1.8 + n * .5 + sin(radius * .12) * .2 + maxf(0, radius - 30) * .7
	return .3 + n * 2 + maxf(0, radius - 32) * .15 + f

static func activate(progress: Dictionary, anchor: int, distance: float) -> bool:
	if anchor < 0 or anchor > 2 or not is_finite(distance) or distance < 0 or distance > 2.5:
		return false
	var bits: int = int(progress.get("anchors", 0))
	if bits & (1 << anchor):
		return false
	progress["anchors"] = bits | (1 << anchor)
	return true

static func claim(progress: Dictionary, distance: float) -> bool:
	if int(progress.get("anchors", 0)) != 7 or progress.get("claimed", false) or not is_finite(distance) or distance < 0 or distance > 3:
		return false
	progress["claimed"] = true
	return true

static func endworld_unlocked(progress: Dictionary) -> bool:
	for id in ["hyper-dimension", "quantum-realms", "devil-haze-sky"]:
		if not progress.get(id, {}).get("claimed", false):
			return false
	return true

static func can_cast(now: float, ready_at: float) -> bool:
	return is_finite(now) and is_finite(ready_at) and now >= ready_at

const MAX_LEVEL := 30

static func xp_for_level(level: int) -> int:
	# Cumulative experience needed to reach a level; each step costs 40 more than the last.
	var steps := clampi(level, 1, MAX_LEVEL) - 1
	return 80 * steps + 20 * steps * (steps - 1)

static func level_for_xp(xp: int) -> int:
	var level := 1
	while level < MAX_LEVEL and xp >= xp_for_level(level + 1):
		level += 1
	return level

static func max_health(level: int) -> float:
	return 100.0 + 8.0 * (clampi(level, 1, MAX_LEVEL) - 1)

static func damage_scale(level: int) -> float:
	return 1.0 + .04 * (clampi(level, 1, MAX_LEVEL) - 1)

static func patrol_reward(world_index: int) -> int:
	return 20 + 6 * clampi(world_index, 0, 11)

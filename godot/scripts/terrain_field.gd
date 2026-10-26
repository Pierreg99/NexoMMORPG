extends RefCounted
## Region heightfields shared by every client, written by scripts/generate-terrain.py (Data/terrain.json and
## Data/terrain/<region>.bin.gz).
## - Inner field: 1025 x 1025 samples at 2.5 m around the Nexus clearing, covering the 1 km explorable
##   radius and its boundary.
## - Outer field: 257 x 257 samples at 40 m for the horizon. The inner field fades into it over its last
##   100 m.
## - Masks: flow (where rain water runs) and sediment, at 5 m.
## Sampling is bilinear. world_rules.gd reads the active field of each biome; without staged data it keeps
## the former analytic terrain.

const META_PATH := "res://Data/terrain.json"
const FADE := 100.0

static var meta: Dictionary = {}
static var fields := {}
static var by_biome := {}
static var tried := {}
static var missing := {}

class Field:
	var id := ""
	var biome := 0
	var bytes: PackedByteArray
	var inner_n := 1025
	var inner_half := 1280.0
	var inner_cell := 2.5
	var outer_n := 257
	var outer_half := 5120.0
	var outer_cell := 40.0
	var mask_n := 513
	var mask_cell := 5.0
	var low := 0.0
	var scale := 1.0
	var ih := 0
	var il := 0
	var oh := 0
	var ol := 0
	var flow_at := 0
	var sediment_at := 0
	var radius := 1000.0
	var water_level := -INF
	var water_kind := "none"
	var peaks: Array = []

	func _raw(high: int, low_plane: int, k: int) -> int:
		return (bytes[high + k] << 8) | bytes[low_plane + k]

	func _bilinear(x: float, z: float, half: float, cell: float, n: int, high: int, low_plane: int) -> float:
		var fx := clampf((x + half) / cell, 0.0, n - 1.001)
		var fz := clampf((z + half) / cell, 0.0, n - 1.001)
		var i := int(fx)
		var j := int(fz)
		var u := fx - i
		var v := fz - j
		var k := j * n + i
		var a := float(_raw(high, low_plane, k))
		var b := float(_raw(high, low_plane, k + 1))
		var c := float(_raw(high, low_plane, k + n))
		var d := float(_raw(high, low_plane, k + n + 1))
		return low + scale * ((a + (b - a) * u) * (1.0 - v) + (c + (d - c) * u) * v)

	func height(x: float, z: float) -> float:
		var edge := maxf(absf(x), absf(z))
		if edge <= inner_half - FADE: return _bilinear(x, z, inner_half, inner_cell, inner_n, ih, il)
		var outer := _bilinear(x, z, outer_half, outer_cell, outer_n, oh, ol)
		if edge >= inner_half: return outer
		var t := (edge - inner_half + FADE) / FADE
		return lerpf(_bilinear(x, z, inner_half, inner_cell, inner_n, ih, il), outer, t * t * (3.0 - 2.0 * t))

	## Inner grid sample (column i along +X, row j along +Z); exact, no interpolation.
	func grid(i: int, j: int) -> float:
		return low + scale * float(_raw(ih, il, j * inner_n + i))

	## Flow (0..1, gullies and river beds) and sediment (0..1, fans and valley floors) at 5 m.
	func masks(x: float, z: float) -> Vector2:
		var fx := (x + inner_half) / mask_cell
		var fz := (z + inner_half) / mask_cell
		if fx < 0 or fz < 0 or fx > mask_n - 1 or fz > mask_n - 1: return Vector2.ZERO
		var k := int(fz + .5) * mask_n + int(fx + .5)
		return Vector2(bytes[flow_at + k], bytes[sediment_at + k]) / 255.0

	func has_water() -> bool:
		return water_kind != "none" and is_finite(water_level)

static func _meta() -> Dictionary:
	if meta.is_empty() and FileAccess.file_exists(META_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(META_PATH))
		if parsed is Dictionary: meta = parsed
	return meta

## Loads a region's field once; null when the data is not staged.
static func load_region(id: String) -> Field:
	if fields.has(id): return fields[id]
	if tried.has(id): return null
	tried[id] = true
	var info: Dictionary = _meta().get("regions", {}).get(id, {})
	var path := "res://Data/terrain/%s.bin.gz" % id
	if info.is_empty() or not FileAccess.file_exists(path): return null
	var field := Field.new()
	field.id = id
	field.biome = int(info.get("biome", 0))
	field.inner_n = int(meta.inner.samples)
	field.inner_half = float(meta.inner.span) * .5
	field.inner_cell = float(meta.inner.span) / (field.inner_n - 1)
	field.outer_n = int(meta.outer.samples)
	field.outer_half = float(meta.outer.span) * .5
	field.outer_cell = float(meta.outer.span) / (field.outer_n - 1)
	field.mask_n = int(meta.masks.samples)
	field.mask_cell = float(meta.masks.span) / (field.mask_n - 1)
	field.radius = float(meta.get("radius", 1000.0))
	var inner := field.inner_n * field.inner_n
	var outer := field.outer_n * field.outer_n
	var mask := field.mask_n * field.mask_n
	field.bytes = FileAccess.get_file_as_bytes(path).decompress(inner * 2 + outer * 2 + mask * 2, FileAccess.COMPRESSION_GZIP)
	if field.bytes.size() != inner * 2 + outer * 2 + mask * 2:
		push_error("Terrain data for %s is damaged." % id)
		return null
	field.il = inner
	field.oh = inner * 2
	field.ol = inner * 2 + outer
	field.flow_at = inner * 2 + outer * 2
	field.sediment_at = field.flow_at + mask
	field.low = float(info.min)
	field.scale = (float(info.max) - float(info.min)) / 65535.0
	var water: Dictionary = info.get("water", {})
	field.water_kind = str(water.get("kind", "none"))
	if water.get("level") != null: field.water_level = float(water.level)
	field.peaks = info.get("peaks", [])
	fields[id] = field
	# Keep the active fields and at most two others in memory.
	if fields.size() > 4:
		for key in fields.keys():
			if key != id and not by_biome.values().has(key):
				fields.erase(key)
				tried.erase(key)
				break
	return field

## Makes `id` the field its biome reads (two regions share the temperate biome).
static func activate(id: String) -> Field:
	var field := load_region(id)
	if field != null: by_biome[field.biome] = id
	return field

static func for_biome(biome: int) -> Field:
	if by_biome.has(biome):
		var active: Field = fields.get(by_biome[biome])
		if active != null: return active
	if missing.has(biome): return null
	for id in _meta().get("regions", {}):
		if int(meta.regions[id].get("biome", -1)) == biome:
			var field := activate(str(id))
			if field != null: return field
			break
	missing[biome] = true
	return null

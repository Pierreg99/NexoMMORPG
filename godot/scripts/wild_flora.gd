extends Node3D
## Vegetation for the large region beyond the Nexus clearing, streamed around the camera from the
## region's flora kit (biome_flora.gd) at the same density per square metre:
## - near cells (48 m): trees, shrubs, logs and rocks out to 110-240 m, with trunk and boulder colliders,
## - small cells (24 m): grass, flowers, ferns, pebbles, reeds and mushrooms out to 40-85 m,
## - far cells (256 m): forest silhouettes out to 0.65-1.8 km. They dissolve where the real trees begin.
## Placement is deterministic per cell and follows the land:
## - a forest mask makes woods and meadows,
## - no trees on steep slopes, in water or lava, or above the tree line,
## - shore and underwater kinds keep to the water line,
## - the clearing (its hand-placed flora) and every point of interest stay free.

const BiomeFlora = preload("res://scripts/biome_flora.gd")
const FarTreeShader = preload("res://shaders/far_tree.gdshader")
const TreelineShader = preload("res://shaders/treeline.gdshader")
const FOREST_SLOT := {"broadleaf": 0, "conifer": 2, "palm": 3}
const NEAR := 48.0
const SMALL := 24.0
const FAR := 256.0
const HUB := 76.0
const TREES := ["broadleaf", "conifer", "dead", "palm", "cactus", "crystal", "spike", "columns"]
const FOREST_BIAS := {"verdant": .35, "auralis": .12, "frostspire": .05, "umbral": .0, "tideglass": -.1, "sunscar": -.45,
	"celestial": -.2, "hyper-dimension": -.3, "quantum-realms": -.3, "devil-haze-sky": -.3, "emberforge": -.25, "endworld": -.4}
const TREE_LINE := {"frostspire": 170.0, "auralis": 330.0, "verdant": 360.0, "celestial": 240.0}

var game: Node3D
var field: RefCounted
var kit: Array = []
var forest := FastNoiseLite.new()
var cells := {}
var plan := {}
var queue: Array = []
var focus := Vector3.INF
var ranges := [170.0, 60.0, 1100.0]
var density := 1.0
var detail := -1
var tree_line := 100000.0
var bias := 0.0
var zones: Array = []
var colliders: Dictionary = {}
var far_kinds: Array = []
var far_material: ShaderMaterial
var region := ""
var seed_base := 0
var instances := 0
## On the continent the region's flora grows on its own territory only; the neighbours' ground shows
## beyond the edge, theirs when the traveler arrives.
var territorial := false

func setup(owner: Node3D, flora_state: Dictionary, world: Dictionary, world_index: int, source: RefCounted, quality: int) -> void:
	game = owner
	field = source
	name = "WildFlora"
	region = str(world.id)
	territorial = source.has_method("region_at")
	seed_base = 70001 + world_index * 9173
	kit = flora_state.get("kit", [])
	forest.seed = seed_base
	forest.frequency = 1.0 / 420.0
	forest.fractal_octaves = 3
	bias = float(FOREST_BIAS.get(region, 0.0))
	tree_line = float(TREE_LINE.get(region, 100000.0))
	zones = game._flora_zones()
	colliders = game.worldscale.collidersMetres
	far_material = ShaderMaterial.new()
	far_material.shader = FarTreeShader
	_far_kinds(Color(world.accent))
	set_quality(quality)

func set_quality(quality: int) -> void:
	var next := clampi(quality, 0, 2)
	if detail == next: return
	detail = next
	ranges = [[110.0, 40.0, 650.0], [170.0, 60.0, 1100.0], [240.0, 85.0, 1800.0]][detail]
	density = float(game.worldscale.densityByProfile[detail]) * density_factor
	# Small, non-colliding plants bake the profile's density and visibility
	# range into each batch. Do not retain PC-scale batches on a switch to low.
	for key in cells.keys():
		if key.begins_with("s:"):
			(cells[key] as Node).queue_free()
			cells.erase(key)
	far_material.set_shader_parameter("fade_start", ranges[0] - 30.0)
	_forest_quality(quality > 0)
	focus = Vector3.INF

## Scales the vegetation (graphics setting) on top of the detail level; a change regrows the cells.
var density_factor := 1.0

func set_density_factor(factor: float) -> void:
	density = float(game.worldscale.densityByProfile[clampi(game.quality, 0, 2)]) * factor
	if is_equal_approx(factor, density_factor): return
	density_factor = factor
	for key in cells.keys():
		(cells[key] as Node).queue_free()
	cells.clear()
	focus = Vector3.INF

## 0..1: woods where high, meadows where low; the region bias thickens or thins its forests.
func woods(x: float, z: float) -> float:
	return smoothstep(-.2, .35, forest.get_noise_2d(x, z) + bias)

func update(eye: Vector3, budget_ms: float) -> void:
	if kit.is_empty(): return
	if focus == Vector3.INF or Vector2(focus.x - eye.x, focus.z - eye.z).length() > 12.0: _plan(eye)
	var started := Time.get_ticks_usec()
	while not queue.is_empty() and (budget_ms <= 0.0 or Time.get_ticks_usec() - started < budget_ms * 1000.0):
		var key: String = queue.pop_front()
		if plan.has(key) and not cells.has(key): cells[key] = _build(key, plan[key])

func complete(eye: Vector3) -> void:
	focus = Vector3.INF
	update(eye, 0.0)

func _plan(eye: Vector3) -> void:
	focus = eye
	plan.clear()
	for spec in [["n", NEAR, ranges[0]], ["s", SMALL, ranges[1]], ["f", FAR, ranges[2]]]:
		var size: float = spec[1]
		var reach: float = spec[2]
		for cz in range(floori((eye.z - reach) / size), floori((eye.z + reach) / size) + 1):
			for cx in range(floori((eye.x - reach) / size), floori((eye.x + reach) / size) + 1):
				var center := Vector2((cx + .5) * size, (cz + .5) * size)
				if center.distance_to(Vector2(eye.x, eye.z)) > reach + size * .5: continue
				# Cells wholly inside the clearing keep its hand-placed flora only.
				if center.length() + size * .71 < HUB: continue
				plan["%s:%d:%d" % [spec[0], cx, cz]] = [spec[0], Vector2(cx * size, cz * size), size]
	for key in cells.keys():
		if not plan.has(key):
			(cells[key] as Node).queue_free()
			cells.erase(key)
	queue.clear()
	for key in plan:
		if not cells.has(key): queue.append(key)
	var at := Vector2(eye.x, eye.z)
	queue.sort_custom(func(a: String, b: String) -> bool:
		return (plan[a][1] + Vector2.ONE * float(plan[a][2]) * .5).distance_squared_to(at) < (plan[b][1] + Vector2.ONE * float(plan[b][2]) * .5).distance_squared_to(at))

func _local_zones(origin: Vector2, size: float) -> Array:
	var near: Array = []
	var box := Rect2(origin, Vector2(size, size)).grow(15.0)
	for zone in zones:
		if box.has_point(zone[0]): near.append(zone)
	return near

## Ground rules for one kind at (x, z): returns the height, or NAN where it may not grow.
func _ground_for(entry: Dictionary, kind: String, x: float, z: float, steep: float) -> float:
	if territorial and field.region_at(x, z) != region: return NAN
	var y: float = field.height(x, z)
	var mode: String = entry.get("water", "land")
	if field.has_water():
		var level: float = field.water_level
		if field.water_kind == "lava":
			if y < level + .6 or mode != "land": return NAN
		elif mode == "land" and y < level + .25: return NAN
		elif mode == "shore" and (y < level - .35 or y > level + .95): return NAN
		elif mode == "under" and (y > level - .25 or y < level - 2.6): return NAN
	elif mode != "land": return NAN
	if steep < 1.0:
		var slope := Vector2(field.height(x + 1.0, z) - y, field.height(x, z + 1.0) - y).length()
		if slope > steep: return NAN
	if y > tree_line + forest.get_noise_2d(z, x) * 40.0 and (kind in TREES or kind == "shrub"): return NAN
	if y > tree_line + 80.0: return NAN
	return y

func _build(key: String, spec: Array) -> Node3D:
	var tag: String = spec[0]
	var origin: Vector2 = spec[1]
	var size: float = spec[2]
	var cell := Node3D.new()
	cell.name = key.replace(":", "_")
	add_child(cell)
	if tag == "f":
		_build_far(cell, origin, size)
		return cell
	var random := RandomNumberGenerator.new()
	random.seed = hash(Vector3i(seed_base, int(origin.x), int(origin.y)) * (2 if tag == "s" else 1))
	var near_zones := _local_zones(origin, size)
	var body: StaticBody3D = null
	for e in range(kit.size()):
		var item: Dictionary = kit[e]
		if bool(item.small) != (tag == "s"): continue
		var kind: String = item.kind
		var entry: Dictionary = item.entry
		var tree: bool = kind in TREES
		var expected: float = float(item.density) * size * size * (2.0 if tree or kind == "shrub" else 1.0) * (density if item.small else density_factor)
		var tries := int(expected) + (1 if random.randf() < expected - floorf(expected) else 0)
		var placed: Array = []
		for t in range(tries):
			var x := origin.x + random.randf() * size
			var z := origin.y + random.randf() * size
			var roll := random.randf()
			if Vector2(x, z).length() < HUB: continue
			# Trees gather in the woods; grass and flowers prefer the meadows between them.
			var w := woods(x, z)
			if tree and roll > w: continue
			if not tree and not item.small and kind == "shrub" and roll > .35 + w * .65: continue
			if item.small and kind in ["grass", "flower"] and roll < w * .55: continue
			var clear := true
			for zone in near_zones:
				if Vector2(x, z).distance_to(zone[0]) < float(zone[2] if item.small else zone[1]): clear = false
			if not clear: continue
			var y := _ground_for(entry, kind, x, z, .55 if tree else (.9 if kind in ["boulder", "pebble", "log"] else (.75 if item.small else 1.0)))
			if is_nan(y): continue
			var scale := random.randf_range(.75, 1.3)
			if kind == "boulder": scale = random.randf_range(1.2, 2.8)
			elif kind == "pebble": scale = random.randf_range(.18, .55)
			elif tree: scale *= lerpf(.85, 1.25, w)
			var basis := Basis(Vector3.UP, random.randf() * TAU)
			if kind in ["pebble", "boulder", "log"]: basis = basis * Basis(Vector3(random.randf_range(-1, 1), 0, random.randf_range(-1, 1)).normalized(), random.randf_range(-.25, .25))
			elif not item.solid: basis = basis * Basis(Vector3.RIGHT, random.randf_range(-.08, .08))
			var squash := Vector3(1, .7, .85) if kind in ["pebble", "boulder"] else Vector3.ONE
			placed.append([Transform3D(basis.scaled(squash * scale), Vector3(x - origin.x, y - (.12 if kind == "boulder" else .04), z - origin.y)), random.randi() % (item.meshes as Array).size(), random.randf()])
		if placed.is_empty(): continue
		instances += placed.size()
		for v in range((item.meshes as Array).size()):
			var list := placed.filter(func(p: Array) -> bool: return p[1] == v)
			if list.is_empty(): continue
			var multimesh := MultiMesh.new()
			multimesh.transform_format = MultiMesh.TRANSFORM_3D
			multimesh.use_custom_data = true
			multimesh.use_colors = true
			multimesh.mesh = item.meshes[v]
			multimesh.instance_count = list.size()
			for i in range(list.size()):
				multimesh.set_instance_transform(i, list[i][0])
				var jitter: float = list[i][2]
				multimesh.set_instance_color(i, Color.WHITE)
				multimesh.set_instance_custom_data(i, Color(.5 + (jitter - .5) * .14, .5 + (jitter - .5) * .1, .5 - (jitter - .5) * .08, jitter))
			var node := MultiMeshInstance3D.new()
			node.multimesh = multimesh
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if item.small else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			var reach: Array = game.worldscale.rangesMetres.get(kind, [0.0, 0.0, 0.0])
			node.visibility_range_end = float(reach[clampi(game.quality, 0, 2)]) if item.small else 0.0
			cell.add_child(node)
		if item.solid and colliders.has(kind):
			if body == null:
				body = StaticBody3D.new()
				body.collision_layer = BiomeFlora.FLORA_LAYER
				body.collision_mask = 0
				cell.add_child(body)
			var dims: Array = colliders[kind]
			for p in placed:
				var t: Transform3D = p[0]
				var shape := CylinderShape3D.new()
				shape.radius = float(dims[0]) * t.basis.get_scale().x
				shape.height = float(dims[1]) * t.basis.get_scale().x
				var collider := CollisionShape3D.new()
				collider.shape = shape
				collider.position = t.origin + Vector3.UP * shape.height * .5
				body.add_child(collider)
	cell.position = Vector3(origin.x, 0, origin.y)
	return cell

# ---------------------------------------------------------------- far forest

## Simple silhouettes for the kit's tree kinds, coloured like their leaves.
func _far_kinds(accent: Color) -> void:
	var weights := {}
	for item in kit:
		if item.kind in TREES: weights[item.kind] = float(weights.get(item.kind, 0.0)) + float(item.density)
	for kind in weights:
		var entry: Dictionary = {}
		for item in kit:
			if item.kind == kind: entry = item.entry
		var colors: Array = entry.get("colors", [Color("#3d5a2e")])
		var leaf: Color = colors[1] if colors.size() > 1 else colors[0]
		var bark: Color = colors[0]
		var glow := 0.0
		if kind in ["crystal", "spike"]:
			leaf = entry.get("glow", colors[0]) if entry.get("glow") is Color else colors[0]
			glow = 1.0
		far_kinds.append({"kind": kind, "mesh": null, "weight": float(weights[kind]),
			"leaf": leaf, "bark": bark, "glow": glow, "snow": entry.get("snow", false)})
	if far_kinds.any(func(k: Dictionary) -> bool: return k.kind in ["crystal", "spike"]):
		far_material.set_shader_parameter("glow", accent * .6)

## Switch the meshes of resident cells too, without reseeding or regrowing the forest.
func _forest_quality(detailed: bool) -> void:
	var replacements := {}
	for tree in far_kinds:
		var card: bool = detailed and tree.kind in FOREST_SLOT
		var previous: Mesh = tree.mesh
		if previous == null or card != (previous is QuadMesh):
			tree.mesh = _tree_card(tree) if card else _silhouette(tree.kind, tree.bark, tree.leaf, tree.glow)
			if previous != null: replacements[previous] = tree.mesh
		if card:
			tree.mesh.material.set_shader_parameter("fade_start", ranges[0] - 30.0)
	if replacements.is_empty(): return
	for key in cells:
		if not key.begins_with("f:"): continue
		for node in cells[key].get_children():
			var batch: MultiMesh = node.multimesh
			if replacements.has(batch.mesh): batch.mesh = replacements[batch.mesh]

func _tree_card(tree: Dictionary) -> QuadMesh:
	var material := ShaderMaterial.new()
	material.shader = TreelineShader
	material.set_shader_parameter("silhouettes", load("res://landscape/treeline.png"))
	material.set_shader_parameter("crown", tree.leaf)
	material.set_shader_parameter("wood", tree.bark)
	material.set_shader_parameter("frost", .85 if tree.snow else 0.0)
	material.set_shader_parameter("slot", float(FOREST_SLOT[tree.kind]))
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * 10.5
	mesh.center_offset = Vector3.UP * 5.25
	mesh.material = material
	return mesh

func _silhouette(kind: String, bark: Color, leaf: Color, glow: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := func(y: float, radius: float, color: Color, sides: int) -> Array:
		var points: Array = []
		for k in range(sides):
			var a := TAU * k / sides
			points.append([Vector3(cos(a) * radius, y, sin(a) * radius), color])
		return points
	var band := func(lower: Array, upper: Array) -> void:
		for k in range(lower.size()):
			var a: Array = lower[k]
			var b: Array = lower[(k + 1) % lower.size()]
			var c: Array = upper[k]
			var d: Array = upper[(k + 1) % upper.size()]
			for v in [a, c, b, b, c, d]:
				st.set_color(Color(v[1], glow))
				st.add_vertex(v[0])
	var tip := func(lower: Array, top: Vector3, color: Color) -> void:
		for k in range(lower.size()):
			var a: Array = lower[k]
			var b: Array = lower[(k + 1) % lower.size()]
			for v in [[a[0], a[1]], [top, color], [b[0], b[1]]]:
				st.set_color(Color(v[1], glow))
				st.add_vertex(v[0])
	match kind:
		"conifer":
			band.call(ring.call(0.0, .3, bark, 5), ring.call(1.6, .25, bark, 5))
			tip.call(ring.call(1.4, 2.4, leaf.darkened(.25), 7), Vector3(0, 6.0, 0), leaf)
			tip.call(ring.call(4.4, 1.6, leaf.darkened(.1), 7), Vector3(0, 9.5, 0), leaf.lightened(.08))
		"broadleaf", "palm":
			var trunk := 3.2 if kind == "broadleaf" else 5.5
			band.call(ring.call(0.0, .35, bark, 5), ring.call(trunk, .25, bark, 5))
			var low: Array = ring.call(trunk - .4, 1.6, leaf.darkened(.25), 7)
			var mid: Array = ring.call(trunk + 1.6, 3.0 if kind == "broadleaf" else 2.6, leaf.darkened(.05), 7)
			band.call(low, mid)
			tip.call(mid, Vector3(0, trunk + (4.2 if kind == "broadleaf" else 2.6), 0), leaf.lightened(.1))
			tip.call(low, Vector3(0, trunk - 1.0, 0), leaf.darkened(.35))
		_:
			var height := 5.0 if kind == "dead" else 3.5
			band.call(ring.call(0.0, .5, bark.darkened(.2), 5), ring.call(height * .7, .3, leaf, 5))
			tip.call(ring.call(height * .7, .3, leaf, 5), Vector3(0, height, 0), leaf.lightened(.15))
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, far_material)
	return mesh

func _build_far(cell: Node3D, origin: Vector2, size: float) -> void:
	if far_kinds.is_empty(): return
	var random := RandomNumberGenerator.new()
	random.seed = hash(Vector3i(seed_base + 7, int(origin.x), int(origin.y)))
	var total := 0.0
	for k in far_kinds: total += float(k.weight)
	var spacing := 9.0 if region == "verdant" else 11.0
	var steps := int(size / spacing)
	var lists: Array = []
	for k in far_kinds: lists.append([])
	for j in range(steps):
		for i in range(steps):
			var x := origin.x + (i + random.randf()) * spacing
			var z := origin.y + (j + random.randf()) * spacing
			var pick := random.randf() * total
			var roll := random.randf()
			if Vector2(x, z).length() < HUB or roll > woods(x, z) * 1.15 - .1: continue
			var kind_index := 0
			while kind_index < far_kinds.size() - 1 and pick > float(far_kinds[kind_index].weight):
				pick -= float(far_kinds[kind_index].weight)
				kind_index += 1
			var y := _ground_for({}, far_kinds[kind_index].kind, x, z, .6)
			if is_nan(y): continue
			var scale := random.randf_range(1.0, 1.6)
			lists[kind_index].append([Transform3D(Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3(scale, scale * random.randf_range(.9, 1.15), scale)), Vector3(x - origin.x, y - .2, z - origin.y)), random.randf()])
	for k in range(far_kinds.size()):
		var list: Array = lists[k]
		if list.is_empty(): continue
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_custom_data = true
		multimesh.mesh = far_kinds[k].mesh
		multimesh.instance_count = list.size()
		for i in range(list.size()):
			multimesh.set_instance_transform(i, list[i][0])
			multimesh.set_instance_custom_data(i, Color(list[i][1], 0, 0, 0))
		var node := MultiMeshInstance3D.new()
		node.multimesh = multimesh
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cell.add_child(node)
		instances += list.size()
	cell.position = Vector3(origin.x, 0, origin.y)

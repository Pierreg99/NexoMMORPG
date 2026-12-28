extends Node3D
## Streams a region's heightfield (terrain_field.gd) as a quadtree of 16 x 16-cell patches around the
## camera. Patches are 40 m (2.5 m cells, one per field sample) near the camera and double in size with
## distance, out to the 10 km horizon. Each patch hangs a skirt below its edges so neighbours of different
## detail never show a crack. A new plan is made whenever the camera moves a few metres. Missing patches
## are built within a per-frame time budget, and retired ones go once the new set is complete.
## Collision uses HeightMapShape3D windows on the 2.5 m grid. A fixed window covers the Nexus clearing and
## a moving window follows the traveler.
## Vertex colour carries the field masks to terrain.gdshader (R flow, G sediment, A valley occlusion).
## On the continent (TerrainField.Continent) every patch wears the ground of the territory it lies in;
## where a patch crosses a territory edge, B carries the neighbour's share for the shader's second palette.

const TerrainField = preload("res://scripts/terrain_field.gd")
const CELLS := 16
const MIN_SIZE := 40.0
const ROOT_SIZE := 10240.0
const HUB_SAMPLES := 161
const NEAR_SAMPLES := 81

var field: TerrainField.Field
var material: Material
var detail := 2.0
var full_grid_limit := 320.0
var horizon := 8000.0
var patches := {}
var wanted := {}
var queue: Array = []
var focus := Vector3.INF
var body: StaticBody3D
var near_shape: CollisionShape3D
var near_center := Vector2.INF
var built := 0
## (home region, other region or "") -> Material: the territory palettes of the continent.
var palette := Callable()

func setup(source: TerrainField.Field, surface: Material, quality: int) -> void:
	field = source
	material = surface
	name = "TerrainStream"
	set_quality(quality)
	body = StaticBody3D.new()
	body.name = "TerrainBody"
	add_child(body)
	_window(Vector2.ZERO, HUB_SAMPLES)
	near_shape = _window(Vector2.ZERO, NEAR_SAMPLES)

## Cinematic keeps fine patches farther out than Balanced or Performance.
func set_quality(quality: int) -> void:
	detail = [1.1, 1.4, 1.9, 2.2][clampi(quality, 0, 3)]
	# A finer outline for distant ridges on PC. Both Android tiers keep their grid.
	full_grid_limit = 1600.0 if quality >= 3 else (1280.0 if quality == 2 else 320.0)
	horizon = [2600.0, 5000.0, 8000.0][clampi(quality, 0, 2)]
	focus = Vector3.INF

## Plans around `eye`, builds missing patches within `budget_ms` and keeps collision under `walker`.
func update(eye: Vector3, walker: Vector3, budget_ms: float) -> void:
	if field == null: return
	if focus == Vector3.INF or focus.distance_to(eye) > 6.0: _plan(eye)
	var started := Time.get_ticks_usec()
	while not queue.is_empty() and (budget_ms <= 0.0 or (Time.get_ticks_usec() - started) < budget_ms * 1000.0):
		var key: String = queue.pop_front()
		if wanted.has(key) and not patches.has(key): patches[key] = _patch(wanted[key][0], wanted[key][1], wanted[key][2])
	if queue.is_empty():
		for key in patches.keys():
			if not wanted.has(key):
				(patches[key] as Node).queue_free()
				patches.erase(key)
	var cell := field.inner_cell
	var at := Vector2(snappedf(walker.x, cell), snappedf(walker.z, cell))
	if near_center.distance_to(at) > 40.0: _move_window(at)

## Builds everything the plan wants at once (region load, captures, tests).
func complete(eye: Vector3, walker: Vector3) -> void:
	focus = Vector3.INF
	update(eye, walker, 0.0)
	update(eye, walker, 0.0)

func _plan(eye: Vector3) -> void:
	focus = eye
	wanted.clear()
	_visit(Vector2(-ROOT_SIZE * .5, -ROOT_SIZE * .5), ROOT_SIZE, eye)
	queue.clear()
	for key in wanted:
		if not patches.has(key): queue.append(key)
	var distance := func(key: String) -> float:
		var entry: Array = wanted[key]
		var center: Vector2 = entry[0] + Vector2.ONE * float(entry[1]) * .5
		return center.distance_squared_to(Vector2(eye.x, eye.z))
	queue.sort_custom(func(a: String, b: String) -> bool: return distance.call(a) < distance.call(b))

func _visit(origin: Vector2, size: float, eye: Vector3) -> void:
	var half := size * .5
	var center := origin + Vector2(half, half)
	var dx := maxf(absf(eye.x - center.x) - half, 0.0)
	var dz := maxf(absf(eye.z - center.y) - half, 0.0)
	var dy := maxf(absf(eye.y - field.height(center.x, center.y)) - size * .25, 0.0)
	var distance := sqrt(dx * dx + dz * dz + dy * dy)
	if distance > horizon: return
	if size > MIN_SIZE and distance < size * detail:
		for k in range(4): _visit(origin + Vector2((k % 2) * half, (k / 2) * half), half, eye)
	else:
		# Include resolution so switching detail replaces only the affected meshes.
		var cells := CELLS if size <= full_grid_limit else CELLS / 2
		wanted["%d:%d:%d:%d" % [int(origin.x), int(origin.y), int(size), cells]] = [origin, size, cells]

func _patch(origin: Vector2, size: float, cells: int) -> MeshInstance3D:
	var step := size / cells
	var n := cells + 1
	# Heights with a one-sample border for normals.
	var heights := PackedFloat32Array()
	heights.resize((n + 2) * (n + 2))
	for j in range(-1, n + 1):
		for i in range(-1, n + 1):
			heights[(j + 1) * (n + 2) + i + 1] = field.height(origin.x + i * step, origin.y + j * step)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	vertices.resize(n * n)
	normals.resize(n * n)
	colors.resize(n * n)
	# The territory: its own ground, and where the patch meets another territory that one's share.
	var home := ""
	var other := ""
	var shares: Array = []
	var continent := field as TerrainField.Continent
	if continent != null and palette.is_valid():
		home = continent.region_at(origin.x + size * .5, origin.y + size * .5)
		if not continent.single(origin, size):
			var totals := {}
			shares.resize(n * n)
			for j in range(n):
				for i in range(n):
					var share: Dictionary = continent.weights(origin.x + i * step, origin.y + j * step)
					var foreign := 0.0
					for region in share:
						if region == home: continue
						foreign += float(share[region])
						totals[region] = float(totals.get(region, 0.0)) + float(share[region])
					shares[j * n + i] = foreign
			var most := 0.0
			for region in totals:
				if float(totals[region]) > most:
					most = float(totals[region])
					other = str(region)
			if other.is_empty(): shares.clear()
	for j in range(n):
		for i in range(n):
			var k := (j + 1) * (n + 2) + i + 1
			var index := j * n + i
			vertices[index] = Vector3(i * step, heights[k], j * step)
			normals[index] = Vector3(heights[k - 1] - heights[k + 1], 2.0 * step, heights[k - n - 2] - heights[k + n + 2]).normalized()
			var mask := field.masks(origin.x + i * step, origin.y + j * step)
			# Reuse the normal's four samples. Concave ground receives less sky light.
			var rise := heights[k - 1] + heights[k + 1] + heights[k - n - 2] + heights[k + n + 2] - 4.0 * heights[k]
			var openness := 1.0 - clampf(rise / step * .44, 0.0, .54)
			colors[index] = Color(mask.x, mask.y, float(shares[index]) if not shares.is_empty() else 0.0, openness)
	for j in range(cells):
		for i in range(cells):
			var a := j * n + i
			indices.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	# Skirt: a strip hanging below each edge, facing outward, so a coarser neighbour never shows a crack.
	var drop := step * 1.5 + 2.0
	var edges := [[], [], [], []]
	for t in range(n):
		edges[0].append(t)
		edges[1].append((n - 1) * n + t)
		edges[2].append(t * n)
		edges[3].append(t * n + n - 1)
	for e in range(4):
		var edge: Array = edges[e]
		var first := vertices.size()
		for index in edge:
			vertices.append(vertices[index] - Vector3(0, drop, 0))
			normals.append(normals[index])
			colors.append(colors[index])
		# -Z and +X edges wind one way, +Z and -X the other (Godot front faces are clockwise).
		var outward_a := e == 0 or e == 3
		for t in range(n - 1):
			var a: int = edge[t]
			var b: int = edge[t + 1]
			if outward_a: indices.append_array([a, first + t, b, b, first + t, first + t + 1])
			else: indices.append_array([a, b, first + t, b, first + t + 1, first + t])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = palette.call(home, other) if not home.is_empty() else material
	node.position = Vector3(origin.x, 0, origin.y)
	if not home.is_empty(): node.set_meta("territory", home)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if size <= 160.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.set_meta("triangles", indices.size() / 3)
	built += 1
	return node

func _window(center: Vector2, samples: int) -> CollisionShape3D:
	var shape := CollisionShape3D.new()
	shape.shape = HeightMapShape3D.new()
	shape.scale = Vector3(field.inner_cell, 1.0, field.inner_cell)
	body.add_child(shape)
	_fill(shape, center, samples)
	return shape

func _move_window(center: Vector2) -> void:
	near_center = center
	_fill(near_shape, center, NEAR_SAMPLES)

func _fill(shape: CollisionShape3D, center: Vector2, samples: int) -> void:
	var map := HeightMapShape3D.new()
	map.map_width = samples
	map.map_depth = samples
	var data := PackedFloat32Array()
	data.resize(samples * samples)
	var half := (samples - 1) / 2
	for j in range(samples):
		for i in range(samples):
			data[j * samples + i] = field.height(center.x + (i - half) * field.inner_cell, center.y + (j - half) * field.inner_cell)
	map.map_data = data
	shape.shape = map
	shape.position = Vector3(center.x, 0, center.y)

func triangles() -> int:
	var total := 0
	for key in patches: total += int((patches[key] as Node).get_meta("triangles", 0))
	return total

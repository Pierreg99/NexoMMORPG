extends RefCounted
## Nexus Outpost: a hyper-futuristic landmark per region on a flat site in the wider world. A
## tapered hexagonal spire with glowing seams, a rotating crown and beacon, four light pylons with
## floating rings and energy beams, holo billboards, a hex plaza and a landing pad for hover cars.
## Visible across the region for orientation; tower and pylons are solid.

const Architecture = preload("res://scripts/architecture.gd")
const OW = preload("res://scripts/open_world_rules.gd")
const Rules = preload("res://scripts/world_rules.gd")
const BillboardShader = preload("res://shaders/holo_billboard.gdshader")
const SPIRE_HEIGHT := 22.0
const PAD_OFFSET := Vector2(-sin(.3), -cos(.3)) * 13.0

## Deterministic flat site away from the camp, objectives and points of interest; null if none fits.
static func site(biome: int, world_index: int, pois: Array, homes: Array, boxes: Array, radius: float) -> Variant:
	var random := RandomNumberGenerator.new()
	random.seed = 7300 + world_index * 53
	var near := 14.0 if radius >= 40 else 11.0
	var far := minf(radius - 10.0, 48.0)
	if far <= near: return null
	for attempt in range(500):
		var r := random.randf_range(near, far)
		var a := random.randf() * TAU
		var p := Vector2(cos(a) * r, sin(a) * r)
		if p.distance_to(OW.CAMP) < 16 or p.distance_to(OW.PORTAL) < 14: continue
		var blocked := false
		for anchor in OW.ANCHORS: blocked = blocked or p.distance_to(anchor) < 14
		for home in homes: blocked = blocked or p.distance_to(home) < 10
		for poi in pois: blocked = blocked or p.distance_to(poi.at) < (20.0 if poi.kind == "camp" else 13.0)
		for box in boxes: blocked = blocked or box.grow(8).has_point(p)
		if blocked or not _flat(biome, p): continue
		return p
	return null

static func _flat(biome: int, p: Vector2) -> bool:
	var low := INF
	var high := -INF
	for k in range(13):
		var q := p if k == 0 else p + Vector2.from_angle(k * TAU / 12) * 8.5
		if not OW.walkable(biome, q.x, q.y) or OW.in_lava(biome, q.x, q.y): return false
		var h := Rules.height(biome, q.x, q.y)
		if biome in [3, 5] and h < -.6: return false
		low = minf(low, h)
		high = maxf(high, h)
	return high - low < 1.1

static func _prism(sides: int, bottom: float, top: float, height: float) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var low: Array = []
	var high: Array = []
	for i in range(sides):
		var a := PI / sides + i * TAU / sides
		low.append(Vector3(cos(a) * bottom, 0, sin(a) * bottom))
		high.append(Vector3(cos(a) * top, height, sin(a) * top))
	var center := Vector3(0, height * .5, 0)
	for i in range(sides):
		var j := (i + 1) % sides
		Architecture.face(surface, [low[i], low[j], high[j], high[i]], center)
	Architecture.face(surface, high.duplicate(), center)
	Architecture.face(surface, low.duplicate(), center)
	surface.generate_tangents()
	return surface.commit()

static func build(game: Node3D, at: Vector2) -> Node3D:
	var biome := int(game.worlds[game.selected_world].biome)
	var accent := Color(game.worlds[game.selected_world].accent)
	var base_y := -INF
	for k in range(13):
		var q := at if k == 0 else at + Vector2.from_angle(k * TAU / 12) * 8.5
		base_y = maxf(base_y, Rules.height(biome, q.x, q.y))
	var root := Node3D.new()
	root.name = "NexusOutpost"
	game.world_root.add_child(root)
	root.position = Vector3(at.x, base_y, at.y)
	var hull: StandardMaterial3D = game._texture_material("metal_plate")
	hull.metallic = .75
	hull.albedo_color = Color("#aab8c4")
	var dark: StandardMaterial3D = game._material(Color("#121a24"))
	dark.metallic = .6
	dark.roughness = .35
	var glow: Material = game._energy_material(accent)
	var white: Material = game._energy_material(Color("#e8fbff"))
	# Hex plaza with an energy rim, sunk slightly so sloped edges stay grounded.
	game._mesh(root, Architecture.deck(), Vector3(0, -.02, 0), Vector3(2.55, 1.6, 2.55), dark)
	var rim := TorusMesh.new()
	rim.inner_radius = 8.85
	rim.outer_radius = 9.05
	rim.rings = 72
	rim.ring_segments = 4
	game._mesh(root, rim, Vector3(0, .1, 0), Vector3.ONE, glow)
	# The spire: six stacked tapered segments with glowing seams, a rotating crown and a beacon.
	var segments := 6
	var radius := 2.3
	var y := .12
	for i in range(segments):
		var height := SPIRE_HEIGHT / segments - .25
		var top := radius * .84
		game._mesh(root, _prism(6, radius, top, height), Vector3(0, y, 0), Vector3.ONE, hull if i % 2 == 0 else dark)
		var seam := _prism(6, top * 1.04, top * 1.04, .14)
		game._mesh(root, seam, Vector3(0, y + height, 0), Vector3.ONE, glow)
		y += height + .25
		radius = top
	# Vertical light channels on alternate faces.
	for k in range(3):
		var a := PI / 6 + k * TAU / 3 + TAU / 12
		var strip: MeshInstance3D = game._box(root, Vector3(cos(a) * 1.55, SPIRE_HEIGHT * .45, sin(a) * 1.55), Vector3(.08, SPIRE_HEIGHT * .8, .08), white)
		strip.rotation.z = (sin(a)) * .05
		strip.rotation.x = -(cos(a)) * .05
	var crown := Node3D.new()
	root.add_child(crown)
	crown.position = Vector3(0, y + 1.2, 0)
	for k in range(2):
		var ring := TorusMesh.new()
		ring.inner_radius = 2.0 + k * .9
		ring.outer_radius = 2.18 + k * .9
		ring.rings = 48
		ring.ring_segments = 6
		var band: MeshInstance3D = game._mesh(crown, ring, Vector3.ZERO, Vector3.ONE, glow if k == 0 else white)
		band.rotation = Vector3(.35 * (k * 2 - 1), 0, .2)
	game._animate(crown, .25)
	var beacon := SphereMesh.new()
	beacon.radius = .55
	beacon.height = 1.1
	game._mesh(root, beacon, Vector3(0, y + 1.2, 0), Vector3.ONE, white)
	if int(game.quality) > 0:
		var light := OmniLight3D.new()
		light.light_color = accent
		light.light_energy = 1.6
		light.omni_range = 18.0
		light.shadow_enabled = false
		light.position = Vector3(0, y + 1.2, 0)
		root.add_child(light)
	game._solid_box(root.position + Vector3(0, SPIRE_HEIGHT * .5, 0), Vector3(3.9, SPIRE_HEIGHT, 3.9))
	# Four pylons with floating rings, joined to the spire by energy beams.
	var pylon_mesh := Architecture.beveled_box(Vector3(.55, 8.0, .55), .06)
	for k in range(4):
		var a := PI / 4 + k * TAU / 4
		var foot := Vector3(cos(a) * 7.0, 0, sin(a) * 7.0)
		game._mesh(root, pylon_mesh, foot + Vector3(0, 4.0, 0), Vector3.ONE, dark)
		game._box(root, foot + Vector3(0, 4.0, 0) - foot.normalized() * .3, Vector3(.07, 7.2, .07), glow)
		var halo := Node3D.new()
		root.add_child(halo)
		halo.position = foot + Vector3(0, 8.6, 0)
		var ring := TorusMesh.new()
		ring.inner_radius = .62
		ring.outer_radius = .72
		ring.rings = 32
		ring.ring_segments = 6
		var loop: MeshInstance3D = game._mesh(halo, ring, Vector3.ZERO, Vector3.ONE, glow)
		loop.rotation.x = PI / 2
		game._animate(halo, .3 + k * .05)
		var beam := CylinderMesh.new()
		beam.top_radius = .05
		beam.bottom_radius = .05
		beam.height = 1.0
		beam.radial_segments = 6
		beam.rings = 1
		var start := foot + Vector3(0, 8.0, 0)
		var finish := Vector3(0, SPIRE_HEIGHT * .62, 0)
		var link: MeshInstance3D = game._mesh(root, beam, (start + finish) * .5, Vector3(1, start.distance_to(finish), 1), white)
		link.look_at_from_position(root.position + (start + finish) * .5, root.position + finish, Vector3.UP)
		link.rotate_object_local(Vector3.RIGHT, PI / 2)
		link.scale = Vector3(1, start.distance_to(finish), 1)
		game._solid_box(root.position + foot + Vector3(0, 4.0, 0), Vector3(.75, 8.0, .75))
	# Holo billboards facing outward between the pylons.
	for k in range(4):
		var a := k * TAU / 4
		var board := QuadMesh.new()
		board.size = Vector2(4.2, 2.3)
		var material := ShaderMaterial.new()
		material.shader = BillboardShader
		material.set_shader_parameter("tint", accent if k % 2 == 0 else Color("#9b7bff"))
		material.set_shader_parameter("motion", 0.0 if game.reduced_motion else 1.0)
		var panel: MeshInstance3D = game._mesh(root, board, Vector3(cos(a) * 8.2, 5.2, sin(a) * 8.2), Vector3.ONE, material)
		panel.rotation.y = -a + PI / 2
	# Landing pad for hover cars at the plaza edge.
	var pad_at := Vector3(PAD_OFFSET.x, .02, PAD_OFFSET.y)
	pad_at.y = Rules.height(biome, at.x + pad_at.x, at.y + pad_at.z) - base_y + .04
	game._mesh(root, Architecture.deck(), pad_at, Vector3(1.05, 1.0, 1.05), dark)
	var pad_ring := TorusMesh.new()
	pad_ring.inner_radius = 3.4
	pad_ring.outer_radius = 3.6
	pad_ring.rings = 48
	pad_ring.ring_segments = 4
	game._mesh(root, pad_ring, pad_at + Vector3(0, .1, 0), Vector3.ONE, glow)
	for k in range(3): game._box(root, pad_at + Vector3(0, .12, -1.0 + k * .9), Vector3(1.6, .02, .18), white)
	return root

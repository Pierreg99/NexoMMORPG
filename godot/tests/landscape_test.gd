extends SceneTree
## Asset and profile contracts only. Actual rendered frames use landscape_profiles.gd.
const Flora = preload("res://scripts/biome_flora.gd")
const CROWNS := {"conifer": [84, 144], "broadleaf": [280, 820]}
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failures += 1

func _run() -> void:
	var game := load("res://main.tscn").instantiate() as Node3D
	game.test_mode = true
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	_check(game.selected_world == 0, "Auralis fixture")
	_check(Flora.grass(17, Color.BLACK, Color.WHITE).get_faces().size() == 66 * 3, "Grass triangle cap")
	var meshes := {}
	var hashes := {}
	var grass_mesh: ArrayMesh
	var forest_batch: MultiMesh
	var wild = game.wild_flora
	game.display.use_profile(0)
	game._apply_quality()
	wild.complete(Vector3.ZERO)
	for cell in wild.cells:
		if cell.begins_with("f:") and wild.cells[cell].get_child_count():
			forest_batch = wild.cells[cell].get_child(0).multimesh
			break
	_check(forest_batch != null, "Resident forest cell")
	var positions: Array = game.flora.positions.duplicate(true)
	var border: ShaderMaterial = game._territory_material("verdant", "auralis")
	for item in game.flora.kit:
		if item.kind in CROWNS: meshes[item.kind] = item.meshes[0]
		if item.kind == "grass": grass_mesh = item.meshes[0]
	_check(meshes.size() == 2, "Both tree kinds in the clearing")
	for profile in [0, 2, 4, 1, 3, 0]:
		game.display.use_profile(profile)
		game.reduced_motion = profile % 2 == 0
		game._apply_quality()
		var detailed: bool = profile >= 2
		_check(grass_mesh.get_faces().size() == (40 if detailed else 66) * 3, "Grass mesh budget")
		_check((forest_batch.mesh is QuadMesh) == detailed, "Resident forest batches follow detail")
		if detailed:
			var distant := forest_batch.mesh as QuadMesh
			_check(distant.material.get_shader_parameter("silhouettes") != null, "Baked tree atlas")
			_check(distant.material.get_shader_parameter("fade_start") == wild.ranges[0] - 30.0, "Tree transition follows range")
		_check(is_equal_approx(wild.density, game.worldscale.densityByProfile[game.quality]), "Wild density")
		for surface in [border, game.terrain_material]:
			_check(surface.get_shader_parameter("cliff") == detailed, "Rock projection follows profile")
			_check(surface.get_shader_parameter("meadow") == detailed, "Meadow follows detail across borders")
			_check((surface.get_shader_parameter("sward_color") != null) == detailed, "Release meadow scan on low")
		var sky: ShaderMaterial = game.env.environment.sky.sky_material
		_check((sky.get_shader_parameter("sky_map") != null) == detailed, "Only load daylight above low")
		var desktop: bool = game.quality == 2 and not game.Display.mobile()
		_check((game.contact_shade != null and game.contact_shade.visible) == desktop, "Contact pass restricted to high desktop detail")
		_check((game.flora.surfaces.bark.get_shader_parameter("bark_normal") != null) == detailed, "Bark relief follows detail")
		for surface in game.water_materials:
			var coastal: bool = detailed and not bool(surface.get_shader_parameter("lava"))
			var expected = game.ReflectiveShader if desktop else game.CoastalShader
			_check(surface.shader == (expected if coastal else game.WaterShader), "Only detailed water reads depth, only PC reads colour")
			_check((surface.get_shader_parameter("ripple_map") != null) == coastal, "Ripple map only on coastal shader")
			_check(surface.get_shader_parameter("motion_enabled") == not game.reduced_motion, "Freeze wave time")
			_check(surface.get_shader_parameter("territory_mask") != null, "Keep water mask when changing shaders")
		for kind in meshes:
			var mesh: ArrayMesh = meshes[kind]
			_check(mesh.get_surface_count() == 2, "One trunk and one shared crown surface")
			var crown: Array = mesh.surface_get_arrays(1)
			_check(crown[Mesh.ARRAY_VERTEX].size() == CROWNS[kind][int(detailed)] * 3, "Crown triangle budget")
			var key := str(kind) + str(detailed)
			var fingerprint := hash(crown[Mesh.ARRAY_VERTEX])
			_check(hashes.get(key, fingerprint) == fingerprint, "Stable crown geometry across profile changes")
			hashes[key] = fingerprint
			var mat := mesh.surface_get_material(1) as ShaderMaterial
			_check(mat.shader == Flora.BranchShader, "Existing shared tree updates in place")
			_check(mat.get_shader_parameter("motion_enabled") == not game.reduced_motion, "Freeze branches")
			_check(game.flora.cutouts[kind].get_shader_parameter("branch_map") != null, "Compressed canopy on every profile")
		_check((game.flora.cutouts.grass.get_shader_parameter("branch_map") != null) == detailed, "Opaque grass on low")
		_check(game.flora.positions == positions, "Keep all vegetation transforms")
	_check(game._switch_world(2), "Emberforge fixture")
	game.display.use_profile(3)
	game._apply_quality()
	_check(not game.env.environment.sky.sky_material.get_shader_parameter("daylight"), "Keep the volcanic sky")
	_check(game.water_materials.any(func(m: ShaderMaterial) -> bool:
		return m.get_shader_parameter("lava") and m.shader == game.WaterShader), "Do not replace lava with coastal water")
	game.queue_free()
	await process_frame
	print("Landscape profile failures: ", failures)
	quit(1 if failures else 0)

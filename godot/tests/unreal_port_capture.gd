extends SceneTree
## Renders the OBJ meshes written by unreal/Tools/export_bosses.cpp (the Unreal port's portable C++ boss cores,
## posed and skinned there) with flat PBR colours close to the Unreal M_NexoCreature setup, for parity review.
## godot --path godot --script res://tests/unreal_port_capture.gd -- --obj-dir=<dir> --out-dir=<dir>

var obj_dir := ""
var out_dir := ""

const LOOK := {
	"hide": [Color("#2e1612"), 0.05, .55, 0.0], "horn": [Color("#c9bca0"), .1, .42, 0.0], "membrane": [Color("#5a1a12"), 0.0, .62, 0.0],
	"eye": [Color("#ff7a20"), 0.0, .2, 3.0], "armor": [Color("#2b2c33"), .9, .26, 0.0], "plain": [Color("#24252b"), .85, .38, 0.0],
	"gold": [Color("#c9a24e"), 1.0, .24, 0.0], "visor": [Color("#ff3a4a"), 0.0, .3, 3.0], "cape": [Color("#4a0d14"), 0.0, .8, 0.0],
	"blade": [Color("#b9c2cc"), .6, .25, 0.0]}

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--obj-dir="): obj_dir = arg.trim_prefix("--obj-dir=")
		if arg.begins_with("--out-dir="): out_dir = arg.trim_prefix("--out-dir=")
	_run.call_deferred()

func _load(path: String, guard: bool) -> Node3D:
	var root := Node3D.new()
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var groups := {}
	var current := ""
	for line in FileAccess.get_file_as_string(path).split("\n"):
		if line.begins_with("v "):
			var p := line.split(" ")
			verts.append(Vector3(float(p[1]), float(p[2]), float(p[3])))
		elif line.begins_with("vn "):
			var p := line.split(" ")
			normals.append(Vector3(float(p[1]), float(p[2]), float(p[3])))
		elif line.begins_with("g "):
			current = line.substr(2).strip_edges()
			if not groups.has(current): groups[current] = []
		elif line.begins_with("f "):
			var p := line.split(" ")
			for k in range(1, 4): (groups[current] as Array).append(int(p[k].split("//")[0]) - 1)
	for key in groups:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(groups[key])
		var mesh := ArrayMesh.new()
		if (groups[key] as Array).size() < 3: continue
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var look: Array = LOOK.get(key, [Color.GRAY, 0.0, .5, 0.0])
		var material := StandardMaterial3D.new()
		var color: Color = look[0]
		if guard and key == "armor": color = Color("#7d8691")
		if guard and key == "plain": color = Color("#6a7179")
		if guard and key == "visor": color = Color("#3cf0ff")
		if guard and key == "cape": color = Color("#0d3b44")
		material.albedo_color = color
		material.metallic = look[1]
		material.roughness = look[2]
		if float(look[3]) > 0.0:
			material.emission_enabled = true
			material.emission = color
			material.emission_energy_multiplier = look[3]
		if key in ["membrane", "cape"]: material.cull_mode = BaseMaterial3D.CULL_DISABLED
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = material
		root.add_child(node)
	return root

func _run() -> void:
	root.size = Vector2i(960, 720)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#1b2430")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#6f7f99")
	env.environment.ambient_light_energy = .7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-.75, .6, 0)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	world.add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation = Vector3(-.3, 3.6, 0)
	rim.light_energy = .7
	rim.light_color = Color("#9ec8ff")
	world.add_child(rim)
	var floor := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(400, 400)
	floor.mesh = plane
	var ground := StandardMaterial3D.new()
	ground.albedo_color = Color("#2c3326")
	floor.material_override = ground
	world.add_child(floor)
	var camera := Camera3D.new()
	world.add_child(camera)
	var shots := [["dragon-idle", Vector3(3.0, 1.7, 3.4), Vector3(0, 1.0, .4)], ["dragon-fly", Vector3(1.6, 3.4, 4.4), Vector3(0, 1.4, -.3)],
		["dragon-elder-attack", Vector3(2.8, 1.5, 3.4), Vector3(0, 1.3, .7)], ["warden-guard", Vector3(1.1, 1.8, 2.5), Vector3(0, 1.35, 0)],
		["warden-boss", Vector3(-1.0, 1.9, 2.5), Vector3(0, 1.4, 0)], ["warden-boss-attack", Vector3(2.4, 1.9, 2.0), Vector3(0, 1.6, 0)]]
	for shot in shots:
		var model := _load(obj_dir.path_join(str(shot[0]) + ".obj"), str(shot[0]) == "warden-guard")
		world.add_child(model)
		camera.position = shot[1]
		camera.look_at(shot[2])
		for frame in range(4): await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out_dir.path_join(str(shot[0]) + ".png"))
		model.queue_free()
		await process_frame
	print("PASS unreal port capture: %d frames" % shots.size())
	quit(0)

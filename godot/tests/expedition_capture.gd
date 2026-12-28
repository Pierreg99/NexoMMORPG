extends SceneTree
## Actual game cameras. Use a graphical display, --fixed-fps 60 and -- --out=/path.
## Optional --shots=chart,map,borealis,vespera,anchor-0,anchor-1,anchor-2,shore
const Chronicle = preload("res://scripts/chronicle.gd")
# Main site, camera distance, camera height, target height, bearing offset.
const SITES := {
	"borealis": ["Polarfunk 1", 21.0, 4.1, 8.8, .51],
	"ferrum": ["Schmelzwerk 1", 23.0, 5.5, 9.2, .46],
	"thalassa": ["Gezeitenturm", 31.0, 6.9, 12.0, -.52],
	"vespera": ["Große Sonnenuhr", 25.0, 3.3, 10.1, .41],
	"selene": ["Basis Selene", 24.0, 8.3, 5.2, -.28],
	"xeno-prime": ["Alienkapsel", 17.0, 4.0, 6.0, -.38],
}
var out := ProjectSettings.globalize_path("res://../build/expeditions")
var shots := PackedStringArray()
var game: Node3D
var failed := false

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
		if arg.begins_with("--shots="): shots = arg.trim_prefix("--shots=").split(",", false)
	if shots.is_empty():
		shots.append_array(["chart", "map", "shore", "anchor-0", "anchor-1", "anchor-2"])
		shots.append_array(SITES.keys())
	_run.call_deferred()

func _look(eye: Vector3, target: Vector3, fov: float) -> void:
	var dir := target - eye
	game.camera_rig.position = eye
	game.camera_rig.rotation = Vector3(0, atan2(-dir.x, -dir.z), 0)
	game.camera_pitch.rotation.x = atan2(dir.y, Vector2(dir.x, dir.z).length())
	game.camera_arm.collision_mask = 0
	game.camera_arm.spring_length = 0.0
	game.camera.fov = fov
	game.terrain_stream.complete(eye, game.player.position)
	game.wild_flora.complete(eye)

func _save(shot: String) -> void:
	for frame in range(4 if shot in ["chart", "map"] else 2): await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.is_empty() or image.save_png(out.path_join(shot + ".png")) != OK:
		failed = true
		push_error("Missing framebuffer for " + shot)
	print("Shot ", shot, "  ", game.camera.global_position, "  ", game.realm_sets.built)

func _run() -> void:
	if DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(out) != OK:
		push_error("Provide a GL display and writable output directory.")
		quit(1)
		return
	seed(50021)
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.reduced_motion = true
	await RenderingServer.frame_post_draw
	game.display.use_profile(3)
	var indices := {}
	for i in range(game.worlds.size()): indices[game.worlds[i].id] = i
	for shot in shots:
		var anchor := shot in ["anchor-0", "anchor-1", "anchor-2"]
		var era := int(shot.right(1)) if anchor else Chronicle.PRESENT
		var id := "borealis" if anchor else str({"chart": "borealis", "map": "selene", "shore": "tideglass"}.get(shot, shot))
		if not SITES.has(id) and id != "tideglass":
			push_error("Unknown view " + shot)
			failed = true
			continue
		# Stage a player arriving in the chosen era with its predecessors complete.
		if SITES.has(id): game.chronicle.stages[id] = era
		if not game._switch_world(indices[id], era):
			failed = true
			continue
		game.clock = 4.0
		game._process(0.0)
		game.ui.visible = shot in ["chart", "map"]
		game.visual.visible = false
		for actor in game.enemies + game.patrols: actor.label.visible = false
		if shot == "shore":
			var eye := Vector3(40, game._ground(40, -208) + 1.4, -208)
			_look(eye, eye + Vector3(-.25, -.18, -1), 55.0)
		elif anchor:
			var site: Node3D = game.chronicle.beacon
			var eye: Vector3 = site.to_global(Vector3(1.0, 1.8, -8.2))
			_look(eye, site.global_position + Vector3.UP * 2.85, 53.0)
		else:
			var view: Array = SITES[id]
			var site: Node3D = game.realm_sets.sites.get(view[0])
			if site == null:
				failed = true
				push_error("Landmark missing on " + id + ": " + str(game.realm_sets.built))
				continue
			var sky: ShaderMaterial = game.env.environment.sky.sky_material
			var bearing: Vector3 = sky.get_shader_parameter("body_b_dir" if id == "ferrum" else "body_a_dir")
			bearing.y = .0
			var eye := site.global_position - bearing.normalized().rotated(Vector3.UP, view[4]) * float(view[1])
			eye.y = maxf(game._ground(eye.x, eye.z) + 1.9, site.global_position.y + float(view[2]))
			_look(eye, site.global_position + Vector3.UP * float(view[3]), 62.0)
		if shot == "chart":
			game._toggle_menu()
			game.star_chart.opener.pressed.emit()
			game.star_chart.choose_era(Chronicle.FUTURE)
		if shot == "map":
			game.open_world.state().lore = 63
			game._toggle_map()
		await _save(shot)
		if game.menu_open: game._toggle_menu()
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed else 0)

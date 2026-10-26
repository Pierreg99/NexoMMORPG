extends SceneTree
## Actual X11/OpenGL frames of the large regions: for each region an aerial view over the Nexus clearing
## toward its highest summit, and a traveler's view from open country with the far horizon.
## godot --path godot --script res://tests/landscape_capture.gd -- --landscape-dir=<dir> [--regions=0,1,2]

var output := ""
var regions: Array = []
var rows: Array = []
var game: Node3D

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/landscapes")
	regions = range(12)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--landscape-dir="): output = arg.trim_prefix("--landscape-dir=")
		if arg.begins_with("--regions="):
			regions = []
			for part in arg.trim_prefix("--regions=").split(","): regions.append(int(part))
	_run.call_deferred()

func _shot(name: String) -> void:
	for frame in range(6): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if not image.is_empty():
		image.save_png(output.path_join(name + ".png"))
		rows.append(name)
		print("frame ", name)

## Puts the camera at `eye` looking at `target` and streams the terrain for that view.
func _view(eye: Vector3, target: Vector3, fov: float = 60.0) -> void:
	var to := target - eye
	var flat := Vector2(to.x, to.z)
	game.camera_rig.position = eye
	game.camera_rig.rotation = Vector3(0, atan2(-to.x, -to.z), 0)
	game.camera_pitch.rotation.x = atan2(to.y, flat.length())
	game.camera_arm.spring_length = 0.0
	game.camera.fov = fov
	game.terrain_stream.complete(eye, game.player.position)
	if game.wild_flora != null: game.wild_flora.complete(eye)

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	await process_frame
	game.quality = 2
	game._apply_quality()
	for id in ["hyper-dimension", "quantum-realms", "devil-haze-sky"]: game.progress[id] = {"anchors": 7, "claimed": true, "defeated": 7, "boss_defeated": false}
	for index in regions:
		if not game._switch_world(int(index)):
			push_error("region did not load: %d" % int(index))
			continue
		for frame in range(4): await physics_frame
		game.set_physics_process(false)
		game.ui.visible = false
		game.camera_arm.collision_mask = 0
		for target in game.enemies + game.patrols: target.label.visible = false
		var id := str(game.worlds[index].id)
		var peaks: Array = game.terrain_field.peaks if game.terrain_field != null else []
		var summit := Vector3(600, 200, -600)
		if not peaks.is_empty(): summit = Vector3(float(peaks[0][0]), float(peaks[0][2]), float(peaks[0][1]))
		# Aerial: 140 m above the clearing, looking out toward the highest summit.
		var hub := Vector3(0, game._ground(0, 0), 0)
		var flat_dir := Vector3(summit.x, 0, summit.z).normalized()
		_view(hub - flat_dir * 160.0 + Vector3(0, 150, 0), hub + flat_dir * 700.0 + Vector3(0, summit.y * .25, 0), 62.0)
		await _shot("%02d-%s-aerial" % [index, id])
		# Traveler: 2 m above open ground 320 m out, looking past the summit to the horizon.
		var side := flat_dir.rotated(Vector3.UP, .9)
		var walker := side * 320.0
		# Stand in a meadow, not inside the woods; in a region of unbroken forest, look over the treetops.
		var eye_height := 2.2
		if game.wild_flora != null:
			eye_height = 28.0
			for attempt in range(40):
				var turn := side.rotated(Vector3.UP, (attempt % 8 - 3.5) * .12) * (260.0 + (attempt / 8) * 60.0)
				if game.wild_flora.woods(turn.x, turn.z) < .15:
					walker = turn
					eye_height = 2.2
					break
		walker.y = game._ground(walker.x, walker.z)
		game.player.position = walker + Vector3(0, .2, 0)
		game.visual.visible = false
		var look_at := walker + (summit - walker).normalized() * 400.0
		look_at.y = walker.y + 25.0
		_view(walker + Vector3(0, eye_height, 0), look_at, 66.0)
		await _shot("%02d-%s-ground" % [index, id])
		game.visual.visible = true
		game.set_physics_process(true)
	print("PASS landscape capture: %d frames -> %s" % [rows.size(), output])
	quit(0)

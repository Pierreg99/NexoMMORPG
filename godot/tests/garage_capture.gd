extends SceneTree
## Actual X11/OpenGL frames of every hover vehicle and aircraft in the catalog, parked in rows on a
## meadow. godot --path godot --script res://tests/garage_capture.gd -- --garage-dir=<dir>

var output := ""
var game: Node3D
var rows: Array = []

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/garage")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--garage-dir="): output = arg.trim_prefix("--garage-dir=")
	_run.call_deferred()

func _shot(name: String) -> void:
	for frame in range(5): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if not image.is_empty():
		image.save_png(output.path_join(name + ".png"))
		rows.append(name)
		print("frame ", name)

func _view(eye: Vector3, target: Vector3, fov: float = 50.0) -> void:
	var to := target - eye
	game.camera_rig.position = eye
	game.camera_rig.rotation = Vector3(0, atan2(-to.x, -to.z), 0)
	game.camera_pitch.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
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
	game._switch_world(6)
	for frame in range(4): await physics_frame
	game.set_physics_process(false)
	game.ui.visible = false
	game.camera_arm.collision_mask = 0
	for patrol in game.patrols: (patrol.body as Node3D).position += Vector3(0, -60, 0)
	var base := Vector2(60.0, 40.0)
	var holder := Node3D.new()
	game.world_root.add_child(holder)
	# Hover vehicles in two rows of five.
	var cars: Array = game.vehicles.catalog
	for i in range(cars.size()):
		var data: Dictionary = cars[i]
		var built: Dictionary = game.vehicles.CarMesh.build(str(data.id), data, 2, false)
		var at := base + Vector2((i % 5) * 4.2, (i / 5) * 7.5)
		holder.add_child(built.root)
		(built.root as Node3D).position = Vector3(at.x, game._ground(at.x, at.y) + float(data.get("hoverHeight", .55)), at.y)
		(built.root as Node3D).rotation.y = -.5
	var middle := base + Vector2(8.4, 3.7)
	var ground: float = game._ground(middle.x, middle.y)
	_view(Vector3(middle.x - 9.0, ground + 6.5, middle.y + 15.0), Vector3(middle.x, ground + .6, middle.y), 52.0)
	await _shot("01-vehicles")
	_view(Vector3(middle.x + 1.0, ground + 2.4, middle.y + 9.0), Vector3(middle.x - 2.0, ground + .6, middle.y - 3.0), 50.0)
	await _shot("02-vehicles-close")
	# Aircraft in a row on a strip further out.
	var planes: Array = game.aircraft.catalog
	var strip := base + Vector2(0, 30)
	for i in range(planes.size()):
		var data: Dictionary = planes[i]
		var built: Dictionary = game.aircraft.HyperplaneMesh.build(str(data.id), data, 2, false)
		var at := strip + Vector2(i * 15.0, (i % 2) * 6.0)
		holder.add_child(built.root)
		(built.root as Node3D).position = Vector3(at.x, game._ground(at.x, at.y) + .05, at.y)
		(built.root as Node3D).rotation.y = -.7
	var centre := strip + Vector2(37.5, 3.0)
	var height: float = game._ground(centre.x, centre.y)
	_view(Vector3(centre.x - 20.0, height + 16.0, centre.y + 34.0), Vector3(centre.x, height + 1.0, centre.y), 55.0)
	await _shot("03-aircraft")
	_view(Vector3(strip.x - 6.0, height + 4.0, strip.y + 14.0), Vector3(strip.x + 16.0, height + 1.5, strip.y), 50.0)
	await _shot("04-aircraft-close")
	print("PASS garage capture: %d frames -> %s" % [rows.size(), output])
	quit(0)

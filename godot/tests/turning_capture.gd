extends SceneTree
## Actual X11/OpenGL frames of vehicles turning: a hover car in a right-hand turn (banked hull, leading
## nose, driver leaning, outer thrusters flaring) from the chase camera and from the side, a plane in a
## banked turn with wingtip vapour, and the graphics settings with the finer variables.
## godot --path godot --script res://tests/turning_capture.gd -- --turn-dir=<dir>

var output := ""
var game: Node3D

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/turning")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--turn-dir="): output = arg.trim_prefix("--turn-dir=")
	_run.call_deferred()

func _shot(name: String) -> void:
	for frame in range(6): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output.path_join(name + ".png"))
	print("frame ", name)

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.quality = 2
	game._apply_quality()
	var number := 1
	for foe in game.patrols: (foe.body as Node3D).position += Vector3(0, -80, 0)
	# A hover car turning right at speed.
	var start := Vector3(60, 0, 140)
	game.vehicles.carry(str(game.vehicles.catalog[0].id), start, PI * .15, 22.0)
	game.ui.visible = true
	for tick in range(70): game.vehicles.physics(1.0 / 30.0, Vector2(1.0 if tick > 20 else 0.0, 1.0), false, false)
	game.vehicles.update(1.0 / 30.0)
	game.terrain_stream.complete(game.camera.global_position, game.player.position)
	await _shot("%02d-car-right-turn-chase" % number)
	number += 1
	var car: Dictionary = game.vehicles.current
	var body: Node3D = car.body
	var forward := Vector3(sin(float(car.yaw)), 0, cos(float(car.yaw)))
	var side := Vector3(forward.z, 0, -forward.x)
	game.ui.visible = false
	var eye := body.position + forward * 6.5 - side * 4.5 + Vector3(0, 1.6, 0)
	var to := body.position + Vector3(0, .7, 0) - eye
	game.camera_rig.position = eye
	game.camera_rig.rotation = Vector3(0, atan2(-to.x, -to.z), 0)
	game.camera_pitch.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	game.camera_arm.spring_length = 0.0
	game.camera.fov = 50.0
	await _shot("%02d-car-right-turn-front" % number)
	number += 1
	game.vehicles.try_interact()
	# A plane in a banked turn.
	game.camera.fov = 62.0
	game.aircraft.carry(str(game.aircraft.catalog[0].id), Vector2(-120, -260), PI * .8, 140.0, 60.0)
	for tick in range(30): game.aircraft.physics(1.0 / 30.0, Vector2(0, 1), false, false, false)
	for tick in range(30): game.aircraft.physics(1.0 / 30.0, Vector2(1, 1), false, false, false)
	game.aircraft.update(1.0 / 30.0)
	game.ui.visible = true
	game.terrain_stream.complete(game.camera.global_position, game.player.position)
	await _shot("%02d-plane-banked-turn" % number)
	number += 1
	var plane: Dictionary = game.aircraft.current
	var root_node: Node3D = plane.root
	var ahead := Vector3(sin(float(plane.yaw)), 0, cos(float(plane.yaw)))
	game.ui.visible = false
	var view := root_node.position + ahead * 22.0 + Vector3(ahead.z, 0, -ahead.x) * 10.0 + Vector3(0, 3.0, 0)
	var look := root_node.position - view
	game.camera_rig.position = view
	game.camera_rig.rotation = Vector3(0, atan2(-look.x, -look.z), 0)
	game.camera_pitch.rotation.x = atan2(look.y, Vector2(look.x, look.z).length())
	game.camera_arm.spring_length = 0.0
	game.camera.fov = 48.0
	await _shot("%02d-plane-banked-front" % number)
	number += 1
	# The graphics settings.
	game.ui.visible = true
	game.camera.fov = 62.0
	game._toggle_menu()
	for k in range(game.menu_tabs.get_tab_count()):
		if game.menu_tabs.get_tab_title(k) == "Grafik": game.menu_tabs.current_tab = k
	await _shot("%02d-graphics-settings" % number)
	number += 1
	print("PASS turning capture: %d frames -> %s" % [number - 1, output])
	quit(0)

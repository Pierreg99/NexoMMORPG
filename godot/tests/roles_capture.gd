extends SceneTree
## Actual X11/OpenGL frames of the enemy roles and the vehicle upgrades: a mixed pack with the brute's
## slam circle, a caster's bolt, the charger's lane and affix rings; the slam and the scorch it leaves;
## a seated driver firing the pulse cannons; the hover hop.
## godot --path godot --script res://tests/roles_capture.gd -- --roles-dir=<dir>

var output := ""
var rows: Array = []
var game: Node3D

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/roles")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--roles-dir="): output = arg.trim_prefix("--roles-dir=")
	_run.call_deferred()

func _shot(name: String) -> void:
	for frame in range(5): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if not image.is_empty():
		image.save_png(output.path_join(name + ".png"))
		rows.append(name)
		print("frame ", name)

func _view(eye: Vector3, target: Vector3, fov: float = 58.0) -> void:
	var to := target - eye
	var flat := Vector2(to.x, to.z)
	game.camera_rig.position = eye
	game.camera_rig.rotation = Vector3(0, atan2(-to.x, -to.z), 0)
	game.camera_pitch.rotation.x = atan2(to.y, flat.length())
	game.camera_arm.spring_length = 0.0
	game.camera.fov = fov
	game.terrain_stream.complete(eye, game.player.position)
	if game.wild_flora != null: game.wild_flora.complete(eye)

func _at(x: float, z: float) -> Vector3:
	return Vector3(x, game._ground(x, z) + .1, z)

func _steps(creatures: Array, count: int) -> void:
	for step in range(count):
		game.clock += 1.0 / 30.0
		for creature in creatures:
			game.enemy_roles.step(creature, 1.0 / 30.0, (creature.body as Node3D).position.distance_to(game.player.position), true)
		game.enemy_roles.update(1.0 / 30.0)
		game.vehicles.update(1.0 / 30.0)
		if step % 6 == 5: await process_frame

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	await process_frame
	game.quality = 2
	game._apply_quality()
	for frame in range(4): await physics_frame
	game.set_physics_process(false)
	game.ui.visible = false
	game.camera_arm.collision_mask = 0
	game.health = 9999.0
	# Clear the stage: existing patrols rest far away.
	for patrol in game.patrols: (patrol.body as Node3D).position += Vector3(0, -50, 0)
	var base := Vector2(game.CAMP.x + 40.0, game.CAMP.y + 26.0)
	# Open meadow: step out until the ground around is free of woods.
	for attempt in range(30):
		if game.wild_flora == null or game.wild_flora.woods(base.x + 6.0, base.y) < .15: break
		base += Vector2(9.0, 5.0)
	game.player.position = _at(base.x, base.y)
	game.visual.rotation.y = PI * .5
	var brute: Dictionary = game._spawn_creature(_at(base.x + 2.6, base.y + .6), false, -1, "brute", "armored")
	var caster: Dictionary = game._spawn_creature(_at(base.x + 9.0, base.y + 4.0), false, -1, "ranged")
	var healer: Dictionary = game._spawn_creature(_at(base.x + 12.0, base.y - 2.5), false, -1, "shaman", "swift")
	var charger: Dictionary = game._spawn_creature(_at(base.x + 11.0, base.y - 8.0), false, -1, "charger")
	var hound: Dictionary = game._spawn_creature(_at(base.x + 3.0, base.y - 3.4), false, -1, "skirmisher", "vampiric")
	caster.ready_at = game.clock + .25
	healer.ready_at = game.clock + 99.0
	hound.ready_at = game.clock + 99.0
	await _steps([brute, caster, charger, hound], 14)
	var eye: Vector3 = game.player.position + Vector3(-3.5, 7.5, 7.5)
	_view(eye, game.player.position + Vector3(6.0, .6, -1.5))
	await _shot("01-pack")
	# The slam lands; the scorch stays.
	await _steps([brute, caster, charger, hound], 22)
	_view(eye, game.player.position + Vector3(4.5, .2, -.5))
	await _shot("02-slam")
	# A wounded pack: the healer's pulse.
	brute.health = float(brute.max_health) * .5
	hound.health = float(hound.max_health) * .5
	healer.ready_at = 0.0
	await _steps([healer], 30)
	_view(game.player.position + Vector3(3, 8.0, 9), (healer.body as Node3D).position + Vector3(-5, 0, 0))
	await _shot("03-healer")
	for creature in [brute, caster, healer, charger, hound]:
		game.patrols.erase(creature)
		(creature.body as Node).queue_free()
	# Vehicles: summon, seated driver, cannons, hover hop.
	if not game.vehicles.cars.is_empty():
		game.player.position = _at(base.x - 4.0, base.y - 14.0)
		game.visual.rotation.y = 0.0
		game.vehicles.summon_ready = 0.0
		game.vehicles.summon()
		var car: Dictionary = game.vehicles.last_car
		game.clock += .7
		game.vehicles.update(.05)
		var hover: Vector3 = (car.body as Node3D).position
		_view(hover + Vector3(8, 2.5, 6), hover + Vector3(0, -3, 0))
		await _shot("04-summon")
		game.clock += 2.0
		game.vehicles.update(.05)
		game.player.position = (car.body as Node3D).position + Vector3(1.2, 0, 0)
		game.vehicles.try_interact()
		var targets: Array = []
		var forward := Vector3(sin(float(car.yaw)), 0, cos(float(car.yaw)))
		for k in range(2):
			var spot: Vector3 = (car.body as Node3D).position + forward * (16.0 + k * 4.0) + Vector3(cos(float(car.yaw)), 0, -sin(float(car.yaw))) * (k * 2.0 - 1.0)
			targets.append(game._spawn_creature(_at(spot.x, spot.z), false, -1, "grunt"))
		for step in range(16):
			game.clock += 1.0 / 30.0
			game.vehicles.physics(1.0 / 30.0, Vector2(0, -.15), false, false, true, false)
			game.vehicles.update(1.0 / 30.0)
			game.combat.update_pose(game.pose, 1.0 / 30.0)
			if step % 4 == 3: await process_frame
		var at: Vector3 = (car.body as Node3D).position
		var side := Vector3(cos(float(car.yaw)), 0, -sin(float(car.yaw)))
		_view(at + side * 4.5 - forward * 4.0 + Vector3(0, 4.5, 0), at + forward * 7.0 + Vector3(0, .6, 0), 60.0)
		await _shot("05-cannons")
		_view(at + side * 1.6 + forward * 1.2 + Vector3(0, 2.4, 0), at + forward * .2 + Vector3(0, .8, 0), 55.0)
		await _shot("06-driver")
		game.vehicles.physics(1.0 / 30.0, Vector2.ZERO, false, false, false, true)
		for step in range(9):
			game.clock += 1.0 / 30.0
			game.vehicles.physics(1.0 / 30.0, Vector2(0, -.4), false, false, false, false)
		at = (car.body as Node3D).position
		_view(at + side * 9.0 + Vector3(0, 4.0, 0), at, 55.0)
		await _shot("07-hop")
	print("PASS roles capture: %d frames -> %s" % [rows.size(), output])
	quit(0)

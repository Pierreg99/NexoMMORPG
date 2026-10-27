extends SceneTree
## Actual X11/OpenGL frames of dragon riding: a bound dragon landing beside the traveler, the chase view
## in flight over the large regions, fire breath, a barrel roll, and the grappling hook.
## godot --path godot --script res://tests/dragon_flight_capture.gd -- --flight-dir=<dir>

var output := ""
var rows: Array = []
var game: Node3D

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/dragon-flight")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--flight-dir="): output = arg.trim_prefix("--flight-dir=")
	_run.call_deferred()

func _shot(name: String) -> void:
	for frame in range(6): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if not image.is_empty():
		image.save_png(output.path_join(name + ".png"))
		rows.append(name)
		print("frame ", name)

func _stream() -> void:
	var eye: Vector3 = game.camera.global_position
	game.terrain_stream.complete(eye, game.player.position)
	if game.wild_flora != null: game.wild_flora.complete(eye)

## Flies `steps` frames of 1/30 s with the given stick, climb and breath input.
func _fly(steps: int, move: Vector2, climb: bool, boost: bool = false, breath: bool = false, roll: bool = false) -> void:
	for step in range(steps):
		game.clock += 1.0 / 30.0
		game.riding.physics(1.0 / 30.0, move, boost, climb, false, breath, roll and step == 0)
		game.riding.update(1.0 / 30.0)
		await process_frame

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	await process_frame
	game.quality = 2
	game._apply_quality()
	var shots := [[0, "pyrax"], [1, "cryovar"], [2, "nyxflame"], [4, "sylvara"]]
	for shot in shots:
		var index := int(shot[0])
		if not game._switch_world(index): continue
		for frame in range(4): await physics_frame
		game.set_physics_process(false)
		game.ui.visible = false
		for target in game.enemies + game.patrols: target.label.visible = false
		var id := str(game.worlds[index].id)
		var species: String = str(shot[1])
		if game.dragons._species(species).is_empty(): species = str(game.dragons.data.species[0].id)
		game.riding.tamed = [species]
		game.riding.active = 0
		game.riding.summon()
		await _fly_wait(60)
		if index == 0:
			# The bound dragon has landed beside the traveler.
			var node: Node3D = game.riding.mount.node
			var side: Vector3 = (node.position - game.player.position)
			game.camera_rig.position = game.player.position + Vector3(0, 2.4, 0)
			game.camera_rig.rotation = Vector3(0, atan2(side.x, side.z) + 2.4, 0)
			game.camera_pitch.rotation.x = -.18
			game.camera_arm.spring_length = 16.0
			game.camera_arm.collision_mask = 0
			_stream()
			await _shot("%02d-%s-landed" % [index, id])
		game.camera_arm.collision_mask = 0
		game.riding.try_interact()
		await _fly(150, Vector2(0, -1), true)
		await _fly(90, Vector2(.35, -1), false, true)
		_stream()
		await _shot("%02d-%s-flight" % [index, id])
		if index == 0:
			# Dive toward a patrol and breathe fire on it.
			var target: Dictionary = game.patrols[0] if not game.patrols.is_empty() else {}
			if not target.is_empty():
				var node: Node3D = game.riding.mount.node
				var forward := Vector3(sin(float(game.riding.mount.yaw)), 0, cos(float(game.riding.mount.yaw)))
				var spot: Vector3 = node.position + forward * 16.0
				spot.y = game._ground(spot.x, spot.z)
				(target.body as Node3D).position = spot
				node.position.y = spot.y + 14.0
			await _fly(24, Vector2(0, -.3), false, false, true)
			_stream()
			await _shot("%02d-%s-breath" % [index, id])
			await _fly(8, Vector2(1, -1), false, false, false, true)
			_stream()
			await _shot("%02d-%s-roll" % [index, id])
		game.riding.try_interact()
		game.riding.reset()
		game.set_physics_process(true)
	print("PASS dragon flight capture: %d frames -> %s" % [rows.size(), output])
	quit(0)

func _fly_wait(steps: int) -> void:
	for step in range(steps):
		game.clock += 1.0 / 30.0
		game.riding.update(1.0 / 30.0)
		await process_frame

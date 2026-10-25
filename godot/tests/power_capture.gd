extends SceneTree
## Actual X11/OpenGL frames of every superpower effect in Auralis Basin with real enemies in range,
## a hit spark, the region dragon in flight and animals bolting from the traveler.

var output := ""
var rows: Array = []

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/powers")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--powers-dir="): output = arg.trim_prefix("--powers-dir=")
	_run.call_deferred()

func require(condition: bool, message: String) -> bool:
	if not condition:
		push_error(message)
		quit(1)
	return condition

func _shot(name: String, extra: Dictionary = {}) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image.is_empty(): return
	image.save_png(output.path_join(name + ".png"))
	var row := {"view": name, "width": image.get_width(), "height": image.get_height()}
	row.merge(extra)
	rows.append(row)

func _frame_camera(game: Node3D, target: Vector3, yaw: float, pitch: float, distance: float) -> void:
	game.camera_rig.position = target
	game.camera_rig.rotation = Vector3(0, yaw, 0)
	game.camera_pitch.rotation.x = pitch
	game.camera_arm.spring_length = distance

func _run() -> void:
	if not require(DisplayServer.get_name() != "headless", "A real display is required."): return
	DirAccess.make_dir_recursive_absolute(output)
	var game: Node3D = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	await process_frame
	game.quality = 2
	game._apply_quality()
	if not require(game._switch_world(0), "Auralis loads"): return
	for frame in range(20): await physics_frame
	game.set_physics_process(false)
	# Effects advance on a fixed timeline; particles still simulate in real frames.
	game.set_process(false)
	game.ui.visible = false
	var moments := [.3, .45, .6, .35, .2, .4, .3, .5, .3]
	# A guardian stands in front of the traveler so hits, roots and pulls have a real target.
	var guardian: Dictionary = game.enemies[0]
	guardian.health = 9999.0
	guardian.max_health = 9999.0
	for enemy in game.enemies + game.patrols: enemy.label.visible = false
	var stand: Vector3 = guardian.body.position + Vector3(0, 0, -3.2)
	for index in range(game.skills.size()):
		var skill: Dictionary = game.skills[index]
		game.player.position = stand
		game.player.velocity = Vector3.ZERO
		guardian.body.position = stand + Vector3(0, 0, 3.2)
		game.visual.rotation.y = 0.0
		game.cooldowns.clear()
		game.shield_until = 0.0
		var before: int = game.fx.spawned
		if not require(game._cast(index), "Ability casts: " + str(skill.id)): return
		_frame_camera(game, stand + Vector3(0, 1.2, 1.4), PI * .82, -.32, 7.5)
		game.fx.update(float(moments[int(skill.mode)]))
		for frame in range(3): await process_frame
		await _shot("power-%d-%s" % [index, skill.id], {"effectsSpawned": game.fx.spawned - before, "effectSeconds": moments[int(skill.mode)]})
		game.fx.update(30.0)
	# Hit sparks on a melee strike.
	game.inventory["item-riftblade"] = 1
	game.equipped = "item-riftblade"
	game._apply_equipment()
	game.player.position = guardian.body.position + Vector3(0, 0, -1.4)
	game.visual.rotation.y = 0.0
	game.combat.stamina = 100.0
	game.combat.start_attack(true, 1.0)
	for step in range(25):
		game.clock += .02
		game.combat.update(.02, Vector3.ZERO)
	_frame_camera(game, game.player.position + Vector3(0, 1.2, .6), PI * .7, -.2, 4.5)
	game.fx.update(.08)
	for frame in range(2): await process_frame
	await _shot("hit-sparks")
	game.fx.update(30.0)
	# The dragon mid-circuit and animals fleeing the traveler.
	game.clock = 30.0 - game.selected_world * 7.0
	game._fly_dragon(game.clock)
	var dragon: Vector3 = game.dragon.position
	if not require(dragon.y > game._ground(dragon.x, dragon.z) + 8.0, "The dragon is airborne mid-cycle"): return
	_frame_camera(game, dragon + Vector3(0, -2, 0), atan2(-(dragon.x - game.player.position.x), -(dragon.z - game.player.position.z)) + PI, -.05, 16.0)
	for frame in range(6): await process_frame
	await _shot("dragon-flight", {"altitude": snappedf(dragon.y - game._ground(dragon.x, dragon.z), .1)})
	game.clock = 5.0 - game.selected_world * 7.0
	game._fly_dragon(game.clock)
	if not require(game.dragon.position.distance_to(game.dragon_perch) < .01, "The dragon rests on its perch"): return
	var animal: Dictionary = {}
	for entry in game.wildlife:
		if not entry.flying: animal = entry
	game.player.position = animal.node.position + Vector3(2.5, 0, 0)
	var start: Vector3 = animal.node.position
	for frame in range(30):
		game._wildlife_react(1.0 / 30.0)
		game._place_wildlife(game.clock)
	var fled: float = Vector2(animal.node.position.x - game.player.position.x, animal.node.position.z - game.player.position.z).length()
	if not require(fled > 2.5 + 1.5, "Animals bolt away from the traveler"): return
	rows.append({"view": "wildlife-flee", "from": snappedf(start.distance_to(game.player.position), .1), "to": snappedf(fled, .1)})
	var report := {"status": "rendered", "engine": Engine.get_version_info().string, "renderer": RenderingServer.get_video_adapter_name(),
		"images": rows, "scope": "Actual X11/OpenGL Compatibility frames of the nine superpower effects cast through the production ability path at Cinematic quality, a heavy hit, the region dragon mid-circuit and a fleeing animal. Software rendering; particle timing follows real frames; no Android device or FPS acceptance."}
	var file := FileAccess.open(output.path_join("powers.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "  "))
	print("PASS power capture: %d rows" % rows.size())
	game.queue_free()
	await process_frame
	quit(0)

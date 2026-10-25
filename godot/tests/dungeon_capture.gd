extends SceneTree
## Actual X11/OpenGL frames of the boss dungeons: the Hyper-Riss gate in the region, the sky arena,
## the rift guards, the Hyperdrache's breath, all four Hypergods, each god's signature ability in
## flight, the enraged Hyperform, the victory exit and the denser dragon flights over the region.

var output := ""
var rows: Array = []
var game: Node3D
var dungeons: RefCounted

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/dungeons")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dungeon-dir="): output = arg.trim_prefix("--dungeon-dir=")
	_run.call_deferred()

func require(condition: bool, message: String) -> bool:
	if not condition:
		push_error(message)
		quit(1)
	return condition

func _shot(name: String) -> void:
	game.combat.animate(5.0)
	for frame in range(4): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if not image.is_empty():
		image.save_png(output.path_join(name + ".png"))
		rows.append(name)

func _look(target: Vector3, yaw: float, pitch: float, distance: float, fov: float = 60.0) -> void:
	game.camera_rig.position = target
	game.camera_rig.rotation = Vector3(0, yaw, 0)
	game.camera_pitch.rotation.x = pitch
	game.camera_arm.spring_length = distance
	game.camera.fov = fov

## Advance the dungeon on a fixed timeline: clock, AI and effects together.
func _step(seconds: float) -> void:
	var dt := .05
	var t := 0.0
	while t < seconds:
		game.clock += dt
		dungeons.update(dt)
		game.fx.update(dt)
		t += dt

func _clear_god() -> void:
	if dungeons.god.is_empty(): return
	dungeons._end_phase()
	game.patrols.erase(dungeons.god)
	dungeons.foes.erase(dungeons.god)
	(dungeons.god.body as Node).queue_free()
	dungeons.god = {}

func _run() -> void:
	if not require(DisplayServer.get_name() != "headless", "A real display is required."): return
	DirAccess.make_dir_recursive_absolute(output)
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	await process_frame
	game.quality = 2
	game._apply_quality()
	if not require(game._switch_world(0), "Auralis loads"): return
	for frame in range(10): await physics_frame
	game.set_physics_process(false)
	game.set_process(false)
	game.ui.visible = false
	game.shield_until = 1e9
	dungeons = game.dungeons
	if not require(is_instance_valid(dungeons.gate), "The Hyper-Riss gate stands in the region"): return
	# The gate in the region.
	var gate: Node3D = dungeons.gate
	dungeons.animate(2.0)
	game.player.position = gate.position + gate.global_basis.z * 5.0
	_look(gate.position + Vector3(0, 3.0, 0), gate.rotation.y + .35, -.08, 9.5, 55.0)
	await _shot("rift-gate")
	# Enter: the arena and the first wave.
	game.player.position = gate.position + gate.global_basis.z * 2.0
	if not require(dungeons.prompt().begins_with("E / Y · Hyper-Riss betreten"), "The gate offers entry"): return
	dungeons.interact()
	if not require(dungeons.inside(), "Entering lifts the traveler into the rift"): return
	var center: Vector3 = dungeons.center
	_step(2.2)
	if not require(dungeons.wave == 1 and dungeons.foes.size() == int(dungeons.data.waves.minions), "Wave one spawns the rift guards"): return
	dungeons.animate(3.0)
	_look(center + Vector3(0, 1, 2), .5, -.62, 34.0, 62.0)
	await _shot("arena-overview")
	_look(center + Vector3(0, 1.4, -4), 0.0, -.18, 11.0, 55.0)
	await _shot("wave1-rift-guards")
	# Wave two: the Hyperdrache with escorts, breathing down a marked lane.
	for entry in dungeons.foes:
		entry.health = 0.0
		(entry.body as Node3D).visible = false
	_step(3.4)
	if not require(dungeons.wave == 2 and not dungeons.drake.is_empty(), "Wave two brings the Hyperdrache"): return
	var drake_body: Node3D = dungeons.drake.body
	drake_body.position.y = center.y
	game.player.position = center + Vector3(0, 0, 6)
	dungeons._drake_state("breath")
	_step(1.5)
	_look(drake_body.position + Vector3(0, 2.5, 3), .9, -.22, 15.0, 58.0)
	await _shot("wave2-hyperdrache")
	for entry in dungeons.foes:
		entry.health = 0.0
		(entry.body as Node3D).visible = false
	_step(3.4)
	if not require(dungeons.wave == 3 and not dungeons.god.is_empty(), "Wave three summons the Hypergod"): return
	# All four gods, each at rest and then with its signature ability.
	game.player.position = center + Vector3(0, 0, 5)
	for spec in dungeons.data.gods:
		_clear_god()
		dungeons._spawn_god(spec)
		var body: Node3D = dungeons.god.body
		body.position = center + Vector3(0, 0, -6)
		body.rotation.y = 0.0
		dungeons.phase = "idle"
		dungeons.phase_start = game.clock
		dungeons.GodMesh.animate(dungeons.parts, 1.5, 0.0, false, true)
		_look(center + Vector3(0, 5.2, -6), 0.0, -.04, 15.5, 52.0)
		await _shot("god-%s" % spec.id)
		var kind := str(spec.signature)
		dungeons._god_phase(kind)
		var moment: float = {"prismenstrahl": 1.7, "meteorhagel": 1.25, "singularitaet": 1.6, "zeitbruch": .85}[kind]
		_step(moment)
		var at: Vector3 = (dungeons.god.body as Node3D).position
		_look(center + Vector3(at.x, 2.0, at.z) * Vector3(.5, 1, .5), .55, -.42, 21.0, 62.0)
		await _shot("ability-%s-%s" % [spec.id, kind])
		dungeons._end_phase()
		game.fx.update(30.0)
	# Hyperform: below half health the halos burn red and the wall turns hostile.
	var god: Dictionary = dungeons.god
	god.health = float(god.max_health) * .4
	dungeons.phase = "idle"
	dungeons.phase_start = game.clock
	_step(.3)
	(god.body as Node3D).rotation.y = 0.0
	_look((god.body as Node3D).position + Vector3(0, 5.0, 0), .3, -.1, 17.0, 55.0)
	await _shot("god-hyperform")
	# Victory: the god dissolves, the exit brightens, the reward is recorded once.
	var gold_before: int = game.gold
	god.health = 0.0
	_step(1.0)
	if not require(dungeons.wave == 4 and dungeons.cleared() and game.gold > gold_before, "Victory pays out and records the clear"): return
	dungeons.animate(5.0)
	_look(dungeons.exit_at + Vector3(0, 1.8, -3), PI, -.12, 8.0, 58.0)
	await _shot("victory-exit")
	game.player.position = dungeons.exit_at
	if not require(dungeons.prompt().begins_with("E / Y · Zurück"), "The exit offers the way home"): return
	dungeons.interact()
	if not require(not dungeons.inside() and game.player.position.y < 100.0, "Leaving returns the traveler to the gate"): return
	# More dragons over the region.
	game.clock = 30.0
	game.dragons.animate(game.clock)
	var lead: Vector3 = (game.dragons.flights[0].node as Node3D).position
	game.player.position = Vector3(lead.x, game._ground(lead.x, lead.z), lead.z)
	_look(lead, atan2(lead.x, lead.z), .05, 13.0, 62.0)
	await _shot("dragon-flights")
	var report := {"status": "rendered", "images": rows, "flights": game.dragons.flights.size(), "renderer": RenderingServer.get_video_adapter_name(),
		"scope": "Actual X11/OpenGL Compatibility frames at Cinematic quality driven through the production dungeon path on a fixed timeline; software rendering; no device or FPS acceptance."}
	var file := FileAccess.open(output.path_join("dungeons.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "  "))
	print("PASS dungeon capture: %d frames, %d dragon flights" % [rows.size(), game.dragons.flights.size()])
	game.queue_free()
	await process_frame
	quit(0)

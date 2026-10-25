extends SceneTree
## Actual X11/OpenGL frames of the anime crew: a portrait of each character, a full-body lineup
## (one waving) and the crew placed in the world (Kira on the outpost plaza, Mika by the cars).

const Anime = preload("res://scripts/anime_character.gd")

var output := ""
var rows: Array = []
var game: Node3D

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/anime")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--anime-dir="): output = arg.trim_prefix("--anime-dir=")
	_run.call_deferred()

func _shot(name: String) -> void:
	for frame in range(5): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if not image.is_empty():
		image.save_png(output.path_join(name + ".png"))
		rows.append(name)

func _look(target: Vector3, yaw: float, pitch: float, distance: float, fov: float = 50.0) -> void:
	game.camera_rig.position = target
	game.camera_rig.rotation = Vector3(0, yaw, 0)
	game.camera_pitch.rotation.x = pitch
	game.camera_arm.spring_length = distance
	game.camera.fov = fov

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	await process_frame
	game.quality = 2
	game._apply_quality()
	game._switch_world(0)
	for frame in range(10): await physics_frame
	game.set_physics_process(false)
	game.ui.visible = false
	for target in game.enemies + game.patrols: target.label.visible = false
	var stage: Vector3 = game.aircraft.planes[0].root.position + Vector3(12, 0, 10) if not game.aircraft.planes.is_empty() else Vector3(-22, 0, 20)
	stage.y = game._ground(stage.x, stage.z)
	game.player.position = stage + Vector3(40, 0, 40)
	var crew: Array = []
	for i in range(game.companions.roster.size()):
		var spec: Dictionary = game.companions.roster[i]
		var parts: Dictionary = Anime.build(spec, 2)
		var body: Node3D = parts.root
		game.world_root.add_child(body)
		var at := stage + Vector3((i - 2) * .95, 0, 0)
		body.position = Vector3(at.x, game._ground(at.x, at.z), at.z)
		crew.append(parts)
	# Portraits.
	for i in range(crew.size()):
		var parts: Dictionary = crew[i]
		Anime.animate(parts, 1.0, 0.0, true)
		var body: Node3D = parts.root
		_look(body.position + Vector3(0, 1.48, 0), 0.0, -.02, 1.05, 38.0)
		await _shot("portrait-%s" % game.companions.roster[i].id)
	# Lineup with Kira waving.
	for i in range(crew.size()): Anime.animate(crew[i], 2.0, 1.0 if game.companions.roster[i].id == "kira" else 0.0, true)
	_look(stage + Vector3(0, .95, 0), .18, -.05, 5.2, 50.0)
	await _shot("crew-lineup")
	for parts in crew: (parts.root as Node3D).queue_free()
	# In the world.
	for actor in game.companions.actors:
		var spec_id := str(actor.spec.id)
		var body: Node3D = actor.root
		Anime.animate(actor.parts, 3.0, 1.0, true)
		body.rotation.y = .5
		_look(body.position + Vector3(0, 1.1, 0), .5, -.1, 3.6, 55.0)
		await _shot("world-%s" % spec_id)
	var file := FileAccess.open(output.path_join("anime.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify({"status": "rendered", "images": rows, "renderer": RenderingServer.get_video_adapter_name(),
		"scope": "Actual X11/OpenGL Compatibility frames at Cinematic quality; software rendering; no device or FPS acceptance."}, "  "))
	print("PASS anime capture: %d frames" % rows.size())
	game.queue_free()
	await process_frame
	quit(0)

extends SceneTree
## Actual X11/OpenGL frames of the world starts (stepping out of each world's arrival building) and of
## the eight gate kinds that join the worlds.
## godot --path godot --script res://tests/links_capture.gd -- --links-dir=<dir>

const STARTS := ["auralis", "frostspire", "emberforge", "umbral", "celestial", "verdant", "selene", "xeno-prime"]
const GATES := [["auralis", "verdant"], ["auralis", "frostspire"], ["auralis", "tideglass"], ["umbral", "unterwelt"],
	["celestial", "ueberwelt"], ["celestial", "hyper-dimension"], ["verdant", "fantasia"], ["celestial", "selene"]]

var output := ""
var game: Node3D

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/links")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--links-dir="): output = arg.trim_prefix("--links-dir=")
	_run.call_deferred()

func _shot(name: String) -> void:
	for frame in range(6): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output.path_join(name + ".png"))
	print("frame ", name)

func _index(id: String) -> int:
	for index in range(game.worlds.size()):
		if str(game.worlds[index].id) == id: return index
	return -1

func _enter(id: String) -> void:
	game._switch_world(_index(id))
	game.quality = 2
	game._apply_quality()
	for frame in range(3): await physics_frame
	for foe in game.patrols: (foe.body as Node3D).position += Vector3(0, -80, 0)

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.ui.visible = false
	game.camp_kits.use_door = true
	var number := 1
	var visited := {}
	for id in STARTS:
		await _enter(id)
		visited[id] = true
		game.camera_arm.spring_length = 7.5
		game.camera_pitch.rotation.x = -.12
		game.camera_rig.position = game.player.position + Vector3(0, 1.4, 0)
		game.terrain_stream.complete(game.camera_rig.position, game.player.position)
		await _shot("%02d-start-%s" % [number, id])
		number += 1
		for pair in GATES:
			if pair[0] != id: continue
			for gate in game.world_links.gates:
				if str(game.worlds[int(gate.to)].id) != pair[1]: continue
				var at: Vector3 = gate.position
				var front: Vector3 = gate.front
				var away := (front - at).normalized()
				# The view with the fewest trees between the camera and the gate.
				var eye := at + away * 12.0 + Vector3(0, 5.5, 0)
				var best := INF
				if game.wild_flora != null and game.wild_flora.has_method("woods"):
					for turn in [0.0, .5, -.5, .9, -.9, 1.3, -1.3]:
						for reach in [10.0, 13.0]:
							var dir: Vector3 = away.rotated(Vector3.UP, turn)
							var score := 0.0
							for k in range(1, 6):
								var probe: Vector3 = at + dir * reach * k / 5.0
								score += float(game.wild_flora.woods(probe.x, probe.z))
							if score < best:
								best = score
								eye = at + dir * reach + Vector3(0, 5.5, 0)
				eye.y = maxf(eye.y, game._ground(eye.x, eye.z) + 2.0)
				var target := at + Vector3(0, 3.6, 0)
				var to := target - eye
				game.camera_rig.position = eye
				game.camera_rig.rotation = Vector3(0, atan2(-to.x, -to.z), 0)
				game.camera_pitch.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
				game.camera_arm.spring_length = 0.0
				game.camera.fov = 55.0
				game.terrain_stream.complete(eye, game.player.position)
				if game.wild_flora != null: game.wild_flora.complete(eye)
				await _shot("%02d-gate-%s-%s" % [number, pair[0], pair[1]])
				number += 1
				game.camera.fov = 62.0
	print("PASS links capture: %d frames -> %s" % [number - 1, output])
	quit(0)

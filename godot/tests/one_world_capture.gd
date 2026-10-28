extends SceneTree
## Actual X11/OpenGL frames of the one continent: the border stones at a region's pass, a walk over the
## border (before and after), a car carried over, and the world map with the continent.
## godot --path godot --script res://tests/one_world_capture.gd -- --world-dir=<dir>

const STONES := [["auralis", "verdant"], ["auralis", "frostspire"], ["verdant", "fantasia"], ["hyper-dimension", "quantum-realms"]]

var output := ""
var game: Node3D

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/one-world")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--world-dir="): output = arg.trim_prefix("--world-dir=")
	_run.call_deferred()

func _shot(name: String) -> void:
	for frame in range(6): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output.path_join(name + ".png"))
	print("frame ", name)

func _brightness() -> float:
	var image := root.get_texture().get_image()
	var sum := 0.0
	for j in range(8):
		for i in range(8): sum += image.get_pixel(int((i + .5) * image.get_width() / 8.0), int((j + .5) * image.get_height() / 8.0)).get_luminance()
	return sum / 64.0

func _enter(id: String) -> void:
	game._switch_world(game.world_links._index_of(id))
	game.quality = 2
	game._apply_quality()
	for frame in range(3): await physics_frame
	for foe in game.patrols: (foe.body as Node3D).position += Vector3(0, -80, 0)

## A look from inside the region out over the border stones toward the neighbour.
func _look_out(at: Vector3, dir: Vector2, back: float, height: float) -> void:
	# Of a few views from inside, the one with the fewest trees and rocks in between.
	var eye_dir := dir
	var best := INF
	for turn in [0.0, .35, -.35, .7, -.7]:
		var d: Vector2 = dir.rotated(turn)
		var score := absf(turn) * .2
		if game.wild_flora != null and game.wild_flora.has_method("woods"):
			for k in range(1, 7):
				var probe: Vector2 = Vector2(at.x, at.z) - d * back * k / 6.0
				score += float(game.wild_flora.woods(probe.x, probe.y))
		if score < best:
			best = score
			eye_dir = d
	var eye := at - Vector3(eye_dir.x, 0, eye_dir.y) * back
	# Above the highest ground between the eye and the stones, so the view never starts in the rock.
	var top: float = at.y
	for k in range(0, 9):
		var probe := at - Vector3(eye_dir.x, 0, eye_dir.y) * back * k / 8.0
		top = maxf(top, game._ground(probe.x, probe.z))
	eye.y = top + height
	var to := at + Vector3(dir.x, 0, dir.y) * 30.0 + Vector3(0, 3.0, 0) - eye
	game.camera_rig.position = eye
	game.camera_rig.rotation = Vector3(0, atan2(-to.x, -to.z), 0)
	game.camera_pitch.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	game.camera_arm.spring_length = 0.0
	game.camera.fov = 60.0
	game.terrain_stream.complete(eye, game.player.position)
	if game.wild_flora != null: game.wild_flora.complete(eye)

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.ui.visible = false
	var number := 1
	for pair in STONES:
		await _enter(pair[0])
		for stone in game.world_links.borders:
			if str(game.worlds[int(stone.to)].id) != pair[1]: continue
			# A view that starts inside a rock or a canopy is black: step back and up until it is not.
			for attempt in range(4):
				_look_out(stone.position, stone.dir, 26.0 + attempt * 14.0, 7.0 + attempt * 10.0)
				for frame in range(6): await process_frame
				await RenderingServer.frame_post_draw
				if _brightness() > .08: break
				print("dark view, stepping back: ", pair)
			await _shot("%02d-border-%s-%s" % [number, pair[0], pair[1]])
			number += 1
	# On foot over the pass of Auralis into Verdant.
	await _enter("auralis")
	game.world_links.borders_in_tests = true
	var r := float(game.open_world.radius)
	var pass_dir := Vector2.LEFT
	var pass_at := Vector3(-r + 22.0, 0, 0)
	for stone in game.world_links.borders:
		if str(game.worlds[int(stone.to)].id) == "verdant":
			pass_dir = stone.dir
			pass_at = stone.position
	game.player.position = pass_at - Vector3(pass_dir.x, 0, pass_dir.y) * 6.0 + Vector3(0, .3, 0)
	game.visual.rotation.y = atan2(pass_dir.x, pass_dir.y)
	_look_out(pass_at, pass_dir, 22.0, 5.0)
	await _shot("%02d-crossing-before-auralis" % number)
	number += 1
	game.world_links.cross(pass_dir * (r + 1.0), "foot")
	for frame in range(3): await physics_frame
	for foe in game.patrols: (foe.body as Node3D).position += Vector3(0, -80, 0)
	game.ui.visible = true
	game._refresh_ui()
	_look_out(game.player.position, pass_dir, 10.0, 3.0)
	await _shot("%02d-crossing-after-verdant" % number)
	number += 1
	game.ui.visible = false
	# By car over Verdant's eastern border back into Auralis.
	if not game.vehicles.catalog.is_empty():
		r = float(game.open_world.radius)
		game.vehicles.carry(str(game.vehicles.catalog[0].id), Vector3(r - 12.0, 0, -60.0), PI * .5, 14.0)
		game.world_links.cross(Vector2(r + 1.0, -60.0), "car")
		for frame in range(2): await physics_frame
		game.camera_rig.position = game.player.position + Vector3(0, 1.6, 0)
		game.camera_rig.rotation = Vector3(0, PI * .5 + PI, 0)
		game.camera_pitch.rotation.x = -.18
		game.camera_arm.spring_length = 9.0
		game.terrain_stream.complete(game.camera_rig.position, game.player.position)
		await _shot("%02d-car-over-border-auralis" % number)
		number += 1
		if not game.vehicles.current.is_empty(): game.vehicles.try_interact()
	game.world_links.borders_in_tests = false
	# The world map with the continent inset.
	game.set_physics_process(true)
	game.ui.visible = true
	game._toggle_map()
	await _shot("%02d-continent-map" % number)
	number += 1
	print("PASS one world capture: %d frames -> %s" % [number - 1, output])
	quit(0)

extends SceneTree
## Actual X11/OpenGL frames of the territorial landscape and its visual identity: views from one territory
## over the ridge into its neighbours (each with its own ground and water), the border mark on the ridge,
## the banners at a pass, the arrival card after walking over the tile edge, the HUD emblem, the identity
## panel (here and a neighbour) and the world map with the territory square and the emblem continent.
## godot --path godot --script res://tests/territory_capture.gd -- --territory-dir=<dir>

var output := ""
var game: Node3D

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/territories")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--territory-dir="): output = arg.trim_prefix("--territory-dir=")
	_run.call_deferred()

func _shot(name: String) -> void:
	for frame in range(8): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output.path_join(name + ".png"))
	print("frame ", name)

func _enter(id: String) -> void:
	game._switch_world(game.world_links._index_of(id))
	game.quality = 2
	game._apply_quality()
	for frame in range(3): await physics_frame
	for foe in game.patrols: (foe.body as Node3D).position += Vector3(0, -80, 0)

## The highest ground on the line from `a` to `b`.
func _top(a: Vector3, b: Vector3) -> float:
	var top := -INF
	for k in range(11):
		var p := a.lerp(b, k / 10.0)
		top = maxf(top, game._ground(p.x, p.z))
	return top

## The camera at `eye` looking at `target`.
func _look(eye: Vector3, target: Vector3, fov := 60.0) -> void:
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
	game.set_physics_process(false)
	game.ui.visible = false
	game.world_links.borders_in_tests = true
	var number := 1
	# Over the ridge: from Auralis into Verdant (west) and into Sunscar (east), and from Frostspire south.
	for view in [["auralis", Vector3(-640, 0, 260), Vector3(-1500, 0, -60)], ["auralis", Vector3(640, 0, -200), Vector3(1550, 0, 120)],
			["sunscar", Vector3(120, 0, -560), Vector3(60, 0, -1650)], ["auralis", Vector3(-150, 0, 620), Vector3(120, 0, 1700)]]:
		await _enter(view[0])
		var eye: Vector3 = view[1]
		eye.y = game._ground(eye.x, eye.z) + 230.0
		var target: Vector3 = view[2]
		target.y = game._ground(target.x, target.z)
		_look(eye, target, 62.0)
		await _shot("%02d-landscape-%s-%s" % [number, view[0], game.terrain_field.region_at(target.x, target.z)])
		number += 1
	# The border mark on the ridge between Auralis and Verdant, and the banners at the pass.
	await _enter("auralis")
	var mark: Node3D = game.world_links.root.get_node_or_null("BorderMark_verdant")
	var stone: Dictionary = {}
	for entry in game.world_links.borders:
		if str(game.worlds[int(entry.to)].id) == "verdant": stone = entry
	if mark != null:
		var dir: Vector2 = stone.dir
		var at := mark.position
		var eye := at - Vector3(dir.x, 0, dir.y) * 30.0 + Vector3(dir.y, 0, -dir.x) * 12.0
		eye.y = maxf(_top(eye, at), at.y) + 16.0
		_look(eye, at + Vector3(0, 5.0, 0), 56.0)
		await _shot("%02d-border-mark-auralis-verdant" % number)
		number += 1
		# From the Verdant side the same mark shows Auralis.
		var back := at + Vector3(dir.x, 0, dir.y) * 30.0 - Vector3(dir.y, 0, -dir.x) * 12.0
		back.y = maxf(_top(back, at), at.y) + 16.0
		_look(back, at + Vector3(0, 5.0, 0), 56.0)
		await _shot("%02d-border-mark-from-verdant" % number)
		number += 1
	if not stone.is_empty():
		var dir: Vector2 = stone.dir
		var at: Vector3 = stone.position
		var eye := at - Vector3(dir.x, 0, dir.y) * 24.0
		eye.y = maxf(game._ground(eye.x, eye.z), at.y) + 6.0
		_look(eye, at + Vector3(0, 4.0, 0), 62.0)
		await _shot("%02d-pass-banners-auralis-verdant" % number)
		number += 1
	# Over the tile edge on foot: the arrival card at the very same spot.
	var start := Vector3(-1080, 0, 140)
	start.y = game._ground(start.x, start.z) + .1
	game.player.position = start
	game.visual.rotation.y = -PI * .5
	game.world_links.cross(Vector2(-1110, 140), "foot")
	for frame in range(3): await physics_frame
	for foe in game.patrols: (foe.body as Node3D).position += Vector3(0, -80, 0)
	game.ui.visible = true
	game._refresh_ui()
	# The world clock runs in the physics step, which the capture holds: let the card fade in.
	game.clock += 1.2
	var p: Vector3 = game.player.position
	_look(p + Vector3(16, 7, 0), p + Vector3(-60, 0, 0), 62.0)
	await _shot("%02d-arrival-card-verdant" % number)
	number += 1
	# The identity panel: here, then a neighbour.
	game.territories.card.visible = false
	game.territories.toggle()
	await _shot("%02d-identity-verdant" % number)
	number += 1
	game.territories.view("fantasia")
	await _shot("%02d-identity-neighbour-fantasia" % number)
	number += 1
	game.territories.close()
	# The world map: the territory square and the continent of emblems.
	game.set_physics_process(true)
	game._toggle_map()
	await _shot("%02d-map-territories" % number)
	number += 1
	print("PASS territory capture: %d frames -> %s" % [number - 1, output])
	quit(0)

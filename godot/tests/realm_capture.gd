extends SceneTree
## Actual X11/OpenGL frames of the realms and planets: each realm's main building under its own sky,
## the mythic variants, the realm dragons, the realm weapons, the star gate in the menu and the warp.
## godot --path godot --script res://tests/realm_capture.gd -- --realm-dir=<dir>

const MAIN := {"unterwelt": "Knochentor", "ueberwelt": "Windtempel", "himmel": "Lichttempel", "hoelle": "Schwefelzitadelle",
	"daemonenwelt": "Dämonenportal", "fantasia": "Pilzhaus", "selene": "Basis Selene", "xeno-prime": "Alienkapsel"}
const VIEW := {"unterwelt": [17.0, 4.0, 3.0], "ueberwelt": [26.0, 6.0, 5.0], "himmel": [32.0, 6.0, 5.0], "hoelle": [30.0, 7.0, 6.0],
	"daemonenwelt": [22.0, 5.0, 5.0], "fantasia": [16.0, 4.0, 3.0], "selene": [27.0, 6.0, 2.0], "xeno-prime": [18.0, 5.0, 4.0]}

var output := ""
var studio_only := false
var game: Node3D
var rows: Array = []

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/realms")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--realm-dir="): output = arg.trim_prefix("--realm-dir=")
		if arg == "--studio-only": studio_only = true
	_run.call_deferred()

func _shot(name: String) -> void:
	for frame in range(6): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if not image.is_empty():
		image.save_png(output.path_join(name + ".png"))
		rows.append(name)
		print("frame ", name)

func _view(eye: Vector3, target: Vector3, fov: float = 55.0) -> void:
	var to := target - eye
	game.camera_rig.position = eye
	game.camera_rig.rotation = Vector3(0, atan2(-to.x, -to.z), 0)
	game.camera_pitch.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	game.camera_arm.spring_length = 0.0
	game.camera.fov = fov
	game.terrain_stream.complete(eye, game.player.position)
	if game.wild_flora != null: game.wild_flora.complete(eye)

func _at(x: float, z: float) -> Vector3:
	return Vector3(x, game._ground(x, z), z)

## The direction the camera looks: toward the realm's moon or planet, the sun (eclipse, halo) or away
## from it (rainbow).
func _aim(id: String) -> Vector3:
	var spec: Dictionary = game.realm_sets.SKIES.get(id, {})
	var sun: Vector3 = game.sunlight.transform.basis.z
	if spec.has("rainbow"): return -sun
	# Heaven: the halo and rays at the edge of the frame rather than the sun in the middle.
	if spec.has("halo"): return sun.rotated(Vector3.UP, .55)
	var bodies: Array = spec.get("bodies", [])
	if not bodies.is_empty() and int(bodies[0][0]) != 3: return (bodies[0][2] as Vector3).normalized()
	return sun

func _index(id: String) -> int:
	for index in range(game.worlds.size()):
		if str(game.worlds[index].id) == id: return index
	return -1

## Flat open ground away from every point of interest, the outpost and the realm's buildings.
func _open_ground() -> Vector2:
	var avoid: Array = []
	for entry in game.open_world.pois: avoid.append(Vector2(entry.position.x, entry.position.z))
	var outpost: Variant = game._outpost_site()
	if outpost != null: avoid.append(outpost)
	for taken in game.realm_sets.taken: avoid.append(taken[0])
	for k in range(200):
		var angle := k * 2.399963
		var r := 90.0 + fmod(k * 37.0, 220.0)
		var p := Vector2(cos(angle), sin(angle)) * r
		var near := false
		for other in avoid: near = near or p.distance_to(other) < 45.0
		if near: continue
		var low := INF
		var high := -INF
		for q in [Vector2.ZERO, Vector2(18, 0), Vector2(-18, 0), Vector2(0, 18), Vector2(0, -18), Vector2(14, 14), Vector2(-14, 14)]:
			var h: float = game._ground(p.x + q.x, p.y + q.y)
			low = minf(low, h)
			high = maxf(high, h)
		if high - low < 1.6: return p
	return Vector2(0, 40)

func _hide_patrols() -> void:
	for patrol in game.patrols: (patrol.body as Node3D).position += Vector3(0, -80, 0)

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
	game.camera_arm.collision_mask = 0
	game.ui.visible = false
	var number := 9 if studio_only else 1
	for id in ([] if studio_only else MAIN.keys()):
		game._switch_world(_index(id))
		game.quality = 2
		game._apply_quality()
		for frame in range(3): await physics_frame
		_hide_patrols()
		var site: Node3D = game.realm_sets.sites.get(MAIN[id])
		if site == null and not game.realm_sets.sites.is_empty(): site = game.realm_sets.sites.values()[0]
		if site == null:
			print("no site in ", id)
			continue
		var view: Array = VIEW[id]
		var aim := _aim(id)
		var flat := Vector3(aim.x, 0, aim.z).normalized()
		var target := site.global_position + Vector3(0, float(view[2]), 0)
		var eye := target - flat * float(view[0])
		eye.y = maxf(game._ground(eye.x, eye.z) + 2.0, site.global_position.y + float(view[1]))
		if game.wild_flora != null and game.wild_flora.has_method("clear_around"): game.wild_flora.clear_around(eye, 6.0)
		_view(eye, target + Vector3(0, float(view[0]) * .22, 0), 62.0)
		await _shot("%02d-%s" % [number, id])
		number += 1
	# Studio shots on the Überwelt's open ground, the vegetation hidden.
	game._switch_world(_index("ueberwelt"))
	for frame in range(3): await physics_frame
	_hide_patrols()
	for node in game.world_root.find_children("*", "MultiMeshInstance3D", true, false): (node as Node3D).visible = false
	if game.wild_flora != null: game.wild_flora.visible = false
	var base := _open_ground()
	var holder := Node3D.new()
	game.world_root.add_child(holder)
	var kinds := [["mythic-demon", 1.15], ["mythic-seraph", 1.05], ["mythic-wraith", 1.0], ["mythic-xeno", 1.15], ["mythic-hydra-infernal", .7], ["mythic-hydra-abyss", .7], ["mythic-hydra-xeno", .7]]
	for k in range(kinds.size()):
		# The four fighters in front, the three hydras behind them.
		var x := base.x + ((k - 1.5) * 2.7 if k < 4 else (k - 5) * 5.6)
		var node: Node3D = game._model(str(kinds[k][0]), holder, _at(x, base.y - (6.0 if k >= 4 else 0.0)), "Idle")
		node.scale = Vector3.ONE * float(kinds[k][1])
		node.rotation.y = .3
		if k == 1: node.play_clip("Cast")
	await process_frame
	var center := _at(base.x + 1.0, base.y)
	_view(center + Vector3(-1.0, 2.4, 9.0), center + Vector3(-1.0, 1.9, -2.0), 60.0)
	await _shot("%02d-creatures" % number)
	number += 1
	holder.queue_free()
	# The eight realm dragons.
	var flight := Node3D.new()
	game.world_root.add_child(flight)
	var species := ["umbrath", "zephyra", "seraphis", "infernax", "azmodrak", "prismara", "selenox", "xenodrake"]
	for k in range(species.size()):
		var x := base.x + (k % 4 - 1.5) * 9.0
		var z := base.y - (k / 4) * 11.0
		var dragon: Node3D = game._model(species[k], flight, _at(x, z), "Idle")
		dragon.rotation.y = .55
	await process_frame
	_view(center + Vector3(-3.0, 6.5, 14.5), center + Vector3(0, 1.5, -5.0), 64.0)
	await _shot("%02d-dragons" % number)
	number += 1
	flight.queue_free()
	# The realm weapons upright in a row.
	var rack := Node3D.new()
	game.world_root.add_child(rack)
	var weapons := ["item-soulscythe", "item-seraphblade", "item-infernoaxe", "item-starlance", "item-prismblade"]
	var stand := _at(base.x, base.y)
	# A dark backdrop behind the rack.
	var backdrop := MeshInstance3D.new()
	var wall := BoxMesh.new()
	wall.size = Vector3(6, 4, .1)
	backdrop.mesh = wall
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color("#141a26")
	cloth.roughness = .9
	backdrop.material_override = cloth
	backdrop.position = stand + Vector3(0, 1.6, -.9)
	rack.add_child(backdrop)
	var floor := MeshInstance3D.new()
	var plate := BoxMesh.new()
	plate.size = Vector3(6, .1, 3)
	floor.mesh = plate
	floor.material_override = cloth
	floor.position = stand + Vector3(0, .05, .4)
	rack.add_child(floor)
	for k in range(weapons.size()):
		var weapon: Node3D = game.WeaponMesh.build(weapons[k])
		rack.add_child(weapon)
		weapon.position = stand + Vector3((k - 2) * .62, .4, 0)
		weapon.rotation = Vector3(0, .35, 0)
	await process_frame
	_view(stand + Vector3(0, 1.45, 2.6), stand + Vector3(0, 1.35, 0), 52.0)
	await _shot("%02d-weapons" % number)
	number += 1
	rack.queue_free()
	# The star gate in the travel tab, then the warp tunnel.
	game.ui.visible = true
	game._switch_world(_index("selene"))
	for frame in range(3): await physics_frame
	_hide_patrols()
	_view(game.player.position + Vector3(-6, 3, 8), game.player.position + Vector3(0, 2, 0), 60.0)
	game._toggle_menu()
	game.menu_tabs.current_tab = 0
	await process_frame
	await _shot("%02d-stargate" % number)
	number += 1
	game._toggle_menu()
	game.warp.overlay.visible = true
	game.warp.material.set_shader_parameter("tint", Color("#e03aff"))
	game.warp.material.set_shader_parameter("progress", .62)
	await _shot("%02d-warp" % number)
	print("PASS realm capture: %d frames -> %s" % [rows.size(), output])
	quit(0)

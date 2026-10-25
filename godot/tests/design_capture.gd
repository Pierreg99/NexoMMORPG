extends SceneTree
## Actual X11/OpenGL design frames: the four hover cars (hero shots and a lineup), both hyperplanes
## (parked and in flight), the three hyperfuture weapons in hand and two weapon specials, the Nexus
## Outpost, the Sky Tyrant, the Nexus Eye with the Overdrive HUD, and the world map.

const CarMesh = preload("res://scripts/hover_car_mesh.gd")
const HyperplaneMesh = preload("res://scripts/hyperplane_mesh.gd")

var output := ""
var rows: Array = []
var game: Node3D

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/design")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--design-dir="): output = arg.trim_prefix("--design-dir=")
	_run.call_deferred()

func _shot(name: String, frames: int = 4) -> void:
	for frame in range(frames): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if image.is_empty(): return
	image.save_png(output.path_join(name + ".png"))
	rows.append(name)

## Orbit camera: look at `target` from horizontal direction `yaw` (radians) at `distance`.
func _orbit(target: Vector3, yaw: float, pitch: float, distance: float) -> void:
	game.camera_rig.position = target
	game.camera_rig.rotation = Vector3(0, yaw, 0)
	game.camera_pitch.rotation.x = pitch
	game.camera_arm.spring_length = distance

func _flat_spot() -> Vector3:
	var plane: Dictionary = game.aircraft.planes[0] if not game.aircraft.planes.is_empty() else {}
	var at: Vector3 = (plane.root as Node3D).position if not plane.is_empty() else Vector3(-20, 0, 18)
	return Vector3(at.x, game._ground(at.x, at.z), at.z)

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("A real display is required.")
		quit(1)
		return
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
	var base := _flat_spot()
	var catalog: Array = game.vehicles.catalog
	# Hover cars: hero shots on the meadow beside the parked hyperplane.
	var showroom := base + Vector3(14, 0, 0)
	showroom.y = game._ground(showroom.x, showroom.z)
	game.player.position = showroom + Vector3(30, 0, 30)
	var lineup: Array = []
	for i in range(catalog.size()):
		var data: Dictionary = catalog[i]
		var built: Dictionary = CarMesh.build(str(data.id), data, 2, true)
		var car: Node3D = built.root
		game.world_root.add_child(car)
		car.position = showroom + Vector3(0, float(data.hoverHeight), 0)
		car.position.y = game._ground(car.position.x, car.position.z) + float(data.hoverHeight)
		car.rotation.y = .3
		(built.lights as ShaderMaterial).set_shader_parameter("thrust", .6)
		for plume in built.plumes: (plume as Node3D).scale = Vector3(1, .9, 1)
		_orbit(car.position + Vector3(0, .6, 0), .3 + .75, -.16, float(data.length) * 1.25)
		await _shot("car-%s" % data.id, 6)
		_orbit(car.position + Vector3(0, .5, 0), .3 + PI - .7, -.1, float(data.length) * 1.2)
		await _shot("car-%s-rear" % data.id, 3)
		car.visible = false
		lineup.append(built)
	for i in range(lineup.size()):
		var car: Node3D = lineup[i].root
		car.visible = true
		var spot := showroom + Vector3((i - 1.5) * 3.4, 0, 0)
		car.position = Vector3(spot.x, game._ground(spot.x, spot.z) + float(catalog[i].hoverHeight), spot.z)
		car.rotation.y = .5
	_orbit(showroom + Vector3(0, .6, 0), .85, -.28, 13.0)
	await _shot("cars-lineup", 6)
	for built in lineup: (built.root as Node3D).queue_free()
	# Hyperplanes: parked and in flight.
	var hangar := base + Vector3(-16, 0, 6)
	for i in range(game.aircraft.catalog.size()):
		var data: Dictionary = game.aircraft.catalog[i]
		var built: Dictionary = HyperplaneMesh.build(str(data.id), data, 2, true)
		var plane: Node3D = built.root
		game.world_root.add_child(plane)
		plane.position = Vector3(hangar.x, game._ground(hangar.x, hangar.z) + .05, hangar.z)
		plane.rotation.y = .4
		(built.lights as ShaderMaterial).set_shader_parameter("thrust", .4)
		_orbit(plane.position + Vector3(0, 1.4, 0), .4 + .8, -.18, float(data.length) * 1.35)
		await _shot("plane-%s" % data.id, 6)
		plane.position.y += 22.0
		plane.rotation = Vector3(-.12, .4, .45)
		(built.lights as ShaderMaterial).set_shader_parameter("thrust", 1.0)
		for plume in built.plumes:
			(plume as Node3D).scale = Vector3(1, 3.2, 1)
			(plume as Node3D).position.z = float(plume.get_meta("nozzle")) - 1.6
		_orbit(plane.position + Vector3(0, 1.2, 0), .4 + 2.3, .08, float(data.length) * 1.5)
		await _shot("plane-%s-flight" % data.id, 6)
		plane.queue_free()
	# Weapons in hand.
	var stand := base + Vector3(4, 0, -10)
	stand.y = game._ground(stand.x, stand.z)
	game.player.position = stand + Vector3(0, .02, 0)
	game.visual.rotation.y = 0.0
	for id in ["item-plasmablade", "item-gravhammer", "item-pulsespear"]:
		game.inventory[id] = 1
		game.equipped = id
		game._apply_avatar()
		for frame in range(3): await process_frame
		var animator: AnimationPlayer = game._animation_player(game.visual)
		if animator != null:
			for clip in animator.get_animation_list():
				if str(clip).ends_with("Idle"): animator.play(clip)
			animator.seek(.4, true)
			animator.speed_scale = 0.0
		game.pose.guard = .7
		_orbit(stand + Vector3(0, 1.15, 0), .65, -.06, 2.9)
		await _shot("weapon-%s" % id.trim_prefix("item-"), 5)
		game.pose.guard = 0.0
	# Weapon specials.
	game.combat._special("quake", 40.0, Color("#9b7bff"), Vector3.FORWARD)
	game.fx.update(.25)
	_orbit(stand + Vector3(0, 1.0, 0), .9, -.42, 9.0)
	await _shot("special-gravbeben", 3)
	game.fx.update(30.0)
	game.equipped = "item-plasmablade"
	game._apply_avatar()
	game.combat._special("wave", 40.0, Color("#4ff3ff"), Vector3(0, 0, 1))
	game.fx.update(.18)
	_orbit(stand + Vector3(0, 1.0, 2.0), .9, -.3, 8.0)
	await _shot("special-plasmawelle", 3)
	game.fx.update(30.0)
	# Nexus Outpost.
	var outpost: Variant = game._outpost_site()
	if outpost != null:
		var site := Vector3(outpost.x, game._ground(outpost.x, outpost.y), outpost.y)
		_orbit(site + Vector3(0, 9, 0), .5, -.08, 30.0)
		await _shot("outpost", 6)
	# Sky Tyrant over its arena.
	game._progress_for("auralis").anchors = 7
	game.dragons.update(.016)
	if not game.dragons.tyrant.is_empty():
		var body: Node3D = game.dragons.tyrant.body
		body.position = game.dragons.arena + Vector3(0, 10, 0)
		game.dragons.tyrant.label.visible = false
		_orbit(game.dragons.arena + Vector3(0, 6, 0), 2.4, .05, 24.0)
		await _shot("sky-tyrant", 6)
	# Nexus Eye and the Overdrive HUD in a normal gameplay view.
	game.ui.visible = true
	game.title_cards = false
	game.player.position = stand
	game.ultimates.add_charge(100.0)
	game.eye.toggle()
	game.set_physics_process(true)
	for frame in range(20): await physics_frame
	game.set_physics_process(false)
	_orbit(stand + Vector3(0, 1.5, 0), -1.2, -.2, 6.0)
	await _shot("nexus-eye-hud", 6)
	game.eye.toggle()
	game._toggle_map()
	await _shot("world-map", 4)
	var report := {"status": "rendered", "engine": Engine.get_version_info().string, "renderer": RenderingServer.get_video_adapter_name(), "images": rows,
		"scope": "Actual X11/OpenGL Compatibility design frames at Cinematic quality in Auralis Basin. Software rendering; no Android device or FPS acceptance."}
	var file := FileAccess.open(output.path_join("design.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "  "))
	print("PASS design capture: %d frames" % rows.size())
	game.queue_free()
	await process_frame
	quit(0)

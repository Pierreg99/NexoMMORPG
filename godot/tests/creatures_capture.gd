extends SceneTree
## Actual X11/OpenGL frames of the procedural creatures: every animal species mid-stride, the stag at a
## gallop, the raptor in flight, a fox close-up, a fairy close-up and the fairy ring in Auralis, and the
## six Nexus Warden designs side by side (front and back).

const DreadDragon = preload("res://scripts/dread_dragon.gd")
const Beast = preload("res://scripts/beast.gd")
const Fairy = preload("res://scripts/fairy.gd")
const NexusWarden = preload("res://scripts/nexus_warden.gd")

var output := ""
var rows: Array = []
var game: Node3D

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/creatures")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--creatures-dir="): output = arg.trim_prefix("--creatures-dir=")
	_run.call_deferred()

func _shot(name: String) -> void:
	for frame in range(4): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if not image.is_empty():
		image.save_png(output.path_join(name + ".png"))
		rows.append(name)
		print("frame ", name)

func _look(target: Vector3, yaw: float, pitch: float, distance: float, fov: float = 50.0) -> Vector3:
	game.camera_rig.position = target
	game.camera_rig.rotation = Vector3(0, yaw, 0)
	game.camera_pitch.rotation.x = pitch
	game.camera_arm.spring_length = distance
	game.camera.fov = fov
	return target + Basis(Vector3.UP, yaw) * (Basis(Vector3.RIGHT, pitch) * Vector3(0, 0, distance))

func _bounds(node: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var part: AABB = (child as MeshInstance3D).get_aabb()
		box = part if first else box.merge(part)
		first = false
	return box

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	await process_frame
	game.quality = 2
	game._apply_quality()
	game._switch_world(0)
	for frame in range(8): await physics_frame
	game.set_physics_process(false)
	game.ui.visible = false
	for target in game.enemies + game.patrols: target.label.visible = false
	# The fairy ring in Auralis with its four fairies dancing.
	var ring: Vector3 = game.fairy_ring.center
	game.player.position = ring + Vector3(1.2, 0, 9.5)
	game.visual.rotation.y = PI + .2
	game.fairy_ring.update(0.0)
	for step in range(30): game.fairy_ring.update(.05)
	_look(ring + Vector3(0, 1.0, 0), .25, -.22, 6.2, 52.0)
	await _shot("fairy-ring")
	game.visual.visible = false
	var stage := Vector3(-30, 0, 18)
	stage.y = game._ground(stage.x, stage.z)
	game.player.position = stage + Vector3(60, 0, 0)
	# A fairy close-up.
	var fairy: Node3D = Fairy.new()
	game.world_root.add_child(fairy)
	fairy.position = stage + Vector3(0, 1.2, 0)
	fairy.rotation.y = .5
	fairy.setup({"skin": Color("#f6dcc8"), "hair": Color("#f4a9c8"), "dress": Color("#ff8fb8"), "wing": Color("#ffd0f0"), "glow": Color("#ff9ad0")}, 2)
	fairy.animate(.37)
	_look(stage + Vector3(0, 1.45, 0), .5 + .45, -.08, .95, 40.0)
	await _shot("fairy-closeup")
	fairy.free()
	# Every animal species mid-stride, three-quarter view, framed to its size.
	var facing := .4
	for key in Beast.SPECIES:
		var holder := Node3D.new()
		game.world_root.add_child(holder)
		holder.position = stage
		holder.rotation.y = facing
		var flying: bool = str(Beast.SPECIES[key].kind) == "bird"
		var beast: Node3D = game._beast(str(key), holder, Vector3(0, 1.4 if flying else 0.0, 0))
		var box := _bounds(beast)
		var size := maxf(box.size.y, maxf(box.size.z, box.size.x * .8))
		var center: Vector3 = stage + Basis(Vector3.UP, facing) * (beast.position + box.get_center())
		var eye := _look(center, facing + .95, -.12, maxf(size * (1.6 if flying else 2.1), 1.1), 40.0)
		DreadDragon.watch = eye
		var clip := "Fly" if flying else ("Idle" if str(Beast.SPECIES[key].kind) == "frog" else "Walk")
		beast.pose_at(clip, .3)
		await _shot(str(key).trim_prefix("fauna-").trim_prefix("mount-"))
		if key == "fauna-stag":
			beast.pose_at("Run", .2)
			_look(center, facing + 1.45, -.06, size * 2.3, 40.0)
			await _shot("stag-run")
		if key == "fauna-fox":
			eye = _look(stage + Basis(Vector3.UP, facing) * Vector3(0, .28, .3), facing + .6, -.1, .95, 40.0)
			DreadDragon.watch = eye
			beast.pose_at("Idle", .6)
			await _shot("fox-closeup")
		holder.free()
	# The six Nexus Warden designs in a line, front and back.
	var line := Node3D.new()
	game.world_root.add_child(line)
	line.position = stage
	var accents := [Color("#7fd3ff"), Color("#ffb04a"), Color("#ff4a3a"), Color("#c33a3a"), Color("#f2d48a"), Color("#a07bff")]
	for i in range(NexusWarden.STYLES.size()):
		var style: String = NexusWarden.STYLES.keys()[i]
		var holder := Node3D.new()
		line.add_child(holder)
		holder.position = Vector3((i - 2.5) * 2.3, game._ground(stage.x + (i - 2.5) * 2.3, stage.z) - stage.y, 0)
		var warden: Node3D = game._warden(holder, {"boss": false, "accent": accents[i], "style": style})
		warden.pose_at("Idle", 1.0 + i * .3)
	var eye := _look(stage + Vector3(0, 1.5, 0), 0.0, -.05, 9.8, 50.0)
	DreadDragon.watch = eye
	for holder in line.get_children(): (holder.get_child(0) as Node3D).pose_at("Idle", 1.0)
	await _shot("wardens-front")
	_look(stage + Vector3(0, 1.5, 0), PI, -.05, 9.8, 50.0)
	await _shot("wardens-back")
	_look(stage + Vector3(-2.3 * 1.5, 2.25, 0), .2, -.04, 2.4, 45.0)
	await _shot("wardens-helms-left")
	_look(stage + Vector3(2.3 * 1.5, 2.25, 0), -.2, -.04, 2.4, 45.0)
	await _shot("wardens-helms-right")
	print("PASS creatures capture: %d frames -> %s" % [rows.size(), output])
	quit(0)

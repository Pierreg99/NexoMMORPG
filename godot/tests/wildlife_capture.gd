extends SceneTree
## Matched OpenGL close-ups. The animals, ground, sky and light are all from the game.
## Run with --fixed-fps 60 --resolution 1024x576. See docs/qa/GODOT_WILDLIFE.md.
const DD = preload("res://scripts/dread_dragon.gd")
# id, clip, seconds, focus, camera azimuth, elevation, distance
const SHOTS := {
	"fox": ["fauna-fox", "Idle", 1.1, Vector3(0, .28, .04), 1.06, .12, 1.25],
	"portrait": ["fauna-fox", "Idle", .2, Vector3(0, .4, .435), .35, .065, .54],
	"stag": ["fauna-stag", "Walk", .36, Vector3(0, 1.15, .29), 1.08, .045, 3.95],
	"gallop": ["fauna-stag", "Run", .21, Vector3(0, 1.15, .29), 1.5, .08, 4.1],
	"falcon": ["fauna-bird", "Fly", .25, Vector3(0, .23, -.05), .48, .33, 1.95],
	"frog": ["fauna-frog", "Idle", .31, Vector3(0, .062, .038), .68, .28, .312],
	"beetle": ["fauna-beetle", "Walk", .43, Vector3(0, .09, .03), .79, .38, .465],
	"shell": ["fauna-beetle", "Walk", .43, Vector3(0, .079, .032), .91, .39, .595],
	"leap": ["fauna-frog", "Hop", .37, Vector3(0, .307, -.066), 1.33, .3, .56],
	"glide": ["fauna-bird", "Fly", 2.45, Vector3(0, .2, -.09), .6, .5, 2.28],
	"ember": ["mount-emberhound", "Idle", .52, Vector3(0, 1.0, .0), 1.08, .1, 3.65],
	"tide": ["mount-tidestrider", "Idle", .52, Vector3(0, 1.1, -.02), 1.18, .07, 4.25],
}
var out := ProjectSettings.globalize_path("res://../build/wildlife-views")
var only := PackedStringArray()
var profile := -1
var game: Node3D
var failed := false

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): out = arg.trim_prefix("--out=")
		if arg.begins_with("--only="): only = arg.trim_prefix("--only=").split(",")
		if arg.begins_with("--profile="): profile = int(arg.trim_prefix("--profile="))
	_run.call_deferred()

func _shoot(key: String, eye: Vector3, focus: Vector3) -> void:
	var dir := focus - eye
	game.camera_rig.position = eye
	game.camera_rig.rotation = Vector3(0, atan2(-dir.x, -dir.z), 0)
	game.camera_pitch.rotation.x = atan2(dir.y, Vector2(dir.x, dir.z).length())
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	if frame.is_empty() or frame.save_jpg(out.path_join(key + ".jpg"), .94) != OK: failed = true
	print("Shot ", key)

func _family(stage: Vector3) -> void:
	var family: Array[Node3D] = []
	for pose in [["stag", -1.6, -.38, .56, 1.0, "Alert", .52],
			["hind", 1.48, -.35, -.81, .87, "Graze", 2.1],
			["fawn", -.16, .91, .89, .62, "Walk", .28]]:
		var at: Vector3 = stage + Vector3(pose[1], 0, pose[2])
		at.y = game._ground(at.x, at.z)
		var beast: Node3D = game._beast("fauna-stag", game.world_root, at)
		beast.set_coat(pose[0])
		beast.rotation.y = pose[3]
		beast.scale = Vector3.ONE * pose[4]
		beast.pose_at(pose[5], pose[6])
		family.append(beast)
	await _shoot("family", stage + Vector3(.35, 1.59, 5.26), stage + Vector3.UP * 1.03)
	for beast in family: beast.free()

## Use the real photo menu, spring arm and camp resident, independent of
## the staged comparisons below. Save the HUD as the player sees it.
func _photo_menu() -> void:
	for step in 79: game.wilds.tick(1.0 / 30.0)
	game._toggle_photo()
	for i in game.photo_subjects.size():
		if game.photo_subjects[i].id != "fauna-fox": continue
		game.photo_motif.select(i + 1)
		game.photo_motif.item_selected.emit(i + 1)
		for frame in 4: await process_frame
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		if frame.is_empty() or frame.save_jpg(out.path_join("photomode.jpg"), .94) != OK: failed = true
		print("Shot photomode")
		game._toggle_photo()
		return
	failed = true
	game._toggle_photo()

func _run() -> void:
	if DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(out) != OK:
		quit(1)
		return
	seed(50021)
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	await RenderingServer.frame_post_draw
	# The matched comparison keeps the original startup lighting and
	# resolution with detailed actors. An explicit profile applies all options.
	if profile == -1: game.quality = 2
	else:
		game.display.use_profile(profile)
		game._apply_quality()
	game.clock = 5.0
	game.solar.hour = 14
	game.solar.apply(true)
	if only.has("photomode"):
		game.terrain_stream.complete(game.player.position, game.player.position)
		game.wild_flora.complete(game.player.position)
		await _photo_menu()
	game.visual.hide()
	game.ui.hide()
	for actor in game.enemies + game.patrols: actor.label.hide()
	game.camera_arm.spring_length = 0.0
	game.camera_arm.collision_mask = 0
	game.camera.fov = 40
	game.camera.near = .012
	var stage := Vector3(-30, game._ground(-30, 18), 18)
	game.terrain_stream.complete(stage, game.player.position)
	game.wild_flora.complete(stage)
	DD.watch = Vector3.INF
	for key in SHOTS:
		if not only.is_empty() and not only.has(key): continue
		var shot: Array = SHOTS[key]
		var at := stage + (Vector3.UP * 1.8 if shot[0] == "fauna-bird" else Vector3.ZERO)
		var beast: Node3D = game._beast(shot[0], game.world_root, at)
		beast.pose_at(shot[1], shot[2])
		var focus: Vector3 = at + shot[3]
		var eye: Vector3 = focus + Basis(Vector3.UP, shot[4]) * (Basis(Vector3.RIGHT, -float(shot[5])) * Vector3.BACK) * float(shot[6])
		await _shoot(key, eye, focus)
		beast.free()
	if only.is_empty() or only.has("family"): await _family(stage)
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed else 0)

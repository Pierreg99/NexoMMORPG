extends SceneTree
## Inspect the actual procedural meshes and joints, then run fixed physics
## steps against the same 24 terrain fields used by the game. No normal save.
const Beast = preload("res://scripts/beast.gd")
const Gait = preload("res://scripts/animal_gait.gd")
const Wildlife = preload("res://scripts/wildlife.gd")
const Sound = preload("res://scripts/soundscape.gd")
var checks := 0
var failures := 0
var game: Node3D
var worst_plant := 0.0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		push_error("Wildlife: " + label)
	return ok

## Compose fresh local transforms. Global bone matrices can remain cached
## until the next render update when sampling several poses in one frame.
func _joint(node: Beast, name: String) -> Vector3:
	var i: int = node.rig.index[name]
	var point := Vector3.ZERO
	while i >= 0:
		point = node.skeleton.get_bone_pose(i) * point
		i = node.skeleton.get_bone_parent(i)
	return point

func _plant(node: Beast, run: bool) -> void:
	var duration := Gait.period(node.spec, run)
	var phases: Array = Gait.RUN if run else Gait.WALK
	var end: float = Gait.STANCE[int(run)]
	var worst := .0
	for i in 4:
		var name: String = node.rig.legs[i].names.back()
		var rest: Vector3 = node.rig.pos[name]
		for step in 33:
			var phase := end * step / 32.0
			node.pose_at("Run" if run else "Walk", (1.0 + phase - phases[i]) * duration)
			var travel := Vector3.BACK * node.natural_speed(run) * duration * (phase - .5 * end)
			var error := _joint(node, name) + travel - rest
			worst = maxf(worst, error.length())
	worst_plant = maxf(worst_plant, worst)
	_check(worst < .001, "%s %s planted foot %.3f mm" % [node.id, node.clip, worst * 1000])

func _rigs() -> void:
	for id in Beast.SPECIES:
		var node := Beast.new()
		node.setup(id, 0)
		root.add_child(node)
		var count := 0
		for quality in [0, 2]:
			node.set_quality(quality, false)
			var triangles := 0
			var weighted := {}
			for piece in node.skeleton.get_children():
				var mesh: ArrayMesh = piece.mesh
				triangles += mesh.surface_get_array_index_len(0) / 3
				var data := mesh.surface_get_arrays(0)
				var bones: PackedInt32Array = data[Mesh.ARRAY_BONES]
				var weights: PackedFloat32Array = data[Mesh.ARRAY_WEIGHTS]
				for i in bones.size():
					if weights[i] > .01: weighted[bones[i]] = true
			_check(node.skeleton.get_child_count() in [3, 4], id + " material count")
			_check(triangles > count and triangles <= (3750 if quality == 0 else 7600), "%s tier %d: %d triangles" % [id, quality, triangles])
			count = triangles
			_check(node.parts.has("eye") and node.parts.eye.mesh.surface_get_array_len(0) > 20, id + " visible eye geometry")
			if id == "fauna-beetle":
				_check(weighted.has(node.rig.index.antenna_r) and weighted.has(node.rig.index.antenna_l), "both antennae follow their bones")
			if id == "fauna-frog":
				for limb in ["hand_l", "hand_r", "toe_l", "toe_r"]:
					_check(weighted.has(node.rig.index[limb]), "webbed foot " + limb)
			var valid := true
			for clip in ["Idle", "Alert", "Graze", "Walk", "Run", "Fly", "Hop", "Jump", "Attack_A", "Death"]:
				node.pose_at(clip, .37)
				for i in node.skeleton.get_bone_count():
					if not node.skeleton.get_bone_pose(i).is_finite(): valid = false
			_check(valid, id + " finite bone transforms")
		if node.spec.kind == "quad":
			_plant(node, false)
			_plant(node, true)
		if id == "fauna-frog":
			node.pose_at("Hop", .0)
			_check(is_zero_approx(node.step_distance(.15)), "frog planted through takeoff")
			node.pose_at("Hop", .15)
			_check(is_equal_approx(node.step_distance(.45), .55), "hop length")
			node.pose_at("Hop", .6)
			_check(is_zero_approx(node.step_distance(.54)), "frog planted through landing and interval boundary")
			_check(is_equal_approx(node.step_distance(2.0), 1.1), "multiple hop intervals")
		node.free()
	print("Largest foot error on a level straight stride: %.5f mm" % (1000 * worst_plant))

func _step(count: int) -> void:
	for frame in count: game.wilds.tick(1.0 / 30.0)

func _audio() -> void:
	var sound: Sound = game.soundscape
	var at: Vector3 = game.player.position + Vector3.RIGHT * 4.0
	for id in Sound.CALLS:
		var clip: AudioStreamOggVorbis = Sound.CALLS[id][0]
		_check(not clip.loop and clip.get_length() > .2 and clip.get_length() < 1.5, id + " short local call")
	_check(not sound.animal_call("fauna-frog", at + Vector3.RIGHT * 20.0), "out of range")
	_check(sound.animal_call("fauna-stag", at) and sound.wildlife_voice.position == at, "positional alarm")
	_check(not sound.animal_call("fauna-fox", at), "one voice for a herd")
	sound.ambience = 0.0
	sound.update(6.0)
	_check(not sound.wildlife_voice.playing and not sound.animal_call("fauna-fox", at), "ambience mute and ongoing playback")
	sound.ambience = .55
	game.photo = true
	_check(not sound.animal_call("fauna-fox", at), "photo mode blocks calls")
	game.photo = false
	_check(sound.animal_call("fauna-fox", at), "resume after cooldown")
	sound.bind()
	_check(not sound.wildlife_voice.playing and sound.wildlife_delay == 0.0, "travel clears calls")

func _photos() -> void:
	var old_lens := Vector3(game.camera.near, game.camera.fov, game.camera_arm.spring_length)
	var old_rig: Transform3D = game.camera_rig.transform
	var layers: int = game.camera.cull_mask
	var captions: Array = game.find_children("*", "Label3D", true, false)
	_check(not captions.is_empty() and captions.all(func(label): return (label.layers & layers) != 0), "gameplay camera includes world text")
	game._toggle_photo()
	_check(captions.all(func(label): return (label.layers & game.camera.cull_mask) == 0), "hide every world caption in photo mode")
	var late: Label3D = game._new_world_caption()
	_check((late.layers & game.camera.cull_mask) == 0, "also omit newly spawned captions")
	late.free()
	game.photo_tools.button_pressed = true
	game.photo_tools.pressed.emit()
	game._refresh_ui()
	_check(not game.photo_panel.visible and game.restore_button.visible, "unobstructed preview retains the exit button")
	game.photo_tools.button_pressed = false
	game.photo_tools.pressed.emit()
	_check(game.photo_panel.visible and game.photo_tools.visible, "show photo controls again")
	var animals: Array = game.photo_subjects
	if _check(animals.size() >= 5 and game.photo_motif.item_count == animals.size() + 1, "nearby subjects in photo menu"):
		var before: Transform3D = animals[0].transform
		var clock: float = animals[0].time
		for i in animals.size():
			var node: Beast = animals[i]
			game.photo_motif.select(i + 1)
			game.photo_motif.item_selected.emit(i + 1)
			_check(game.photo_animal == node and not game.photo_pose.visible, "animal selected " + node.id)
			var last := .0
			for shot in 3:
				game._set_photo_shot(shot)
				_check(game.camera_rig.position.distance_to(node.position) < 3.2 and game.camera_arm.spring_length > last, "framed " + node.id)
				last = game.camera_arm.spring_length
		_step(6)
		_check(animals[0].transform == before and animals[0].time == clock, "photo holds both motion and animation")
		game.photo_motif.item_selected.emit(0)
		_check(game.photo_animal == null and game.photo_pose.visible, "return to character")
		game.photo_motif.item_selected.emit(1)
	game._toggle_photo()
	_check(game.camera.cull_mask == layers, "restore camera layers on exit")
	_check(old_lens == Vector3(game.camera.near, game.camera.fov, game.camera_arm.spring_length), "restore near clip, FOV and spring arm")
	_check(old_rig.is_equal_approx(game.camera_rig.transform) and game.photo_subjects.is_empty(), "restore camera and release subjects")

func _encounter() -> void:
	var wild: Wildlife = game.wilds
	var fox: Dictionary = game.wildlife.front()
	var node: Beast = fox.node
	var herd := wild.deer
	var camp: Vector3 = game.player.position
	_step(105)
	_check(node.clip == "Graze", "a calm fox sniffs the ground")
	game.player.position = node.position + Vector3.RIGHT * 6.0
	_step(3)
	_check(node.clip == "Alert" and fox.state == "watch", "approaching quietly alerts an animal")
	game.player.velocity = Vector3.RIGHT * 7.0
	var start := node.position
	_step(30)
	_check(node.clip == "Run" and node.position.distance_to(game.player.position) > start.distance_to(game.player.position), "running is heard further away")
	game.player.velocity = Vector3.ZERO
	game.player.position = camp
	_step(107)
	_check(fox.state != "flee", "settles after the traveler leaves")
	if not _check(herd.size() == 3, "complete family"): return
	_check(herd[1].node.parts.horn.mesh == herd[2].node.parts.horn.mesh and herd[0].node.parts.horn.mesh != herd[1].node.parts.horn.mesh, "only stag has antlers")
	_check(herd[2].node.hide_material.get_shader_parameter("spots") == 1.0 and herd[1].node.hide_material.get_shader_parameter("spots") == 0.0, "independent dappled coat")
	game.player.position = herd[2].node.position + Vector3.RIGHT
	_step(3)
	_check(herd.all(func(e): return e.state == "flee" and e.node.clip == "Run"), "an alarm at the calf reaches both adults")
	game.menu_open = true
	var paused := node.transform
	var time := node.time
	_step(6)
	_check(node.transform == paused and node.time == time, "menu freezes ground and skeleton")
	game.menu_open = false
	var high: Mesh = herd[2].node.parts.horn.mesh
	game.quality = 0
	game.reduced_motion = true
	game._apply_quality()
	_check(wild.contacts.visible and wild.contacts.multimesh.instance_count == 10, "one mobile batch for all grounded animals")
	game.settings.shadows = 1
	wild.settings(0, true)
	_check(not wild.contacts.visible, "explicit shadow off")
	game.settings.shadows = 0
	wild.settings(0, true)
	var bird: Beast = game.wildlife.back().node
	var flying := bird.transform
	var held: Transform3D = herd[2].node.transform
	_step(30)
	_check(herd[2].node.transform == held and herd[2].node.clip == "Idle" and bird.transform == flying, "reduced motion parks herd and birds")
	_check(herd[2].node.parts.horn.mesh != high and herd[2].node.parts.horn.mesh == herd[1].node.parts.horn.mesh, "hot swap to antler-free mobile mesh")
	game.reduced_motion = false
	game.quality = 2
	game._apply_quality()
	_step(1)
	_check(not wild.contacts.visible, "no contact batch alongside shadow maps")
	_check(herd[2].node.parts.horn.mesh == high and herd[2].node.coat == "fawn", "cached detail restored without losing coat")
	_check(bird.position.distance_to(flying.origin) < .24 and bird.position != flying.origin, "resume from held flight position")
	game.player.position = camp
	# Exercise the catch-up thresholds without manufacturing an alarm.
	var mother := Wildlife._xz(herd[1].node.position)
	var young: Dictionary = herd[2]
	wild._forage(young, mother + Vector2.RIGHT * 5.0)
	_check(young.state == "follow" and young.target == mother and young.node.clip == "Run", "a separated calf catches up")
	wild._forage(young, mother + Vector2.RIGHT * 3.2)
	_check(young.state == "follow", "calf keeps following through the threshold")
	wild._forage(young, mother + Vector2.RIGHT * 2.4)
	_check(young.state != "follow" and young.node.clip != "Run", "calf slows down near its mother")

func _trail() -> void:
	var wild: Wildlife = game.wilds
	var heads: int = game.wildlife.size()
	var origins := {}
	for entry in game.wildlife: origins[entry.node] = entry.node.position
	var at := Vector2(280, 130)
	game.player.position = Vector3(at.x, game._ground(at.x, at.y), at.y)
	# Out-of-range travelers cannot pull a resident out of a camera shot.
	wild.browse_in = 0.0
	_step(1)
	_check(wild.roamers.all(func(e): return e.node.position == origins[e.node]), "protect the previous camera position")
	game.camera_rig.position = game.player.position + Vector3.UP * 1.5
	_step(175)
	var arrived := 0
	for entry in wild.roamers:
		if entry.node.position.distance_to(game.player.position) < 52.0:
			arrived += 1
			_check(wild.safe(Wildlife._xz(entry.node.position)), "new range has dry terrain")
	_check(arrived > 0 and heads == game.wildlife.size(), "trail wildlife without extra actors")

## Close in on the calf from a changing direction, then leave. Independent
## escape headings used to put the calf tens of metres from the hind.
func _family_run(wild: Wildlife, id: String) -> void:
	if wild.deer.size() != 3: return
	var hind: Beast = wild.deer[1].node
	var calf: Beast = wild.deer[2].node
	var spread := 0.0
	var clearance := INF
	var alarm := false
	var origin := calf.position
	for frame in 330:
		var t := frame / 30.0
		if t < 5.2:
			var dir := Vector2.RIGHT.rotated(1.72 + minf(t, 4.0) * .35)
			var radius := lerpf(12.0, .75, smoothstep(.0, 3.8, t))
			game.player.position = calf.position + Vector3(dir.x, 0, dir.y) * radius
			game.player.velocity = Vector3.RIGHT * 6.6
		else:
			game.player.position = Vector3.UP * 55.0
			game.player.velocity = Vector3.ZERO
		_step(1)
		if calf.clip == "Run" and hind.clip == "Run": alarm = true
		spread = maxf(spread, calf.position.distance_to(hind.position))
		for i in 3:
			var a: Beast = wild.deer[i].node
			var b: Beast = wild.deer[(i + 1) % 3].node
			var distance := Wildlife._xz(a.position).distance_to(Wildlife._xz(b.position))
			clearance = minf(clearance, distance / (a.scale.x + b.scale.x))
	_check(alarm and calf.position.distance_to(origin) > 3.0, id + " family escapes")
	_check(spread < wild.deer[2].sense.x, "%s calf remains within sight (%.2f m)" % [id, spread])
	_check(clearance > .6, "%s deer pass without overlap (%.2f)" % [id, clearance])
	_check(wild.deer.all(func(member): return member.state != "flee"), id + " herd settles")
	print("Family ", id, " widest gap ", snappedf(spread, .01), " m")

func _region() -> void:
	var id := str(game.worlds[game.selected_world].id)
	var wild: Wildlife = game.wilds
	var walkers: Array = game.wildlife.filter(func(e): return not e.flying)
	var expected := 3 if wild.biome in [0, 1, 4, 6, 7, 8] else 0
	_check(walkers.size() == 5 + expected and game.wildlife.size() == walkers.size() + 4, id + " population")
	_check(wild.deer.size() == expected, id + " herd")
	if walkers.is_empty(): return
	if wild.biome == 1: _check(walkers.front().node.coat == "winter", id + " snow coat")
	var pick: Beast = walkers.front().node
	game.player.position = pick.position + Vector3.RIGHT * .5
	# Start frogs facing the traveler and verify the first jump goes away.
	if pick.id == "fauna-frog": walkers.front().heading = Vector2.RIGHT
	var start := pick.position
	var safe := true
	var valid := true
	for frame in 150:
		if frame == 56: game.player.position = Vector3.ZERO
		_step(1)
		if frame == 22 and pick.id == "fauna-frog":
			_check(pick.position.x < start.x - .18, id + " turns before the first escape hop")
		if frame % 6 != 0: continue
		for entry in game.wildlife:
			var at: Vector3 = entry.node.position
			if not at.is_finite(): valid = false
			var floor_y: float = game._ground(at.x, at.z)
			if entry.flying:
				if at.y < floor_y + 2.7: valid = false
			else:
				if not wild.safe(Vector2(at.x, at.z)): safe = false
				if absf(at.y - floor_y) > .001: valid = false
	_check(pick.position.distance_to(start) > .08, id + " startled animal moves")
	_check(safe, id + " walkable dry land outside obstacles")
	_check(valid, id + " ground contact and flight clearance")
	_check(not wild.safe(Vector2(wild.radius + 3.0, 0)), id + " boundary")
	_family_run(wild, id)
	print("Wildlife: ", id, " ground ", walkers.size(), " birds ", game.wildlife.size() - walkers.size())

func _run() -> void:
	_rigs()
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	game.save_path = "user://nexo_wildlife_%d.json" % OS.get_process_id()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	for id in ["hyper-dimension", "quantum-realms", "devil-haze-sky"]:
		game.progress[id] = {"anchors": 7, "claimed": true, "defeated": 7, "boss_defeated": false}
	await process_frame
	_audio()
	_photos()
	_encounter()
	_trail()
	_check(game.worlds.size() == 24, "all terrain fields")
	for i in game.worlds.size():
		if not _check(game._switch_world(i), "region %d loads" % i): continue
		await process_frame
		_region()
	game.queue_free()
	await process_frame
	await process_frame
	print("Wildlife: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

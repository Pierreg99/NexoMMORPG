extends SceneTree
## Worldscale acceptance in the actual game scene: flora budgets, clearings, physical walking
## routes, patrol/experience rules and isolated save continuation. Headless; no frame or FPS claim.

const Rules = preload("res://scripts/world_rules.gd")
const BiomeFlora = preload("res://scripts/biome_flora.gd")
var game: Node3D
var failures: Array = []
var rows: Array = []
var report_path := ""

func _initialize() -> void:
	report_path = ProjectSettings.globalize_path("res://../build/worldscale/worldscale-test.json")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--worldscale-report="): report_path = arg.trim_prefix("--worldscale-report=")
	_run.call_deferred()

func _require(condition: bool, message: String) -> bool:
	if not condition:
		failures.append(message)
		push_error("Worldscale failed: " + message)
	return condition

func _new_game() -> void:
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	game.save_path = "user://nexo_worldscale_%d.json" % OS.get_process_id()
	root.add_child(game)
	for id in ["hyper-dimension", "quantum-realms", "devil-haze-sky"]: game.progress[id] = {"anchors": 7, "claimed": true, "defeated": 7, "boss_defeated": false}

func _walk(from: Vector2, to: Vector2, reach: float) -> bool:
	# Physical CharacterBody3D movement against terrain, trunk and boulder colliders.
	game.player.position = Vector3(from.x, game._ground(from.x, from.y) + .3, from.y)
	game.player.velocity = Vector3.ZERO
	for frame in range(420):
		var at := Vector2(game.player.position.x, game.player.position.z)
		if at.distance_to(to) <= reach: return true
		var direction := (to - at).normalized() * 7.0
		game.player.velocity.x = direction.x
		game.player.velocity.z = direction.y
		game.player.velocity.y = 0.0 if game.player.is_on_floor() else game.player.velocity.y - 18.0 / 60.0
		game.player.move_and_slide()
		await physics_frame
	return false

func _run() -> void:
	_new_game()
	await process_frame
	game.set_physics_process(false)
	for index in range(game.worlds.size()):
		var id := str(game.worlds[index].id)
		var started := Time.get_ticks_usec()
		if not _require(game._switch_world(index), "Region loads: " + id): continue
		var build_ms := (Time.get_ticks_usec() - started) / 1000.0
		var flora: Dictionary = game.flora
		_require(flora.get("instances", 0) >= 900, "%s has at least 900 authored flora/set-dressing instances" % id)
		_require(flora.kinds.size() >= 5, "%s mixes at least five vegetation/set-dressing kinds" % id)
		_require(flora.solids >= 4, "%s has physical trunk/rock colliders inside the playable area" % id)
		# Gameplay clearings and trails stay free in the authored layout itself.
		var zones: Array = game._flora_zones()
		var paths: Array = game._flora_paths()
		var violations := 0
		for item in flora.positions:
			if not BiomeFlora._clear(item.x, item.z, zones, paths, item.small): violations += 1
		_require(violations == 0, "%s keeps camp, anchors, portal, patrol homes and trails clear (%d violations)" % [id, violations])
		var visible: Array = []
		var triangles: Array = []
		var solid_visible: Array = []
		for quality in range(3):
			game.quality = quality
			game.reduced_motion = quality == 0
			game._apply_quality()
			visible.append(BiomeFlora.visible_instances(flora))
			triangles.append(BiomeFlora.visible_triangles(flora))
			var solids := 0
			for chunk in flora.chunks:
				if chunk.solid: solids += chunk.node.multimesh.visible_instance_count
			solid_visible.append(solids)
			for material in flora.materials:
				_require(material.get_shader_parameter("motion_enabled") == (quality != 0), "%s foliage wind follows reduced motion" % id)
		_require(visible[0] < visible[1] and visible[1] < visible[2], "%s flora density scales Performance < Balanced < Cinematic" % id)
		_require(solid_visible[0] == solid_visible[2], "%s collidable flora is visible in every profile" % id)
		_require(triangles[0] <= 300000 and triangles[2] <= 900000, "%s flora triangle budget: %s" % [id, str(triangles)])
		# Patrol layout and separation from the campaign objectives.
		var expected_patrols := int(game.worldscale.patrol.countByRegion[index])
		var wild: Array = game.patrols.filter(func(patrol: Dictionary) -> bool: return not patrol.has("camp"))
		# Large regions add roaming packs across the kilometre to the shared patrol layout.
		_require(wild.size() == expected_patrols or (game.terrain_field != null and wild.size() > expected_patrols), "%s spawns %d wild patrols" % [id, expected_patrols])
		_require(game.patrols.size() > wild.size(), "%s has guarded enemy camps in the wider region" % id)
		for patrol in game.patrols:
			var home := Vector2(patrol.home.x, patrol.home.z)
			_require(home.distance_to(game.CAMP) >= 11.0, "%s patrol home stays away from camp" % id)
			for anchor in game.ANCHORS: _require(home.distance_to(anchor) >= 11.0, "%s patrol home stays away from anchors" % id)
		_require(game.wildlife.size() >= 8, "%s has five roaming animals and three circling birds" % id)
		# Physically walk from camp to every anchor and to the portal.
		for enemy in game.enemies: enemy.body.collision_layer = 0
		for patrol in game.patrols: patrol.body.collision_layer = 0
		var reached := 0
		for target in game.ANCHORS:
			if await _walk(game.CAMP, target, 2.3): reached += 1
		if await _walk(game.CAMP, game.PORTAL, 2.8): reached += 1
		_require(reached == 4, "%s: all three anchors and the portal are reachable on foot (%d / 4)" % [id, reached])
		rows.append({"world": id, "instances": flora.instances, "visibleByProfile": visible, "colliders": flora.solids,
			"kinds": flora.kinds, "trianglesByProfile": triangles, "patrols": game.patrols.size(), "walkedTargets": reached, "buildMilliseconds": snappedf(build_ms, .1)})
	# The portable experience curve matches the shared catalog that Unreal reads as well.
	var curve: Dictionary = game.worldscale.experience
	_require(Rules.MAX_LEVEL == int(curve.maxLevel) and Rules.xp_for_level(2) == int(curve.firstStep) and Rules.xp_for_level(3) == 2 * int(curve.firstStep) + int(curve.stepIncrease), "Godot experience curve matches worldscale.json")
	_require(Rules.max_health(2) - Rules.max_health(1) == float(curve.healthPerLevel) and is_equal_approx(Rules.damage_scale(2) - 1.0, float(curve.damagePerLevel)), "Godot level scaling matches worldscale.json")
	_require(Rules.patrol_reward(5) == int(curve.patrolBase) + 5 * int(curve.patrolPerRegion), "Godot patrol reward matches worldscale.json")
	# Experience and patrol rules through the production cast method.
	if game._switch_world(4):
		game.xp = 0
		game.health = 100.0
		var patrol: Dictionary = game.patrols[0]
		var inventory_before: Dictionary = game.inventory.duplicate(true)
		var essence_before: int = game.essence
		var shots := 0
		while patrol.health > 0 and shots < 12:
			game.player.position = patrol.body.position + Vector3(0, 0, 2)
			for ready_at in game.cooldowns.values(): game.clock = maxf(game.clock, float(ready_at) + .01)
			game._cast(0)
			shots += 1
		_require(patrol.health <= 0, "Production damage defeats a wild patrol")
		_require(game.xp == Rules.patrol_reward(4), "A patrol grants exactly its region reward in experience")
		_require(game.inventory == inventory_before and game.essence == essence_before, "Patrols never grant inventory or essence")
		var xp_after: int = game.xp
		game._cast(0)
		_require(game.xp == xp_after, "A defeated patrol cannot be farmed before it respawns")
		game.set_physics_process(true)
		await physics_frame
		game.clock += float(game.worldscale.patrol.respawnSeconds) + 1.0
		await physics_frame
		await physics_frame
		_require(patrol.health == patrol.max_health and not patrol.dead, "Wild patrols respawn at full health after their timer")
		game.set_physics_process(false)
		game.xp = Rules.xp_for_level(2) - 5
		game._grant_xp(5)
		_require(game._player_level() == 2 and game.health == game._max_health(2), "Reaching a level raises and refills maximum health")
		# Isolated disk continuation of experience, and an old save without the field.
		game.test_mode = false
		game._save_progress()
		game.test_mode = true
		var saved_xp: int = game.xp
		game.xp = 0
		game._load_progress()
		_require(game.xp == saved_xp and game._player_level() == 2, "Experience survives an actual save/load")
		var legacy: Variant = JSON.parse_string(FileAccess.get_file_as_string(game.save_path))
		legacy.erase("xp")
		var file := FileAccess.open(game.save_path, FileAccess.WRITE)
		file.store_string(JSON.stringify(legacy))
		file.close()
		game._load_progress()
		_require(game.xp == 0 and game.health == game._max_health(1), "Saves without experience load at level 1")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	var report := {"status": "pass" if failures.is_empty() else "fail", "engine": Engine.get_version_info().string, "failures": failures, "worlds": rows,
		"scope": "Actual Godot scene builds for all twelve regions: authored flora counts, profile budgets, clearings/trails, collider presence, physical CharacterBody3D walks from camp to every anchor and portal, wild patrol experience/respawn rules and isolated save continuation. Headless: no rendered-frame, FPS, thermal or Android acceptance."}
	DirAccess.make_dir_recursive_absolute(report_path.get_base_dir())
	var out := FileAccess.open(report_path, FileAccess.WRITE)
	if out != null: out.store_string(JSON.stringify(report, "  "))
	print(("PASS" if failures.is_empty() else "FAIL") + " Worldscale: %d regions, %d failures" % [rows.size(), failures.size()])
	game.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)

extends SceneTree
## Bounded integration run using production combat, interaction and disk-save methods.
## Positions and the cooldown clock are scripted; this is not a human-playability test.

var game: Node3D
var failures: Array[String] = []
var visited: Array[String] = []
var casts := 0
var reloads := 0
var save_file := "user://nexo_campaign_%d.json" % OS.get_process_id()
var report_path := ""
var finished := false
var legacy_migration := false

func _initialize() -> void:
	report_path = ProjectSettings.globalize_path("res://../build/godot/campaign-report.json")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--campaign-report="):
			report_path = arg.trim_prefix("--campaign-report=")
	create_timer(90).timeout.connect(func(): _require(false, "Campaign exceeded its 90-second integration limit."))
	_run.call_deferred()

func _require(condition: bool, message: String) -> bool:
	if finished: return false
	if not condition:
		failures.append(message)
		push_error("NEXO campaign: " + message)
		_finish()
	return condition

func _new_game() -> bool:
	var scene: PackedScene = load("res://main.tscn")
	if not _require(scene != null, "The production main scene loads."): return false
	game = scene.instantiate()
	if not _require(game.get_script() != null, "The production game script compiles."): return false
	game.test_mode = true
	game.save_path = save_file
	root.add_child(game)
	# Combat remains production code; scripted positioning/clock progression avoids
	# frame-rate dependent chasing and waiting minutes for all spell cooldowns.
	game.set_physics_process(false)
	return _require(game.campaign_count == 12 and game.worlds.size() == 24, "Twelve campaign regions, six realms and six planets load.")

func _next_cast() -> void:
	for ready_at in game.cooldowns.values():
		game.clock = maxf(game.clock, float(ready_at) + .01)

func _fight(index: int) -> bool:
	var enemy: Dictionary = game.enemies[index]
	var shots := 0
	while enemy.health > 0 and shots < 16:
		var at: Vector3 = enemy.body.position + Vector3(0, 0, 3)
		game.player.position = at
		var objective: Dictionary = game._current_objective()
		if not _require(objective.kind == ("boss" if enemy.boss else "guardian") and objective.position.is_finite(), "Guidance identifies the nearby living guardian or final boss."): return false
		var before := float(enemy.health)
		_next_cast()
		if not _require(game._cast(0), "A ready production attack casts."): return false
		casts += 1
		if not _require(enemy.health < before, "Production spell damage reduces the target guardian's health."): return false
		var inventory_after: Dictionary = game.inventory.duplicate(true)
		if not _require(not game._cast(0), "An immediate repeated production cast is rejected by its cooldown."): return false
		if not _require(game.inventory == inventory_after, "A rejected cast cannot grant loot."): return false
		shots += 1
	return _require(enemy.health <= 0, "Production combat defeats the target within sixteen attacks.")

func _no_replay_loot(index: int) -> bool:
	game.player.position = game.enemies[index].body.position + Vector3(0, 0, 3)
	var inventory_before: Dictionary = game.inventory.duplicate(true)
	_next_cast()
	if not _require(game._cast(0), "A fresh cast can be attempted beside a persisted defeated guardian."): return false
	casts += 1
	return _require(game.inventory == inventory_before, "Attacking a persisted defeated guardian cannot duplicate its loot.")

func _at_anchor(index: int) -> void:
	var point: Vector2 = game.ANCHORS[index]
	game.player.position = Vector3(point.x, game._ground(point.x, point.y), point.y)

func _at_portal() -> void:
	var point: Vector2 = game.PORTAL
	game.player.position = Vector3(point.x, game._ground(point.x, point.y), point.y)

func _resume() -> bool:
	if not _require(game.save_path != game.SAVE_PATH, "The test writes only its isolated per-process save."): return false
	var expected_progress: Dictionary = {}
	for world in game.worlds:
		expected_progress[world.id] = game.progress.get(world.id, {"anchors": 0, "claimed": false, "defeated": 0, "boss_defeated": false}).duplicate(true)
	var expected_inventory: Dictionary = {}
	for item in game.items:
		expected_inventory[item.id] = int(game.inventory.get(item.id, 0))
	var expected_essence := int(game.essence)
	var expected_world := int(game.selected_world)
	game.test_mode = false
	game._save_progress()
	game.test_mode = true
	if not _require(FileAccess.file_exists(save_file), "The production save writer creates an actual isolated disk file."): return false
	game.queue_free()
	await process_frame
	if not _new_game(): return false
	game._load_progress()
	if not _require(game._switch_world(expected_world), "A fresh scene resumes the saved region."): return false
	if not _require(game.progress == expected_progress, "A fresh scene restores all campaign/defeat flags from disk."): return false
	if not _require(game.inventory == expected_inventory and game.essence == expected_essence, "Disk resume restores inventory and once-only essence."): return false
	game._load_progress()
	if not _require(game.inventory == expected_inventory and game.essence == expected_essence, "Repeated loading cannot duplicate inventory or essence."): return false
	reloads += 1
	return true

func _legacy_save_resume() -> bool:
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_file))
	if not _require(saved is Dictionary and saved.get("version", 0) == 1, "The isolated completed save uses the existing v1 format."): return false
	for state in saved.progress.values():
		state.erase("defeated")
		state.erase("boss_defeated")
	var file := FileAccess.open(save_file, FileAccess.WRITE)
	if not _require(file != null, "The isolated save can be rewritten as an old v1 fixture."): return false
	file.store_string(JSON.stringify(saved))
	file.close()
	game.queue_free()
	await process_frame
	if not _new_game(): return false
	game._load_progress()
	if not _require(game._switch_world(11), "An old completed v1 save retains Endworld access."): return false
	if not _require(game.essence == 600 and game._next_campaign_world() == -1, "Old v1 migration preserves all genuine region claims and six hundred essence."): return false
	# Old saves know only the twelve campaign regions; the realms start fresh.
	for world in game.worlds.slice(0, game.campaign_count):
		var state: Dictionary = game.progress[world.id]
		if not _require(int(state.defeated) == 7, "Old activated anchors migrate to defeated guardian flags."): return false
	for enemy in game.enemies:
		if not _require(enemy.health <= 0, "Old v1 completed Endworld keeps all guardians and its boss defeated."): return false
	if not _no_replay_loot(3): return false
	legacy_migration = true
	return true

func _run() -> void:
	if not _new_game(): return
	if not _require(not game._switch_world(11), "Endworld initially rejects missing prerequisites."): return
	if not _require(game._next_campaign_world() == 0, "A fresh campaign recommends its first unclaimed world."): return
	for world_index in range(12):
		if not _require(game._switch_world(world_index), "The next campaign region is accessible through production world selection."): return
		var id := str(game.worlds[world_index].id)
		var initial_inventory: Dictionary = game.inventory.duplicate(true)
		var initial_essence := int(game.essence)
		# Camp is outside all interaction radii.
		game._interact()
		if not _require(game.inventory == initial_inventory and game.essence == initial_essence, "Distant interaction cannot grant a campaign reward."): return
		_at_portal()
		game._interact()
		if not _require(not game._progress_for(id).claimed and game.essence == initial_essence, "The portal rejects a region with missing anchors."): return
		for anchor_index in range(3):
			_at_anchor(anchor_index)
			game._interact()
			if not _require((int(game._progress_for(id).anchors) & (1 << anchor_index)) == 0, "A living guardian blocks its anchor."): return
			if not _fight(anchor_index): return
			if world_index == 0 and anchor_index == 0:
				# Save after the kill, before activation: this formerly allowed loot farming.
				if not await _resume(): return
				if not _require(game.enemies[0].health <= 0, "An unactivated defeated guardian remains defeated after fresh-scene resume."): return
				if not _no_replay_loot(0): return
				_at_anchor(0)
				var objective: Dictionary = game._current_objective()
				if not _require(objective.kind == "anchor" and objective.index == 0 and objective.position.is_finite(), "Guidance resumes at the surviving anchor objective."): return
			_at_anchor(anchor_index)
			game._interact()
			if not _require((int(game._progress_for(id).anchors) & (1 << anchor_index)) != 0, "Defeating the guardian permits production anchor activation."): return
			var inventory_after: Dictionary = game.inventory.duplicate(true)
			game._interact()
			if not _require(game.inventory == inventory_after, "Repeated anchor activation cannot duplicate item rewards."): return
		if world_index == 11:
			_at_portal()
			game._interact()
			if not _require(not game._progress_for(id).claimed and game.essence == initial_essence, "The living Endworld boss blocks final completion."): return
			if not _fight(3): return
			if not await _resume(): return
			if not _require(game.enemies[3].health <= 0, "The defeated final boss survives fresh-scene resume before portal claim."): return
			if not _no_replay_loot(3): return
		if not _require(game._current_objective().kind == "portal", "Guidance selects the portal only after its guardians and final boss are defeated."): return
		_at_portal()
		game._interact()
		if not _require(game._progress_for(id).claimed and game.essence == initial_essence + 50, "A valid production portal claim grants exactly fifty essence."): return
		var claimed_inventory: Dictionary = game.inventory.duplicate(true)
		game._interact()
		if not _require(game.essence == initial_essence + 50 and game.inventory == claimed_inventory, "A repeated portal claim grants no duplicate essence or inventory."): return
		if not _require(game._switch_world(world_index), "A completed region can be revisited."): return
		for enemy in game.enemies:
			if not _require(enemy.health <= 0, "Defeated region guardians and boss stay defeated on revisit."): return
		if not _no_replay_loot(0): return
		if not _require(game.inventory == claimed_inventory, "Revisiting a completed region cannot farm guardian loot."): return
		visited.append(id)
		if not _require(game._current_objective().kind == ("complete" if world_index == 11 else "travel"), "Guidance advances to travel after each region and completion after Endworld."): return
		if world_index < 10:
			if not _require(not game._switch_world(11), "Endworld remains locked until all three dimensional regions are claimed."): return
		if world_index == 5:
			if not await _resume(): return
		game._refresh_ui()
		if not _require(not game.journal_text.text.is_empty(), "The real campaign journal has progress text."): return
	if not _require(game.essence == 600 and visited.size() == 12, "All twelve genuine region claims yield exactly six hundred essence."): return
	for weapon in ["item-riftblade","item-hellglaive"]:
		if not _require(int(game.inventory.get(weapon,0))>0,"The campaign awards the new weapon through production anchor loot."):return
	if not _require(game._next_campaign_world() == -1 and game._current_objective().kind == "complete", "Guidance reports campaign completion after the final claim."): return
	if not await _resume(): return
	if not _require(game.essence == 600 and game._next_campaign_world() == -1, "Final campaign completion persists without duplicated rewards."): return
	if not await _legacy_save_resume(): return
	game._refresh_journal()
	if not _require(game.journal_text.text.contains("12 / 12") and game.campaign_button.disabled, "The completed campaign journal shows twelve of twelve and disables further campaign travel."): return
	_finish()

func _finish() -> void:
	if finished: return
	finished = true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_file))
	var final_essence := 0
	if is_instance_valid(game) and game.get_script() != null: final_essence = int(game.essence)
	var report := {"status": "pass" if failures.is_empty() else "fail", "engine": Engine.get_version_info().string,
		"scope": "Actual Godot scene, production spell damage/cooldown, guarded interactions and isolated disk-save continuation across all twelve regions. Player/enemy proximity and cooldown time are scripted; physics chasing, rendered frames, real-time difficulty, Android hardware and networking are not accepted by this test.",
		"worlds": visited, "worldCount": visited.size(), "essence": final_essence,
		"casts": casts, "freshSceneDiskResumes": reloads, "legacyV1SaveMigration": legacy_migration, "failures": failures,
		"checks": ["no seeded claimed progress or direct health defeat", "living guardian and missing-anchor gates", "Endworld prerequisites and living boss gate", "production combat and cooldown rejection", "unique anchor/portal/guardian loot", "unactivated guardian and unclaimed boss defeat persistence", "twelve actual region claims and 600 essence", "mid-campaign and completed fresh-scene disk continuation", "old v1 save migration", "campaign journal and final guidance"]}
	DirAccess.make_dir_recursive_absolute(report_path.get_base_dir())
	var file := FileAccess.open(report_path, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write campaign report: " + report_path)
		quit(1)
		return
	file.store_string(JSON.stringify(report, "  "))
	print(("PASS" if failures.is_empty() else "FAIL") + " Godot full campaign: " + JSON.stringify(report))
	if is_instance_valid(game): game.queue_free()
	quit(0 if failures.is_empty() else 1)

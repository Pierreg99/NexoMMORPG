extends SceneTree
## Exercise real POIs and combat. Scripted positions and lethal test hits keep
## this deterministic. No changes to the normal player save.
const Watch = preload("res://scripts/star_watch.gd")
const Sound = preload("res://scripts/soundscape.gd")
var game: Node3D
var watch: Watch
var failures := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		push_error("%s / %s" % [watch.id(), label])
	return ok

func _visit(index: int) -> void:
	if not _check(game._switch_world(index), "world loads"): return
	_check(Watch.STORIES.has(watch.id()) and watch.stage() == Watch.WAITING, "independent local story")
	if not _check(watch.stones.size() >= 2, "two different stones available"): return
	game.player.position = game.solar.hearth()
	game.solar.hour = 12.0
	game.solar.apply(true)
	var noon: float = game.sunlight.light_energy
	_check(watch.safe(), "camp is safe")
	if index == 0:
		game._interact()
		for i in 4: await process_frame
		_check(game.menu_open and game.watch_panel.panel.is_visible_in_tree() and game.watch_panel.chart.visible, "fire opens travel board")
		_check(not game.watch_panel.chart.get_global_rect().intersects(game.menu.get_global_rect()), "chart fits beside menu")
		game.watch_panel.start.pressed.emit()
		_check(not game.menu_open and not game.watch_panel.chart.visible, "accept and close")
	else: watch.accept()
	_check(watch.stage() == Watch.TRACE and watch.markers().size() == 1, "first trail")
	game.player.position = watch.stones[0].position
	game.open_world.read_shrine(watch.stones[0])
	_check(not watch.rest(22), "cannot rest away from fire")
	game._interact()
	_check(watch.stage() == Watch.SEARCH, "already-read stone counts")
	game.player.position = watch.stones[1].position
	game._interact()
	_check(watch.stage() == Watch.SEARCH, "daylight does not reveal the echo")
	game.player.position = game.solar.hearth()
	game.health = 1.0
	game.combat.flinch_at = game.clock
	_check(not watch.rest(22), "damage prevents resting")
	game.combat.flinch_at = game.clock - 5.0
	_check(watch.rest(22) and game.health == game._max_health(game._player_level()), "night rest heals")
	_check(game.solar.is_night() and game.solar.fire.visible and game.sunlight.light_energy < noon, "camp light comes on")
	if index % 2 == 0:
		game.player.position = watch.stones[1].position
		game._interact()
	else:
		watch.hunt = true
		_check(watch.target() != null, "nearby patrol")
		for i in 2:
			var enemy: Dictionary = game.patrols[i]
			game.combat.hit_enemy(enemy, 999999, .0, .0)
			game.combat.hit_enemy(enemy, 999999, .0, .0)
			if i == 0: _check(watch.stage() == Watch.SEARCH and watch.kills.get(watch.id()) == 1, "count a defeated foe once")
		watch.hunt = false
	_check(watch.stage() == Watch.RETURN and watch.target() == game.solar.hearth(), "return route")
	game.player.position = game.solar.hearth()
	var old_xp: int = game.xp
	game._interact()
	_check(watch.stage() == Watch.LIT and watch.total() == index + 1 and game.xp > old_xp, "deliver and earn XP")
	old_xp = game.xp
	watch.accept()
	watch.read(watch.stones[1])
	_check(watch.stage() == Watch.LIT and watch.markers().is_empty() and game.xp == old_xp, "no repeats")
	if game.menu_open: game._toggle_menu()
	if index == 5:
		game.watch_panel._choose(2)
		_check(watch.has_boon(2) and not watch.has_boon(0), "one blessing before final milestone")
	_check(game.kitchen.duration() == (300.0 if index < 11 else 480.0), "kitchen milestone")
	print("Checked ", watch.id(), " with ", watch.stones.size(), " stones")
	await process_frame

func _meals() -> void:
	var kitchen = game.kitchen
	game.inventory["item-food"] = 3
	game.inventory["item-potion"] = 0
	game.inventory["item-scroll"] = 1
	game.player.position = watch.stones[0].position
	_check(not kitchen.cook(0), "food cannot be cooked in the field")
	game.player.position = game.solar.hearth()
	game.combat.flinch_at = game.clock - 8.0
	_check(not kitchen.cook(1) and game.inventory["item-food"] == 3, "missing ingredients cost nothing")
	game.inventory["item-potion"] = 1
	game._interact()
	for i in 3: await process_frame
	game.watch_panel.kitchen.pressed.emit()
	for i in 3: await process_frame
	_check(game.menu_tabs.current_tab == 1 and not game.watch_panel.chart.visible, "kitchen opens inventory and hides star chart")
	for button in kitchen.buttons:
		_check(button.is_visible_in_tree() and button.size.y >= 48, "touch targets")
	kitchen.buttons[0].pressed.emit()
	_check(kitchen.meal == 0 and not kitchen.cook(1) and game.inventory["item-food"] == 2, "one active meal")
	kitchen.tick(8)
	_check(kitchen.remaining == 480, "meal paused during menu")
	if game.menu_open: game._toggle_menu()
	game.health = 45.0
	game.combat.flinch_at = game.clock
	kitchen.tick(1)
	_check(game.health == 45.0, "no healing after recent damage")
	game.combat.flinch_at -= 7
	kitchen.tick(2)
	_check(game.health == 47 and kitchen.timer().ends_with("7:57"), "soup heals at one point per second")
	kitchen.tick(477)
	_check(kitchen.meal == -1 and game.health == game._max_health(game._player_level()), "soup expiration and health cap")
	var harm: float = game.heroes.incoming(10)
	_check(kitchen.cook(1) and is_equal_approx(game.heroes.incoming(10), harm * .85), "broth mitigates damage")
	kitchen.tick(480)
	var target := {"health": 10, "max_health": 10}
	var damage: float = game.heroes.outgoing(target, 10)
	_check(kitchen.cook(2) and is_equal_approx(game.heroes.outgoing(target, 10), damage * 1.12), "bread empowers attacks")
	_check(game.inventory["item-food"] == 0 and game.inventory["item-potion"] == 0 and game.inventory["item-scroll"] == 0, "ingredient accounting")
	kitchen.tick(31)

func _run() -> void:
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	game.save_path = "user://nexo_watch_%d.json" % OS.get_process_id()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.display.use_profile(0)
	watch = game.watch
	for id in ["hyper-dimension", "quantum-realms", "devil-haze-sky"]:
		game.progress[id] = {"anchors": 7, "claimed": true, "defeated": 7, "boss_defeated": false}
	for name in Sound.CLIPS:
		var clip: AudioStreamOggVorbis = Sound.CLIPS[name]
		_check(clip.get_length() > .2 and clip.loop == (clip.get_length() > 5.0), name + " audio")
	for i in game.worlds.size(): await _visit(i)
	_check(watch.total() == 24 and game.essence == 0, "all signals without campaign currency")
	await _meals()
	game.watch_panel._choose(2)
	_check(watch.has_boon(0) and watch.has_boon(1) and watch.has_boon(2), "final milestone")
	game.solar.running = false
	game.soundscape.ambience = 0.0
	game.test_mode = false
	game._save_progress()
	game.test_mode = true
	game.kitchen.load_save({"seconds": 300, "meal": -2})
	_check(game.kitchen.meal == -1, "reject malformed meal")
	watch.load_save(null)
	_check(watch.total() == 0 and watch.boon == -1 and not watch.all_boons and game.solar.hour == 12, "legacy defaults")
	game._load_progress()
	_check(game.kitchen.meal == 2 and game.kitchen.remaining == 449, "meal and timer survive a disk reload")
	_check(watch.total() == 24 and watch.all_boons and game.solar.is_night() and not game.solar.running and game.soundscape.ambience == 0, "actual disk reload")
	watch.load_save({"stages": {"auralis": 4.5, "selene": 7, "alien": 4}, "hour": -7, "boon": 2, "effects": "bad"})
	_check(watch.total() == 0 and watch.boon == -1 and not watch.all_boons and game.solar.hour == 12, "reject malformed state")
	game.solar.hour = 23.99
	game.menu_open = true
	game.solar.tick(1.0)
	_check(game.solar.hour == 23.99, "paused in menu")
	game.menu_open = false
	game.solar.tick(1.0)
	_check(game.solar.hour < .01, "cross midnight")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	game.queue_free()
	await process_frame
	await process_frame
	print("Watch: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

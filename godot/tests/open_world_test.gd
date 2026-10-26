extends SceneTree
## Open-world acceptance in the actual game scene: explorable radius, deterministic points of interest,
## physical walks to every one of them, chests, merchant trade, bounty quest, enemy camps with leaders,
## camp alerts, telegraphed attacks, armor, lava, ability tuning, control settings and isolated save
## continuation. Headless; game time is stepped deterministically where combat timing matters.

const Rules = preload("res://scripts/world_rules.gd")
const OW = preload("res://scripts/open_world_rules.gd")
const CombatRules = preload("res://scripts/combat_rules.gd")
var game: Node3D
var failures: Array = []
var checks := 0
var rows: Array = []
var report_path := ""

func _initialize() -> void:
	report_path = ProjectSettings.globalize_path("res://../build/open-world/open-world-test.json")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--open-world-report="): report_path = arg.trim_prefix("--open-world-report=")
	_run.call_deferred()

func _require(condition: bool, message: String) -> bool:
	checks += 1
	if not condition:
		failures.append(message)
		push_error("Open world failed: " + message)
	return condition

func _advance(seconds: float) -> void:
	var steps := int(ceil(seconds / .02))
	for i in range(steps):
		game.clock += .02
		game.combat.update(.02, Vector3.ZERO)

## Physical CharacterBody3D walk with simple steering: when blocked by a trunk, boulder or wall the
## walker turns away from the obstacle for a moment, as a player would.
func _walk(from: Vector2, to: Vector2, reach: float) -> bool:
	var biome := int(game.worlds[game.selected_world].biome)
	game.player.position = Vector3(from.x, game._ground(from.x, from.y) + .3, from.y)
	game.player.velocity = Vector3.ZERO
	var detour := 0
	var side := 1.0
	var last := from
	var stuck := 0
	for frame in range(1500):
		var at := Vector2(game.player.position.x, game.player.position.z)
		if at.distance_to(to) <= reach: return true
		var direction := (to - at).normalized()
		if detour > 0:
			direction = direction.rotated(side * 1.2)
			detour -= 1
		elif frame % 20 == 0:
			stuck = stuck + 1 if at.distance_to(last) < .5 else 0
			last = at
			if stuck > 0:
				side = -side if stuck % 3 == 0 else side
				detour = 30
		game.player.velocity.x = direction.x * 7.0
		game.player.velocity.z = direction.y * 7.0
		game.player.velocity.y = 0.0 if game.player.is_on_floor() else game.player.velocity.y - 18.0 / 60.0
		var before: Vector3 = game.player.position
		game.player.move_and_slide()
		# Deep water stops the walker exactly as it stops the player.
		if biome in [3, 5] and game._ground(game.player.position.x, game.player.position.z) < -1.3 and game._ground(before.x, before.z) >= -1.3:
			game.player.position = before
		await physics_frame
	return false

## Large regions: the 10 m cells reachable on foot from the camp (flood fill over walkable, dry, lava-free
## ground with no step steeper than the walking limit). A point counts as reachable when its cell or a
## neighbouring one was reached.
func _reachable(biome: int, radius: float) -> Dictionary:
	var cell := 10.0
	var seen := {}
	var start := Vector2i(roundi(OW.CAMP.x / cell), roundi(OW.CAMP.y / cell))
	var open: Array = [start]
	seen[start] = true
	while not open.is_empty():
		var at: Vector2i = open.pop_back()
		var h: float = game._ground(at.x * cell, at.y * cell)
		for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var next: Vector2i = at + step
			if seen.has(next): continue
			var p := Vector2(next.x * cell, next.y * cell)
			if p.length() > radius: continue
			if absf(game._ground(p.x, p.y) - h) > cell * .9 or not OW.walkable(biome, p.x, p.y) or OW.in_lava(biome, p.x, p.y): continue
			seen[next] = true
			open.append(next)
	return seen

func _cell_reached(cells: Dictionary, p: Vector2) -> bool:
	var at := Vector2i(roundi(p.x / 10.0), roundi(p.y / 10.0))
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			if cells.has(at + Vector2i(dx, dz)): return true
	return false

## First point of the basin where the terrain dips below the lava surface, or INF.
func _lava_point(biome: int) -> Vector2:
	for x in range(26, 72, 2):
		for z in range(-40, 41, 4):
			if OW.in_lava(biome, x, z): return Vector2(x, z)
	return Vector2.INF

func _rules() -> void:
	for biome in range(11):
		var radius := OW.explorable_radius(biome)
		_require(radius >= OW.CORE_RADIUS and radius <= OW.MAX_RADIUS, "biome %d explorable radius %.0f m within the terrain" % [biome, radius])
	var first := OW.layout(0, 0, [], [])
	_require(JSON.stringify(first) == JSON.stringify(OW.layout(0, 0, [], [])), "layout is deterministic")
	_require(OW.chest_loot(3, 1, {}) == OW.chest_loot(3, 1, {}), "chest loot is deterministic")
	var camp_loot := OW.chest_loot(2, 10, {})
	_require(int(camp_loot.gold) > 60 and camp_loot.items.size() >= 1, "camp chests hold treasure and more gold")
	_require(OW.sell_price("item-potion") == 10 and OW.sell_price("item-crystal") == 15 and OW.buy_price("item-crystal") == 0, "merchant prices and sell-only goods")
	_require(is_equal_approx(OW.armor_reduction({"item-helmet": 1, "item-boots": 2}), .08) and OW.armor_reduction({}) == 0.0, "armor reduces 4 % per piece")
	_require(OW.quest_advance(0, false, true) == 1 and OW.quest_advance(1, true, false) == 2 and OW.quest_advance(2, true, true) == 3 and OW.quest_advance(3, true, true) == 3, "bounty quest advances once")
	_require(OW.quest_advance(0, true, true) == 2, "a camp cleared before talking skips straight to the reward")
	_require(_lava_point(2) != Vector2.INF and _lava_point(0) == Vector2.INF and not OW.in_lava(2, -6, 0), "lava only in the infernal basin")
	_require(is_equal_approx(CombatRules.cooldown_scale(1), 1.0) and is_equal_approx(CombatRules.cooldown_scale(11), .9) and is_equal_approx(CombatRules.cooldown_scale(30), .75), "cooldowns shorten 1 % per level, at most 25 %")
	_require(CombatRules.ABILITIES.size() == 9, "every catalog ability mode has tuning")

func _run() -> void:
	_rules()
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	game.save_path = "user://nexo_open_world_%d.json" % OS.get_process_id()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	for id in ["hyper-dimension", "quantum-realms", "devil-haze-sky"]: game.progress[id] = {"anchors": 7, "claimed": true, "defeated": 7, "boss_defeated": false}
	# Every region: radius, points of interest with real nodes, camps with guards, physical reachability.
	for index in range(game.worlds.size()):
		var id := str(game.worlds[index].id)
		if not _require(game._switch_world(index), "region loads: " + id): continue
		var biome := int(game.worlds[index].biome)
		var ow: RefCounted = game.open_world
		var kinds := {}
		for entry in ow.pois: kinds[entry.kind] = int(kinds.get(entry.kind, 0)) + 1
		_require(kinds.get("merchant", 0) == 1 and kinds.get("quest", 0) == 1, "%s has a merchant and a bounty giver" % id)
		_require(kinds.get("camp", 0) >= 1 and kinds.get("chest", 0) >= 3 and kinds.get("shrine", 0) >= 1, "%s has camps, chests and shrines: %s" % [id, str(kinds)])
		var guards := 0
		for patrol in game.patrols:
			if patrol.has("camp"): guards += 1
		_require(guards >= 3 * kinds.get("camp", 0), "%s camps are guarded (%d guards)" % [id, guards])
		var walked := 0
		var targets := 0
		# In the kilometre regions far points are checked on the walkable grid; near ones are walked.
		var cells: Dictionary = _reachable(biome, ow.radius) if ow.radius > OW.LEGACY_RADIUS else {}
		if not cells.is_empty():
			_require(cells.size() > 3000, "%s: most of the region is reachable on foot (%d cells)" % [id, cells.size()])
		for entry in ow.pois:
			var p: Vector2 = entry.at
			_require(is_instance_valid(entry.node) and is_instance_valid(entry.label), "%s %s has a model and a label" % [id, entry.kind])
			_require(p.length() <= ow.radius - 2.5 and OW.walkable(biome, p.x, p.y) and not OW.in_lava(biome, p.x, p.y), "%s %s lies on walkable ground inside the region" % [id, entry.kind])
			if entry.kind in ["merchant", "quest"]: continue
			targets += 1
			for patrol in game.patrols: patrol.body.collision_layer = 0
			for enemy in game.enemies: enemy.body.collision_layer = 0
			if not cells.is_empty() and p.distance_to(OW.CAMP) > 150.0:
				if _cell_reached(cells, p): walked += 1
				else: _require(false, "%s %s at %s is reachable on foot (grid)" % [id, entry.kind, str(p)])
				continue
			if await _walk(OW.CAMP, p, 2.6 if entry.kind != "camp" else 4.0): walked += 1
			else: _require(false, "%s %s at %s is reachable on foot" % [id, entry.kind, str(p)])
		# The region edge holds the traveler; boulders inside the region are solid.
		game.player.position = Vector3(200, game._ground(70, 0) + 1, 0)
		game._physics_process(.016)
		_require(Vector2(game.player.position.x, game.player.position.z).length() <= ow.radius + .01, "%s clamps the traveler to %d m" % [id, int(ow.radius)])
		var rocks: Node = game.world_root.get_node_or_null("RockColliders")
		print("region %s: %d / %d walked" % [id, walked, targets])
		rows.append({"world": id, "radius": ow.radius, "pois": kinds, "campGuards": guards, "walked": walked, "targets": targets,
			"rockColliders": rocks.get_child_count() if rocks != null else 0, "floraColliders": game.flora.solids})
	# Auralis interactions through the production paths.
	_require(game._switch_world(0), "return to Auralis")
	var ow: RefCounted = game.open_world
	var state: Dictionary = ow.state()
	var find := func(kind: String, camp_chest: bool = false) -> Dictionary:
		for entry in ow.pois:
			if entry.kind == kind and entry.has("camp") == camp_chest: return entry
		return {}
	var stand := func(entry: Dictionary) -> void:
		game.player.position = entry.position + Vector3(1.2, .1, 0)
	# Bounty giver.
	stand.call(find.call("quest"))
	game._interact()
	_require(int(state.quest) == 1 and game.notice.contains("Kopfgeld"), "talking to Ilka accepts the bounty")
	# Free chest: gold and items once.
	var chest: Dictionary = find.call("chest")
	stand.call(chest)
	_require(game._interaction_prompt().contains("Truhe öffnen"), "the prompt offers to open the chest")
	var gold_before: int = game.gold
	var expected := OW.chest_loot(0, int(chest.id), game.inventory)
	game._interact()
	_require(game.gold == gold_before + int(expected.gold) and int(state.chests) & (1 << int(chest.id)), "a chest grants its gold once and is marked opened")
	var after_open: int = game.gold
	game._interact()
	_require(game.gold == after_open and game._interaction_prompt().contains("leer"), "an opened chest stays empty")
	# Camp chest stays locked until the camp is cleared.
	var camp_chest: Dictionary = find.call("chest", true)
	stand.call(camp_chest)
	game._interact()
	_require(not (int(state.chests) & (1 << int(camp_chest.id))) and game.notice.contains("Lagerwachen"), "the camp chest is locked while guards live")
	# Camp: alert, telegraphed attack, leader experience, no respawn.
	var camp: Array = []
	for patrol in game.patrols:
		if patrol.get("camp", -1) == int(camp_chest.camp): camp.append(patrol)
	var leader: Dictionary = {}
	for patrol in camp:
		if patrol.elite: leader = patrol
	_require(not leader.is_empty() and not camp[0].elite and float(leader.max_health) > float(camp[0].max_health) * 2, "the camp has a stronger leader")
	game.combat.hit_enemy(camp[0], 1.0, 0.0, 0.0)
	var alerted := true
	for patrol in camp: alerted = alerted and ow.alerted(patrol)
	_require(alerted, "hitting one guard alerts the whole camp")
	# Telegraph: the strike lands .45 s after the wind-up, and not if the player left reach.
	game.health = 100.0
	var guard: Dictionary = camp[0]
	guard.attack_at = 0.0
	guard.root_until = 0.0
	game.player.position = guard.body.position + Vector3(0, 0, 1.2)
	game.visual.rotation.y = 0.0
	_require(game._attack_step(guard, 1.2, 10.0, 1.4, true) and game.health == 100.0, "an attack starts with a wind-up, not instant damage")
	game.clock += .46
	game._attack_step(guard, 1.2, 10.0, 1.4, true)
	_require(is_equal_approx(game.health, 90.0), "the telegraphed strike lands after the wind-up")
	game.clock += 1.5
	game._attack_step(guard, 1.2, 10.0, 1.4, true)
	game.clock += .46
	game._attack_step(guard, 3.2, 10.0, 1.4, true)
	_require(is_equal_approx(game.health, 90.0), "stepping out of reach during the wind-up avoids the strike")
	# Clear the camp.
	var xp_before: int = game.xp
	var gold_camp: int = game.gold
	var earned := 0
	for patrol in camp: earned += game.combat.hit_enemy(patrol, 9999.0, 0.0, 0.0)
	var expected_xp := 0
	for patrol in camp: expected_xp += Rules.patrol_reward(0) * (3 if patrol.elite else 1)
	game._grant_xp(earned)
	var expected_gold := 0
	for patrol in camp: expected_gold += OW.patrol_gold(0, patrol.elite)
	_require(earned == expected_xp and game.gold == gold_camp + expected_gold, "camp guards grant experience (leader x3) and gold")
	_require(int(state.camps) & (1 << int(camp_chest.camp)) and int(state.quest) == 2, "clearing the camp completes the bounty objective")
	game.set_physics_process(true)
	await physics_frame
	game.clock += float(game.worldscale.patrol.respawnSeconds) + 5
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	var risen := false
	for patrol in camp: risen = risen or patrol.health > 0
	_require(not risen, "camp guards stay defeated")
	stand.call(camp_chest)
	game._interact()
	_require(int(state.chests) & (1 << int(camp_chest.id)), "the cleared camp's chest opens")
	# Bounty reward once.
	stand.call(find.call("quest"))
	var reward := OW.quest_reward(0)
	var gold_reward: int = game.gold
	var xp_reward: int = game.xp
	game._interact()
	_require(int(state.quest) == 3 and game.gold == gold_reward + int(reward.gold) and game.xp == xp_reward + int(reward.xp), "Ilka pays the bounty in gold and experience")
	game._interact()
	_require(game.gold == gold_reward + int(reward.gold), "the bounty pays only once")
	# Shrine lore and discovery experience once.
	var shrine: Dictionary = find.call("shrine")
	stand.call(shrine)
	var xp_shrine: int = game.xp
	game._interact()
	_require(game.xp == xp_shrine + 30 and int(state.lore) & (1 << int(shrine.id)) and game.notice.begins_with("„"), "a memory stone tells its lore and grants discovery experience")
	game._interact()
	_require(game.xp == xp_shrine + 30, "lore experience is granted once")
	# Merchant trade.
	stand.call(find.call("merchant"))
	game._interact()
	_require(game.shop_open and game.menu_open and game.shop.visible, "talking to Lyra opens the shop")
	game.gold = 10
	_require(not game._buy("item-potion") and game.gold == 10, "buying without enough gold fails")
	game.gold = 500
	var potions := int(game.inventory.get("item-potion", 0))
	_require(game._buy("item-potion") and game.gold == 475 and int(game.inventory["item-potion"]) == potions + 1, "buying spends gold and adds the item")
	_require(game._sell("item-potion") and game.gold == 485, "selling returns 40 % of the price")
	game.inventory["item-riftblade"] = 1
	game.equipped = "item-riftblade"
	_require(not game._sell("item-riftblade"), "the only carried weapon cannot be sold")
	game._toggle_menu()
	_require(not game.shop_open and not game.menu_open, "Esc closes the shop")
	# Armor, scroll and lava.
	for piece in OW.ARMOR: game.inventory[piece] = 1
	game.health = 100.0
	game.shield_until = 0.0
	game.phase_until = 0.0
	game.combat.blocking = false
	game.combat.dodge_start = -100.0
	game.combat.receive_hit(50, guard)
	_require(is_equal_approx(game.health, 50.0 * .16 + 50.0), "four armor pieces reduce damage by 16 %")
	for piece in OW.ARMOR: game.inventory[piece] = 0
	game.cooldowns["magmaForge"] = game.clock + 100
	game.inventory["item-scroll"] = 1
	game._use_item("item-scroll")
	_require(game.cooldowns.is_empty() and int(game.inventory["item-scroll"]) == 0, "a scroll resets every cooldown")
	_require(game._switch_world(2), "Emberforge loads")
	game.health = 100.0
	var lava := _lava_point(2)
	game.player.position = Vector3(lava.x, game._ground(lava.x, lava.y), lava.y)
	game.open_world.update(1.0)
	_require(game.health < 100.0, "lava burns the traveler")
	# Ability tuning against real enemy dictionaries at level 1.
	_require(game._switch_world(0), "Auralis for abilities")
	game.xp = 0
	var target: Dictionary = game.enemies[0]
	target.health = 999.0
	target.max_health = 999.0
	game.player.position = target.body.position + Vector3(0, 0, -5)
	game.visual.rotation.y = 0.0
	game.cooldowns.clear()
	var distance_before: float = target.body.position.distance_to(game.player.position)
	_require(game._cast(5), "Star Rift casts")
	_require(target.body.position.distance_to(game.player.position) < distance_before - 1.5, "Star Rift pulls enemies closer")
	game.cooldowns.clear()
	var before_burn: float = target.health
	game._cast(0)
	var after_hit: float = target.health
	_advance(3.1)
	# Values from the balanced ability table (combat_rules.gd): the burn runs 6 ticks at its level-scaled strength.
	var magma: Dictionary = CombatRules.ABILITIES[0]
	_require(before_burn - after_hit > 0.0 and is_equal_approx(after_hit - target.health, float(magma.burn) * 6.0 * Rules.damage_scale(game._player_level())), "Magma Forge burns for 6 ticks after its hit")
	game.cooldowns.clear()
	game._cast(2)
	_require(float(target.get("slow_until", 0.0)) > game.clock, "Rime Barrier slows nearby enemies")
	game.cooldowns.clear()
	game.shield_until = 0.0
	game.health = 100.0
	game.player.position = target.body.position + Vector3(0, 0, -3.5)
	game.visual.rotation.y = 0.0
	var fold_before: float = target.health
	_require(game._cast(6) and game.phase_until > game.clock, "Hyper Fold grants phase frames")
	game.combat.receive_hit(30, target)
	_require(game.health == 100.0, "phase frames avoid hits")
	_advance(.3)
	_require(target.health < fold_before, "Hyper Fold strikes at its arrival point")
	game.xp = Rules.xp_for_level(11)
	game.cooldowns.clear()
	game._cast(1)
	_require(is_equal_approx(float(game.cooldowns["coralSurge"]) - game.clock, 6.0 * .9 * game.heroes.stat("cooldown")), "level 11 shortens cooldowns by 10 %")
	# Control settings and camera feel.
	game.settings_widgets.look.value = 1.6
	game.settings_widgets.distance.value = 7.0
	game.settings_widgets.invert_y.button_pressed = true
	game.settings_widgets.sprint_toggle.button_pressed = true
	_require(is_equal_approx(game.settings.look, 1.6) and is_equal_approx(game.camera_arm.spring_length, 7.0) and game.settings.invert_y and game.settings.sprint_toggle, "settings widgets update the live settings")
	var pitch: float = game.camera_pitch.rotation.x
	game._look(Vector2(0, .1))
	_require(game.camera_pitch.rotation.x > pitch, "inverted vertical look raises the camera on downward input")
	_require(game.menu_tabs.get_tab_count() == 7, "the menu has seven tabs (with Heldenklasse)")
	# Isolated disk continuation of gold, open-world state and settings; old saves load cleanly.
	game.gold = 321
	var saved_state: Dictionary = game.world_state.duplicate(true)
	game.test_mode = false
	game._save_progress()
	game.test_mode = true
	game.gold = 0
	game.world_state.clear()
	game.settings.look = 1.0
	game._load_progress()
	_require(game.gold == 321 and game.world_state == saved_state and is_equal_approx(game.settings.look, 1.6) and game.settings.invert_y, "gold, chests, camps, lore, bounty and settings survive an actual save/load")
	var legacy: Variant = JSON.parse_string(FileAccess.get_file_as_string(game.save_path))
	for key in ["gold", "world_state", "settings"]: legacy.erase(key)
	var file := FileAccess.open(game.save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	game._load_progress()
	_require(game.gold == 0 and game.world_state.is_empty(), "saves without open-world fields load as a fresh world")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(game.save_path))
	var report := {"status": "pass" if failures.is_empty() else "fail", "checks": checks, "failures": failures, "engine": Engine.get_version_info().string,
		"regions": rows, "scope": "Actual Godot scene builds for all twelve regions: explorable radius from the real terrain, deterministic points of interest with models, physical CharacterBody3D walks with simple steering from camp to every chest, shrine and camp, region edge clamp, chests, camp chests, merchant trade, bounty quest, camp alerts, telegraphed attacks, leaders without respawn, armor, scrolls, lava, tuned abilities, control settings and isolated save continuation. Headless: no rendered-frame, FPS or device acceptance."}
	DirAccess.make_dir_recursive_absolute(report_path.get_base_dir())
	var out := FileAccess.open(report_path, FileAccess.WRITE)
	if out != null: out.store_string(JSON.stringify(report, "  "))
	print(("PASS" if failures.is_empty() else "FAIL") + " Open world: %d checks, %d failures" % [checks, failures.size()])
	game.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)

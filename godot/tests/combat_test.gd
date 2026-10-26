extends SceneTree
## Combat acceptance in the actual game scene: rules, melee combos and heavy swings with real damage,
## dodge frames, block/parry, stamina, lock-on, weapons, healing, delayed ability pulses, input bindings
## and the procedural pose layer on all four avatar skeletons. Headless; no frame or device claim.

const Rules = preload("res://scripts/world_rules.gd")
const CombatRules = preload("res://scripts/combat_rules.gd")
var game: Node3D
var failures: Array = []
var checks := 0
var report_path := ""

func _initialize() -> void:
	report_path = ProjectSettings.globalize_path("res://../build/combat/combat-test.json")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--combat-report="): report_path = arg.trim_prefix("--combat-report=")
	_run.call_deferred()

func _require(condition: bool, message: String) -> bool:
	checks += 1
	if not condition:
		failures.append(message)
		push_error("Combat failed: " + message)
	return condition

func _advance(seconds: float) -> void:
	# Deterministic game time; physics stays off so positions do not drift.
	var steps := int(ceil(seconds / .02))
	for i in range(steps):
		game.clock += .02
		game.combat.update(.02, Vector3.ZERO)

func _place_facing(target: Dictionary, distance: float) -> void:
	var at: Vector3 = target.body.position + Vector3(0, 0, -distance)
	game.player.position = at
	game.visual.rotation.y = 0.0

func _rules() -> void:
	_require(CombatRules.next_step(-1, 0) == 0 and CombatRules.next_step(0, .2) == 1 and CombatRules.next_step(1, .2) == 2, "combo chain advances")
	_require(CombatRules.next_step(2, .1) == 0 and CombatRules.next_step(0, CombatRules.COMBO_WINDOW + .01) == 0, "combo resets after finisher or window")
	_require(CombatRules.in_arc(Vector3.ZERO, Vector3.FORWARD, Vector3(0, 0, -2), 2.3, 1.9), "target ahead is inside the arc")
	_require(not CombatRules.in_arc(Vector3.ZERO, Vector3.FORWARD, Vector3(0, 0, 2), 2.3, 1.9), "target behind is outside the arc")
	_require(not CombatRules.in_arc(Vector3.ZERO, Vector3.FORWARD, Vector3(0, 0, -4), 2.3, 1.9), "target beyond reach is missed")
	var parry := CombatRules.guarded(20, true, .1, Vector3.FORWARD, Vector3(0, 0, -1), false)
	var block := CombatRules.guarded(20, true, 1, Vector3.FORWARD, Vector3(0, 0, -1), false)
	var shield := CombatRules.guarded(20, true, 1, Vector3.FORWARD, Vector3(0, 0, -1), true)
	var behind := CombatRules.guarded(20, true, 1, Vector3.FORWARD, Vector3(0, 0, 1), true)
	_require(parry.parry and parry.damage == 0, "parry window negates the hit")
	_require(is_equal_approx(block.damage, 8) and is_equal_approx(block.stamina, 24) and is_equal_approx(shield.damage, 3), "guard reduces 60 %, 85 % with a shield")
	_require(behind.damage == 20 and not behind.blocked, "guard does not cover attacks from behind")
	_require(not CombatRules.dodge_invulnerable(0) and CombatRules.dodge_invulnerable(.1) and not CombatRules.dodge_invulnerable(.35), "dodge has an invulnerability window")
	_require(CombatRules.regen(10, .2, 1) == 10 and CombatRules.regen(10, 1, 1) == 36 and CombatRules.regen(99, 1, 1) == 100, "stamina regenerates after a delay up to the cap")
	_require(is_equal_approx(CombatRules.heavy_damage("item-riftblade", 1, 1), 28 * 2.6) and is_equal_approx(CombatRules.heavy_damage("item-riftblade", 0, 1), 28 * 1.6), "heavy damage scales with charge")

func _run() -> void:
	_rules()
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	game.save_path = "user://nexo_combat_%d.json" % OS.get_process_id()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	var combat: RefCounted = game.combat
	# Input bindings: every new action has a keyboard and a gamepad binding; touch has buttons.
	for action in ["attack", "dodge", "block", "lock", "heal", "weapon", "skill3", "skill4"]:
		var keyboard := false
		var pad := false
		for event in InputMap.action_get_events(action):
			keyboard = keyboard or event is InputEventKey
			pad = pad or event is InputEventJoypadButton or event is InputEventJoypadMotion
		_require(keyboard and pad, "keyboard and gamepad binding: " + action)
	for action in ["attack", "dodge", "block", "lock", "heal"]: _require(game.touch_buttons.has(action), "touch button: " + action)
	_require(game._switch_world(0), "Auralis loads")
	var guardian: Dictionary = game.enemies[0]
	var start_health: float = guardian.health
	# Unarmed three-hit combo through the buffered input path.
	_place_facing(guardian, 1.2)
	combat.stamina = CombatRules.MAX_STAMINA
	_require(combat.start_attack(false) and combat.attack.step == 0, "light attack starts the combo")
	_advance(.15)
	_require(is_equal_approx(guardian.health, start_health - 10), "first punch lands its damage")
	combat.combo_buffer = true
	_advance(.3)
	_require(combat.attack.get("step", -1) == 1, "buffered input chains into the second hit")
	_advance(.5)
	_require(combat.attack.is_empty() and is_equal_approx(guardian.health, start_health - 22), "second hit lands and the swing ends")
	_require(combat.stamina < CombatRules.MAX_STAMINA, "attacks spend stamina")
	# Behind the player: no damage. The earlier hits locked the guardian through aim assist, and a locked
	# swing turns to its target by design, so the lock is released for this check.
	combat.lock_target = {}
	game.settings.auto_lock = false
	game.player.position = guardian.body.position + Vector3(0, 0, 1.2)
	game.visual.rotation.y = 0.0
	var before: float = guardian.health
	_advance(1)
	combat.start_attack(false)
	_advance(.6)
	_require(guardian.health == before, "a swing never hits a target behind the player")
	game.settings.auto_lock = true
	# Weapons: only owned weapons cycle; the Riftblade finishes the guardian with its damage table.
	game.inventory["item-riftblade"] = 1
	combat.cycle_weapon()
	_require(combat.weapon_id() == "item-riftblade" and game.equipped == "item-riftblade", "weapon switch equips the owned Riftblade")
	combat.cycle_weapon()
	_require(combat.weapon_id() == "unarmed", "weapon switch skips the unowned Hellglaive")
	combat.cycle_weapon()
	var crystals := int(game.inventory.get("item-crystal", 0))
	var xp_before: int = game.xp
	for swing in range(6):
		if guardian.health <= 0: break
		_place_facing(guardian, 1.6)
		combat.stamina = CombatRules.MAX_STAMINA
		_advance(1)
		combat.start_attack(swing % 2 == 1, 1.0)
		_advance(.9)
	_require(guardian.health <= 0, "Riftblade and heavy swings defeat the guardian")
	_require(int(game.inventory.get("item-crystal", 0)) == crystals + 1 and game.xp == xp_before + int(game.worldscale.experience.guardian), "melee defeat records guardian loot and experience once")
	_require(int(game._progress_for("auralis").defeated) & 1, "melee defeat persists the guardian flag")
	# Patrol by melee: experience only.
	var patrol: Dictionary = game.patrols[0]
	var inventory_before: Dictionary = game.inventory.duplicate(true)
	xp_before = game.xp
	for swing in range(8):
		if patrol.health <= 0: break
		_place_facing(patrol, 1.4)
		combat.stamina = CombatRules.MAX_STAMINA
		_advance(1)
		combat.start_attack(true, 1.0)
		_advance(1)
	_require(patrol.health <= 0 and game.xp == xp_before + Rules.patrol_reward(0) and game.inventory == inventory_before, "patrol melee kill grants experience only")
	# Defensive actions against a real attacker dictionary.
	var attacker: Dictionary = game.enemies[1]
	game.player.position = attacker.body.position + Vector3(0, 0, -1.5)
	game.visual.rotation.y = 0.0
	game.health = 100.0
	combat.stamina = CombatRules.MAX_STAMINA
	_advance(1)
	_require(combat.dodge(Vector3.RIGHT), "dodge starts")
	game.visual.rotation.y = 0.0
	game.clock += .1
	combat.receive_hit(12, attacker)
	_require(game.health == 100.0 and combat.dodged == 1, "dodge frames avoid the hit")
	game.clock += .4
	combat.receive_hit(12, attacker)
	_require(game.health == 88.0, "after the dodge window hits land")
	combat.blocking = true
	combat.block_start = game.clock
	combat.receive_hit(12, attacker)
	_require(game.health == 88.0 and combat.parries == 1 and float(attacker.root_until) > game.clock, "a timely guard parries and staggers the attacker")
	combat.block_start = game.clock - 1
	var stamina_before: float = combat.stamina
	combat.receive_hit(12, attacker)
	_require(is_equal_approx(game.health, 88.0 - 4.8) and combat.stamina < stamina_before, "a held guard reduces damage and spends stamina")
	combat.blocking = false
	game.shield_until = game.clock + 1
	combat.receive_hit(50, attacker)
	_require(is_equal_approx(game.health, 83.2), "the Rime Barrier still absorbs hits")
	game.shield_until = 0.0
	# Lock-on chooses a living target; healing consumes a potion.
	combat.toggle_lock()
	_require(not combat.lock_target.is_empty() and combat.lock_target.health > 0, "lock-on selects a living enemy")
	combat.toggle_lock()
	_require(combat.lock_target.is_empty(), "lock-on toggles off")
	game.inventory["item-potion"] = 1
	game.health = 50.0
	combat.quick_heal()
	_require(game.health == 90.0 and int(game.inventory["item-potion"]) == 0, "quick heal uses a potion")
	# Quantum Echo repeats at half damage after 0.6 s; skill slots 3/4 cast real abilities.
	var echo_target: Dictionary = game.enemies[2]
	game.player.position = echo_target.body.position + Vector3(0, 0, -2)
	game.cooldowns.clear()
	var echo_start: float = echo_target.health
	_require(game._cast(7), "Quantum Echo casts")
	var after_cast: float = echo_target.health
	_advance(.7)
	_require(after_cast < echo_start and echo_target.health < after_cast, "Quantum Echo pulses a second time")
	game.cooldowns.clear()
	_require(game._cast(game.hotbar[0]) and game.cooldowns.has(game.skills[game.hotbar[0]].id), "skill slot 3 casts its ability")
	# Pose layer: an action pose moves the actual hand bone on every avatar rig.
	game.set_process(true)
	var moved: Array = []
	for avatar in game.avatars:
		game.selected_avatar = str(avatar.id)
		game._apply_avatar()
		for frame in range(3): await process_frame
		var skeleton: Skeleton3D = game.visual.find_children("*", "Skeleton3D", true, false)[0]
		var hand := -1
		for name in ["Hand_R", "hand_r"]:
			if hand < 0: hand = skeleton.find_bone(name)
		# Modified poses are valid while the skeleton publishes them (skeleton_updated), which is also
		# when bone attachments such as the weapon socket follow.
		var sampled := {}
		var sample := func() -> void: sampled["hand"] = skeleton.get_bone_global_pose(hand).origin
		skeleton.skeleton_updated.connect(sample)
		game.pose.attack = ""
		game.pose.guard = 0.0
		for frame in range(3): await process_frame
		var rest: Vector3 = sampled.get("hand", Vector3.ZERO)
		game.pose.attack = "overhead"
		game.pose.phase = .2
		game.pose.windup = .3
		game.pose.strike = .55
		for frame in range(3): await process_frame
		var raised: Vector3 = sampled.get("hand", Vector3.ZERO)
		skeleton.skeleton_updated.disconnect(sample)
		var distance: float = raised.distance_to(rest) * game.visual.scale.x
		_require(game.pose.bones.size() >= 10 and distance > .1, "pose layer moves the right hand on " + str(avatar.id) + " (%.2f)" % distance)
		moved.append({"avatar": avatar.id, "boneDelta": snappedf(distance, .001), "resolvedBones": game.pose.bones.size()})
		game.pose.attack = ""
	var report := {"status": "pass" if failures.is_empty() else "fail", "checks": checks, "failures": failures, "engine": Engine.get_version_info().string,
		"poseLayer": moved, "scope": "Actual Godot scene: melee combos, heavy swings, arcs, guardian/patrol rewards, dodge frames, parry/guard, shield, stamina, lock-on, weapon switching, healing, Quantum Echo, skill slots, key/gamepad/touch bindings and the pose layer moving real skeleton bones on all four avatars. Game time is stepped deterministically; no rendered-frame or device acceptance."}
	DirAccess.make_dir_recursive_absolute(report_path.get_base_dir())
	var file := FileAccess.open(report_path, FileAccess.WRITE)
	if file != null: file.store_string(JSON.stringify(report, "  "))
	print(("PASS" if failures.is_empty() else "FAIL") + " Combat: %d checks, %d failures" % [checks, failures.size()])
	game.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)

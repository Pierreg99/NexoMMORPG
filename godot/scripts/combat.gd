extends RefCounted
## Melee combat, defensive actions and their presentation for the local player: light combos and charged
## heavy swings per weapon, dodge with invulnerability frames, guard and parry, stamina, target lock,
## weapon switching, quick healing, delayed ability pulses, burns, damage numbers and slash arcs.

const CombatRules = preload("res://scripts/combat_rules.gd")
const Rules = preload("res://scripts/world_rules.gd")
const OW = preload("res://scripts/open_world_rules.gd")

var game: Node3D
var stamina := CombatRules.MAX_STAMINA
var stamina_spent_at := -100.0
var attack: Dictionary = {}
var combo_step := -1
var last_attack_end := -100.0
var combo_buffer := false
var attack_held_since := -1.0
var dodge_start := -100.0
var dodge_dir := Vector3.FORWARD
var blocking := false
var block_start := -100.0
var guard_broken_until := -100.0
var flinch_at := -100.0
var cast_at := -100.0
## Which cast animation plays (combat_pose.gd CASTS): ability_N, class_<id> or ult_<id>.
var cast_style := ""
var lock_target: Dictionary = {}
var lock_marker: Label3D
var shake := 0.0
var stop_until_ms := 0
var held: Dictionary = {}
var pressed: Dictionary = {}
var mouse_attack := false
var floaters: Array = []
var slashes: Array = []
var pulses: Array = []
var burns: Array = []
var hits_landed := 0
var parries := 0
var dodged := 0
const ECHO_WINDOW := 3.0
const ECHO_COLOR := Color("#6dffe1")
var echo_until := -1.0

func _prime_echo() -> void:
	echo_until = game.clock + ECHO_WINDOW
	game.immersion_wake = game.clock
	game.soundscape.cue("glass", .32, 1.18)

func echo_ready() -> bool:
	return game.clock < echo_until and game.health > 0

func _init(owner: Node3D) -> void:
	game = owner

func reset_world() -> void:
	game.touch_play.reset()
	echo_until = -1.0
	attack = {}
	combo_step = -1
	attack_held_since = -1.0
	lock_target = {}
	floaters.clear()
	slashes.clear()
	pulses.clear()
	burns.clear()
	lock_marker = null

# ---------------------------------------------------------------- input edges

func _available() -> bool:
	return not game.menu_open and not game.photo and game.health > 0

func is_held(action: String) -> bool:
	if not _available(): return false
	if action == "attack" and mouse_attack: return true
	if action == "block" and game.traversal.flying(): return Input.is_action_pressed(action)
	return Input.is_action_pressed(action) or game._touch_held(action)

## 1 on press, -1 on release, 0 otherwise; taps shorter than a physics frame are kept by `pressed`.
func edge(action: String) -> int:
	var now := is_held(action)
	var before: bool = held.get(action, false)
	held[action] = now
	if pressed.has(action):
		pressed.erase(action)
		if _available() and not before: return 1
	if Input.is_action_just_pressed(action) and _available(): return 1
	if now and not before: return 1
	if before and not now: return -1
	return 0

func press(action: String, spell := -1) -> void:
	pressed[action] = spell

## Capture the spell at touchdown. A profile switch before the next physics
## tick must not change the cast. Physical inputs still use the normal hotbar.
func _slot_edge(action: String, slot: int) -> void:
	var spell: int = pressed.get(action, -1)
	if edge(action) == 1:
		game._cast(spell if spell >= 0 else game.hotbar[slot])

# ---------------------------------------------------------------- state queries

func weapon_id() -> String:
	return game.equipped if CombatRules.is_weapon(game.equipped) else CombatRules.UNARMED

func attacking() -> bool:
	return not attack.is_empty()

func dodging() -> bool:
	return game.clock - dodge_start < CombatRules.DODGE_DURATION

func move_factor() -> float:
	if attacking(): return .35
	if blocking: return .45
	if attack_held_since >= 0: return .6
	return 1.0

func _spend(amount: float) -> bool:
	if stamina < amount * .5:
		game.notice = "Zu erschöpft · Ausdauer lädt"
		return false
	stamina = maxf(0, stamina - amount)
	stamina_spent_at = game.clock
	return true

# ---------------------------------------------------------------- per-frame update

func update(delta: float, moving: Vector3) -> void:
	stamina = CombatRules.regen(stamina, game.clock - stamina_spent_at, delta * game.heroes.stamina_factor())
	if not lock_target.is_empty() and (lock_target.health <= 0 or not is_instance_valid(lock_target.body) or lock_target.body.position.distance_to(game.player.position) > 20):
		lock_target = {}
	if edge("lock") == 1: toggle_lock()
	if edge("weapon") == 1: cycle_weapon()
	if edge("heal") == 1: quick_heal()
	_slot_edge("skill3", 0)
	_slot_edge("skill4", 1)
	if edge("dodge") == 1: dodge(moving)
	var was_blocking := blocking
	blocking = is_held("block") and not attacking() and not dodging() and game.clock >= guard_broken_until
	if blocking and not was_blocking: block_start = game.clock
	var attack_edge := edge("attack")
	if attack_edge == 1:
		if attacking(): combo_buffer = true
		elif not dodging(): attack_held_since = game.clock
	if attack_held_since >= 0:
		var hold: float = game.clock - attack_held_since
		if attack_edge == -1 or not is_held("attack") or hold >= CombatRules.MAX_CHARGE + .25:
			attack_held_since = -1.0
			if hold >= CombatRules.HEAVY_THRESHOLD: start_attack(true, CombatRules.charge_for(hold))
			else: start_attack(false)
	_advance_attack()
	_update_pulses()
	_update_burns()

func start_attack(heavy: bool, charge: float = 0.0) -> bool:
	if not _available() or dodging(): return false
	var id := weapon_id()
	var profile := CombatRules.weapon(id)
	if not _spend(CombatRules.HEAVY_STAMINA if heavy else float(profile.stamina)): return false
	combo_step = 2 if heavy else CombatRules.next_step(combo_step, game.clock - last_attack_end)
	var scale := 1.35 if heavy else 1.0
	# Commit the charge only once the attack cost is paid. A miss or cancel spends it.
	var echo := echo_ready()
	echo_until = -1.0
	attack = {"echo": echo, "heavy": heavy, "charge": charge, "start": game.clock, "step": combo_step, "hit": false, "weapon": id,
		"duration": float(profile.duration) * scale, "windup": float(profile.windup) * scale, "strike": float(profile.strike) * scale}
	combo_buffer = false
	_face_target()
	return true

func _face_target() -> void:
	if not lock_target.is_empty():
		var to: Vector3 = lock_target.body.position - game.player.position
		if Vector2(to.x, to.z).length() > .1: game.visual.rotation.y = atan2(to.x, to.z)

func _advance_attack() -> void:
	if attack.is_empty(): return
	var t: float = game.clock - float(attack.start)
	if not attack.hit and t >= float(attack.windup):
		attack.hit = true
		_melee_hit()
	var strike_done := t >= float(attack.strike)
	if combo_buffer and strike_done and not attack.heavy and int(attack.step) < 2:
		last_attack_end = game.clock
		attack = {}
		start_attack(false)
		return
	if t >= float(attack.duration):
		last_attack_end = game.clock
		attack = {}
		combo_buffer = false

func _melee_hit() -> void:
	game.soundscape.cue("slash", .44, .78 if attack.heavy else 1.05)
	var profile := CombatRules.weapon(str(attack.weapon))
	var heavy: bool = attack.heavy
	var level_scale: float = Rules.damage_scale(game._player_level())
	var damage := CombatRules.heavy_damage(str(attack.weapon), float(attack.charge), level_scale) if heavy else CombatRules.light_damage(str(attack.weapon), int(attack.step), level_scale)
	damage *= game.heroes.stat("melee")
	var echo: bool = attack.get("echo", false)
	if echo and not heavy: damage *= 1.5
	var reach := float(profile.reach) * (1.15 if heavy else 1.0)
	var push := float(profile.push) if heavy or int(attack.step) == 2 else 0.0
	var facing: Vector3 = game.visual.global_basis.z
	var earned := 0
	var landed := 0
	for target in game.patrols + game.enemies:
		if target.health <= 0: continue
		if not CombatRules.in_arc(game.player.position, facing, target.body.position, reach, float(profile.arc), .55 if target.get("boss", false) else .4): continue
		earned += hit_enemy(target, damage, 0.0, push, heavy)
		game.heroes.on_melee_hit(target)
		landed += 1
	hits_landed += landed
	if landed > 0 and not game.reduced_motion: shake = .18 if heavy else .1
	if landed > 0:
		hitstop(.075 if heavy else .035)
		if game.display != null: game.display.rumble(.25 if heavy else .12, .45 if heavy else .0, .12 if heavy else .06)
	if echo and landed > 0:
		if heavy:
			game.fx._shockwave(game.player.position, 4.5, ECHO_COLOR, .45, .16)
			for foe in game.patrols + game.enemies:
				if foe.health > 0 and not foe.get("boss", false) and foe.body.position.distance_squared_to(game.player.position) <= 4.5 * 4.5:
					foe.root_until = maxf(foe.root_until, game.clock + 1.8)
			game.notice = "Echowelle · Gegner im Umkreis festgesetzt"
		else:
			stamina = minf(CombatRules.MAX_STAMINA, stamina + 15.0)
			game.notice = "Echokonter · +50 % Schaden und Ausdauer zurück"
	_slash(reach, float(profile.arc), ECHO_COLOR if echo else Color(str(profile.color)), heavy)
	if heavy and profile.has("special") and float(attack.charge) >= .5: earned += _special(str(profile.special), damage, Color(str(profile.color)), facing)
	game._grant_xp(earned)

## Weapon specials: a travelling plasma lane, a gravity quake ring that roots, or a phase lunge.
func _special(kind: String, damage: float, color: Color, facing: Vector3) -> int:
	var spec: Dictionary = CombatRules.SPECIALS[kind]
	var origin: Vector3 = game.player.position
	var earned := 0
	facing.y = 0
	facing = facing.normalized()
	match kind:
		"wave":
			var root: Node3D = game.fx._root(origin + Vector3.UP * 1.0)
			var crescent := TorusMesh.new()
			crescent.inner_radius = .9
			crescent.outer_radius = 1.1
			crescent.rings = 32
			crescent.ring_segments = 4
			var material: ShaderMaterial = game.fx._material(color, .8, 12.0)
			var blade := MeshInstance3D.new()
			blade.mesh = crescent
			blade.material_override = material
			blade.scale = Vector3(1.4, .25, .5)
			root.add_child(blade)
			root.rotation.y = atan2(facing.x, facing.z)
			var struck := {}
			game.fx._add(root, .5, func(node: Node3D, t: float) -> void:
				node.position = origin + Vector3.UP + facing * float(spec.range) * t
				material.set_shader_parameter("fade", 1.0 - t * .7)
				for target in game.patrols + game.enemies:
					var key: int = (target.body as Node).get_instance_id()
					if target.health <= 0 or struck.has(key): continue
					var rel: Vector3 = target.body.position - origin
					var along := rel.dot(facing)
					if along > 0 and along <= float(spec.range) * t + 1.0 and (rel - facing * along).length() <= float(spec.width):
						struck[key] = true
						game._grant_xp(hit_enemy(target, damage * float(spec.factor), 0.0, 1.5, true)))
		"quake":
			game.fx._shockwave(origin, float(spec.radius), color, .6, .22)
			game.fx._spikes(origin, float(spec.radius), 8, color, 1.0, 1.1, int(game.clock * 10), .3)
			for target in game.patrols + game.enemies:
				if target.health > 0 and target.body.position.distance_to(origin) <= float(spec.radius):
					earned += hit_enemy(target, damage * float(spec.factor), float(spec.root), 0.0, true)
			if not game.reduced_motion: shake = maxf(shake, .3)
			hitstop(.1)
		"lunge":
			game.player.velocity = facing * (float(spec.distance) / .22) + Vector3.UP * .5
			game.dash_until = game.clock + .22
			game.phase_until = maxf(game.phase_until, game.clock + float(spec.phase))
			game.fx.spawn(4, origin, 1.5, color, origin + facing * float(spec.distance), [])
			for target in game.patrols + game.enemies:
				if target.health <= 0: continue
				var rel: Vector3 = target.body.position - origin
				var along := rel.dot(facing)
				if along > 0 and along <= float(spec.distance) + 1.0 and (rel - facing * along).length() <= 1.6:
					earned += hit_enemy(target, damage * float(spec.factor), 0.0, 2.0, true)
	game.notice = str(spec.text)
	return earned

## Shared damage path for melee and abilities. Returns experience to grant; guardian loot is recorded once.
func hit_enemy(target: Dictionary, amount: float, root: float, push: float, strong: bool = false) -> int:
	if target.health <= 0 or amount <= 0: return 0
	# A scanned weak point takes more damage; every hit charges the Overdrive meter.
	if game.eye != null: amount *= game.eye.damage_bonus(target)
	# The hero class scales every hit and applies its passive (rage, ambush, marked prey, riposte).
	if game.heroes != null: amount = game.heroes.outgoing(target, amount)
	# Affixes and states: armor takes less, a dazed charger takes more.
	amount *= float(target.get("taken", 1.0))
	if game.clock < float(target.get("exposed_until", -1.0)): amount *= 1.5
	target.health = maxf(0, float(target.health) - amount)
	if game.ultimates != null: game.ultimates.on_damage(amount, target.health <= 0)
	game.open_world.alert(target)
	# Aim assist: whatever the traveler hits becomes the lock target when nothing is locked.
	if lock_target.is_empty() and bool(game.settings.get("auto_lock", true)) and target.health > 0: lock_target = target
	if root > 0: target.root_until = maxf(float(target.root_until), game.clock + root)
	# Positive push knocks back; negative pulls toward the player but never closer than 1.3 m.
	if push != 0 and not target.get("boss", false):
		var away: Vector3 = target.body.position - game.player.position
		away.y = 0
		var distance := away.length()
		# Patrols are knocked back (or lifted by strong hits) as an impulse they slide out of;
		# guardians, brutes with poise and pulls still move at once.
		var knocked: bool = push > 0 and game.enemy_roles != null and game.enemy_roles.knock(target, away, push)
		if not knocked and distance > .01 and not (push > 0 and target.get("poise", false)):
			target.body.position += away / distance * (push if push > 0 else maxf(push, 1.3 - distance))
	if game.enemy_roles != null and is_instance_valid(target.get("visual")): game.enemy_roles.pace(target.visual, 1.0)
	game._play_animation(target.visual, "Hit")
	game.fx.sparks(target.body.position + Vector3.UP * (1.8 if target.get("boss", false) else 1.1), Color("#ffb067") if strong else Color("#fff3d6"), strong)
	damage_number(target.body.position + Vector3.UP * (3.3 if target.get("boss", false) else 2.4), str(int(round(amount))), Color("#ffb067") if strong else Color("#fff3d6"))
	if target.health > 0: return 0
	hitstop(.09)
	if game.heroes != null: game.heroes.on_kill(target)
	if target.has("respawn_at"): return game.open_world.defeated(target)
	var state: Dictionary = game._progress_for(str(game.worlds[game.selected_world].id))
	if target.boss: state.boss_defeated = true
	else: state.defeated = int(state.get("defeated", 0)) | (1 << int(target.anchor))
	var item := "item-artifact" if target.boss else "item-crystal"
	game.inventory[item] = mini(999, int(game.inventory.get(item, 0)) + 1)
	game._save_progress()
	return int(game.worldscale.experience.boss if target.boss else game.worldscale.experience.guardian)

# ---------------------------------------------------------------- defensive actions

func dodge(moving: Vector3) -> bool:
	if not _available() or dodging(): return false
	if not _spend(CombatRules.DODGE_STAMINA): return false
	var direction: Vector3 = moving if moving.length_squared() > .01 else -game.visual.global_basis.z
	direction.y = 0
	dodge_dir = direction.normalized()
	if moving.length_squared() > .01: game.visual.rotation.y = atan2(dodge_dir.x, dodge_dir.z)
	dodge_start = game.clock
	attack = {}
	attack_held_since = -1.0
	blocking = false
	return true

## Every enemy hit on the player passes here: shield ability, dodge frames, parry, block, then health.
func receive_hit(amount: float, attacker: Dictionary) -> void:
	if game.clock < game.shield_until: return
	# Arrival protection after spawning, respawning, travel and gates.
	if game.safety != null and game.safety.guarded(): return
	if game.clock < game.phase_until:
		dodged += 1
		damage_number(game.player.position + Vector3.UP * 2.2, "Phase", Color("#d6a8ff"))
		return
	if dodging() and CombatRules.dodge_invulnerable(game.clock - dodge_start):
		dodged += 1
		var precise: bool = game.clock - dodge_start <= .16 and amount > 0
		if precise: _prime_echo()
		damage_number(game.player.position + Vector3.UP * 2.2, "Perfekt!" if precise else "Ausgewichen", ECHO_COLOR)
		return
	var to: Vector3 = attacker.body.position - game.player.position
	var guard := CombatRules.guarded(amount, blocking, game.clock - block_start, game.visual.global_basis.z, to, game.equipped == "item-shield")
	if guard.parry:
		parries += 1
		if amount > 0: _prime_echo()
		attacker.root_until = game.clock + 1.6
		game._play_animation(attacker.visual, "Hit")
		stamina = minf(CombatRules.MAX_STAMINA, stamina + 15)
		game.heroes.on_parry()
		game.notice = "Parade! Der Gegner taumelt."
		hitstop(.12)
		damage_number(attacker.body.position + Vector3.UP * 2.4, "Parade", Color("#ffe3aa"))
		return
	if guard.blocked:
		stamina = maxf(0, stamina - float(guard.stamina))
		stamina_spent_at = game.clock
		if stamina <= 0:
			blocking = false
			guard_broken_until = game.clock + 1.0
			game.notice = "Deckung durchbrochen!"
	# Every armor piece carried reduces what still gets through.
	var damage := float(guard.damage) * maxf(.4, 1.0 - OW.armor_reduction(game.inventory) - game.realm_armor())
	if damage > 0: damage = game.heroes.incoming(damage)
	game.health = maxf(0, game.health - damage)
	if damage > 0:
		flinch_at = game.clock
		if not game.reduced_motion: shake = maxf(shake, .08)
		game.touch_play.running = false
		if game.display != null: game.display.rumble(.35, clampf(damage / 25.0, .2, 1.0), .18)
	if game.health == 0: game._respawn.call_deferred()

# ---------------------------------------------------------------- utility actions

func toggle_lock() -> void:
	if not lock_target.is_empty():
		lock_target = {}
		game.notice = "Zielerfassung aus"
		return
	var best := INF
	var forward: Vector3 = -game.camera_rig.global_basis.z
	for target in game.patrols + game.enemies:
		if target.health <= 0: continue
		var to: Vector3 = target.body.position - game.player.position
		var distance := to.length()
		if distance > 16: continue
		var score := distance * (2.0 - Vector2(forward.x, forward.z).normalized().dot(Vector2(to.x, to.z).normalized()))
		if score < best:
			best = score
			lock_target = target
	game.notice = "Ziel erfasst" if not lock_target.is_empty() else "Kein Gegner in Reichweite"

func owned_weapons() -> Array:
	var list := [CombatRules.UNARMED]
	for id in CombatRules.WEAPONS:
		if id != CombatRules.UNARMED and int(game.inventory.get(id, 0)) > 0: list.append(id)
	return list

func cycle_weapon() -> void:
	var options := owned_weapons()
	var next: String = options[(options.find(weapon_id()) + 1) % options.size()]
	game.equipped = "" if next == CombatRules.UNARMED else next
	game._apply_equipment()
	game._save_progress()
	game.notice = "Waffe: " + str(CombatRules.weapon(next).name)

func quick_heal() -> void:
	for id in ["item-potion", "item-food"]:
		if int(game.inventory.get(id, 0)) > 0:
			game._use_item(id)
			return
	game.notice = "Keine Tränke oder Nahrung im Inventar."

func queue_pulse(position: Vector3, damage: float, radius: float, color: Color, delay: float = .6) -> void:
	pulses.append({"at": game.clock + delay, "position": position, "damage": damage, "radius": radius, "color": color})

## Magma Forge burn: a fixed number of ticks; a new burn on the same target refills them.
func ignite(target: Dictionary, damage: float) -> void:
	var ticks := int(round(CombatRules.BURN_SECONDS / CombatRules.BURN_TICK))
	for burn in burns:
		if is_same(burn.target, target):
			burn.ticks = ticks
			return
	burns.append({"target": target, "damage": damage, "next": game.clock + CombatRules.BURN_TICK, "ticks": ticks})

func _update_burns() -> void:
	var earned := 0
	for burn in burns.duplicate():
		var target: Dictionary = burn.target
		if target.health > 0 and game.clock >= float(burn.next):
			burn.next = float(burn.next) + CombatRules.BURN_TICK
			burn.ticks = int(burn.ticks) - 1
			earned += hit_enemy(target, float(burn.damage), 0.0, 0.0, true)
		if target.health <= 0 or int(burn.ticks) <= 0: burns.erase(burn)
	game._grant_xp(earned)

func _update_pulses() -> void:
	for pulse in pulses.duplicate():
		if game.clock < float(pulse.at): continue
		pulses.erase(pulse)
		var earned := 0
		for target in game.patrols + game.enemies:
			if target.health > 0 and target.body.position.distance_to(pulse.position) <= float(pulse.radius):
				earned += hit_enemy(target, float(pulse.damage), 1.0, 0.0)
		var ring: MeshInstance3D = game._ring(game.world_root, pulse.position + Vector3(0, .2, 0), float(pulse.radius) * .8, game._energy_material(pulse.color))
		game.active_effects.append({"node": ring, "age": 0.0, "duration": .5, "radius": 1.2, "position": ring.position})
		game._grant_xp(earned)

# ---------------------------------------------------------------- presentation

func damage_number(at: Vector3, text: String, color: Color) -> void:
	if not is_instance_valid(game.world_root): return
	if text.is_valid_int() and not bool(game.settings.get("numbers", true)): return
	var label: Label3D = game._new_world_caption()
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 44
	label.outline_size = 10
	label.pixel_size = .006
	label.modulate = color
	label.font = game.Holo.body_font
	game.world_root.add_child(label)
	label.position = at
	floaters.append({"node": label, "age": 0.0, "origin": at})

func _slash(reach: float, arc: float, color: Color, heavy: bool) -> void:
	if not is_instance_valid(game.world_root): return
	# A thin fan between 45 % and 100 % of the reach traces the swing in front of the player.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 14
	for i in range(steps):
		var a0 := -arc * .5 + arc * i / steps
		var a1 := -arc * .5 + arc * (i + 1) / steps
		var quad := [Vector3(sin(a0), 0, cos(a0)) * reach * .45, Vector3(sin(a0), 0, cos(a0)) * reach, Vector3(sin(a1), 0, cos(a1)) * reach, Vector3(sin(a1), 0, cos(a1)) * reach * .45]
		for index in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.add_vertex(quad[index])
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	var material: ShaderMaterial = game._energy_material(color)
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.world_root.add_child(mesh)
	mesh.global_position = game.player.position + Vector3.UP * (1.15 if not heavy else .9)
	mesh.global_rotation = Vector3(0, game.visual.rotation.y, .35 if int(attack.get("step", 0)) == 1 else -.2 if heavy else 0.0)
	slashes.append({"node": mesh, "age": 0.0})

## A few frames of near-freeze when a blow lands, a kill or a parry: the hit reads as weight. Real
## time ends it, so the slowed clock cannot stretch it. Off in tests, with reduced motion or no shake.
func hitstop(seconds: float) -> void:
	if game.test_mode or game.reduced_motion or not bool(game.settings.get("shake", true)): return
	Engine.time_scale = .06
	stop_until_ms = maxi(stop_until_ms, Time.get_ticks_msec() + int(seconds * 1000.0))

## Visual-only updates: floaters, slash fade, lock marker and camera shake.
func animate(delta: float) -> void:
	if stop_until_ms > 0 and Time.get_ticks_msec() >= stop_until_ms:
		Engine.time_scale = 1.0
		stop_until_ms = 0
	for entry in floaters.duplicate():
		entry.age += delta
		if not is_instance_valid(entry.node) or entry.age > .85:
			if is_instance_valid(entry.node): entry.node.queue_free()
			floaters.erase(entry)
			continue
		entry.node.position = entry.origin + Vector3.UP * (0.0 if game.reduced_motion else entry.age * 1.2)
		entry.node.modulate.a = 1.0 - entry.age / .85
	for entry in slashes.duplicate():
		entry.age += delta
		if not is_instance_valid(entry.node) or entry.age > .22:
			if is_instance_valid(entry.node): entry.node.queue_free()
			slashes.erase(entry)
			continue
		entry.node.scale = Vector3(1, 1, 1) * (1.0 + entry.age * 1.5)
	if lock_target.is_empty():
		if is_instance_valid(lock_marker): lock_marker.visible = false
	else:
		if not is_instance_valid(lock_marker) and is_instance_valid(game.world_root):
			lock_marker = game._new_world_caption()
			lock_marker.text = "◆"
			lock_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lock_marker.no_depth_test = true
			lock_marker.font_size = 64
			lock_marker.pixel_size = .006
			lock_marker.modulate = Color("#ff6a5a")
			game.world_root.add_child(lock_marker)
		if is_instance_valid(lock_marker):
			lock_marker.visible = not game.photo
			lock_marker.position = lock_target.body.position + Vector3.UP * (3.7 if lock_target.get("boss", false) else 2.85)
	shake = maxf(0, shake - delta * .9)
	var felt := shake if bool(game.settings.get("shake", true)) else 0.0
	game.camera.h_offset = randf_range(-1, 1) * felt * .25
	game.camera.v_offset = randf_range(-1, 1) * felt * .18

## Feeds the procedural pose layer and the crouch/lean of the avatar.
func update_pose(pose: Object, delta: float) -> void:
	if pose == null: return
	if attack.is_empty() and attack_held_since >= 0 and game.clock - attack_held_since >= CombatRules.HEAVY_THRESHOLD:
		pose.attack = "heavy"
		pose.phase = 0.0
		pose.charge = CombatRules.charge_for(game.clock - attack_held_since)
	elif attack.is_empty():
		pose.attack = ""
	else:
		var profile := CombatRules.weapon(str(attack.weapon))
		pose.attack = "heavy" if attack.heavy else str(profile.poses[int(attack.step)])
		pose.phase = clampf((game.clock - float(attack.start)) / float(attack.duration), 0.0001, 1)
		pose.windup = float(attack.windup) / float(attack.duration)
		pose.strike = float(attack.strike) / float(attack.duration)
	pose.guard = move_toward(pose.guard, 1.0 if blocking else 0.0, delta * 8)
	pose.cast = clampf(1.0 - (game.clock - cast_at) / .5, 0, 1) * (1.0 if game.clock - cast_at > .08 else (game.clock - cast_at) / .08)
	pose.cast_style = cast_style
	pose.cast_time = game.clock - cast_at
	var dodge_t: float = (game.clock - dodge_start) / CombatRules.DODGE_DURATION
	pose.dodge = sin(clampf(dodge_t, 0, 1) * PI) if dodge_t < 1 else 0.0
	pose.flinch = clampf(1.0 - (game.clock - flinch_at) / .35, 0, 1)
	pose.air = move_toward(pose.air, 0.0 if game.player.is_on_floor() else 1.0, delta * 6)
	var seated: bool = (game.riding != null and game.riding.riding()) or (game.vehicles != null and game.vehicles.driving())
	pose.ride = move_toward(pose.ride, 1.0 if seated else 0.0, delta * 6)
	pose.climb = move_toward(pose.climb, float(game.traversal.hints.get("climb", 0.0)), delta * 8)
	pose.slide = move_toward(pose.slide, float(game.traversal.hints.get("slide", 0.0)), delta * 8)
	game.visual.position.y = -.32 * pose.dodge - pose.cast_drop()

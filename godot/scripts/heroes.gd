extends RefCounted
## Hero classes from Data/heroes.json (shared with Unreal's NexoHeroes.h). Each class has:
## - stat multipliers on the traveler: health, damage, melee, ability, speed, cooldown and stamina, plus a
##   flat armor share of incoming damage
## - one passive with a hook into combat (low-health rage, ambush, last stand, kill heal, regen, …)
## - one class skill on G / Share / the touch button "Klasse"; its fields compose the effect (radius or
##   cone, damage, root, push, burn, slow, shield, phase, heal, dash, pulses, haste, echo, lifesteal)
## The ten former cosmetic styles are full classes now, and eight more join them.

const Rules = preload("res://scripts/world_rules.gd")
const CombatRules = preload("res://scripts/combat_rules.gd")

var game: Node3D
var classes: Array = []
var current: Dictionary = {}
var ready_at := 0.0
var last_hurt_at := -100.0
var riposte_until := -10.0
var last_stand_at := -1000.0
var haste := 1.0
var haste_until := -10.0
var casts := 0

func _init(owner: Node3D) -> void:
	game = owner

func select(id: String) -> void:
	current = {}
	for entry in classes:
		if str(entry.id) == id: current = entry
	if current.is_empty() and not classes.is_empty(): current = classes[0]
	ready_at = 0.0
	riposte_until = -10.0
	haste_until = -10.0

func find(id: String) -> Dictionary:
	for entry in classes:
		if str(entry.id) == id: return entry
	return {}

func stat(key: String) -> float:
	if current.is_empty(): return 0.0 if key == "armor" else 1.0
	return float((current.stats as Dictionary).get(key, 0.0 if key == "armor" else 1.0))

func _passive(kind: String) -> Dictionary:
	if current.is_empty() or str(current.passive.kind) != kind: return {}
	return current.passive

func color() -> Color:
	return Color(str(current.get("color", "#6be4ff")))

# ---------------------------------------------------------------- stat hooks

func max_health(level: int) -> float:
	return roundf(Rules.max_health(level) * stat("health"))

func speed_factor() -> float:
	return stat("speed") * (1.08 if game.watch.has_boon(0) else 1.0) * (haste if game.clock < haste_until else 1.0)

func ability_cooldown(base: float, level: int) -> float:
	return base * (.94 if game.watch.has_boon(2) else 1.0) * stat("cooldown") * CombatRules.cooldown_scale(level)

func ability_radius(radius: float) -> float:
	var p := _passive("radius")
	return radius * (float(p.value) if not p.is_empty() else 1.0)

func xp(amount: int) -> int:
	var p := _passive("xp")
	return int(round(amount * (float(p.value) if not p.is_empty() else 1.0)))

func stamina_factor() -> float:
	var p := _passive("stamina")
	return stat("stamina") * (1.12 if game.watch.has_boon(1) else 1.0) * (float(p.value) if not p.is_empty() else 1.0)

## Every hit the traveler lands passes here (melee, abilities, class skill, pulses and burns).
func outgoing(target: Dictionary, amount: float) -> float:
	amount *= stat("damage")
	if game.kitchen.meal == game.kitchen.BREAD: amount *= 1.12
	var p := _passive("low_health_damage")
	if not p.is_empty() and game.health < max_health(game._player_level()) * float(p.threshold): amount *= float(p.value)
	p = _passive("lock_damage")
	if not p.is_empty() and game.combat.lock_target == target: amount *= float(p.value)
	p = _passive("ambush")
	if not p.is_empty() and float(target.health) >= float(target.get("max_health", target.health)) - .01: amount *= float(p.value)
	p = _passive("riposte")
	if not p.is_empty() and game.clock < riposte_until:
		amount *= float(p.value)
		riposte_until = -10.0
	return amount

## Incoming damage after guard: armor and Standhaft; Gottesschild refuses a lethal hit once a minute.
func incoming(amount: float) -> float:
	last_hurt_at = game.clock
	if game.kitchen.meal == game.kitchen.BROTH: amount *= .85
	var armor := stat("armor")
	var p := _passive("fortify")
	if not p.is_empty() and game.health < max_health(game._player_level()) * float(p.threshold): armor += float(p.value)
	amount *= 1.0 - clampf(armor, -.5, .8)
	p = _passive("last_stand")
	if not p.is_empty() and amount >= game.health and game.clock - last_stand_at >= float(p.threshold):
		last_stand_at = game.clock
		game.shield_until = maxf(game.shield_until, game.clock + float(p.value))
		game.combat.damage_number(game.player.position + Vector3.UP * 2.4, "Gottesschild", color())
		game.notice = "Gottesschild: Der Tod muss warten."
		return maxf(0.0, game.health - 1.0)
	return amount

func on_melee_hit(target: Dictionary) -> void:
	var p := _passive("burn_melee")
	if not p.is_empty() and target.health > 0: game.combat.ignite(target, float(p.value) * Rules.damage_scale(game._player_level()))
	p = _passive("slow_on_hit")
	if not p.is_empty() and target.health > 0: target.slow_until = maxf(float(target.get("slow_until", 0.0)), game.clock + float(p.value))

func on_ability_hit(target: Dictionary) -> void:
	var p := _passive("ignite")
	if not p.is_empty() and target.health > 0: game.combat.ignite(target, float(p.value) * Rules.damage_scale(game._player_level()))

func on_ability_cast(origin: Vector3, damage: float, radius: float, tint: Color) -> void:
	var p := _passive("ability_echo")
	if not p.is_empty() and damage > 0: game.combat.queue_pulse(origin, damage * float(p.value), radius, tint)

func on_parry() -> void:
	var p := _passive("riposte")
	if not p.is_empty(): riposte_until = game.clock + float(p.threshold)

func on_kill(target: Dictionary) -> void:
	var p := _passive("kill_heal")
	if not p.is_empty():
		game.health = minf(max_health(game._player_level()), game.health + float(p.value))
		game.combat.damage_number(game.player.position + Vector3.UP * 2.2, "+%d" % int(p.value), Color("#8dff8a"))
	p = _passive("kill_pulse")
	if not p.is_empty() and is_instance_valid(target.get("body")): game.combat.queue_pulse((target.body as Node3D).position, float(p.value), float(p.threshold), color(), .15)
	p = _passive("cooldown_on_kill")
	if not p.is_empty():
		for id in game.cooldowns: game.cooldowns[id] = float(game.cooldowns[id]) - float(p.value)
		ready_at -= float(p.value)

func update(delta: float) -> void:
	var p := _passive("regen")
	if p.is_empty() or game.health <= 0: return
	var cap := max_health(game._player_level())
	if game.health < cap and game.clock - last_hurt_at >= float(p.threshold): game.health = minf(cap, game.health + float(p.value) * delta)

# ---------------------------------------------------------------- class skill

func remaining() -> float:
	return maxf(0.0, ready_at - game.clock)

func total() -> float:
	if current.is_empty(): return 1.0
	return ability_cooldown(float(current.skill.cooldown), game._player_level())

func cast() -> bool:
	if current.is_empty() or game.menu_open or game.photo or game.health <= 0 or game.vehicles.driving() or game.aircraft.flying(): return false
	var skill: Dictionary = current.skill
	if game.clock < ready_at:
		game.notice = "%s lädt noch: %d s" % [skill.name, ceili(remaining())]
		return false
	var level: int = game._player_level()
	ready_at = game.clock + total()
	casts += 1
	var tint := color()
	var power := Rules.damage_scale(level) * stat("ability")
	var damage := float(skill.get("damage", 0.0)) * power
	var radius := ability_radius(float(skill.get("radius", 0.0)))
	var cone := float(skill.get("cone", 0.0))
	game.combat._face_target()
	var facing: Vector3 = game.visual.global_basis.z
	facing.y = 0
	facing = facing.normalized()
	var origin: Vector3 = game.player.position
	var center := origin
	var dash := float(skill.get("dash", 0.0))
	if dash > 0:
		game.player.velocity = facing * (dash / .18) + Vector3(0, 1, 0)
		game.dash_until = game.clock + .18
		center = origin + facing * dash
	if skill.has("phase"): game.phase_until = maxf(game.phase_until, game.clock + float(skill.phase))
	if skill.has("shield"): game.shield_until = maxf(game.shield_until, game.clock + float(skill.shield))
	var cap := max_health(level)
	if skill.has("heal"): game.health = minf(cap, game.health + cap * float(skill.heal))
	if skill.has("haste"):
		haste = float(skill.haste)
		haste_until = game.clock + float(skill.get("hasteSeconds", 3.0))
	var pulses := int(skill.get("pulses", 1))
	var struck: Array = []
	var earned := 0
	if pulses > 1:
		for i in range(pulses): game.combat.queue_pulse(center, damage, radius, tint, .05 + i * float(skill.get("interval", .5)))
	elif dash > 0 and damage > 0:
		game.combat.queue_pulse(center, damage, radius, tint, .2)
	else:
		for target in game.patrols + game.enemies:
			if target.health <= 0 or not _covers(origin, facing, radius, cone, (target.body as Node3D).position): continue
			struck.append(target.body.position)
			if damage > 0:
				var before := float(target.health)
				earned += game.combat.hit_enemy(target, damage, float(skill.get("root", 0.0)), float(skill.get("push", 0.0)), true)
				if skill.has("lifesteal"): game.health = minf(cap, game.health + (before - float(target.health)) * float(skill.lifesteal))
				if skill.has("burn") and target.health > 0: game.combat.ignite(target, float(skill.burn) * power)
				on_ability_hit(target)
			elif skill.has("root"): target.root_until = maxf(float(target.get("root_until", 0.0)), game.clock + float(skill.root))
			if skill.has("slow") and target.health > 0: target.slow_until = game.clock + float(skill.slow)
	if skill.get("echo", false): game.combat.queue_pulse(center, damage * .5, radius, tint)
	game.combat.cast_at = game.clock
	game.combat.cast_style = "class_" + str(current.id)
	# Every class has its own set piece (skill_fx.gd).
	game.skill_fx.play(str(current.id), origin, center, facing, maxf(radius, 1.5), tint, struck)
	game.notice = "%s · %s" % [current.name, skill.name]
	game._grant_xp(earned)
	return true

static func _covers(origin: Vector3, facing: Vector3, radius: float, cone: float, at: Vector3) -> bool:
	var to := at - origin
	to.y = 0
	if to.length() > radius: return false
	if cone <= 0 or to.length() < .6: return true
	return rad_to_deg(facing.angle_to(to.normalized())) <= cone * .5

# ---------------------------------------------------------------- menu text

static func describe(entry: Dictionary, roles: Dictionary) -> String:
	if entry.is_empty(): return ""
	var stats: Dictionary = entry.stats
	var parts: PackedStringArray = []
	for pair in [["health", "Leben"], ["damage", "Schaden"], ["melee", "Nahkampf"], ["ability", "Fähigkeiten"], ["speed", "Tempo"], ["stamina", "Ausdauer"]]:
		var value := float(stats.get(pair[0], 1.0))
		if absf(value - 1.0) > .001: parts.append("%s %+d %%" % [pair[1], roundi((value - 1.0) * 100.0)])
	var cooldown := float(stats.get("cooldown", 1.0))
	if absf(cooldown - 1.0) > .001: parts.append("Abklingzeit %+d %%" % roundi((cooldown - 1.0) * 100.0))
	var armor := float(stats.get("armor", 0.0))
	if absf(armor) > .001: parts.append("Rüstung %+d %%" % roundi(armor * 100.0))
	var skill: Dictionary = entry.skill
	return "%s · %s%s\n%s\n%s\nPassiv · %s: %s\nKlassenfähigkeit (G) · %s: %s · %d s" % [str(entry.name).to_upper(), str(roles.get(entry.role, entry.role)),
		" · NEU" if entry.get("isNew", false) else "", entry.summary, " · ".join(parts), entry.passive.name, entry.passive.text, skill.name, skill.text, int(skill.cooldown)]

extends RefCounted
## Engine-light melee rules in metres and seconds: weapon profiles, combo chain, hit arcs,
## block/parry and stamina. Godot runtime and tests share these values.

const UNARMED := "unarmed"
# Per weapon: damage per combo step, reach, full arc (radians), swing phases (wind-up end, strike end,
# total duration), the pose of each step, stamina per light swing and knockback on the finisher.
const WEAPONS := {
	"unarmed": {"name": "Nexus-Faust", "damage": [10.0, 12.0, 18.0], "reach": 1.7, "arc": 1.3,
		"windup": .1, "strike": .2, "duration": .42, "poses": ["punch_r", "punch_l", "uppercut"], "stamina": 5.0, "push": 1.5, "color": "#9fe8ff"},
	"item-riftblade": {"name": "Rissklinge", "damage": [17.0, 19.0, 28.0], "reach": 2.3, "arc": 1.9,
		"windup": .12, "strike": .24, "duration": .46, "poses": ["slash_r", "slash_l", "overhead"], "stamina": 7.0, "push": 2.0, "color": "#7fe9ff"},
	"item-hellglaive": {"name": "Höllengleve", "damage": [25.0, 25.0, 42.0], "reach": 3.1, "arc": 2.5,
		"windup": .2, "strike": .36, "duration": .66, "poses": ["sweep", "thrust", "overhead"], "stamina": 10.0, "push": 3.2, "color": "#ff7a3e"},
	# Hyperfuture weapons, procedurally modeled; a charged heavy swing triggers their special.
	"item-plasmablade": {"name": "Plasmaklinge", "damage": [21.0, 23.0, 34.0], "reach": 2.5, "arc": 2.0,
		"windup": .1, "strike": .2, "duration": .4, "poses": ["slash_r", "slash_l", "thrust"], "stamina": 7.0, "push": 1.6, "color": "#4ff3ff", "special": "wave"},
	"item-gravhammer": {"name": "Gravhammer", "damage": [30.0, 30.0, 52.0], "reach": 2.6, "arc": 2.2,
		"windup": .26, "strike": .42, "duration": .78, "poses": ["sweep", "overhead", "overhead"], "stamina": 12.0, "push": 4.0, "color": "#9b7bff", "special": "quake"},
	"item-pulsespear": {"name": "Pulsspeer", "damage": [22.0, 24.0, 36.0], "reach": 3.4, "arc": 1.1,
		"windup": .14, "strike": .26, "duration": .5, "poses": ["thrust", "thrust", "sweep"], "stamina": 8.0, "push": 2.4, "color": "#ffd166", "special": "lunge"},
	# Realm weapons, sold by the realms' merchants (realms.json).
	"item-soulscythe": {"name": "Seelensense", "damage": [26.0, 26.0, 40.0], "reach": 3.0, "arc": 2.8,
		"windup": .18, "strike": .32, "duration": .6, "poses": ["sweep", "sweep", "overhead"], "stamina": 9.0, "push": 2.6, "color": "#5af0d0", "special": "wave"},
	"item-seraphblade": {"name": "Seraphklinge", "damage": [24.0, 26.0, 38.0], "reach": 2.6, "arc": 2.1,
		"windup": .11, "strike": .22, "duration": .44, "poses": ["slash_r", "slash_l", "overhead"], "stamina": 7.0, "push": 2.0, "color": "#ffe08a", "special": "wave"},
	"item-infernoaxe": {"name": "Infernoaxt", "damage": [33.0, 33.0, 58.0], "reach": 2.7, "arc": 2.3,
		"windup": .28, "strike": .44, "duration": .8, "poses": ["overhead", "sweep", "overhead"], "stamina": 12.0, "push": 4.2, "color": "#ff4a12", "special": "quake"},
	"item-starlance": {"name": "Sternenlanze", "damage": [25.0, 27.0, 41.0], "reach": 3.7, "arc": 1.1,
		"windup": .14, "strike": .26, "duration": .5, "poses": ["thrust", "thrust", "sweep"], "stamina": 8.0, "push": 2.6, "color": "#a8c8ff", "special": "lunge"},
	"item-prismblade": {"name": "Prismaklinge", "damage": [22.0, 24.0, 36.0], "reach": 2.4, "arc": 2.0,
		"windup": .09, "strike": .19, "duration": .38, "poses": ["slash_r", "slash_l", "thrust"], "stamina": 6.0, "push": 1.5, "color": "#ff8ad8", "special": "wave"},
}
# Weapon specials on a charged heavy swing: Plasma wave lane, gravity quake ring, phase lunge.
const SPECIALS := {"wave": {"range": 12.0, "width": 2.2, "factor": .7, "text": "Plasmawelle"},
	"quake": {"radius": 5.5, "factor": .6, "root": 1.4, "text": "Gravbeben"},
	"lunge": {"distance": 6.0, "factor": .8, "phase": .25, "text": "Pulsstoß"}}
const COMBO_WINDOW := .45
const HEAVY_THRESHOLD := .3
const MAX_CHARGE := 1.0
const HEAVY_STAMINA := 22.0
const DODGE_STAMINA := 24.0
const DODGE_DURATION := .38
const DODGE_SPEED := 11.0
const IFRAME_START := .04
const IFRAME_END := .3
const PARRY_WINDOW := .25
const MAX_STAMINA := 100.0
const STAMINA_REGEN := 26.0
const STAMINA_DELAY := .6
# Ability tuning per catalog mode: damage at level 1, radius, root seconds, push (negative pulls toward the
# caster), burn damage per tick, slow seconds, phase (untouchable) seconds, arrival or echo pulses.
const ABILITIES := [
	{"damage": 24.0, "radius": 5.5, "burn": 2.5, "text": "Glutstoß um dich herum; setzt Gegner 3 s in Brand."},
	{"damage": 22.0, "radius": 7.5, "push": 3.0, "text": "Flutwelle; stößt alle Gegner im Umkreis zurück."},
	{"damage": 10.0, "radius": 6.0, "slow": 3.0, "text": "Eisschild: 2,5 s ohne Schaden; Frost trifft und verlangsamt nahe Gegner 3 s."},
	{"damage": 26.0, "radius": 5.5, "root": 4.0, "text": "Wurzeln halten Gegner 4 s fest."},
	{"damage": 0.0, "radius": 0.0, "phase": .55, "text": "Schattenschritt nach vorn; kurz unberührbar."},
	{"damage": 32.0, "radius": 7.5, "push": -2.0, "text": "Sternenriss; zieht Gegner zu dir heran."},
	{"damage": 36.0, "radius": 4.0, "phase": .45, "arrive": true, "text": "Faltsprung nach vorn; Schaden am Zielpunkt, kurz unberührbar."},
	{"damage": 18.0, "radius": 7.5, "root": 1.0, "echo": true, "text": "Quantenimpuls; wiederholt sich nach 0,6 s mit halber Kraft."},
	{"damage": 48.0, "radius": 5.5, "push": 3.0, "text": "Höllennova mit Rückstoß; der stärkste Einzelschlag."}]
const BURN_TICK := .5
const BURN_SECONDS := 3.0

static func weapon(id: String) -> Dictionary:
	return WEAPONS.get(id, WEAPONS[UNARMED])

static func ability(mode: int) -> Dictionary:
	return ABILITIES[clampi(mode, 0, ABILITIES.size() - 1)]

## Cooldowns shorten by 1 % per level above the first, at most 25 %.
static func cooldown_scale(level: int) -> float:
	return 1.0 - minf(.25, (level - 1) * .01)

static func is_weapon(id: String) -> bool:
	return id != UNARMED and WEAPONS.has(id)

## Next combo step after a finished swing; the chain resets after the window or the finisher.
static func next_step(previous: int, since_end: float) -> int:
	if previous < 0 or previous >= 2 or not is_finite(since_end) or since_end > COMBO_WINDOW: return 0
	return previous + 1

static func light_damage(id: String, step: int, level_scale: float) -> float:
	var steps: Array = weapon(id).damage
	return float(steps[clampi(step, 0, steps.size() - 1)]) * level_scale

## A charged heavy swing uses the finisher damage, scaled from x1.6 (minimum hold) to x2.6 (full charge).
static func heavy_damage(id: String, charge: float, level_scale: float) -> float:
	return light_damage(id, 2, level_scale) * (1.6 + clampf(charge, 0, MAX_CHARGE))

static func charge_for(held: float) -> float:
	return clampf((held - HEAVY_THRESHOLD) / (MAX_CHARGE - HEAVY_THRESHOLD), 0, 1)

## Planar hit test: target inside reach (plus its body radius) and inside the arc around facing.
static func in_arc(origin: Vector3, facing: Vector3, target: Vector3, reach: float, arc: float, radius: float = .4) -> bool:
	var offset := Vector2(target.x - origin.x, target.z - origin.z)
	var distance := offset.length()
	if distance > reach + radius: return false
	if distance < .35: return true
	var forward := Vector2(facing.x, facing.z).normalized()
	return absf(forward.angle_to(offset / distance)) <= arc * .5 + atan2(radius, distance)

## Incoming hit while guarding: a parry inside the window negates it; a frontal block reduces it and
## costs stamina; a block from behind does not count.
static func guarded(amount: float, blocking: bool, block_age: float, facing: Vector3, from_attacker: Vector3, shield: bool) -> Dictionary:
	var front := Vector2(facing.x, facing.z).normalized().dot(Vector2(from_attacker.x, from_attacker.z).normalized()) > .25
	if not blocking or not front: return {"damage": amount, "stamina": 0.0, "parry": false, "blocked": false}
	if block_age <= PARRY_WINDOW: return {"damage": 0.0, "stamina": 0.0, "parry": true, "blocked": true}
	var reduction := .85 if shield else .6
	return {"damage": amount * (1 - reduction), "stamina": amount * 1.2, "parry": false, "blocked": true}

static func dodge_invulnerable(since_start: float) -> bool:
	return since_start >= IFRAME_START and since_start <= IFRAME_END

static func regen(stamina: float, since_spent: float, delta: float) -> float:
	if since_spent < STAMINA_DELAY: return stamina
	return minf(MAX_STAMINA, stamina + STAMINA_REGEN * delta)

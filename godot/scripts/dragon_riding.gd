extends RefCounted
## Dragon taming and riding (values in dragons.json `taming` and `riding`).
##
## Taming:
## - A resting dragon can be bound with the taming items: a Drachenköder starts the ritual, a
##   Runenzaumzeug binds the dragon when it completes. A Seelensiegel replaces both and halves the ritual.
## - The ritual runs while the traveler stays within reach and does not fight. Walking off, attacking
##   or being hit breaks it; the lure is spent either way.
## - Bound species are saved and come along to every region.
##
## Riding:
## - N (or E / Y with nothing else near) calls the bound dragon. It swoops down beside the traveler and
##   waits; another call while it waits brings the next bound species.
## - E / Y mounts. In the air: W/S speed, A/D turn, Space climb, Z dive, Shift boost, F / left mouse /
##   X breath (a fire cone that burns patrols and guardians below, from a refilling breath meter),
##   C / B barrel roll.
## - On the ground the dragon walks; Space takes off.
## - E / Y dismounts: low down onto the ground, high up into a glide while the dragon lands below.
## - The rider sits in the saddle between the wings (pose layer `ride`); the chase camera follows.

const DreadDragon = preload("res://scripts/dread_dragon.gd")
const Rules = preload("res://scripts/world_rules.gd")
const MOUNT_SCALE := 2.4
const SADDLE := Vector3(0, 1.62, .22)
const HIP := .95
## Height of the back above the spine bones, in the dragon's own units.
const BACK := .48
const ITEMS := ["tame-lure", "tame-bridle", "tame-sigil"]

var game: Node3D
var riding_data: Dictionary = {}
var taming: Dictionary = {}
var tamed: Array = []
var active := 0
var mount: Dictionary = {}
var mounted := false
var ritual: Dictionary = {}
## The region dragon stays on its perch while a ritual runs.
var hold_until := -100.0

func _init(owner: Node3D, dragons_data: Dictionary) -> void:
	game = owner
	riding_data = dragons_data.get("riding", {})
	taming = dragons_data.get("taming", {})

func _r(key: String, fallback: float) -> float:
	return float(riding_data.get(key, fallback))

func item_name(id: String) -> String:
	for row in taming.get("items", []):
		if str(row.id) == id: return str(row.name)
	return id

func item_text(id: String) -> String:
	for row in taming.get("items", []):
		if str(row.id) == id: return str(row.text)
	return ""

func riding() -> bool:
	return mounted and not mount.is_empty()

func has(id: String) -> bool:
	return int(game.inventory.get(id, 0)) > 0

func _spend(id: String) -> void:
	game.inventory[id] = maxi(0, int(game.inventory.get(id, 0)) - 1)

func reset() -> void:
	if riding(): _restore_rider()
	mounted = false
	if not mount.is_empty() and is_instance_valid(mount.get("node")): (mount.node as Node).queue_free()
	mount = {}
	ritual = {}
	hold_until = -100.0

func to_save() -> Dictionary:
	return {"tamed": tamed.duplicate(), "active": active}

func from_save(data: Variant) -> void:
	tamed.clear()
	active = 0
	if not data is Dictionary: return
	for id in data.get("tamed", []):
		if game.dragons.has_species(str(id)) and not tamed.has(str(id)): tamed.append(str(id))
	active = clampi(int(data.get("active", 0)), 0, maxi(0, tamed.size() - 1))

# ---------------------------------------------------------------- taming

## The resting dragon within reach that could be tamed: [node, species id], or [].
func candidate() -> Array:
	var reach := float(taming.get("range", 7.0))
	var options: Array = []
	if is_instance_valid(game.dragon): options.append([game.dragon, str(game.worlds[game.selected_world].dragon)])
	for flight in game.dragons.flights:
		if is_instance_valid(flight.get("node")): options.append([flight.node, str(flight.species.id)])
	for option in options:
		var node: Node3D = option[0]
		if node.position.y - game._ground(node.position.x, node.position.z) > 1.5: continue
		var to: Vector3 = node.position - game.player.position
		if Vector2(to.x, to.z).length() <= reach + 2.0 * node.scale.x: return option
	return []

func can_begin() -> bool:
	return has("tame-sigil") or (has("tame-lure") and has("tame-bridle"))

func begin(option: Array) -> bool:
	var id := str(option[1])
	if tamed.has(id):
		game.notice = "%s ist bereits an dich gebunden · N ruft ihn." % _name(id)
		return true
	if not can_begin():
		game.notice = "Zum Bändigen: %s und %s (Händlerin Lyra) oder ein %s." % [item_name("tame-lure"), item_name("tame-bridle"), item_name("tame-sigil")]
		return true
	var sigil := has("tame-sigil")
	if not sigil: _spend("tame-lure")
	var seconds := float(taming.get("sigilSeconds", 2.0)) if sigil else float(taming.get("ritualSeconds", 4.0))
	ritual = {"node": option[0], "id": id, "start": game.clock, "seconds": seconds, "sigil": sigil, "health": float(game.health)}
	hold_until = game.clock + seconds + 1.0
	game.notice = "Bändigung von %s · bleib ruhig in der Nähe." % _name(id)
	game.fx._shockwave(game.player.position, 3.0, Color("#ffd27a"), .6, .2)
	return true

func progress() -> float:
	if ritual.is_empty(): return 0.0
	return clampf((float(game.clock) - float(ritual.start)) / float(ritual.seconds), 0, 1)

func _ritual_update() -> void:
	if ritual.is_empty(): return
	var node: Node3D = ritual.node
	var reach := float(taming.get("range", 7.0)) + 2.0 * (node.scale.x if is_instance_valid(node) else 1.0)
	var broken := ""
	if not is_instance_valid(node): broken = "Der Drache ist fort."
	elif Vector2(node.position.x - game.player.position.x, node.position.z - game.player.position.z).length() > reach + 1.5: broken = "Zu weit entfernt · die Bändigung bricht ab."
	elif not game.combat.attack.is_empty() or float(game.health) < float(ritual.health): broken = "Kampf schreckt den Drachen auf · die Bändigung bricht ab."
	if not broken.is_empty():
		game.notice = broken
		ritual = {}
		hold_until = -100.0
		return
	hold_until = game.clock + 1.0
	if progress() < 1.0: return
	if ritual.sigil: _spend("tame-sigil")
	else: _spend("tame-bridle")
	var id := str(ritual.id)
	tamed.append(id)
	active = tamed.size() - 1
	game.notice = "%s ist jetzt an dich gebunden! N ruft deinen Drachen · E / Y steigt auf." % _name(id)
	game.fx._shockwave(node.position, 6.0, Color(str(game.dragons._species(id).breath)), .8, .25)
	game._grant_xp(150)
	ritual = {}
	game._save_progress()

func _name(id: String) -> String:
	return str(game.dragons._species(id).get("name", id))

# ---------------------------------------------------------------- summon and mount

func summon() -> bool:
	if tamed.is_empty():
		game.notice = "Noch kein Drache gebunden · bändige einen rastenden Drachen."
		return false
	if riding() or game.vehicles.driving() or game.aircraft.flying() or game.dungeons.inside(): return false
	if not mount.is_empty() and is_instance_valid(mount.get("node")):
		# Called again while it waits: the next bound species answers.
		(mount.node as Node).queue_free()
		mount = {}
		active = (active + 1) % tamed.size()
	var id := str(tamed[active % tamed.size()])
	var species: Dictionary = game.dragons._species(id)
	var side: Vector3 = game.visual.global_basis.x if is_instance_valid(game.visual) else Vector3.RIGHT
	side.y = 0
	var spot: Vector3 = game.player.position + side.normalized() * 7.0
	spot.y = game._ground(spot.x, spot.z)
	var node: Node3D = game._dread(id, game.world_root, spot + Vector3(0, 30, 0), "Fly")
	node.scale = Vector3.ONE * MOUNT_SCALE * float(species.get("scale", 1.0))
	node.rotation.y = game.visual.rotation.y if is_instance_valid(game.visual) else 0.0
	game.ActorLook.apply(game, node, "dragon", Color(str(species.breath)))
	mount = {"node": node, "id": id, "species": species, "yaw": node.rotation.y, "speed": 0.0, "climb": 0.0, "roll": 0.0, "pitch": 0.0,
		"breath": 100.0, "breath_tick": 0.0, "roll_until": -10.0, "roll_ready": 0.0, "roll_dir": 1.0, "arrive": game.clock, "from": node.position,
		"rest": spot, "landing": true}
	game.notice = "%s kommt! E / Y zum Aufsteigen." % _name(id)
	return true

## Across a region border: the same dragon, already flying with the traveler in the saddle.
func carry(id: String, at: Vector2, yaw: float, height: float, speed: float) -> void:
	var species: Dictionary = game.dragons._species(id)
	var ground: float = game._ground(at.x, at.y)
	var node: Node3D = game._dread(id, game.world_root, Vector3(at.x, ground + maxf(height, 0.0), at.y), "Fly")
	node.scale = Vector3.ONE * MOUNT_SCALE * float(species.get("scale", 1.0))
	node.rotation.y = yaw
	game.ActorLook.apply(game, node, "dragon", Color(str(species.breath)))
	mount = {"node": node, "id": id, "species": species, "yaw": yaw, "speed": speed, "climb": 0.0, "roll": 0.0, "pitch": 0.0,
		"breath": 100.0, "breath_tick": 0.0, "roll_until": -10.0, "roll_ready": 0.0, "roll_dir": 1.0, "arrive": game.clock, "from": node.position,
		"rest": Vector3(at.x, ground, at.y), "landing": false}
	_mount()

func _near_mount() -> bool:
	if mount.is_empty() or mounted or not is_instance_valid(mount.get("node")) or bool(mount.landing): return false
	var node: Node3D = mount.node
	return Vector2(node.position.x - game.player.position.x, node.position.z - game.player.position.z).length() < 4.0 + 2.2 * node.scale.x

func _mount() -> void:
	mounted = true
	game.player.collision_layer = 0
	game.player.collision_mask = 0
	game.player.velocity = Vector3.ZERO
	game.traversal.stop_flight()
	game.notice = "Im Sattel · Leertaste abheben · W/S Tempo · A/D Kurve · Z sinken · Shift Boost · F Feueratem · C Rolle"

func _restore_rider() -> void:
	game.player.collision_layer = 2
	game.player.collision_mask = 1 | 4 | 8
	if is_instance_valid(game.visual): game.visual.rotation = Vector3(0, game.visual.rotation.y, 0)
	game.camera_arm.spring_length = float(game.settings.distance)
	game.camera.fov = game.base_fov()

func _dismount() -> void:
	var node: Node3D = mount.node
	var altitude := _altitude()
	mounted = false
	_restore_rider()
	var forward := Vector3(sin(float(mount.yaw)), 0, cos(float(mount.yaw)))
	if altitude < 3.0:
		var spot: Vector3 = node.position + node.global_basis.x.normalized() * (2.0 + 1.6 * node.scale.x)
		game.safety.place(spot, 1.5, NAN, 8.0)
		game.notice = "Abgestiegen · N schickt den Drachen fort oder ruft den nächsten."
	else:
		# Leap from the saddle: the traveler falls and can glide (hold Space); the dragon lands below.
		game.player.position = node.position + Vector3(0, 1.5, 0)
		game.player.velocity = forward * float(mount.speed) * .6 + Vector3.UP * 3.0
		mount.rest = Vector3(node.position.x, game._ground(node.position.x, node.position.z), node.position.z)
		mount.from = node.position
		mount.arrive = game.clock
		mount.landing = true
		game.notice = "Absprung! Leertaste halten zum Gleiten."
	mount.speed = 0.0
	mount.climb = 0.0

## The top of the back between the shoulders, following the spine bones as the wings beat.
func _saddle(node: Node3D, up: Vector3) -> Vector3:
	if not mount.has("skeleton"):
		var found: Array = node.find_children("*", "Skeleton3D", true, false)
		mount.skeleton = found[0] if not found.is_empty() else null
	var skeleton: Skeleton3D = mount.skeleton
	if skeleton == null or not is_instance_valid(skeleton): return node.global_transform * SADDLE
	var front := skeleton.find_bone("spine2")
	var back := skeleton.find_bone("spine1")
	if front < 0 or back < 0: return node.global_transform * SADDLE
	var spine: Vector3 = skeleton.get_bone_global_pose(back).origin.lerp(skeleton.get_bone_global_pose(front).origin, .43)
	return skeleton.global_transform * spine + up * BACK * node.scale.x

func _altitude() -> float:
	var node: Node3D = mount.node
	return node.position.y - game._ground(node.position.x, node.position.z)

# ---------------------------------------------------------------- prompts and interaction

func prompt() -> String:
	if riding():
		if _altitude() < 3.0: return "E / Y · Absteigen · Leertaste abheben · Atem %d %%" % int(mount.breath)
		return "E / Y · Absprung · W/S Tempo · Leertaste/Z Höhe · F Feueratem %d %% · C Rolle" % int(mount.breath)
	if not ritual.is_empty(): return "Bändigung %d %% · in der Nähe bleiben, nicht kämpfen" % int(progress() * 100)
	if _near_mount(): return "E / Y · Auf %s steigen" % _name(str(mount.id))
	var option := candidate()
	if not option.is_empty():
		var id := str(option[1])
		if tamed.has(id): return "%s · an dich gebunden" % _name(id)
		return "E / Y · %s bändigen%s" % [_name(id), "" if can_begin() else " (Köder + Zaumzeug fehlen)"]
	return ""

func try_interact() -> bool:
	if riding():
		_dismount()
		return true
	if not ritual.is_empty(): return true
	if _near_mount():
		_mount()
		return true
	var option := candidate()
	if not option.is_empty(): return begin(option)
	return false

# ---------------------------------------------------------------- per frame

## Ritual, the waiting dragon's swoop down and its landing after a leap; outside the saddle.
func update(delta: float) -> void:
	_ritual_update()
	if mount.is_empty() or mounted: return
	var node: Node3D = mount.node
	if not is_instance_valid(node):
		mount = {}
		return
	if bool(mount.landing):
		var k := clampf((float(game.clock) - float(mount.arrive)) / 1.6, 0, 1)
		var rest: Vector3 = mount.rest
		node.position = (mount.from as Vector3).lerp(rest, ease(k, -2.0))
		game._play_animation(node, "Fly")
		if k >= 1.0:
			mount.landing = false
			game._play_animation(node, "Idle")
	else:
		node.position.y = game._ground(node.position.x, node.position.z)
		game._play_animation(node, "Idle")
	mount.breath = minf(100.0, float(mount.breath) + _r("breathRegen", 14.0) * delta)

## Flight while mounted. `move` is the stick (x turn, y throttle; forward is negative).
func physics(delta: float, move: Vector2, boost: bool, climb: bool, descend: bool, breath: bool, roll: bool) -> void:
	var node: Node3D = mount.node
	if not is_instance_valid(node):
		mounted = false
		mount = {}
		_restore_rider()
		return
	if float(game.health) <= 0:
		_dismount()
		return
	var now: float = game.clock
	var throttle := clampf(-move.y, -1, 1)
	var turn := clampf(move.x, -1, 1)
	var altitude := _altitude()
	var airborne := altitude > 1.5 or climb
	var top := _r("speed", 26.0) * (_r("boost", 1.8) if boost and throttle > 0 else 1.0) if airborne else _r("groundSpeed", 6.0)
	var target := top * maxf(0.0, throttle)
	mount.speed = move_toward(float(mount.speed), target, (18.0 if target > float(mount.speed) else 14.0 * (1.6 if throttle < 0 else .7)) * delta)
	var vertical := (1.0 if climb else 0.0) - (1.0 if descend else 0.0)
	mount.climb = move_toward(float(mount.climb), vertical * _r("climb", 10.0) * (1.6 if descend else 1.0), 24.0 * delta)
	mount.yaw = float(mount.yaw) - turn * _r("turnRate", 1.25) * delta * (1.0 if airborne else 1.4)
	var forward := Vector3(sin(float(mount.yaw)), 0, cos(float(mount.yaw)))
	var right := Vector3(-forward.z, 0, forward.x)
	var at := node.position + forward * float(mount.speed) * delta + Vector3.UP * float(mount.climb) * delta
	# Barrel roll: a quick sideways dodge with a full turn about the body.
	var rolling := now < float(mount.roll_until)
	if roll and not rolling and now >= float(mount.roll_ready) and airborne:
		mount.roll_until = now + .55
		mount.roll_ready = now + _r("rollCooldown", 2.0)
		mount.roll_dir = -1.0 if turn > 0 else 1.0
		rolling = true
	if rolling: at += right * float(mount.roll_dir) * _r("rollSpeed", 22.0) * delta
	var floor_y: float = game._ground(at.x, at.z)
	at.y = clampf(at.y, floor_y, floor_y + _r("ceiling", 220.0))
	var limit: float = game.open_world.radius * 1.35
	var planar := Vector2(at.x, at.z)
	if planar.length() > float(game.open_world.radius) and game.world_links.cross(planar, "dragon"): return
	if planar.length() > limit:
		planar = planar.limit_length(limit)
		at.x = planar.x
		at.z = planar.y
		mount.yaw = lerp_angle(float(mount.yaw), atan2(-planar.x, -planar.y), delta * 1.5)
		game.notice = "Grenze des Himmels · zurück zur Region"
	node.position = at
	var ratio := clampf(float(mount.speed) / _r("speed", 26.0), 0, 1)
	mount.roll = lerpf(float(mount.roll), turn * (.45 + .35 * ratio) if airborne else 0.0, minf(1.0, delta * 3.0))
	mount.pitch = lerpf(float(mount.pitch), clampf(float(mount.climb) / 30.0, -.4, .4) if airborne else 0.0, minf(1.0, delta * 3.0))
	var spin := 0.0
	if rolling: spin = TAU * float(mount.roll_dir) * ease(1.0 - (float(mount.roll_until) - now) / .55, -1.6)
	node.rotation = Vector3(-float(mount.pitch), float(mount.yaw), float(mount.roll) + spin)
	if airborne: game._play_animation(node, "Fly")
	else: game._play_animation(node, "Walk" if float(mount.speed) > .5 else "Idle")
	_breathe(delta, breath and float(mount.breath) > 4.0, node, forward)
	# The rider in the saddle.
	var up: Vector3 = node.global_basis.y.normalized()
	game.player.position = _saddle(node, up) - up * HIP
	game.player.velocity = Vector3.ZERO
	if is_instance_valid(game.visual):
		game.visual.rotation = Vector3(-float(mount.pitch), float(mount.yaw), float(mount.roll) + spin)
		game.visual.position = Vector3.ZERO
		game._play_animation(game.visual, "Idle")
	var height := 3.6 * node.scale.x / MOUNT_SCALE
	game.camera_rig.position = node.position + Vector3(0, height, 0)
	if game.clock - float(game.looked_at) > game.vehicles.LOOK_HOLD:
		game.camera_rig.rotation.y = lerp_angle(game.camera_rig.rotation.y, float(mount.yaw) + PI, minf(1.0, delta * 3.0))
	game.camera_pitch.rotation.x = lerpf(game.camera_pitch.rotation.x, -.2 - float(mount.pitch) * .5, minf(1.0, delta * 3.0))
	game.camera_arm.spring_length = lerpf(game.camera_arm.spring_length, 14.0 + ratio * 7.0, minf(1.0, delta * 2.5))
	game.camera.fov = lerpf(game.camera.fov, game.base_fov() + 2.0 + ratio * 10.0 + (8.0 if boost and throttle > 0 else 0.0), minf(1.0, delta * 3.0))

## Fire breath from the dragon's mouth: a cone ahead and below that burns what it reaches.
func _breathe(delta: float, held: bool, node: Node3D, forward: Vector3) -> void:
	if not held:
		mount.breath = minf(100.0, float(mount.breath) + _r("breathRegen", 14.0) * delta)
		return
	mount.breath = maxf(0.0, float(mount.breath) - _r("breathDrain", 28.0) * delta)
	if float(game.clock) < float(mount.breath_tick): return
	mount.breath_tick = game.clock + .25
	var aim := (forward + Vector3.DOWN * .45).normalized()
	var origin: Array = game.dragons.mouth(node, node.position + forward * 3.0 * node.scale.x + Vector3.UP * 2.0 * node.scale.x, aim)
	var mouth: Vector3 = origin[0]
	game.dragons._breath(mouth, aim, Color(str(mount.species.breath)), 40)
	var reach := _r("breathRange", 18.0) + 2.0 * node.scale.x
	var cone := cos(deg_to_rad(_r("breathCone", 32.0)))
	var damage := _r("breathDamage", 16.0) * Rules.damage_scale(game._player_level())
	var earned := 0
	for target in game.patrols + game.enemies:
		if float(target.health) <= 0 or not is_instance_valid(target.get("body")): continue
		var to: Vector3 = (target.body as Node3D).position + Vector3.UP - mouth
		if to.length() > reach or to.normalized().dot(aim) < cone: continue
		earned += game.combat.hit_enemy(target, damage, 0.0, 0.0, false)
		if float(target.health) > 0: game.combat.ignite(target, damage * .15)
	if earned > 0: game._grant_xp(earned)

func markers() -> Array:
	if mount.is_empty() or mounted or not is_instance_valid(mount.get("node")): return []
	return [[(mount.node as Node3D).position, Color(str(mount.species.breath)), 5.0, _name(str(mount.id))]]

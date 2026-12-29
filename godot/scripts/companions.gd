extends RefCounted
## The anime crew in the world: three characters per region (Mika by the parked cars, Kira on the
## Nexus Outpost plaza, one more in camp, rotating). They turn and wave as the traveler approaches;
## the first talk in a region gives a small gift, later talks invite one of them along. A companion
## follows with little hops, heals every few seconds when the traveler is hurt, and travels between
## regions. Characters come from characters.json.

const Anime = preload("res://scripts/anime_character.gd")
const OW = preload("res://scripts/open_world_rules.gd")
const STAGED := "res://Data/characters.json"
const SOURCE := "res://../unreal/Content/Data/characters.json"
const GIFTS := ["item-potion", "item-food", "item-scroll", "item-potion", "item-crystal"]
const TALK_DISTANCE := 2.6

var game: Node3D
var roster: Array = []
var tuning := {"followDistance": 2.4, "healEvery": 22.0, "heal": 12.0, "speed": 7.5}
var actors: Array = []
var companion_id := ""
var heal_at := 0.0

func _init(owner: Node3D) -> void:
	game = owner
	for path in [STAGED, ProjectSettings.globalize_path(SOURCE)]:
		if not FileAccess.file_exists(path): continue
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is Dictionary and data.get("characters", []) is Array and not data.characters.is_empty():
			roster = data.characters
			if data.get("companion", {}) is Dictionary: tuning.merge(data.companion, true)
			break

func _spec(id: String) -> Dictionary:
	for spec in roster:
		if str(spec.id) == id: return spec
	return {}

# ---------------------------------------------------------------- placement

func _ground_at(p: Vector2) -> Vector3:
	return Vector3(p.x, game._ground(p.x, p.y), p.y)

func _camp_spot(index: int) -> Vector2:
	for k in range(16):
		var a := k * TAU / 16 + index * 1.7 + .4
		var p: Vector2 = OW.CAMP + Vector2.from_angle(a) * 4.6
		var clear := true
		for other in game.vehicles.CAMP_OBJECTS: clear = clear and p.distance_to(other) > 2.2
		if clear: return p
	return OW.CAMP + Vector2(0, 3.5)

func build() -> void:
	actors.clear()
	if roster.is_empty(): return
	var world: int = game.selected_world
	var picks: Array = ["mika", "kira", ["yuki", "hana", "rei"][world % 3]]
	if int(game.quality) == 0: picks.resize(2)
	var outpost: Variant = game._outpost_site()
	var cars: Array = game.vehicles._spots()
	for i in range(picks.size()):
		var id := str(picks[i])
		if id == companion_id: continue
		var spec := _spec(id)
		if spec.is_empty(): continue
		var at: Vector2 = _camp_spot(i)
		if id == "mika" and not cars.is_empty(): at = (cars[0][0] as Vector2) + Vector2.from_angle(float(cars[0][1])) * 2.6
		elif id == "kira" and outpost != null: at = (outpost as Vector2) + Vector2(4.6, 0)
		_spawn(spec, _ground_at(at), atan2(OW.CAMP.x - at.x, OW.CAMP.y - at.y), false)
	if not companion_id.is_empty() and not _spec(companion_id).is_empty():
		var behind: Vector3 = game.player.position - game.visual.global_basis.z * 2.0
		_spawn(_spec(companion_id), Vector3(behind.x, game._ground(behind.x, behind.z), behind.z), game.visual.rotation.y, true)

func _spawn(spec: Dictionary, at: Vector3, yaw: float, following: bool) -> void:
	var parts: Dictionary = Anime.build(spec, int(game.quality))
	var root: Node3D = parts.root
	game.world_root.add_child(root)
	root.position = at
	root.rotation.y = yaw
	var label: Label3D = game._new_world_caption()
	label.text = "%s · %s" % [spec.name, spec.title]
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font = game.Holo.body_font
	label.font_size = 26
	label.outline_size = 8
	label.pixel_size = .005
	label.modulate = Color("#ffb3dc")
	label.position.y = 2.0
	label.visible = false
	root.add_child(label)
	actors.append({"spec": spec, "parts": parts, "root": root, "label": label, "home": at, "yaw": yaw, "talks": 0, "hop": -10.0,
		"following": following, "line": 0})

# ---------------------------------------------------------------- talking

func _nearest() -> Dictionary:
	var best := {}
	var best_distance := TALK_DISTANCE
	for actor in actors:
		var distance: float = (actor.root as Node3D).position.distance_to(game.player.position)
		if distance < best_distance:
			best_distance = distance
			best = actor
	return best

func prompt() -> String:
	var actor := _nearest()
	if actor.is_empty(): return ""
	if int(actor.talks) == 0: return "E / Y · Mit %s sprechen" % actor.spec.name
	return "E / Y · %s: %s" % [actor.spec.name, "Hier warten" if actor.following else "Begleiten"]

func interact() -> bool:
	var actor := _nearest()
	if actor.is_empty(): return false
	actor.hop = float(game.clock)
	var lines: Array = actor.spec.get("lines", ["Hallo!"])
	if int(actor.talks) == 0:
		actor.talks = 1
		var text := "%s: „%s“" % [actor.spec.name, lines[int(actor.line) % lines.size()]]
		actor.line = int(actor.line) + 1
		# One small gift per character and region.
		var state: Dictionary = game.open_world.state()
		var bit := 1 << roster.find(actor.spec)
		if not (int(state.get("gifts", 0)) & bit):
			state.gifts = int(state.get("gifts", 0)) | bit
			var gift: String = GIFTS[roster.find(actor.spec) % GIFTS.size()]
			game.inventory[gift] = mini(999, int(game.inventory.get(gift, 0)) + 1)
			game._grant_xp(10)
			text += " · Geschenk: %s" % game._item_label(gift)
			game._save_progress()
		game.notice = text + " · Nochmal E: begleiten"
		return true
	if actor.following:
		actor.following = false
		actor.home = (actor.root as Node3D).position
		companion_id = ""
		game.notice = "%s: „Ich warte hier auf dich!“" % actor.spec.name
	else:
		for other in actors:
			if other.following:
				other.following = false
				other.home = (other.root as Node3D).position
		actor.following = true
		companion_id = str(actor.spec.id)
		heal_at = float(game.clock) + float(tuning.healEvery)
		game.notice = "%s begleitet dich! „%s“" % [actor.spec.name, lines[int(actor.line) % lines.size()]]
		actor.line = int(actor.line) + 1
	game._save_progress()
	return true

# ---------------------------------------------------------------- life

func update(delta: float) -> void:
	var now := float(game.clock)
	var motion: bool = not game.reduced_motion
	var player: Vector3 = game.player.position
	for actor in actors:
		var root: Node3D = actor.root
		if not is_instance_valid(root): continue
		var to := player - root.position
		var distance := Vector2(to.x, to.z).length()
		var wave := 0.0
		var moving := false
		if actor.following:
			var facing: Vector3 = game.visual.global_basis.z
			var right := Vector3(-facing.z, 0, facing.x)
			var target := player - facing * float(tuning.followDistance) + right * .9
			var step := Vector3(target.x - root.position.x, 0, target.z - root.position.z)
			if step.length() > 30.0:
				root.position = Vector3(target.x, game._ground(target.x, target.z), target.z)
			elif step.length() > .4:
				moving = true
				var speed := float(tuning.speed) * clampf(step.length() / 3.0, .4, 1.4)
				root.position += step.normalized() * minf(step.length(), speed * delta)
				root.rotation.y = lerp_angle(root.rotation.y, atan2(step.x, step.z), minf(1.0, delta * 8.0))
			if not moving and distance > .5: root.rotation.y = lerp_angle(root.rotation.y, atan2(to.x, to.z), minf(1.0, delta * 3.0))
			if now >= heal_at:
				heal_at = now + float(tuning.healEvery)
				var top: float = game._max_health(game._player_level())
				if float(game.health) > 0 and float(game.health) < top:
					game.health = minf(top, float(game.health) + float(tuning.heal))
					game.fx.sparks(player + Vector3.UP * 1.2, Color("#ff8fc8"), true)
					game.notice = "%s heilt dich · +%d Leben" % [actor.spec.name, int(tuning.heal)]
		else:
			if distance < 6.0:
				wave = clampf((6.0 - distance) / 2.5, 0, 1) if distance > 1.6 else .0
				root.rotation.y = lerp_angle(root.rotation.y, atan2(to.x, to.z), minf(1.0, delta * 4.0))
			else: root.rotation.y = lerp_angle(root.rotation.y, float(actor.yaw), minf(1.0, delta * 1.5))
		var ground: float = game._ground(root.position.x, root.position.z)
		var hop := maxf(0.0, sin((now - float(actor.hop)) * PI * 3.0)) * .14 if now - float(actor.hop) < .34 else 0.0
		var bounce := absf(sin(now * 9.0)) * .05 if moving and motion else 0.0
		root.position.y = ground + hop + bounce
		Anime.animate(actor.parts, now, wave, motion)
		(actor.label as Label3D).visible = distance < 9.0 and not game.photo

func markers() -> Array:
	var rows: Array = []
	for actor in actors:
		if is_instance_valid(actor.root): rows.append([(actor.root as Node3D).position, Color("#ff8fc8"), 3.5, str(actor.spec.name)])
	return rows

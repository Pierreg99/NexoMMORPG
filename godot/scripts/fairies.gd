extends RefCounted
## Fairy rings: one per region, a circle of glowing toadstools in a quiet meadow with four fairies dancing
## above it. They flit in figure-eights, gather round the traveler who comes close and grant the
## Feensegen (E / Y in the ring): full health and 20 s of swift feet, once every 90 s.

const Fairy = preload("res://scripts/fairy.gd")
const BLESSING_COOLDOWN := 90.0
const HASTE := 1.2
const HASTE_SECONDS := 20.0
const PALETTES := [
	{"skin": "#f6dcc8", "hair": "#f4a9c8", "dress": "#ff8fb8", "wing": "#ffd0f0"},
	{"skin": "#f1d6c2", "hair": "#b9a2ff", "dress": "#9d7bff", "wing": "#d8ccff"},
	{"skin": "#e9d2bd", "hair": "#8ff0c8", "dress": "#5fd6a4", "wing": "#c8fff0"},
	{"skin": "#f3dcc5", "hair": "#ffe08a", "dress": "#ffc24a", "wing": "#fff2c0"}]

var game: Node3D
var center := Vector3.ZERO
var fairies: Array = []
var root: Node3D
var blessed_at := -1000.0
var time := 0.0

func _init(owner: Node3D) -> void:
	game = owner

## A quiet dry spot clear of the anchors, the portal and the camp.
func _spot() -> Vector3:
	var random := RandomNumberGenerator.new()
	random.seed = 9191 + game.selected_world * 17
	var biome := int(game.worlds[game.selected_world].biome)
	var best := Vector2(-18, 14)
	for attempt in range(40):
		var angle := random.randf() * TAU
		var at := Vector2(cos(angle), sin(angle)) * random.randf_range(15, 27)
		if game._ground(at.x, at.y) < -.2 or (biome in [2, 9] and at.x > 20) or (biome >= 6 and at.x > 22): continue
		var clear := at.distance_to(game.PORTAL) > 7 and at.distance_to(game.CAMP) > 9
		for anchor in game.ANCHORS: clear = clear and at.distance_to(anchor) > 6
		if clear:
			best = at
			break
	return Vector3(best.x, game._ground(best.x, best.y), best.y)

func build() -> void:
	fairies.clear()
	if not is_instance_valid(game.world_root): return
	center = _spot()
	root = Node3D.new()
	root.name = "FairyRing"
	game.world_root.add_child(root)
	root.position = center
	var accent := Color(str(game.worlds[game.selected_world].accent))
	# Twelve glowing toadstools in a ring, and a faint ring of light in the grass.
	var stem_material := StandardMaterial3D.new()
	stem_material.albedo_color = Color("#efe6d2")
	stem_material.roughness = .7
	var cap_material := StandardMaterial3D.new()
	cap_material.albedo_color = accent.lerp(Color("#ff6aa0"), .35)
	cap_material.emission_enabled = true
	cap_material.emission = cap_material.albedo_color
	cap_material.emission_energy_multiplier = .9
	cap_material.roughness = .4
	for k in range(12):
		var a := TAU * k / 12.0 + sin(k * 3.7) * .1
		var r := 2.4 + sin(k * 1.9) * .15
		var at := Vector3(cos(a) * r, 0, sin(a) * r)
		var ground: float = game._ground(center.x + at.x, center.z + at.z) - center.y
		var size := .8 + .35 * absf(sin(k * 2.3))
		var stem := CylinderMesh.new()
		stem.top_radius = .035 * size
		stem.bottom_radius = .05 * size
		stem.height = .22 * size
		stem.radial_segments = 8
		var node := MeshInstance3D.new()
		node.mesh = stem
		node.material_override = stem_material
		node.position = at + Vector3(0, ground + .11 * size, 0)
		root.add_child(node)
		var cap := SphereMesh.new()
		cap.radius = .12 * size
		cap.height = .12 * size
		cap.is_hemisphere = true
		cap.radial_segments = 14
		cap.rings = 5
		var top := MeshInstance3D.new()
		top.mesh = cap
		top.material_override = cap_material
		top.position = at + Vector3(0, ground + .21 * size, 0)
		root.add_child(top)
	var glow := TorusMesh.new()
	glow.inner_radius = 2.3
	glow.outer_radius = 2.55
	glow.rings = 48
	glow.ring_segments = 4
	var ring := MeshInstance3D.new()
	ring.mesh = glow
	ring.material_override = game._energy_material(accent.lerp(Color.WHITE, .3))
	ring.scale = Vector3(1, .05, 1)
	ring.position.y = .05
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)
	for k in range(4):
		var palette: Dictionary = PALETTES[(k + game.selected_world) % PALETTES.size()]
		var fairy: Node3D = Fairy.new()
		root.add_child(fairy)
		fairy.setup({"skin": Color(palette.skin), "hair": Color(palette.hair), "dress": Color(palette.dress), "wing": Color(palette.wing),
			"glow": Color(palette.dress).lerp(accent, .4)}, int(game.quality))
		fairies.append({"node": fairy, "phase": k * TAU / 4.0, "height": 1.0 + k * .25, "speed": .55 + k * .07})
	update(0.0)

func update(delta: float) -> void:
	if fairies.is_empty() or not is_instance_valid(root): return
	time += delta
	var near: bool = game.player != null and game.player.position.distance_to(center) < 7.0 and game.health > 0
	for entry in fairies:
		var fairy: Node3D = entry.node
		if not is_instance_valid(fairy): continue
		var a: float = entry.phase + time * float(entry.speed)
		var target: Vector3
		if near:
			# Gather round the traveler's head in a loose halo.
			target = game.player.position - center + Vector3(cos(a * 1.6) * 1.1, 1.9 + sin(a * 2.3) * .25, sin(a * 1.6) * 1.1)
		else:
			# A figure-eight over the ring.
			target = Vector3(sin(a) * 1.8, float(entry.height) + sin(a * 2.0) * .3, sin(a * 2.0) * .9)
		var previous := fairy.position
		fairy.position = previous.lerp(target, clampf(delta * 2.5, 0, 1)) if delta > 0 else target
		var heading := fairy.position - previous
		if heading.length() > .001: fairy.rotation.y = lerp_angle(fairy.rotation.y, atan2(heading.x, heading.z), clampf(delta * 6.0, 0, 1))
		fairy.animate(delta, near)

func _in_ring() -> bool:
	return game.player != null and not fairies.is_empty() and game.player.position.distance_to(center) <= 3.0

func prompt() -> String:
	if not _in_ring(): return ""
	var wait: float = BLESSING_COOLDOWN - (float(game.clock) - blessed_at)
	return "Feenkreis · Segen erneuert sich in %d s" % ceili(wait) if wait > 0 else "E / Y · Feensegen empfangen"

func interact() -> bool:
	if not _in_ring(): return false
	if game.clock - blessed_at < BLESSING_COOLDOWN:
		game.notice = "Die Feen tanzen weiter. Ihr Segen kehrt bald zurück."
		return true
	blessed_at = game.clock
	game.health = game._max_health(game._player_level())
	if game.heroes != null:
		game.heroes.haste = HASTE
		game.heroes.haste_until = game.clock + HASTE_SECONDS
	game.fx._shockwave(center, 3.0, Color(str(game.worlds[game.selected_world].accent)).lerp(Color.WHITE, .4), .9)
	game.notice = "Feensegen: Leben voll und %d s schnellere Schritte." % int(HASTE_SECONDS)
	return true

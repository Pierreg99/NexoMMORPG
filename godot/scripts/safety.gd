extends RefCounted
## Safe arrival for the traveler: entering a region, respawning after a defeat, fast travel, world
## gates, and stepping out of a car, a plane or off a dragon.
## - The spot: walkable, dry ground (no deep water, no lava) that is reachable from the camp, clear
##   of solid bodies (a capsule test against rocks, trees, buildings, vehicles and enemies) and of
##   living enemies. It is searched on rings around the wanted place.
## - Arrival protection: a few seconds untouchable (hits and lava). Enemies do not engage and a
##   shimmer marks it. Before a respawn at camp, wild creatures that chased the traveler are sent home.
## - Wild patrols that come back to life wait until the traveler has left their home.

const OW = preload("res://scripts/open_world_rules.gd")
const BiomeFlora = preload("res://scripts/biome_flora.gd")
const GUARD := 4.0
const RESPAWN_GUARD := 6.0
## Living enemies must be this far from an arrival spot; campaign guardians only chase within 7 m.
const FOE_CLEAR := 10.0
const GUARDIAN_CLEAR := 8.0
## A defeated wild patrol stays down while the traveler is this close to its home.
const REVIVE_CLEAR := 30.0

var game: Node3D
var guard_until := -100.0
var capsule := CapsuleShape3D.new()
var shimmer: MeshInstance3D
## Arrivals placed (tests).
var placed := 0
var last_spot := Vector3.ZERO
## Scripted tests keep their timing: protection and delayed revivals only apply when they ask for it.
var in_tests := false

func _init(owner: Node3D) -> void:
	game = owner
	capsule.radius = .42
	capsule.height = 1.8

func guarded() -> bool:
	return float(game.clock) < guard_until

func _foe_near(p: Vector2) -> bool:
	for foe in game.patrols:
		if float(foe.health) <= 0 or foe.get("scripted", false) or foe.has("dungeon"): continue
		var at: Vector3 = (foe.body as Node3D).position
		if Vector2(at.x, at.z).distance_to(p) < FOE_CLEAR: return true
	for guardian in game.enemies:
		if float(guardian.health) <= 0: continue
		var at: Vector3 = (guardian.body as Node3D).position
		if Vector2(at.x, at.z).distance_to(p) < GUARDIAN_CLEAR: return true
	return false

## True when a standing traveler at `at` (feet) would overlap something solid.
func blocked(at: Vector3) -> bool:
	if not game.is_inside_tree(): return false
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.transform = Transform3D(Basis(), at + Vector3(0, 1.3, 0))
	query.collision_mask = 1 | 4 | BiomeFlora.FLORA_LAYER
	query.exclude = [game.player.get_rid()]
	return not game.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

## Whether the traveler may arrive at `p`.
func ok(p: Vector2, foes: bool = true) -> bool:
	var biome := int(game.worlds[game.selected_world].biome)
	if p.length() > float(game.open_world.radius) - 4.0: return false
	if not OW.walkable(biome, p.x, p.y) or not OW.dry(biome, p.x, p.y) or OW.in_lava(biome, p.x, p.y): return false
	if game._deep(p.x, p.y, .1) or not OW.connected(biome, p): return false
	if foes and _foe_near(p): return false
	return not blocked(Vector3(p.x, float(game._ground(p.x, p.y)), p.y))

## The nearest safe spot to `want` within `radius` metres (feet position), or `want` itself.
func find(want: Vector3, radius: float = 24.0, foes: bool = true) -> Vector3:
	var center := Vector2(want.x, want.z)
	var r := 0.0
	while r <= radius:
		var steps := 1 if r == 0.0 else maxi(8, int(TAU * r / 2.0))
		for k in range(steps):
			var a := k * TAU / steps + r * .37
			var p := center + Vector2(cos(a), sin(a)) * r
			if ok(p, foes): return Vector3(p.x, float(game._ground(p.x, p.y)), p.y)
		r += 2.0 if r < 12.0 else 4.0
	# Nothing clean nearby: keep the dry ground at least, ignoring enemies.
	if foes: return find(want, radius, false)
	return Vector3(want.x, float(game._ground(want.x, want.z)), want.z)

## Puts the traveler down safely near `want`, protected for `seconds`, facing `face` (radians) when given.
func place(want: Vector3, seconds: float = GUARD, face: float = NAN, radius: float = 24.0) -> Vector3:
	var spot := find(want, radius)
	game.player.position = spot + Vector3(0, .25, 0)
	game.player.velocity = Vector3.ZERO
	if not is_nan(face):
		game.visual.rotation.y = face
		game.camera_rig.rotation.y = face + PI
	# The ground and its collision must stand before the first physics frame there.
	if game.terrain_stream != null and game.camera != null: game.terrain_stream.complete(spot + Vector3(0, 3, 0), spot)
	if game.wild_flora != null: game.wild_flora.complete(spot)
	protect(seconds)
	placed += 1
	last_spot = spot
	return spot

## Arrival protection: no damage and no engaging enemies for `seconds`.
func protect(seconds: float) -> void:
	if game.test_mode and not in_tests: return
	guard_until = maxf(guard_until, float(game.clock) + seconds)

## Before a respawn at camp: wild creatures that came near it go back home.
func clear_camp(center: Vector3, radius: float = 26.0) -> int:
	var sent := 0
	var middle := Vector2(center.x, center.z)
	for foe in game.patrols:
		if float(foe.health) <= 0 or foe.get("scripted", false) or foe.get("tyrant", false) or foe.has("dungeon") or foe.has("camp"): continue
		var body: Node3D = foe.body
		var home: Vector3 = foe.home
		if Vector2(body.position.x, body.position.z).distance_to(middle) > radius: continue
		if Vector2(home.x, home.z).distance_to(middle) <= radius: continue
		body.position = home
		if body is CharacterBody3D: (body as CharacterBody3D).velocity = Vector3.ZERO
		foe.target = home
		if game.mythic_ai != null and game.mythic_ai.handles(str(foe.get("role", ""))): game.mythic_ai.prepare(foe)
		sent += 1
	return sent

## Whether a defeated wild patrol may return at its home now.
func may_revive(home: Vector3) -> bool:
	if game.test_mode and not in_tests: return true
	var p: Vector3 = game.player.position
	return Vector2(p.x - home.x, p.z - home.z).length() > REVIVE_CLEAR

## A faint shimmer around the traveler while protected.
func update() -> void:
	var on := guarded() and is_instance_valid(game.player)
	if on and not is_instance_valid(shimmer):
		shimmer = MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = .95
		mesh.height = 2.3
		mesh.radial_segments = 20
		mesh.rings = 10
		shimmer.mesh = mesh
		var material := StandardMaterial3D.new()
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(.55, .95, 1.0, .12)
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		shimmer.material_override = material
		shimmer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		game.player.add_child(shimmer)
		shimmer.position = Vector3(0, 1.0, 0)
	if is_instance_valid(shimmer):
		shimmer.visible = on and not game.vehicles.driving() and not game.aircraft.flying()
		if shimmer.visible:
			var left := guard_until - float(game.clock)
			(shimmer.material_override as StandardMaterial3D).albedo_color.a = .14 * clampf(left, 0.0, 1.0) * (.75 + .25 * sin(float(game.clock) * 6.0))

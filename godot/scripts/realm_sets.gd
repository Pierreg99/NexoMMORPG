extends RefCounted
## Buildings and skies of the realms and planets (realms.json → "structures"):
## - Unterwelt: a rib-cage bone gate, skull mausoleums, rows of soul lanterns, Charon's ferry landing at
##   the lake, rune obelisks and a titan's skull on the horizon.
## - Überwelt: wind temples (rotundas with domes), windmill towers with turning sails, wind spires and
##   floating islands with waterfalls and little temples.
## - Himmel: a temple of light on stepped terraces, the golden gate, a stairway of light into the sky,
##   turning halos and pillars of light far out.
## - Hölle: clusters of obsidian spires with glowing veins, a brimstone citadel with lava windows,
##   braziers and the horned gate of the abyss.
## - Dämonenwelt: demon portals ringed with spikes, a crimson citadel of needle towers, thorn fields.
## - Fantasiewelt: mushroom houses with doors and lit windows, spiral fairy towers, crystal clusters and
##   giant mushrooms.
## - Mond Selene: a base of habitat domes joined by tubes, a landing pad with a lander, an antenna dish,
##   solar arrays and a rocket on its launch tower.
## - Xeno Prime: organic pods with glowing slits, twisted spore towers and a ribbed hive dome.
## Borealis IX, Ferrum, Thalassa and Vespera: see planet_sites.gd for their landmarks.
## Near buildings stand 34–110 m from the Nexus, clear of every point of interest, parking spot, patrol
## home and of the paths from the camp to the anchors and the portal; landmarks stand 160–620 m out.
## Everything standing on the ground is solid. The sky shader draws each realm's moons and planets, the
## black sun of Hell, stars, rays, the 22° halo and a rainbow opposite the sun.

const Display = preload("res://scripts/display.gd")
const PlanetSites = preload("res://scripts/planet_sites.gd")
const OW = preload("res://scripts/open_world_rules.gd")
const Architecture = preload("res://scripts/architecture.gd")

## Up to two bodies per sky: [kind, angular radius, direction, colour, second colour, ring]. Kind 0 moon,
## 1 blue planet, 2 gas giant, 3 eclipse (always in front of the sun).
const SKIES := {
	"unterwelt": {"stars": .35, "bodies": [[0, .09, Vector3(-.5, .35, -.8), "#c4f2ea", "#6f9a94", 0.0]]},
	"ueberwelt": {"bodies": [[0, .05, Vector3(.6, .45, -.5), "#eef2fa", "#aab8cc", 0.0]]},
	"himmel": {"rays": .9, "halo": 1.0},
	"hoelle": {"rays": .35, "stars": .12, "bodies": [[3, .075, Vector3.UP, "#0a0204", "#ff6a1a", 0.0]]},
	"daemonenwelt": {"stars": .5, "bodies": [[0, .22, Vector3(.3, .3, -.9), "#d0262e", "#5a0812", 0.0], [0, .035, Vector3(-.6, .5, -.6), "#e0d0e0", "#9a8aa0", 0.0]]},
	"fantasia": {"rainbow": 1.0, "stars": .12, "bodies": [[0, .06, Vector3(-.4, .5, -.75), "#ffc8ea", "#d890c8", 0.0], [0, .035, Vector3(-.12, .64, -.76), "#c4f6ff", "#80c0d8", 0.0]]},
	"selene": {"stars": 1.0, "clouds": 0.0, "bodies": [[1, .16, Vector3(-.35, .42, -.84), "#1d4fa8", "#5a8a3e", 0.0]]},
	"xeno-prime": {"stars": .3, "clouds": .62, "axis": Vector2(12, 16), "bodies": [[2, .26, Vector3(.45, .36, -.8), "#d89a5a", "#8a4a6a", .9], [0, .04, Vector3(-.5, .6, -.6), "#a8f0d8", "#5a9a8a", 0.0]]},
	"borealis": {"stars": .82, "clouds": .32, "axis": Vector2(-19, 20), "aurora": true, "halo": .77, "bodies": [[2, .29, Vector3(-.33, .54, -.88), "#82e9f5", "#4d63a6", 1.0], [0, .065, Vector3(.58, .34, -.74), "#cddddf", "#697a97", 0.0]]},
	"ferrum": {"stars": .5, "clouds": .5, "rays": .57, "bodies": [[3, .068, Vector3.UP, "#190b19", "#ff9145", 0.0], [0, .18, Vector3(.46, .4, -.79), "#e08042", "#5a2722", 0.0]]},
	"thalassa": {"stars": .18, "clouds": .9, "rainbow": .64, "bodies": [[1, .19, Vector3(.34, .41, -.9), "#166ab4", "#35b883", 0.0], [0, .07, Vector3(-.23, .3, -.9), "#ffe2b4", "#ce9271", 0.0]]},
	"vespera": {"stars": .85, "clouds": .26, "axis": Vector2(-31, 12), "bodies": [[2, .32, Vector3(.22, .52, -.86), "#f8be74", "#b56159", 1.0], [0, .043, Vector3(-.38, .68, -.75), "#c3a0ff", "#8364a7", 0.0]]},
}

var game: Node3D
var root: Node3D
var loose: Node3D
var spinners: Array = []
var bobbers: Array = []
## Flora clearings around the buildings: [centre, clearance for trees, clearance for grass].
var zones: Array = []
## Names of the pieces built in this realm (smoke test and captures).
var built: Array = []
var sites: Dictionary = {}
var taken: Array = []
var blockers: Array = []
var trails: Array = []
var mats: Dictionary = {}
var meshes: Dictionary = {}
var water := -INF
var detail := 2
var accent := Color.WHITE

func _init(owner: Node3D) -> void:
	game = owner

func reset() -> void:
	spinners.clear()
	bobbers.clear()
	zones.clear()
	built.clear()
	sites.clear()
	taken.clear()
	root = null
	loose = null

## Builds the realm's buildings; `points` are the region's points of interest.
func build(world: Dictionary, points: Array) -> void:
	reset()
	var kind := str(world.get("structures", ""))
	if kind.is_empty(): return
	detail = int(game.quality)
	accent = Color(str(world.accent))
	water = -INF
	var field: Variant = game.terrain_field
	if field != null and field.has_water(): water = float(field.water_level)
	root = Node3D.new()
	root.name = "RealmSet"
	game.world_root.add_child(root)
	loose = Node3D.new()
	loose.name = "RealmSky"
	game.world_root.add_child(loose)
	# The open world sets its radius later in the build; the placement needs it now.
	game.open_world.radius = OW.explorable_radius(int(world.biome))
	_blockers(points)
	_materials()
	match kind:
		"unterwelt": _unterwelt()
		"ueberwelt": _ueberwelt()
		"himmel": _himmel()
		"hoelle": _hoelle()
		"daemonenwelt": _daemonenwelt()
		"fantasia": _fantasia()
		"selene": _selene()
		"xeno-prime": _xeno()
	if world.get("group", "") == "planet": PlanetSites.build(self, kind)
	game._solidify(root)

## The realm's moons, planets and light effects in the sky shader (all off for the campaign regions).
func sky(material: ShaderMaterial, world: Dictionary) -> void:
	var spec: Dictionary = SKIES.get(str(world.get("structures", "")), {})
	var is_planet: bool = world.get("group", "") == "planet"
	material.set_shader_parameter("planetary", is_planet)
	if is_planet:
		# Tilt on the sky and opening angle, in degrees. The rings and the
		# atmosphere rotate about the same axis in the observer's local frame.
		var axis: Vector2 = spec.get("axis", Vector2(0, 0))
		var pole := Vector3.UP.rotated(Vector3.RIGHT, -deg_to_rad(axis.y)).rotated(Vector3.BACK, deg_to_rad(axis.x))
		material.set_shader_parameter("pole", pole)
		material.set_shader_parameter("cloud_density", float(spec.get("clouds", 1.0)))
		material.set_shader_parameter("aurora", spec.get("aurora", false))
		material.set_shader_parameter("desktop_sky", not Display.mobile())
	var bodies: Array = spec.get("bodies", [])
	for i in range(2):
		var key: String = ["body_a_", "body_b_"][i]
		if i >= bodies.size():
			material.set_shader_parameter(key + "size", 0.0)
			continue
		var row: Array = bodies[i]
		var direction: Vector3 = row[2]
		if is_planet:
			direction = direction.rotated(Vector3.UP, (game.chronicle.era - 1) * .46)
		material.set_shader_parameter(key + "kind", float(row[0]))
		material.set_shader_parameter(key + "size", float(row[1]))
		material.set_shader_parameter(key + "dir", direction.normalized())
		material.set_shader_parameter(key + "color", Color(str(row[3])))
		material.set_shader_parameter(key + "second", Color(str(row[4])))
		material.set_shader_parameter(key + "ring", float(row[5]))
	for key in ["stars", "rays", "halo", "rainbow"]: material.set_shader_parameter(key, float(spec.get(key, 0.0)))

## Turning sails and halos, bobbing islands.
func animate(clock: float, reduced: bool) -> void:
	if reduced: return
	for spin in spinners:
		var node: Node3D = spin[0]
		if not is_instance_valid(node): continue
		var axis: Vector3 = spin[1]
		node.basis = Basis(spin[2] as Quaternion) * Basis(axis, clock * float(spin[3]))
	for bob in bobbers:
		var node: Node3D = bob[0]
		if not is_instance_valid(node): continue
		node.position.y = float(bob[1]) + sin(clock * float(bob[3]) + float(bob[4])) * float(bob[2])

# ---------------------------------------------------------------- placement

func _blockers(points: Array) -> void:
	blockers.clear()
	blockers.append([Vector2.ZERO, 30.0])
	for poi in points: blockers.append([poi.at as Vector2, 12.0 if str(poi.kind) == "camp" else 6.0])
	for home in game._patrol_homes(): blockers.append([home as Vector2, 9.0])
	for spot in game.vehicles._spots(): blockers.append([spot[0] as Vector2, 5.0])
	for spot in game.aircraft._spots(2): blockers.append([spot[0] as Vector2, 11.0])
	trails.clear()
	for target in OW.ANCHORS + [OW.PORTAL]: trails.append([OW.CAMP, target as Vector2])

func _segment_distance(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), .001), 0.0, 1.0)
	return p.distance_to(a + ab * t)

func _blocked(p: Vector2, footprint: float) -> bool:
	for b in blockers:
		if p.distance_to(b[0]) < float(b[1]) + footprint: return true
	for t in taken:
		if p.distance_to(t[0]) < float(t[1]) + footprint + 4.0: return true
	for trail in trails:
		if _segment_distance(p, trail[0], trail[1]) < footprint + 4.0: return true
	return false

func _heights(p: Vector2, footprint: float) -> Vector2:
	var low := INF
	var high := -INF
	for k in range(9):
		var q := p if k == 0 else p + Vector2(cos(k * TAU / 8.0), sin(k * TAU / 8.0)) * footprint * .8
		var h: float = game._ground(q.x, q.y)
		low = minf(low, h)
		high = maxf(high, h)
	return Vector2(low, high)

func _spot(footprint: float, near: float, far: float, seed_angle: float) -> Variant:
	var limit: float = float(game.open_world.radius) - footprint - 40.0
	for attempt in range(72):
		var angle := seed_angle + attempt * 2.399963
		var r := minf(lerpf(near, far, fmod(attempt * .618034 + seed_angle * .13, 1.0)), limit)
		var p := Vector2(cos(angle), sin(angle)) * r
		if _blocked(p, footprint): continue
		var span := _heights(p, footprint)
		if span.y - span.x > maxf(2.2, footprint * .42) or span.x < water + .6: continue
		taken.append([p, footprint])
		return p
	return null

## A piece's root on flat, dry ground, turned to face the Nexus; null when nothing fits.
func _site(label: String, footprint: float, near: float, far: float, seed_angle: float) -> Node3D:
	var found: Variant = _spot(footprint, near, far, seed_angle)
	if found == null: return null
	var p: Vector2 = found
	var node := Node3D.new()
	node.name = label
	root.add_child(node)
	node.position = Vector3(p.x, _heights(p, footprint * .75).x - .15, p.y)
	node.rotation.y = atan2(p.x, p.y)
	zones.append([p, footprint + 3.0, footprint + 1.0])
	built.append(label)
	if not sites.has(label): sites[label] = node
	return node

## A free-standing node in the sky layer at a site's local position (no collision).
func _float(site: Node3D, local: Vector3) -> Node3D:
	var node := Node3D.new()
	if site.get_parent() == loose:
		site.add_child(node)
		node.position = local
		return node
	loose.add_child(node)
	node.position = site.transform * local
	node.rotation.y = site.rotation.y
	return node

func _spin(node: Node3D, axis: Vector3, speed: float) -> void:
	spinners.append([node, axis, node.basis.get_rotation_quaternion(), speed])

func _bob(node: Node3D, amplitude: float, speed: float) -> void:
	bobbers.append([node, node.position.y, amplitude, speed, node.position.x * .07 + node.position.z * .05])

func _count(full: int) -> int:
	return maxi(1, int(round(full * [.5, .75, 1.0][clampi(detail, 0, 2)])))

func _light(site: Node3D, local: Vector3, color: Color) -> void:
	if detail == 0: return
	game._accent_light(site.transform * local, color)

# ---------------------------------------------------------------- meshes and materials

func _unit_cyl(top: float, bottom: float, sides: int) -> CylinderMesh:
	var key := "c%d_%.2f_%.2f" % [sides, top, bottom]
	if not meshes.has(key):
		var mesh := CylinderMesh.new()
		mesh.top_radius = top
		mesh.bottom_radius = bottom
		mesh.height = 1.0
		mesh.radial_segments = sides
		mesh.rings = 1
		meshes[key] = mesh
	return meshes[key]

func _unit_ball(hemi: bool, sides: int) -> SphereMesh:
	var key := "s%d_%s" % [sides, hemi]
	if not meshes.has(key):
		var mesh := SphereMesh.new()
		mesh.radius = .5
		mesh.height = 1.0
		mesh.is_hemisphere = hemi
		mesh.radial_segments = sides
		mesh.rings = maxi(4, sides / 2)
		meshes[key] = mesh
	return meshes[key]

func _unit_torus(thickness: float) -> TorusMesh:
	var key := "t%.2f" % thickness
	if not meshes.has(key):
		var mesh := TorusMesh.new()
		mesh.inner_radius = 1.0 - thickness
		mesh.outer_radius = 1.0 + thickness
		mesh.rings = 36
		mesh.ring_segments = 8
		meshes[key] = mesh
	return meshes[key]

## A gable prism: a 1 × 1 base, the ridge 1 high along z.
func _unit_prism() -> ArrayMesh:
	if not meshes.has("prism"):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var f := [Vector3(-.5, 0, -.5), Vector3(.5, 0, -.5), Vector3(0, 1, -.5)]
		var b := [Vector3(-.5, 0, .5), Vector3(.5, 0, .5), Vector3(0, 1, .5)]
		var inside := Vector3(0, .33, 0)
		for face in [[f[0], f[1], f[2]], [b[0], b[1], b[2]], [f[0], f[1], b[1], b[0]], [f[0], f[2], b[2], b[0]], [f[1], f[2], b[2], b[1]]]:
			Architecture.face(surface, face, inside)
		surface.generate_tangents()
		meshes["prism"] = surface.commit()
	return meshes["prism"]

func _gable(parent: Node3D, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	return _add(parent, _unit_prism(), Transform3D(Basis.from_scale(size), at), material)

func _unit_box() -> BoxMesh:
	if not meshes.has("box"): meshes["box"] = BoxMesh.new()
	return meshes["box"]

## Adds a part; small parts fade out with distance and cast no shadow.
func _add(parent: Node3D, mesh: Mesh, xform: Transform3D, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.transform = xform
	part.material_override = material
	var size: Vector3 = mesh.get_aabb().size * xform.basis.get_scale()
	var extent := maxf(size.x, maxf(size.y, size.z))
	if extent < 1.2:
		part.visibility_range_end = 140.0
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif extent < 5.0:
		part.visibility_range_end = 420.0
	parent.add_child(part)
	return part

func _box(parent: Node3D, at: Vector3, size: Vector3, material: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	return _add(parent, _unit_box(), Transform3D(Basis.from_euler(rot) * Basis.from_scale(size), at), material)

func _cyl(parent: Node3D, at: Vector3, radius: float, height: float, material: Material, top := 1.0, bottom := 1.0, sides := 12, rot := Vector3.ZERO) -> MeshInstance3D:
	return _add(parent, _unit_cyl(top, bottom, sides), Transform3D(Basis.from_euler(rot) * Basis.from_scale(Vector3(radius, height, radius)), at), material)

## A sphere (or dome when `hemi`) with the given diameters (dome: height).
func _ball(parent: Node3D, at: Vector3, size: Vector3, material: Material, hemi := false, sides := 16, rot := Vector3.ZERO) -> MeshInstance3D:
	return _add(parent, _unit_ball(hemi, sides), Transform3D(Basis.from_euler(rot) * Basis.from_scale(size), at), material)

func _ring(parent: Node3D, at: Vector3, radius: float, thickness: float, material: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var ratio := clampf(snappedf(thickness / radius, .01), .01, .9)
	return _add(parent, _unit_torus(ratio), Transform3D(Basis.from_euler(rot) * Basis.from_scale(Vector3.ONE * radius), at), material)

## A tapered cylinder from `a` (radius r0) to `b` (radius r1).
func _limb(parent: Node3D, a: Vector3, b: Vector3, r0: float, r1: float, material: Material, sides := 8) -> MeshInstance3D:
	if (b - a).normalized().y < -.999:
		var swap := a
		a = b
		b = swap
		var r := r0
		r0 = r1
		r1 = r
	var direction := (b - a).normalized()
	var length := a.distance_to(b) + r0 * .5
	var ratio := clampf(snappedf(r1 / maxf(r0, .001), .05), 0.0, 4.0)
	var top := minf(ratio, 1.0)
	var bottom := minf(1.0 / maxf(ratio, .001), 1.0) if ratio > 1.0 else 1.0
	var radius := r0 if ratio <= 1.0 else r1
	var basis := Basis(Quaternion(Vector3.UP, direction)) * Basis.from_scale(Vector3(radius, length, radius))
	return _add(parent, _unit_cyl(top, bottom, sides), Transform3D(basis, (a + b) * .5), material)

## Tapered limbs through a list of points.
func _chain(parent: Node3D, points: Array, r0: float, r1: float, material: Material) -> void:
	for k in range(points.size() - 1):
		_limb(parent, points[k], points[k + 1], lerpf(r0, r1, float(k) / (points.size() - 1)), lerpf(r0, r1, float(k + 1) / (points.size() - 1)), material)

## A vertical arc of limbs around `center`, turned by `yaw`, from angle `from` to `to`.
func _arc(parent: Node3D, center: Vector3, radius: float, from: float, to: float, r0: float, r1: float, segments: int, material: Material, yaw := 0.0) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var previous := center + turn * Vector3(cos(from) * radius, sin(from) * radius, 0)
	for k in range(1, segments + 1):
		var a := lerpf(from, to, float(k) / segments)
		var point := center + turn * Vector3(cos(a) * radius, sin(a) * radius, 0)
		_limb(parent, previous, point, lerpf(r0, r1, float(k - 1) / segments), lerpf(r0, r1, float(k) / segments), material)
		previous = point

func _color(hex: String, rough := .7, metal := 0.0) -> StandardMaterial3D:
	var key := "%s_%.2f_%.2f" % [hex, rough, metal]
	if not mats.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(hex)
		material.roughness = rough
		material.metallic = metal
		mats[key] = material
	return mats[key]

func _glow(color: Color, energy := 2.4) -> StandardMaterial3D:
	var key := "glow_%s_%.1f" % [color.to_html(), energy]
	if not mats.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color.darkened(.4)
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = energy
		mats[key] = material
	return mats[key]

func _tex(name: String, tint: Color, scale: float, metal := 0.0) -> StandardMaterial3D:
	var material: StandardMaterial3D = game._texture_material(name)
	material.albedo_color = tint
	material.metallic = metal
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE * scale
	return material

func _glass(color: Color) -> StandardMaterial3D:
	var key := "glass_" + color.to_html()
	if mats.has(key): return mats[key]
	var material := StandardMaterial3D.new()
	mats[key] = material
	material.albedo_color = Color(color, .38)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = .06
	material.metallic = .3
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = .25
	return material

func _materials() -> void:
	mats.clear()
	mats.stone = _tex("dark_rock_02", Color("#b8b0bc"), .22)
	mats.pale = _tex("dark_rock_02", Color("#f0ece6"), .3)
	mats.bone = _color("#d8ceb2", .75)
	mats.marble = _color("#f3eee4", .3)
	mats.gold = _color("#e3b04c", .28, .95)
	mats.obsidian = _color("#17101a", .12, .4)
	mats.iron = _color("#3b3538", .5, .8)
	mats.wood = _tex("bark", Color("#9a7a58"), .6)
	mats.metal = _tex("metal_plate", Color("#d8dce2"), .4, .55)
	mats.dark = _color("#06050a", .95)
	mats.accent = _glow(accent, 2.4)
	mats.energy = game._energy_material(accent)
	mats.fire = _glow(Color("#ff7a20"), 3.2)

# ---------------------------------------------------------------- shared pieces

## A rotunda: round stepped base, a ring of columns, entablature and dome.
func _rotunda(site: Node3D, scale: float, body: Material, trim: Material, glow: Material) -> void:
	_cyl(site, Vector3(0, -.6, 0) * scale, 5.6 * scale, 1.6 * scale, body)
	_cyl(site, Vector3(0, .35, 0) * scale, 5.0 * scale, .5 * scale, body)
	for k in range(10):
		var a := k * TAU / 10.0
		var at := Vector3(cos(a), 0, sin(a)) * 4.2 * scale
		_cyl(site, at + Vector3(0, 2.7, 0) * scale, .3 * scale, 4.2 * scale, body, .88, 1.0, 10)
		_box(site, at + Vector3(0, 4.9, 0) * scale, Vector3(.8, .3, .8) * scale, trim)
	_cyl(site, Vector3(0, 5.3, 0) * scale, 4.7 * scale, .6 * scale, body)
	_ring(site, Vector3(0, 5.6, 0) * scale, 4.7 * scale, .14 * scale, trim)
	_ball(site, Vector3(0, 5.6, 0) * scale, Vector3(9.0, 3.6, 9.0) * scale, body, true, 20)
	_ball(site, Vector3(0, 9.4, 0) * scale, Vector3.ONE * .7 * scale, trim)
	var orb := _float(site, Vector3(0, 2.6, 0) * scale)
	_ball(orb, Vector3.ZERO, Vector3.ONE * 1.1 * scale, glow)
	_bob(orb, .25 * scale, 1.1)

## A tapering, jagged spire of stacked segments.
func _spire(parent: Node3D, at: Vector3, height: float, radius: float, material: Material, vein: Material, lean: Vector2, sides := 5) -> void:
	var base := at
	var segments := 4
	for k in range(segments):
		var t0 := float(k) / segments
		var t1 := float(k + 1) / segments
		var top := at + Vector3(lean.x * t1 * t1, height * t1, lean.y * t1 * t1)
		_limb(parent, base, top, radius * (1.0 - t0 * .8), radius * (1.0 - t1 * .95) + .02, material, sides)
		base = top
	if vein != null: _limb(parent, at + Vector3(radius * .7, 0, 0), at + Vector3(lean.x * .4 + radius * .2, height * .7, lean.y * .4), .09, .03, vein, 4)

## A crystal cluster.
func _crystals(parent: Node3D, at: Vector3, size: float, material: Material, count: int, seed_value: int) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	for k in range(count):
		var a := random.randf() * TAU
		var tilt := random.randf_range(.1, .55) if k > 0 else 0.0
		var h := size * random.randf_range(.5, 1.0) * (1.4 if k == 0 else 1.0)
		var base := at + Vector3(cos(a), 0, sin(a)) * (0.0 if k == 0 else size * .22)
		var tip := base + Vector3(cos(a) * sin(tilt), cos(tilt), sin(a) * sin(tilt)) * h
		var shoulder := base.lerp(tip, .78)
		_limb(parent, base - Vector3(0, .3, 0), shoulder, size * .12, size * .11, material, 6)
		_limb(parent, shoulder, tip, size * .11, 0.0, material, 6)

## A brazier: an iron bowl on three legs with a flame.
func _brazier(parent: Node3D, at: Vector3, fire: Material) -> void:
	for k in range(3):
		var a := k * TAU / 3.0
		_limb(parent, at + Vector3(cos(a) * .55, 0, sin(a) * .55), at + Vector3(cos(a) * .3, 1.1, sin(a) * .3), .06, .05, mats.iron, 5)
	_cyl(parent, at + Vector3(0, 1.3, 0), .6, .45, mats.iron, 1.0, .5, 10)
	_ball(parent, at + Vector3(0, 1.65, 0), Vector3(.7, 1.0, .7), fire, false, 8)

# ---------------------------------------------------------------- Unterwelt

func _unterwelt() -> void:
	var soul := _glow(Color("#5af0d0"), 2.6)
	var gate := _site("Knochentor", 7.5, 36, 80, .4)
	if gate != null:
		# A rib cage over a path: five pairs of ribs, the spine above and the skull at the front.
		for k in range(5):
			var z := -6.0 + k * 3.0
			var reach := 3.8 - absf(k - 2) * .25
			_arc(gate, Vector3(0, 0, z), reach, PI + .05, PI * .5 + .07, .34, .16, 7, mats.bone)
			_arc(gate, Vector3(0, 0, z), reach, -.05, PI * .5 - .07, .34, .16, 7, mats.bone)
		for k in range(9):
			_ball(gate, Vector3(0, 3.85 - absf(k - 4) * .08, -7.0 + k * 1.75), Vector3(.75, .55, .9), mats.bone, false, 10)
		var skull := Vector3(0, 2.6, -8.6)
		_ball(gate, skull + Vector3(0, .7, 0), Vector3(3.4, 3.0, 3.6), mats.bone, false, 16)
		_box(gate, skull + Vector3(0, -.5, -.6), Vector3(2.2, 1.0, 2.2), mats.bone)
		for side in [-1.0, 1.0]:
			_ball(gate, skull + Vector3(side * .7, .6, -1.55), Vector3(.9, .8, .5), mats.dark, false, 10)
			_ball(gate, skull + Vector3(side * .7, .6, -1.6), Vector3.ONE * .32, soul, false, 8)
		for k in range(6):
			_box(gate, skull + Vector3(-.75 + k * .3, -1.05, -1.65), Vector3(.18, .35, .18), mats.bone)
		_light(gate, skull + Vector3(0, .6, -2.5), Color("#5af0d0"))
	for i in range(_count(2)):
		var tomb := _site("Mausoleum", 5.5, 40, 110, 2.1 + i * 2.7)
		if tomb == null: continue
		_box(tomb, Vector3(0, -.8, 0), Vector3(8.4, 2.2, 8.4), mats.stone)
		_box(tomb, Vector3(0, 2.3, .6), Vector3(6.0, 4.2, 5.2), mats.stone)
		for x in [-2.4, -.8, .8, 2.4]:
			_cyl(tomb, Vector3(x, 2.3, -2.5), .32, 4.2, mats.pale, .85, 1.0, 10)
		_box(tomb, Vector3(0, 4.6, -.4), Vector3(6.8, .6, 7.2), mats.stone)
		_gable(tomb, Vector3(0, 4.9, -.4), Vector3(6.8, 1.7, 7.2), mats.stone)
		_box(tomb, Vector3(0, 1.4, -2.0), Vector3(1.6, 2.6, .2), mats.dark)
		_box(tomb, Vector3(0, 2.9, -2.05), Vector3(1.9, .12, .1), soul)
		_ball(tomb, Vector3(0, 6.6, -4.0), Vector3(1.2, 1.1, 1.2), mats.bone, false, 10)
		_light(tomb, Vector3(0, 1.6, -3.4), Color("#5af0d0"))
	for i in range(_count(3)):
		var row := _site("Seelenlaternen", 6.0, 34, 120, 4.0 + i * 1.9)
		if row == null: continue
		for k in range(4):
			var at := Vector3(-4.5 + k * 3.0, 0, 0)
			_cyl(row, at + Vector3(0, 1.6, 0), .09, 3.2, mats.iron, 1.0, 1.0, 6)
			_box(row, at + Vector3(.35, 3.1, 0), Vector3(.8, .07, .07), mats.iron)
			var lantern := _float(row, at + Vector3(.7, 2.65, 0))
			_box(lantern, Vector3.ZERO, Vector3(.34, .5, .34), _glass(Color("#5af0d0")))
			_ball(lantern, Vector3.ZERO, Vector3.ONE * .24, soul, false, 8)
			_bob(lantern, .05, 1.6)
	_ferry(soul)
	for i in range(_count(4)):
		var obelisk := _site("Runenobelisk", 3.0, 160, 520, .9 + i * 1.6)
		if obelisk == null: continue
		_box(obelisk, Vector3(0, .2, 0), Vector3(4.0, 1.2, 4.0), mats.stone)
		_cyl(obelisk, Vector3(0, 8.0, 0), 1.6, 14.0, mats.obsidian, .62, 1.0, 4, Vector3(0, PI * .25, 0))
		_cyl(obelisk, Vector3(0, 15.8, 0), 1.0, 1.6, mats.obsidian, 0.0, 1.0, 4, Vector3(0, PI * .25, 0))
		for h in [4.0, 7.5, 11.0]:
			_ring(obelisk, Vector3(0, h, 0), 1.45 - h * .04, .07, soul)
	var titan := _site("Titanenschädel", 16.0, 220, 620, 3.3)
	if titan != null:
		_ball(titan, Vector3(0, 10, 0), Vector3(26, 22, 28), mats.bone, false, 20)
		_box(titan, Vector3(0, 1.5, -7), Vector3(16, 6, 14), mats.bone)
		for side in [-1.0, 1.0]:
			_ball(titan, Vector3(side * 5.5, 10, -12.0), Vector3(7, 6.5, 4), mats.dark, false, 12)
			_ball(titan, Vector3(side * 5.5, 10, -12.4), Vector3.ONE * 1.6, soul, false, 10)
			_chain(titan, [Vector3(side * 11, 15, 2), Vector3(side * 15, 19, 0), Vector3(side * 17, 24, -3), Vector3(side * 16, 28, -7), Vector3(side * 13.5, 30, -9)], 2.2, .3, mats.bone)
		for k in range(8):
			_box(titan, Vector3(-5.6 + k * 1.6, -.6, -13.6), Vector3(1.0, 3.2, 1.0), mats.bone)

## Charon's ferry: a plank landing reaching into the lake and his boat with a lantern.
func _ferry(soul: Material) -> void:
	if water == -INF: return
	for attempt in range(160):
		var angle := attempt * 2.399963 + 1.1
		var r := 40.0 + fmod(attempt * 37.0, 380.0)
		var p := Vector2(cos(angle), sin(angle)) * r
		var h: float = game._ground(p.x, p.y)
		if h < water + .3 or h > water + 2.2 or _blocked(p, 4.0): continue
		var outward := Vector2.ZERO
		for k in range(12):
			var d := Vector2(cos(k * TAU / 12.0), sin(k * TAU / 12.0))
			var q := p + d * 9.0
			if float(game._ground(q.x, q.y)) < water - .6:
				outward = d
				break
		if outward == Vector2.ZERO: continue
		taken.append([p, 4.0])
		var dock := Node3D.new()
		dock.name = "Fährsteg"
		root.add_child(dock)
		dock.position = Vector3(p.x, water + .45, p.y)
		dock.rotation.y = atan2(-outward.x, -outward.y)
		built.append("Fährsteg")
		sites["Fährsteg"] = dock
		zones.append([p, 6.0, 3.0])
		for k in range(8):
			_box(dock, Vector3(0, 0, -k * 1.1), Vector3(2.4, .14, 1.0), mats.wood)
		for k in range(4):
			for side in [-1.2, 1.2]:
				_cyl(dock, Vector3(side, -.6, -k * 2.6), .12, 2.4, mats.wood, 1.0, 1.0, 6)
		var boat := _float(dock, Vector3(1.6, -.25, -9.0))
		_box(boat, Vector3(0, 0, 0), Vector3(1.5, .6, 5.2), mats.wood)
		_box(boat, Vector3(0, 0, -2.6), Vector3(1.06, .6, 1.06), mats.wood, Vector3(0, PI * .25, 0))
		_cyl(boat, Vector3(0, .85, .8), .38, 1.5, _color("#141018", .9), .3, 1.0, 8)
		_ball(boat, Vector3(0, 1.75, .8), Vector3(.5, .55, .5), _color("#141018", .9), false, 8)
		_limb(boat, Vector3(.4, .3, .4), Vector3(.5, 3.2, -.4), .04, .03, mats.wood, 5)
		_ball(boat, Vector3(.5, 3.3, -.4), Vector3.ONE * .3, soul, false, 8)
		_bob(boat, .08, .9)
		return

# ---------------------------------------------------------------- Überwelt

func _ueberwelt() -> void:
	var sky_glow := _glow(Color("#9fe4ff"), 2.2)
	for i in range(_count(2)):
		var temple := _site("Windtempel", 6.0, 38, 100, .7 + i * 2.9)
		if temple != null: _rotunda(temple, 1.0, mats.marble, _color("#8fc8e8", .35, .4), sky_glow)
	for i in range(_count(2)):
		var mill := _site("Windmühle", 3.5, 40, 120, 2.2 + i * 2.3)
		if mill == null: continue
		_cyl(mill, Vector3(0, 5.5, 0), 2.3, 12.0, mats.pale, .7, 1.0, 12)
		_cyl(mill, Vector3(0, 12.6, 0), 2.0, 2.4, _color("#3f6fa8", .6), 0.0, 1.0, 12)
		_box(mill, Vector3(0, 1.2, -2.1), Vector3(1.0, 2.2, .2), mats.wood)
		for h in [4.0, 7.5]:
			_box(mill, Vector3(0, h, -2.0), Vector3(.7, .9, .15), sky_glow)
		var hub := _float(mill, Vector3(0, 10.8, -2.2))
		_cyl(hub, Vector3.ZERO, .35, .5, mats.wood, 1.0, 1.0, 8, Vector3(PI * .5, 0, 0))
		for k in range(4):
			var blade := Node3D.new()
			hub.add_child(blade)
			blade.rotation.z = k * PI * .5
			_box(blade, Vector3(0, 3.6, -.1), Vector3(.12, 7.0, .12), mats.wood)
			_box(blade, Vector3(.45, 3.9, -.1), Vector3(.8, 6.0, .04), _color("#f4f0e6", .8))
		_spin(hub, Vector3(0, 0, 1), .6)
	for i in range(_count(2)):
		var spire := _site("Windspitze", 4.0, 170, 560, 1.4 + i * 2.1)
		if spire == null: continue
		_cyl(spire, Vector3(0, 14, 0), 1.8, 28, mats.marble, .35, 1.0, 10)
		for k in range(6):
			_ring(spire, Vector3(0, 4 + k * 4.2, 0), 2.0 - k * .2, .16, _color("#8fc8e8", .35, .4), Vector3(.25 * sin(k * 1.7), 0, .25 * cos(k * 1.3)))
		var crystal := _float(spire, Vector3(0, 31, 0))
		_crystals(crystal, Vector3.ZERO, 3.0, sky_glow, 5, 77 + i)
		_bob(crystal, .6, .5)
	_islands(_count(9), Color("#6fae5a"))

## Floating islands with grass tops, trees, waterfalls and the odd little temple.
func _islands(count: int, grass: Color) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 4411
	var spray := _glass(Color("#e8f6ff"))
	for i in range(count):
		var angle := i * 2.399963 + .5
		var r := random.randf_range(70, 420)
		var p := Vector2(cos(angle), sin(angle)) * r
		var island := Node3D.new()
		island.name = "Schwebeinsel"
		loose.add_child(island)
		island.position = Vector3(p.x, float(game._ground(p.x, p.y)) + random.randf_range(28, 70), p.y)
		island.rotation.y = random.randf() * TAU
		var size := random.randf_range(4.5, 9.0)
		_cyl(island, Vector3(0, -size * .7, 0), size, size * 1.4, mats.stone, 1.0, .12, 9)
		_cyl(island, Vector3(0, .1, 0), size * 1.04, .7, _color(grass.to_html(false), .9), 1.0, 1.0, 12)
		for k in range(3):
			var a := random.randf() * TAU
			var at := Vector3(cos(a), 0, sin(a)) * size * random.randf_range(.2, .7)
			_cyl(island, at + Vector3(0, 1.2, 0), .18, 2.0, mats.wood, .7, 1.0, 6)
			_ball(island, at + Vector3(0, 2.8, 0), Vector3(2.0, 2.2, 2.0), _color("#4f8e46", .9), false, 10)
		if i % 3 == 0: _rotunda(island, .35, mats.marble, mats.gold, _glow(accent, 2.0))
		if i % 2 == 1:
			_box(island, Vector3(size * .9, -9.0, 0), Vector3(.9, 18.0, .25), spray)
		built.append("Schwebeinsel")
		_bob(island, 1.2, .25)

# ---------------------------------------------------------------- Himmel

func _himmel() -> void:
	var light := _glow(Color("#fff0c0"), 2.8)
	var temple := _site("Lichttempel", 10.0, 40, 90, .2)
	if temple != null:
		# A peripteral temple: three steps, columns all round, the cella with its lit door, a gabled roof.
		for k in range(3):
			_box(temple, Vector3(0, -.5 + k * .5, 0), Vector3(13.0 - k * 1.2, 1.4 if k == 0 else .5, 19.0 - k * 1.2), mats.marble)
		for side in [-1.0, 1.0]:
			for k in range(6):
				var at := Vector3(side * 4.7, 4.1, -7.0 + k * 2.8)
				_cyl(temple, at, .45, 6.2, mats.marble, .86, 1.0, 12)
				_box(temple, at + Vector3(0, 3.25, 0), Vector3(1.2, .35, 1.2), mats.gold)
			for x in [-1.6, 1.6]:
				var at := Vector3(x, 4.1, side * 7.0)
				_cyl(temple, at, .45, 6.2, mats.marble, .86, 1.0, 12)
				_box(temple, at + Vector3(0, 3.25, 0), Vector3(1.2, .35, 1.2), mats.gold)
		_box(temple, Vector3(0, 7.9, 0), Vector3(10.8, .9, 16.4), mats.marble)
		_box(temple, Vector3(0, 8.4, 0), Vector3(11.0, .14, 16.6), mats.gold)
		_gable(temple, Vector3(0, 8.45, 0), Vector3(11.0, 2.4, 16.6), mats.marble)
		_box(temple, Vector3(0, 4.0, .8), Vector3(5.4, 6.4, 9.0), mats.marble)
		_box(temple, Vector3(0, 3.0, -3.72), Vector3(2.0, 4.0, .1), light)
		_ball(temple, Vector3(0, 11.2, -8.4), Vector3.ONE * 1.2, mats.gold)
		for k in range(3):
			var halo := _float(temple, Vector3(0, 15.0 + k * 2.2, 0))
			_ring(halo, Vector3.ZERO, 4.5 - k * 1.1, .12, light, Vector3(PI * .5 * (k % 2), 0, .3 * k))
			_spin(halo, Vector3(0, 1, 0), .25 + k * .1)
		_light(temple, Vector3(0, 2.0, -10.0), Color("#ffe6a0"))
	var gate := _site("Goldenes Tor", 5.0, 36, 100, 2.6)
	if gate != null:
		for side in [-1.0, 1.0]:
			_cyl(gate, Vector3(side * 3.6, 4.5, 0), .8, 9.0, mats.marble, .9, 1.0, 14)
			_box(gate, Vector3(side * 3.6, .3, 0), Vector3(2.2, .6, 2.2), mats.marble)
			_box(gate, Vector3(side * 3.6, 9.2, 0), Vector3(2.0, .5, 2.0), mats.gold)
			_ball(gate, Vector3(side * 3.6, 10.1, 0), Vector3.ONE * 1.1, light, false, 12)
			var leaf := Node3D.new()
			gate.add_child(leaf)
			leaf.position = Vector3(side * 2.8, 0, 0)
			leaf.rotation.y = side * -1.1
			for k in range(6):
				_cyl(leaf, Vector3(-side * (.25 + k * .45), 3.4, 0), .06, 6.8, mats.gold, 1.0, 1.0, 6)
			_box(leaf, Vector3(-side * 1.35, 6.6, 0), Vector3(2.8, .16, .16), mats.gold)
			_box(leaf, Vector3(-side * 1.35, 1.2, 0), Vector3(2.8, .16, .16), mats.gold)
		_arc(gate, Vector3(0, 9.2, 0), 3.6, 0.0, PI, .32, .32, 10, mats.gold)
		for k in range(10):
			var a := k * TAU / 10.0
			_ball(gate, Vector3(cos(a) * 5.2, .2, sin(a) * 2.4), Vector3(3.0, 1.4, 2.4), _color("#fffaf0", .95), false, 10)
		_light(gate, Vector3(0, 3.0, -1.5), Color("#fff0c0"))
	var stair := _site("Himmelstreppe", 4.0, 40, 110, 4.4)
	if stair != null:
		for k in range(30):
			var a := k * .42
			var step := _float(stair, Vector3(cos(a) * 3.4, .4 + k * .75, sin(a) * 3.4))
			step.rotation.y = stair.rotation.y - a
			_box(step, Vector3.ZERO, Vector3(1.0, .16, 2.2), light)
		var crown := _float(stair, Vector3(0, 24.5, 0))
		_ring(crown, Vector3.ZERO, 3.0, .2, mats.gold, Vector3(PI * .5, 0, 0))
		_spin(crown, Vector3(0, 0, 1), .4)
	for i in range(_count(3)):
		var shrine := _site("Lichtsäule", 5.0, 180, 600, 1.0 + i * 2.1)
		if shrine == null: continue
		_rotunda(shrine, .8, mats.marble, mats.gold, light)
		var beam := _float(shrine, Vector3(0, 110, 0))
		_cyl(beam, Vector3.ZERO, 1.6, 200.0, _glass(Color("#ffe8a8")), 1.0, 1.0, 12)

# ---------------------------------------------------------------- Hölle

func _hoelle() -> void:
	var vein := _glow(Color("#ff4a12"), 3.0)
	for i in range(_count(3)):
		var cluster := _site("Obsidianspitzen", 6.0, 36, 110, .5 + i * 2.2)
		if cluster == null: continue
		_spires(cluster, 1.0, vein, 41 + i)
	var citadel := _site("Schwefelzitadelle", 9.5, 45, 110, 2.9)
	if citadel != null:
		_box(citadel, Vector3(0, 3.0, 0), Vector3(11, 9, 11), mats.stone)
		for x in [-1.0, 1.0]:
			for z in [-1.0, 1.0]:
				var at := Vector3(x * 5.6, 0, z * 5.6)
				_cyl(citadel, at + Vector3(0, 6.5, 0), 1.9, 14.0, mats.obsidian, .85, 1.0, 8)
				_cyl(citadel, at + Vector3(0, 15.0, 0), 2.3, 3.4, mats.iron, 0.0, 1.0, 8)
				_box(citadel, at + Vector3(0, 9.0, -1.9) if z < 0 else at + Vector3(0, 9.0, 1.9), Vector3(.5, 1.4, .2), vein)
		for k in range(8):
			_box(citadel, Vector3(-4.9 + k * 1.4, 8.0, -5.55), Vector3(.7, 1.0, .6), mats.stone)
			_box(citadel, Vector3(-4.9 + k * 1.4, 8.0, 5.55), Vector3(.7, 1.0, .6), mats.stone)
		for x in [-3.2, 0.0, 3.2]:
			_box(citadel, Vector3(x, 5.0, -5.55), Vector3(.9, 1.8, .2), vein)
		_box(citadel, Vector3(0, 1.8, -5.55), Vector3(2.8, 3.6, .3), mats.dark)
		for k in range(5):
			_cyl(citadel, Vector3(-1.1 + k * .55, 1.8, -5.75), .06, 3.6, mats.iron, 1.0, 1.0, 5)
		for side in [-2.6, 2.6]:
			_brazier(citadel, Vector3(side, 0, -7.2), mats.fire)
		_light(citadel, Vector3(0, 2.5, -8.0), Color("#ff6a20"))
	var gate := _site("Höllenschlund", 7.0, 40, 110, 4.6)
	if gate != null:
		for side in [-1.0, 1.0]:
			_arc(gate, Vector3(side * .4, 0, 0), 5.2, PI * .5 + side * PI * .5, PI * .5 + side * .12, 1.0, .12, 9, mats.bone)
		var portal := _cyl(gate, Vector3(0, 3.6, 0), 3.0, .12, mats.energy, 1.0, 1.0, 24, Vector3(PI * .5, 0, 0))
		portal.material_override = game._energy_material(Color("#ff3a10"))
		_ball(gate, Vector3(0, .5, -1.2), Vector3(2.4, 2.0, 2.4), mats.bone, false, 12)
		for side in [-1.0, 1.0]:
			_ball(gate, Vector3(side * .45, .8, -2.3), Vector3.ONE * .35, vein, false, 8)
			_brazier(gate, Vector3(side * 4.6, 0, -2.4), mats.fire)
		_light(gate, Vector3(0, 3.6, -2.0), Color("#ff4a12"))
	for i in range(_count(3)):
		var far := _site("Riesenspitzen", 12.0, 170, 600, 1.2 + i * 2.3)
		if far != null: _spires(far, 3.2, vein, 91 + i)

func _spires(site: Node3D, scale: float, vein: Material, seed_value: int) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	for k in range(6):
		var a := random.randf() * TAU
		var at := Vector3(cos(a), 0, sin(a)) * (0.0 if k == 0 else random.randf_range(1.8, 4.2)) * scale
		var height := random.randf_range(6.0, 11.0) * scale * (1.6 if k == 0 else 1.0)
		_spire(site, at - Vector3(0, .5, 0), height, random.randf_range(.9, 1.5) * scale, mats.obsidian, vein,
			Vector2(cos(a), sin(a)) * random.randf_range(.5, 2.0) * scale)

# ---------------------------------------------------------------- Dämonenwelt

func _daemonenwelt() -> void:
	var crimson := _tex("dark_rock_02", Color("#a03040"), .25)
	var rune := _glow(Color("#e03aff"), 2.8)
	for i in range(_count(2)):
		var portal := _site("Dämonenportal", 5.5, 36, 100, .9 + i * 2.6)
		if portal != null: _portal(portal, 1.0, rune)
	var citadel := _site("Nadelzitadelle", 9.0, 45, 110, 3.1)
	if citadel != null: _needles(citadel, 1.0, crimson, rune)
	for i in range(_count(2)):
		var thorns := _site("Dornenfeld", 6.0, 38, 120, 4.9 + i * 1.7)
		if thorns == null: continue
		var random := RandomNumberGenerator.new()
		random.seed = 313 + i
		for k in range(10):
			var a := random.randf() * TAU
			var base := Vector3(cos(a), -.3, sin(a)) * random.randf_range(0, 5)
			var bend := Vector3(cos(a + 1.2), 0, sin(a + 1.2))
			var mid := base + Vector3(0, random.randf_range(2.0, 3.5), 0) + bend * .8
			var tip := mid + Vector3(0, random.randf_range(1.5, 2.5), 0) + bend * 1.6
			_limb(thorns, base, mid, .45, .25, _color("#5a1420", .5), 6)
			_limb(thorns, mid, tip, .25, 0.0, _color("#d8c8b0", .6), 6)
	var big := _site("Großes Portal", 14.0, 200, 600, 1.7)
	if big != null: _portal(big, 3.0, rune)
	var far := _site("Blutfeste", 18.0, 220, 620, 4.2)
	if far != null: _needles(far, 2.4, crimson, rune)

## A demon portal: a spiked iron ring standing on an obsidian dais with a burning gateway.
func _portal(site: Node3D, scale: float, rune: Material) -> void:
	_cyl(site, Vector3(0, -.2, 0) * scale, 4.8 * scale, 1.2 * scale, mats.obsidian, 1.0, 1.0, 16)
	_ring(site, Vector3(0, .45, 0) * scale, 4.2 * scale, .1 * scale, rune)
	_ring(site, Vector3(0, 4.4, 0) * scale, 3.6 * scale, .42 * scale, mats.iron, Vector3(PI * .5, 0, 0))
	for k in range(12):
		var a := k * TAU / 12.0
		var at := Vector3(cos(a) * 3.9, 4.4 + sin(a) * 3.9, 0) * scale
		_limb(site, at, at + Vector3(cos(a), sin(a), 0) * 1.6 * scale, .3 * scale, 0.0, mats.bone, 6)
	var gateway := _cyl(site, Vector3(0, 4.4, 0) * scale, 3.3 * scale, .1 * scale, mats.energy, 1.0, 1.0, 24, Vector3(PI * .5, 0, 0))
	gateway.material_override = game._energy_material(Color("#e03aff"))
	for side in [-1.0, 1.0]:
		_spire(site, Vector3(side * 5.0, 0, 1.0) * scale, 6.0 * scale, .7 * scale, mats.obsidian, rune, Vector2(side * .6, 0) * scale)
	_light(site, Vector3(0, 4.4, -1.5) * scale, Color("#e03aff"))

## Gothic needle towers with sharp roofs, glowing windows and bridges.
func _needles(site: Node3D, scale: float, crimson: Material, rune: Material) -> void:
	var towers := [Vector3(0, 0, 0), Vector3(-5, 0, 2), Vector3(5, 0, 2.5), Vector3(-3, 0, -4), Vector3(3.5, 0, -4)]
	var heights := [24.0, 15.0, 17.0, 11.0, 12.5]
	for k in range(towers.size()):
		var at: Vector3 = towers[k] * scale
		var h: float = heights[k] * scale
		var r := (2.2 if k == 0 else 1.4) * scale
		_cyl(site, at + Vector3(0, h * .5 - .5, 0), r, h, crimson, .9, 1.0, 6)
		_cyl(site, at + Vector3(0, h + r * 1.6 - .5, 0), r * 1.25, r * 3.2, mats.obsidian, 0.0, 1.0, 6)
		for w in range(int(h / (4.0 * scale))):
			_box(site, at + Vector3(0, 3.0 * scale + w * 4.0 * scale, -r * .92), Vector3(.5, 1.4, .15) * scale, rune)
	for k in range(1, 3):
		var a: Vector3 = towers[0] * scale
		var b: Vector3 = towers[k] * scale
		var mid := (a + b) * .5 + Vector3(0, heights[k] * scale * .7, 0)
		_box(site, mid, Vector3(a.distance_to(b), .5 * scale, 1.2 * scale), crimson, Vector3(0, atan2(-(b - a).z, (b - a).x), 0))

# ---------------------------------------------------------------- Fantasiewelt

func _fantasia() -> void:
	var caps := ["#d8323a", "#9a4ad8", "#2ab0a8", "#f08a2a", "#e05aa8"]
	var window := _glow(Color("#ffd27a"), 2.6)
	for i in range(_count(5)):
		var house := _site("Pilzhaus", 4.5, 36, 110, .3 + i * 1.3)
		if house != null: _mushroom(house, 1.0, _color(caps[i % caps.size()], .55), window, true)
	for i in range(_count(2)):
		var tower := _site("Feenturm", 4.0, 40, 120, 2.0 + i * 2.4)
		if tower == null: continue
		var stones := _color("#e8d8f0", .7)
		for k in range(6):
			var r := 2.3 - k * .16
			_cyl(tower, Vector3(sin(k * .9) * .25, 1.5 + k * 3.0, cos(k * .9) * .25), r, 3.1, stones, .96, 1.0, 12)
			_ring(tower, Vector3(sin(k * .9) * .25, 3.0 + k * 3.0, cos(k * .9) * .25), r + .1, .12, mats.gold)
			_box(tower, Vector3(sin(k * .9) * .25, 1.8 + k * 3.0, cos(k * .9) * .25 - r), Vector3(.6, 1.0, .12), window)
		_cyl(tower, Vector3(0, 21.5, 0), 2.6, 5.5, _color("#4a6ad8", .5), 0.0, 1.0, 12)
		_ball(tower, Vector3(0, 24.6, 0), Vector3.ONE * .6, mats.gold)
		_box(tower, Vector3(0, 1.2, -2.25), Vector3(1.2, 2.3, .2), mats.wood)
		for k in range(14):
			var a := k * .6
			var mote := _float(tower, Vector3(cos(a) * 3.2, 2.0 + k * 1.3, sin(a) * 3.2))
			_ball(mote, Vector3.ZERO, Vector3.ONE * .22, _glow(Color("#ff8ad8"), 3.0), false, 6)
			_bob(mote, .3, 1.4)
		_light(tower, Vector3(0, 3.0, -3.0), Color("#ffb0e0"))
	var gems := [Color("#ff8ad8"), Color("#8ae0ff"), Color("#c0a0ff"), Color("#9affc0")]
	for i in range(_count(3)):
		var cluster := _site("Kristalle", 3.0, 34, 130, 3.6 + i * 1.9)
		if cluster != null: _crystals(cluster, Vector3.ZERO, 2.6, _glow(gems[i % gems.size()], 1.6), 7, 501 + i)
	for i in range(_count(4)):
		var giant := _site("Riesenpilz", 9.0, 160, 560, .8 + i * 1.6)
		if giant != null: _mushroom(giant, 3.5, _color(caps[(i + 2) % caps.size()], .55), window, false)
	for i in range(_count(2)):
		var cluster := _site("Kristallberg", 7.0, 180, 600, 4.1 + i * 2.0)
		if cluster != null: _crystals(cluster, Vector3.ZERO, 9.0, _glow(gems[(i + 1) % gems.size()], 1.4), 9, 777 + i)

## A mushroom house: a cream stem with a round door and lit windows under a spotted cap.
func _mushroom(site: Node3D, scale: float, cap: Material, window: Material, door: bool) -> void:
	var stem := _color("#f2e6cc", .8)
	_cyl(site, Vector3(0, 2.0, 0) * scale, 1.7 * scale, 4.6 * scale, stem, .82, 1.0, 14)
	_ball(site, Vector3(0, 4.0, 0) * scale, Vector3(8.0, 3.8, 8.0) * scale, cap, true, 18)
	_cyl(site, Vector3(0, 4.05, 0) * scale, 3.9 * scale, .2 * scale, _color("#f6ead2", .9), 1.0, 1.0, 18)
	var random := RandomNumberGenerator.new()
	random.seed = int(site.position.x * 13.0 + site.position.z * 7.0)
	for k in range(9):
		var a := random.randf() * TAU
		var f := random.randf_range(.12, .75)
		var at := Vector3(cos(a) * f * 4.0, 4.0 + 3.8 * sqrt(1.0 - f * f) - .08, sin(a) * f * 4.0) * scale
		_ball(site, at, Vector3(.9, .35, .9) * scale, _color("#fffaf0", .8), false, 8)
	if door:
		_box(site, Vector3(0, .95, -1.55), Vector3(1.0, 1.9, .3), mats.wood)
		_cyl(site, Vector3(0, 1.9, -1.55), .5, .3, mats.wood, 1.0, 1.0, 12, Vector3(PI * .5, 0, 0))
		for side in [-1.0, 1.0]:
			_cyl(site, Vector3(side * 1.05, 2.6, -1.25), .3, .12, window, 1.0, 1.0, 10, Vector3(PI * .5, side * .6, 0))
		_cyl(site, Vector3(1.6, 5.0, 1.2), .25, 1.6, _color("#a87a5a", .8), .8, 1.0, 8)
		var lamp := _float(site, Vector3(-1.4, 2.0, -2.2))
		_ball(lamp, Vector3.ZERO, Vector3.ONE * .3, window, false, 8)
		_bob(lamp, .1, 1.2)

# ---------------------------------------------------------------- Mond Selene

func _selene() -> void:
	var blue := _glow(Color("#7fb8ff"), 2.6)
	var white := _color("#e8ecf2", .35, .25)
	var glass := _glass(Color("#8fc8ff"))
	var base := _site("Basis Selene", 15.0, 40, 90, .6)
	if base != null:
		var domes := [[Vector3(0, 0, 0), 5.5], [Vector3(-10, 0, 3), 3.8], [Vector3(9, 0, 4), 3.8], [Vector3(1, 0, 10), 3.2]]
		for dome in domes:
			var at: Vector3 = dome[0]
			var r: float = dome[1]
			_cyl(base, at + Vector3(0, .1, 0), r + .4, 1.0, mats.metal, 1.0, 1.0, 16)
			_ball(base, at + Vector3(0, .55, 0), Vector3(r * 2, r * .95, r * 2), white, true, 10)
			_ball(base, at + Vector3(0, .6, 0), Vector3(r * 1.1, r * 1.08, r * 1.1), glass, true, 14)
			_ring(base, at + Vector3(0, .62, 0), r + .02, .1, blue)
		for k in range(1, 4):
			var a: Vector3 = domes[0][0]
			var b: Vector3 = domes[k][0]
			_limb(base, a + Vector3(0, 1.2, 0), b + Vector3(0, 1.2, 0), .9, .9, white, 10)
		_box(base, Vector3(0, 1.3, -5.6), Vector3(2.0, 2.4, 1.6), white)
		_box(base, Vector3(0, 1.2, -6.45), Vector3(1.1, 1.9, .1), blue)
		# The antenna dish turns slowly on its mast.
		_cyl(base, Vector3(-6, 4.0, -6), .2, 8.0, mats.metal, 1.0, 1.0, 8)
		var dish := _float(base, Vector3(-6, 8.2, -6))
		_ball(dish, Vector3.ZERO, Vector3(4.0, 1.2, 4.0), white, true, 14, Vector3(.6, 0, 0))
		_limb(dish, Vector3.ZERO, Vector3(0, 1.7, -1.0), .06, .04, mats.metal, 5)
		_ball(dish, Vector3(0, 1.8, -1.05), Vector3.ONE * .25, _glow(Color("#ff4040"), 3.0), false, 6)
		_spin(dish, Vector3(0, 1, 0), .2)
		for k in range(6):
			var at := Vector3(10.0 + (k % 3) * 2.4, 1.4, -6.0 + (k / 3) * 3.0)
			_cyl(base, at - Vector3(0, .7, 0), .08, 1.4, mats.metal, 1.0, 1.0, 5)
			_box(base, at, Vector3(2.2, .06, 2.6), _color("#1a2a5a", .25, .7), Vector3(.5, 0, 0))
		_light(base, Vector3(0, 2.0, -7.5), Color("#9fc8ff"))
	var pad := _site("Landeplatz", 7.0, 40, 110, 2.8)
	if pad != null:
		_cyl(pad, Vector3(0, -.2, 0), 6.5, .9, mats.metal, 1.0, 1.0, 20)
		_ring(pad, Vector3(0, .27, 0), 5.6, .12, blue)
		_ring(pad, Vector3(0, .27, 0), 2.4, .08, _glow(Color("#ffc040"), 2.4))
		for k in range(8):
			var a := k * TAU / 8.0
			_ball(pad, Vector3(cos(a) * 6.2, .35, sin(a) * 6.2), Vector3.ONE * .3, _glow(Color("#ffc040"), 3.0), false, 6)
		_cyl(pad, Vector3(0, 2.6, 0), 1.6, 2.2, white, .7, 1.0, 8)
		_cyl(pad, Vector3(0, 4.2, 0), 1.1, 1.0, glass, .4, 1.0, 8)
		for k in range(4):
			var a := k * TAU / 4.0 + PI * .25
			_limb(pad, Vector3(cos(a) * 1.2, 1.8, sin(a) * 1.2), Vector3(cos(a) * 2.6, .25, sin(a) * 2.6), .1, .08, mats.metal, 5)
		_cyl(pad, Vector3(0, 1.2, 0), 1.0, .8, mats.iron, .6, 1.0, 10)
	var rocket := _site("Startturm", 6.0, 180, 520, 1.5)
	if rocket != null:
		_cyl(rocket, Vector3(0, -.2, 0), 7.0, 1.0, mats.metal, 1.0, 1.0, 16)
		_cyl(rocket, Vector3(0, 13, 0), 1.8, 24, white, 1.0, 1.0, 16)
		_cyl(rocket, Vector3(0, 28.5, 0), 1.8, 7.0, white, 0.0, 1.0, 16)
		_ring(rocket, Vector3(0, 20, 0), 1.82, .08, blue)
		for k in range(4):
			var a := k * TAU / 4.0
			_box(rocket, Vector3(cos(a) * 2.2, 2.6, sin(a) * 2.2), Vector3(.2, 4.0, 1.6), white, Vector3(0, -a, 0))
		_box(rocket, Vector3(4.2, 15, 0), Vector3(1.6, 30, 1.6), mats.iron)
		for k in range(5):
			_box(rocket, Vector3(3.0, 5 + k * 6.0, 0), Vector3(2.4, .3, .4), mats.iron)
	for i in range(_count(3)):
		var outpost := _site("Kuppelstation", 6.0, 170, 600, 3.2 + i * 1.9)
		if outpost == null: continue
		_cyl(outpost, Vector3(0, .1, 0), 5.0, 1.0, mats.metal, 1.0, 1.0, 16)
		_ball(outpost, Vector3(0, .55, 0), Vector3(9.0, 4.3, 9.0), white, true, 10)
		_ring(outpost, Vector3(0, .62, 0), 4.55, .1, blue)
		_cyl(outpost, Vector3(5.5, 3.0, 0), .15, 6.0, mats.metal, 1.0, 1.0, 6)
		_ball(outpost, Vector3(5.5, 6.2, 0), Vector3.ONE * .35, _glow(Color("#ff4040"), 3.0), false, 6)

# ---------------------------------------------------------------- Xeno Prime

func _xeno() -> void:
	var flesh := _color("#2f5a4e", .45)
	flesh.rim_enabled = true
	flesh.rim = .6
	flesh.rim_tint = .3
	var shell := _color("#5a3a7a", .35, .2)
	shell.rim_enabled = true
	shell.rim = .5
	var slit := _glow(Color("#7aff6a"), 3.0)
	for i in range(_count(4)):
		var pod := _site("Alienkapsel", 3.8, 36, 110, .4 + i * 1.5)
		if pod == null: continue
		_ball(pod, Vector3(0, 1.6, 0), Vector3(4.2, 3.8, 4.2), shell, false, 14)
		_ball(pod, Vector3(0, 3.9, 0), Vector3(3.0, 2.8, 3.0), shell, false, 14)
		_ball(pod, Vector3(0, 5.5, 0), Vector3(1.6, 1.8, 1.6), flesh, false, 12)
		for k in range(5):
			var a := k * TAU / 5.0
			_box(pod, Vector3(cos(a) * 2.02, 1.8, sin(a) * 2.02), Vector3(.12, 2.2, .3), slit, Vector3(0, -a, 0))
			_limb(pod, Vector3(cos(a) * 1.6, .6, sin(a) * 1.6), Vector3(cos(a + .4) * 3.6, -.2, sin(a + .4) * 3.6), .4, .1, flesh, 6)
		var bulb := _float(pod, Vector3(0, 6.8, 0))
		_ball(bulb, Vector3.ZERO, Vector3.ONE * .7, slit, false, 10)
		_bob(bulb, .2, 1.3)
		_light(pod, Vector3(0, 2.0, -2.8), Color("#7aff6a"))
	for i in range(_count(2)):
		var tower := _site("Sporenturm", 4.5, 40, 120, 2.4 + i * 2.2)
		if tower != null: _spore_tower(tower, 1.0, flesh, shell, slit)
	var hive := _site("Schwarmstock", 9.0, 45, 110, 4.3)
	if hive != null:
		_ball(hive, Vector3(0, 0, 0), Vector3(17, 14, 17), shell, true, 16)
		for k in range(5):
			_ring(hive, Vector3(0, -.3, 0), 8.6, .35, flesh, Vector3(PI * .5, k * PI / 5.0, 0))
		_cyl(hive, Vector3(0, 2.2, -8.3), 2.0, .3, game._energy_material(Color("#7aff6a")), 1.0, 1.0, 18, Vector3(PI * .5, 0, 0))
		_ball(hive, Vector3(0, 14.6, 0), Vector3.ONE * 2.0, slit, false, 12)
		_light(hive, Vector3(0, 2.5, -10.0), Color("#7aff6a"))
	for i in range(_count(3)):
		var giant := _site("Riesensporenturm", 10.0, 170, 600, 1.1 + i * 2.0)
		if giant != null: _spore_tower(giant, 3.0, flesh, shell, slit)

## A twisted organic spire of shrinking bulbs with glowing pods.
func _spore_tower(site: Node3D, scale: float, flesh: Material, shell: Material, slit: Material) -> void:
	var at := Vector3.ZERO
	for k in range(9):
		var r := (2.4 - k * .22) * scale
		var next := Vector3(sin(k * .8) * .6, 2.1, cos(k * .8) * .6) * scale + at
		_ball(site, at + Vector3(0, r * .5, 0), Vector3(r * 2, r * 1.6, r * 2), shell if k % 2 == 0 else flesh, false, 12)
		if k % 3 == 1:
			var dir := Vector3(cos(k * 2.0), 0, sin(k * 2.0))
			_limb(site, at + Vector3(0, r, 0), at + dir * r * 1.8 + Vector3(0, r * 1.6, 0), .25 * scale, .1 * scale, flesh, 6)
			_ball(site, at + dir * r * 1.8 + Vector3(0, r * 1.7, 0), Vector3.ONE * .7 * scale, slit, false, 8)
		at = next
	_ball(site, at + Vector3(0, .8, 0) * scale, Vector3.ONE * 1.6 * scale, slit, false, 12)

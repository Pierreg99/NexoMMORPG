extends RefCounted
## Planet landmarks share the realm kit's dry-site selection, material cache,
## collision builder and reduced-motion handling. Distances are in metres.
const Chronicle = preload("res://scripts/chronicle.gd")

const Lens = preload("res://shaders/chronolens.gdshader")

static func build(kit: RefCounted, id: String) -> void:
	var history: Chronicle = kit.game.chronicle
	var restored := history.stage(id) >= history.era
	match id:
		"borealis": _array(kit, restored)
		"ferrum": _foundry(kit, restored)
		"thalassa": _beacon(kit, restored)
		"vespera": _orrery(kit, restored)
	_anchor(kit, history, id, restored)

## The three sites occupy separate parts of each valley. On an out-of-order
## visit the machine is missing its core, but the return arch remains open.
static func _anchor(kit: RefCounted, history: Chronicle, id: String, restored: bool) -> void:
	var phase := history.era
	var name := str(Chronicle.TALES[id].sites[phase])
	var site: Node3D = kit._site(name, 3.8, 39, 67, 1.1 + phase * 2.094)
	if site == null: site = kit._site(name, 3.0, 38, 118, 2.7 + phase * 2.094)
	if site == null:
		push_error("No dry time anchor for " + id)
		return
	site.position.y = kit.game._ground(site.position.x, site.position.z)
	var m: Dictionary = kit.mats
	var lamp := kit._glow(Color(Chronicle.LIGHT[phase]), 1.7).duplicate() as StandardMaterial3D
	var body: Material = [m.stone, m.metal, m.marble][phase]
	kit._cyl(site, Vector3(0, -.10, 0), 2.6, .35, body, .93, 1.0, 24)
	kit._ring(site, Vector3(0, .09, 0), 2.15, .045, lamp)
	for side in [-1, 1]:
		var x := 1.84 * float(side)
		kit._box(site, Vector3(x, .30, 0), Vector3(.83, 1.3, 1.1), body)
		kit._box(site, Vector3(x, 1.42, 0), Vector3(.36, 1.55, .54), m.gold)
		kit._box(site, Vector3(x, 1.45, -.28), Vector3(.08, 1.35, .02), lamp)
	var dial: Node3D = kit._float(site, Vector3(0, 2.18, 0))
	kit._ring(dial, Vector3.ZERO, 1.86, .15, body, Vector3(PI / 2, 0, 0))
	kit._ring(dial, Vector3.ZERO, 1.64, .045, lamp, Vector3(PI / 2, 0, 0))
	for k in range(12):
		var a := k * TAU / 12
		var point := Vector3(sin(a), cos(a), 0) * 1.86
		kit._box(dial, point, Vector3(.11, .38 if k % 3 == 0 else .22, .37), lamp if k % 3 == 0 else m.gold, Vector3(0, 0, -a))
	if restored:
		var gyro: Node3D = kit._float(site, Vector3(0, 2.18, 0))
		kit._ring(gyro, Vector3.ZERO, 1.13, .065, m.gold, Vector3(1.13, .4, .45))
		kit._ring(gyro, Vector3.ZERO, .84, .045, m.metal, Vector3(-.72, .6, .17))
		kit._ball(gyro, Vector3.ZERO, Vector3.ONE * .65, lamp)
		kit._spin(gyro, Vector3.UP, .48)
		kit._bob(gyro, .14, 1.2)
	kit._spin(dial, Vector3.BACK, .055)
	# Keep the engraved dial facing the arch, independent of the spinning rings.
	# In the decorative layer it never seals the walkable centre with a collider.
	var face := QuadMesh.new()
	face.size = Vector2.ONE * 3.28
	var material := ShaderMaterial.new()
	material.shader = Lens
	material.set_shader_parameter("era", float(phase))
	material.set_shader_parameter("motion_enabled", not kit.game.reduced_motion)
	var holder: Node3D = kit._float(site, Vector3(0, 2.18, .025))
	var disc: MeshInstance3D = kit._add(holder, face, Transform3D.IDENTITY, material)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.visibility_range_end = 75.0
	kit.game.quantum_fields.append(material)
	history.lens = material
	history.bind(site, lamp)

## Batch repeated small details. The site already has the structural
## collision for the building, so these pieces are purely decorative.
static func _radial(kit: RefCounted, parent: Node3D, material: Material, count: int, radius: float, y: float, size: Vector3, pitch := 0.0) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = kit._unit_box()
	batch.instance_count = count
	for j in count:
		var yaw := Basis(Vector3.UP, j * TAU / count)
		var orientation := yaw * Basis(Vector3.RIGHT, pitch) * Basis.from_scale(size)
		batch.set_instance_transform(j, Transform3D(orientation, yaw * Vector3(0, y, radius)))
	var detail := MultiMeshInstance3D.new()
	detail.multimesh = batch
	detail.material_override = material
	detail.visibility_range_end = 145 if kit.detail > 0 else 68
	detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(detail)

# Parabolic reflector. The aperture radius and focal length are both 4.5 m
# so the receiver is 3.375 m above the rim. Each sector has a
# small seam and its own brushed finish. Reuse this mesh across the array.
static func _reflector(sectors: int) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sector in sectors:
		var shade := .82 + .14 * sin(sector * 13.3)
		for strip in 6:
			for corner in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var a: float = (sector + lerpf(.006, .994, corner.x)) * TAU / sectors
				var radius: float = .30 + (strip + corner.y) * .70
				var outward := Vector3(sin(a), 0, cos(a))
				var height := radius * radius / 18.0 - 1.125
				surface.set_normal((Vector3.UP - outward * radius / 9.0).normalized())
				surface.set_uv(Vector2(outward.x, outward.z) * radius * .25)
				surface.set_color(Color(shade, shade, shade))
				surface.add_vertex(outward * radius + Vector3.UP * height)
	surface.index()
	surface.generate_tangents()
	return surface.commit()

static func _array(kit: RefCounted, restored: bool) -> void:
	var m: Dictionary = kit.mats
	var sectors := 18 if kit.detail == 0 else 36
	var mesh := _reflector(sectors)
	var finish := StandardMaterial3D.new()
	finish.cull_mode = BaseMaterial3D.CULL_DISABLED
	finish.vertex_color_use_as_albedo = true
	finish.roughness = .47
	finish.metallic = .28
	if kit.detail > 0:
		finish.normal_enabled = true
		finish.normal_texture = load("res://Assets/Textures/alloy-normal.png")
		finish.normal_scale = .16
	for k in range(3):
		var station: Node3D = kit._site("Polarfunk " + str(k + 1), 6, 48, 150, .4 + k * 1.8)
		if station == null: continue
		kit._cyl(station, Vector3(0, .55, 0), 4, 2.4, m.metal, .8)
		kit._ring(station, Vector3(0, 1.74, 0), 3.2, .10, m.accent if restored else m.iron)
		kit._cyl(station, Vector3(0, 1.87, 0), 2.78, .35, m.iron)
		_radial(kit, station, m.metal, 24, 2.6, 2.08, Vector3(.14, .12, .14))
		var dish: Node3D = kit._float(station, Vector3(0, 6, 0))
		for side in [-1, 1]:
			var foot := Vector3(float(side) * 2.48, -4.1, 0)
			kit._limb(dish, foot, Vector3.ZERO, .45, .26, m.iron)
		kit._cyl(dish, Vector3.ZERO, .62, 1.8, m.gold, 1, 1, 12, Vector3(0, 0, PI / 2))
		var tilt := Node3D.new()
		dish.add_child(tilt)
		tilt.rotation.x = .86 - k * .16 if restored else 2.13
		tilt.position = tilt.basis.y * 1.65
		kit._add(tilt, mesh, Transform3D.IDENTITY, finish)
		kit._ring(tilt, Vector3.ZERO, 4.5, .095, m.iron)
		kit._cyl(tilt, Vector3.DOWN * 1.35, .57, .68, m.metal)
		_radial(kit, tilt, m.iron, 12, 2.42, -.68, Vector3(.09, .12, 4.25), -.303)
		for j in range(3):
			var a := j * TAU / 3
			kit._limb(tilt, Vector3(sin(a), 0, cos(a)) * 4.4, Vector3(0, 3.375, 0), .085, .06, m.metal)
		kit._cyl(tilt, Vector3.UP * 3.39, .31, .75, m.iron, .67)
		kit._ring(tilt, Vector3.UP * 3.08, .31, .05, m.accent if restored else m.gold)
		if restored: kit._spin(dish, Vector3.UP, .085 + .025 * k)

static func _foundry(kit: RefCounted, restored: bool) -> void:
	var m: Dictionary = kit.mats
	for k in range(2):
		var site: Node3D = kit._site("Schmelzwerk " + str(k + 1), 8, 50, 124, 1.3 + k * PI)
		if site == null: continue
		var coil: Material = kit._glow(Color("#5fe5ee"), 1.4) if restored else m.fire
		# Steel jacket around the tapered flue and a louvered cooling manifold.
		_radial(kit, site, m.metal, 24, 3.72, 2.9, Vector3(.13, 7.6, .18), -.15)
		_radial(kit, site, m.iron, 24, 2.53, 11.35, Vector3(.11, 6.65, .13), -.06)
		kit._cyl(site, Vector3.UP * 7.43, 3.53, .42, m.metal)
		kit._ring(site, Vector3.UP * 6.8, 3.13, .07, coil)
		kit._cyl(site, Vector3.UP * 14.74, 2.22, .45, m.obsidian)
		_radial(kit, site, m.metal, 18, 2.37, 14.8, Vector3(.24, .93, .26))
		kit._cyl(site, Vector3(0, 3.2, 0), 4.2, 9, m.iron, .67)
		kit._cyl(site, Vector3(0, 11, 0), 2.7, 7.2, m.stone, .84)
		for j in range(5): kit._ring(site, Vector3(0, 8.3 + j * 1.47, 0), 2.77 - .11 * j, .13, coil)
		for j in range(6):
			var a := j * TAU / 6
			var out := Vector3(cos(a), 0, sin(a))
			kit._chain(site, [out * 6.4 + Vector3.DOWN, out * 6.4 + Vector3.UP * 4, out * 2.8 + Vector3.UP * 6], .48, .29, m.metal)
			kit._cyl(site, out * 6.4 + Vector3.UP * 2, .57, .41, coil)
		kit._ring(site, Vector3(0, 14.6, 0), 2.45, .26, m.iron)
		if not restored: kit._brazier(site, Vector3(0, 14.45, 0), m.fire)

static func _beacon(kit: RefCounted, restored: bool) -> void:
	var m: Dictionary = kit.mats
	var tower: Node3D = kit._site("Gezeitenturm", 5.2, 47, 96, .65)
	if tower != null:
		kit._cyl(tower, Vector3.UP, 4.2, 4.5, m.stone, .77, 1.0, 18)
		for k in range(4):
			kit._cyl(tower, Vector3.UP * (5.0 + 3.5 * k), 3.15 - .39 * k, 3.5, m.marble if k % 2 == 0 else m.iron, .86, 1.0, 18)
		kit._cyl(tower, Vector3.UP * 17.45, 3, .45, m.metal)
		_radial(kit, tower, m.iron, 20, 2.86, 18.09, Vector3(.07, .96, .07))
		kit._ring(tower, Vector3.UP * 18.55, 2.86, .055, m.iron)
		_radial(kit, tower, m.gold, 10, 2.43, 16.97, Vector3(.12, 1.06, .12), .69)
		for level in [5.0, 12.0]:
			var radius: float = 2.95 if level == 5.0 else 2.21
			_radial(kit, tower, m.iron, 6, radius, level, Vector3(.52, 1.03, .17), -.1)
			_radial(kit, tower, m.accent if restored else m.dark, 6, radius + .09, level, Vector3(.34, .78, .04), -.1)
		for j in range(8):
			var a := j * TAU / 8
			kit._cyl(tower, Vector3(2 * cos(a), 19, 2 * sin(a)), .12, 3, m.iron)
		kit._cyl(tower, Vector3.UP * 21.3, 2.7, 1.8, m.gold, .05)
		kit._cyl(tower, Vector3.UP * 22.63, .115, 1.35, m.iron, .22)
		if restored:
			var lens: Node3D = kit._float(tower, Vector3.UP * 19)
			kit._ball(lens, Vector3.ZERO, Vector3(2.4, 2.6, 2.4), m.accent)
			kit._ring(lens, Vector3.ZERO, 1.42, .17, m.gold, Vector3(PI / 2, 0, 0))
			kit._spin(lens, Vector3.UP, .8)
	for k in range(2):
		var reef: Node3D = kit._site("Korallengarten " + str(k + 1), 4, 64, 164, 3.2 + k * 1.4)
		if reef != null: kit._crystals(reef, Vector3.ZERO, 3.7, kit._glass(Color("#36bba9")), 9, 271 + k)

static func _orrery(kit: RefCounted, restored: bool) -> void:
	var m: Dictionary = kit.mats
	var site: Node3D = kit._site("Große Sonnenuhr", 10, 52, 126, 4.7)
	if site == null: return
	kit._cyl(site, Vector3.ZERO, 9, 2.6, m.pale, .94, 1.0, 32)
	kit._ring(site, Vector3.UP * 1.35, 7.55, .11, m.gold)
	_radial(kit, site, m.gold, 60, 6.29, 1.315, Vector3(.067, .055, .38))
	_radial(kit, site, m.gold, 12, 6.0, 1.315, Vector3(.19, .065, .91))
	_radial(kit, site, m.gold, 12, 7.55, 3.62, Vector3(.63, .18, .63))
	for j in range(12):
		var a := j * TAU / 12
		var p := Vector3(sin(a), 0, cos(a)) * 7.55
		kit._cyl(site, p + Vector3.UP * 2.6, .37, 4.2 if j % 3 == 0 else 2.8, m.stone, .56, 1.0, 6)
	var axis: Node3D = kit._float(site, Vector3.UP * 7.6)
	for j in range(3):
		var orbit: Node3D = kit._float(axis, Vector3.ZERO)
		var radius := 3.4 + j * .88
		# Both ring and planet share an inclined plane. The local spin moves
		# the planet along that ring without tilting the ring itself.
		orbit.rotation.x = .35 + .5 * j
		kit._ring(orbit, Vector3.ZERO, radius, .12, m.gold if j != 1 else m.iron)
		var a := j * TAU / 3 + .24
		var moon := Vector3(cos(a), 0, sin(a)) * radius
		var face: Material = kit._glow(Color(["#fcb876", "#5a9ee3", "#fe7354"][j]), .54) if restored else m.stone
		kit._ball(orbit, moon, Vector3.ONE * (.65 + j * .24), face)
		if restored: kit._spin(orbit, Vector3.UP, [.19, -.13, .08][j])
	if restored: kit._ball(axis, Vector3.ZERO, Vector3.ONE * 2.1, m.accent)

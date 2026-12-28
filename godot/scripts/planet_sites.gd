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

## Radio array built in the ice. Only the old receiving dishes survive when
## the expedition's data was never recovered.
static func _array(kit: RefCounted, restored: bool) -> void:
	var m: Dictionary = kit.mats
	for k in range(3):
		var station: Node3D = kit._site("Polarfunk " + str(k + 1), 6, 48, 150, .4 + k * 1.8)
		if station == null: continue
		kit._cyl(station, Vector3(0, .55, 0), 4, 2.4, m.metal, .8)
		kit._ring(station, Vector3(0, 1.74, 0), 3.2, .10, m.accent)
		for side in [-1, 1]:
			var foot := Vector3(float(side) * 2.5, 1.4, 0)
			kit._limb(station, foot, Vector3(0, 6, 0), .43, .23, m.iron)
		var dish: Node3D = kit._float(station, Vector3(0, 6, 0))
		var tilt := Node3D.new()
		dish.add_child(tilt)
		tilt.rotation.x = -.87 if restored else 1.95
		kit._ball(tilt, Vector3.ZERO, Vector3(9, 1.45, 9), m.marble, true, 16, Vector3(PI, 0, 0))
		kit._ring(tilt, Vector3.ZERO, 4.5, .11, m.iron)
		for j in range(3):
			var a := j * TAU / 3
			kit._limb(tilt, Vector3(sin(a), 0, cos(a)) * 4.4, Vector3(0, 3.3, 0), .085, .06, m.metal)
		kit._ball(tilt, Vector3(0, 3.3, 0), Vector3.ONE * .54, m.accent if restored else m.iron)
		if restored: kit._spin(dish, Vector3.UP, .085 + .025 * k)

static func _foundry(kit: RefCounted, restored: bool) -> void:
	var m: Dictionary = kit.mats
	for k in range(2):
		var site: Node3D = kit._site("Schmelzwerk " + str(k + 1), 8, 50, 124, 1.3 + k * PI)
		if site == null: continue
		var coil: Material = kit._glow(Color("#5fe5ee"), 1.4) if restored else m.fire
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
		for j in range(8):
			var a := j * TAU / 8
			kit._cyl(tower, Vector3(2 * cos(a), 19, 2 * sin(a)), .12, 3, m.iron)
		kit._cyl(tower, Vector3.UP * 21.3, 2.7, 1.8, m.gold, .05)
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
	for j in range(12):
		var a := j * TAU / 12
		var p := Vector3(sin(a), 0, cos(a)) * 7.55
		kit._cyl(site, p + Vector3.UP * 2.6, .37, 4.2 if j % 3 == 0 else 2.8, m.stone, .56, 1.0, 6)
	var axis: Node3D = kit._float(site, Vector3.UP * 7.6)
	for j in range(3):
		var orbit: Node3D = kit._float(axis, Vector3.ZERO)
		var radius := 3.4 + j * .88
		kit._ring(orbit, Vector3.ZERO, radius, .12, m.gold if j != 1 else m.iron, Vector3(.35 + .5 * j, 0, 0))
		kit._ball(orbit, Vector3(radius, 0, 0), Vector3.ONE * (.65 + j * .24), m.accent if restored else m.stone)
		if restored: kit._spin(orbit, Vector3.UP, [.19, -.13, .08][j])
	if restored: kit._ball(axis, Vector3.ZERO, Vector3.ONE * 2.1, m.accent)

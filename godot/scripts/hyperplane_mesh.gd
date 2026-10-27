extends RefCounted
## Procedural hyperplanes (VTOL jets) built with the hover-car loft: a fuselage of superellipse
## sections with a glass canopy, wings and fins as thin diamond-section slabs with chamfered edges,
## engine nacelles with glowing cores and plumes, landing gear and navigation lights (port red,
## starboard green, white strobe at the tail). +Z forward, y = 0 at the gear pads.

const CarMesh = preload("res://scripts/hover_car_mesh.gd")
const FLAT := -1

const DESIGNS := {
	"stratos-delta": {
		"hulls": [{"x": 0.0, "span": [0.0, 1.0],
			"width": [[0, .42], [.2, .6], [.55, .72], [.8, .5], [.95, .22], [1, .06]],
			"top": [[0, 1.35], [.3, 1.55], [.6, 1.6], [.85, 1.38], [1, 1.12]],
			"bottom": [[0, .9], [.5, .78], [.9, .95], [1, 1.08]],
			"belt": [[0, 1.12], [1, 1.1]],
			"power": [[0, 2.6], [1, 2.2]]}],
		"canopy": {"hull": 0, "from": .64, "to": .9, "width": .44, "height": .34, "power": 2.0},
		# Wing planform: root x, root chord (rear z, front z), tip x, tip chord, height, dihedral.
		"wings": [[.55, -4.2, 1.2, 3.7, -4.0, -3.0, .98, -.04]],
		"fins": [[.42, -4.7, -2.8, 1.7, -4.8, -4.15, .35]],
		"engines": [[.36, 1.08, .32]],
		"tone": "nose", "stripes": .06, "seams": [-3.0, 1.0, 3.2, 99.0], "seam_u": .55},
	"aether-arrow": {
		"hulls": [{"x": 0.0, "span": [0.0, 1.0],
			"width": [[0, .5], [.25, .66], [.6, .7], [.85, .45], [1, .05]],
			"top": [[0, 1.4], [.35, 1.62], [.65, 1.6], [.88, 1.36], [1, 1.1]],
			"bottom": [[0, .92], [.5, .8], [.9, .98], [1, 1.08]],
			"belt": [[0, 1.15], [1, 1.1]],
			"power": [[0, 2.4], [1, 2.1]]}],
		"canopy": {"hull": 0, "from": .66, "to": .92, "width": .42, "height": .36, "power": 2.0},
		"wings": [[.6, -2.6, .6, 4.1, -.5, .5, 1.0, .06], [.4, 2.6, 3.4, 1.5, 2.95, 3.3, 1.2, .0]],
		"fins": [[0.0, -5.1, -3.2, 1.9, -5.3, -4.6, 0.0]],
		"engines": [[0.0, 1.15, .45]],
		"tone": "none", "stripes": .0, "seams": [-3.4, .8, 3.6, 99.0], "seam_u": .6},
	# Flying wing: a short pod blended into a broad swept delta, no tail.
	"manta-wing": {
		"hulls": [{"x": 0.0, "span": [0.0, 1.0],
			"width": [[0, .5], [.3, .72], [.6, .7], [.9, .4], [1, .1]],
			"top": [[0, 1.3], [.4, 1.5], [.7, 1.5], [1, 1.1]],
			"bottom": [[0, .95], [.5, .85], [1, 1.05]],
			"belt": [[0, 1.12], [1, 1.1]],
			"power": [[0, 2.4], [1, 2.2]]}],
		"canopy": {"hull": 0, "from": .6, "to": .86, "width": .4, "height": .3, "power": 2.0},
		"wings": [[.6, -3.6, 2.4, 6.2, -3.5, -2.3, 1.05, .05]],
		"fins": [],
		"engines": [[.95, 1.08, .3]],
		"tone": "none", "stripes": .05, "seams": [-2.6, .8, 2.8, 99.0], "seam_u": .5},
	# Heavy VTOL lifter: a deep fuselage, a high straight wing, T-tail and pusher engines.
	"atlas-lifter": {
		"hulls": [{"x": 0.0, "span": [0.0, 1.0],
			"width": [[0, .8], [.15, 1.35], [.5, 1.45], [.85, 1.25], [1, .65]],
			"top": [[0, 2.2], [.2, 2.75], [.6, 2.85], [.85, 2.55], [1, 1.8]],
			"bottom": [[0, 1.25], [.3, .75], [.8, .8], [1, 1.2]],
			"belt": [[0, 1.8], [1, 1.7]],
			"power": [[0, 3.2], [1, 2.6]]}],
		"canopy": {"hull": 0, "from": .82, "to": .96, "width": .9, "height": .34, "power": 2.4},
		"wings": [[1.3, -1.3, 1.5, 7.2, -.7, .7, 2.65, -.02], [.4, -6.4, -5.0, 3.0, -6.4, -5.6, 2.3, 0.0]],
		"fins": [[0.0, -6.6, -4.6, 2.4, -6.8, -6.0, 0.0]],
		"engines": [[1.6, 2.1, .55]],
		"tone": "lower", "stripes": .0, "seams": [-4.5, 1.0, 4.8, 99.0], "seam_u": 1.0},
	# Gunship: a stubby armoured body, stub wings and canted twin fins.
	"hornet-gunship": {
		"hulls": [{"x": 0.0, "span": [0.0, 1.0],
			"width": [[0, .4], [.2, .7], [.6, .85], [.85, .7], [1, .35]],
			"top": [[0, 1.5], [.3, 1.9], [.7, 2.0], [.9, 1.75], [1, 1.3]],
			"bottom": [[0, 1.1], [.5, .8], [1, 1.0]],
			"belt": [[0, 1.3], [1, 1.35]],
			"power": [[0, 2.8], [1, 2.4]]}],
		"canopy": {"hull": 0, "from": .7, "to": .95, "width": .6, "height": .38, "power": 2.0},
		"wings": [[.8, -.6, .9, 3.1, -.4, .45, 1.25, -.08]],
		"fins": [[.5, -4.2, -2.8, 1.4, -4.4, -3.8, .45]],
		"engines": [[.7, 1.32, .4]],
		"tone": "nose", "stripes": .07, "seams": [-2.8, .6, 3.0, 99.0], "seam_u": .7},
	# Needle racer with canards and a single fin.
	"comet-racer": {
		"hulls": [{"x": 0.0, "span": [0.0, 1.0],
			"width": [[0, .35], [.3, .5], [.6, .5], [.85, .3], [1, .03]],
			"top": [[0, 1.35], [.4, 1.55], [.7, 1.5], [1, 1.1]],
			"bottom": [[0, .95], [.5, .88], [1, 1.06]],
			"belt": [[0, 1.12], [1, 1.1]],
			"power": [[0, 2.2], [1, 2.0]]}],
		"canopy": {"hull": 0, "from": .62, "to": .82, "width": .36, "height": .3, "power": 2.0},
		"wings": [[.5, -4.8, -1.0, 3.4, -5.2, -4.0, 1.0, .0], [.4, 2.8, 3.8, 1.6, 3.0, 3.5, 1.15, .0]],
		"fins": [[0.0, -5.5, -3.8, 1.6, -5.7, -5.0, 0.0]],
		"engines": [[.45, 1.1, .3]],
		"tone": "none", "stripes": .06, "seams": [-3.8, .9, 4.0, 99.0], "seam_u": .45},
}

## Thin lifting surface on both sides: diamond section with chamfered leading and trailing edges.
static func _wing(st: SurfaceTool, row: Array, mirror: bool, color: Color) -> void:
	var root_x := float(row[0])
	var tip_x := float(row[3])
	var height := float(row[6])
	var dihedral := float(row[7])
	for side in ([1.0, -1.0] if mirror else [1.0]):
		var rise := (tip_x - root_x) * dihedral
		var rr := Vector3(side * root_x, height, float(row[1]))
		var rf := Vector3(side * root_x, height, float(row[2]))
		var tr := Vector3(side * tip_x, height + rise, float(row[4]))
		var tf := Vector3(side * tip_x, height + rise, float(row[5]))
		var root_chord := absf(float(row[2]) - float(row[1]))
		var tip_chord := absf(float(row[5]) - float(row[4]))
		var root_thick := root_chord * .045
		var tip_thick := tip_chord * .045
		# Ridge at 40 % chord gives the diamond section; edges stay knife-thin.
		var rm := rr.lerp(rf, .6)
		var tm := tr.lerp(tf, .6)
		var top_r := rm + Vector3.UP * root_thick
		var bottom_r := rm - Vector3.UP * root_thick
		var top_t := tm + Vector3.UP * tip_thick
		var bottom_t := tm - Vector3.UP * tip_thick
		var out_x := Vector3(side, 0, 0)
		CarMesh._quad(st, rf, tf, top_t, top_r, Vector3.UP + Vector3.FORWARD * -.3, color)
		CarMesh._quad(st, top_r, top_t, tr, rr, Vector3.UP + Vector3.BACK * -.3, color)
		CarMesh._quad(st, rf, bottom_r, bottom_t, tf, Vector3.DOWN, color)
		CarMesh._quad(st, bottom_r, rr, tr, bottom_t, Vector3.DOWN, color)
		# Tip cap.
		CarMesh._quad(st, tf, tr, bottom_t, top_t, out_x, color)
		CarMesh._quad(st, tr, tf, top_t, bottom_t, out_x, color)

## Canted fin: a wing rotated about the fuselage axis by its cant angle.
static func _fin(st: SurfaceTool, row: Array, color: Color) -> void:
	var cant := float(row[6])
	for side in ([1.0, -1.0] if float(row[0]) > .01 else [1.0]):
		var axis := Vector3(0, 0, 1)
		var lean := Basis(axis, -side * cant)
		var base := Vector3(side * float(row[0]), 1.5, 0)
		var height := float(row[3])
		var rr := base + Vector3(0, 0, float(row[1]))
		var rf := base + Vector3(0, 0, float(row[2]))
		var tr := base + lean * Vector3(0, height, 0) + Vector3(0, 0, float(row[4]))
		var tf := base + lean * Vector3(0, height, 0) + Vector3(0, 0, float(row[5]))
		var thick := .05
		var side_out := lean * Vector3(1, 0, 0)
		var mid_r := rr.lerp(rf, .6)
		var mid_t := tr.lerp(tf, .6)
		for s in [1.0, -1.0]:
			var off: Vector3 = side_out * thick * s
			CarMesh._quad(st, rf, tf, mid_t + off, mid_r + off, side_out * s, color)
			CarMesh._quad(st, mid_r + off, mid_t + off, tr, rr, side_out * s, color)
		CarMesh._quad(st, tf, tr, mid_t - side_out * thick, mid_t + side_out * thick, lean * Vector3.UP, color)

static func build(id: String, data: Dictionary, quality: int, motion: bool) -> Dictionary:
	var design: Dictionary = DESIGNS.get(id, DESIGNS["stratos-delta"])
	var length := float(data.get("length", 9.6))
	var hulls: Array = design.hulls
	var stations: int = [32, 48, 64][clampi(quality, 0, 2)]
	var ring: int = [20, 32, 40][clampi(quality, 0, 2)]
	var materials: Dictionary = CarMesh._materials(data, design, motion)
	var glow := Color(str(data.get("glow", "#4ff3ff")))
	var root := Node3D.new()
	root.name = id
	var body := ArrayMesh.new()
	for hull in hulls: CarMesh._loft(body, design, hull, length, stations, ring, materials.paint)
	CarMesh._instance(root, body)
	var glass := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	CarMesh._canopy(glass, hulls[0], design.canopy, length, maxi(12, stations / 2), maxi(12, ring / 2))
	glass.generate_normals()
	CarMesh._instance(root, glass.commit(), materials.glass, false)
	# Wings and fins in paint (vertex colour white = accent tone on the paint shader's R channel).
	var surfaces := SurfaceTool.new()
	surfaces.begin(Mesh.PRIMITIVE_TRIANGLES)
	surfaces.set_smooth_group(FLAT)
	for row in design.wings: _wing(surfaces, row, true, Color(.0, .0, .9))
	for row in design.fins: _fin(surfaces, row, Color(1.0, .0, .9))
	surfaces.generate_normals()
	var wing_mesh := surfaces.commit()
	CarMesh._instance(root, wing_mesh, materials.paint)
	var trim := SurfaceTool.new()
	trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lights := SurfaceTool.new()
	lights.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rear := -length * .5
	var plumes: Array = []
	for spec in design.engines:
		for side in ([1.0, -1.0] if float(spec[0]) > .01 else [1.0]):
			var r := float(spec[2])
			var origin := Vector3(float(spec[0]) * side, float(spec[1]), rear - .1)
			CarMesh._lathe(trim, [Vector2(r * .8, .02), Vector2(r, -.08), Vector2(r * 1.06, .6), Vector2(r * .9, 1.4)], 28, origin, false, Color.WHITE, 4)
			CarMesh._lathe(trim, [Vector2(r * .62, -.05), Vector2(r * .8, .02)], 28, origin, false, Color.WHITE, FLAT, Vector2(0, -1))
			CarMesh._lathe(lights, [Vector2(r * .62, -.045), Vector2(r * .3, -.14), Vector2(0.0, -.2)], 24, origin, false, Color(glow, .75), FLAT, Vector2(.4, -1))
			var cone := CylinderMesh.new()
			cone.top_radius = r * .58
			cone.bottom_radius = 0.0
			cone.height = 1.0
			cone.radial_segments = 16
			cone.rings = 1
			cone.cap_top = false
			cone.cap_bottom = false
			var plume := CarMesh._instance(root, cone, materials.plume, false)
			plume.rotation.x = PI / 2
			plume.position = origin + Vector3(0, 0, -.6)
			plume.set_meta("nozzle", plume.position.z + .5)
			plumes.append(plume)
	# Landing gear: nose strut and two main struts with pads.
	for at in [Vector3(0, 0, length * .3), Vector3(1.1, 0, -length * .12), Vector3(-1.1, 0, -length * .12)]:
		CarMesh._cuboid(trim, at + Vector3(0, .5, 0), Vector3(.1, 1.0, .14), Color.WHITE)
		CarMesh._lathe(trim, [Vector2(0.0, .1), Vector2(.22, .1), Vector2(.24, .04), Vector2(.18, 0.0), Vector2(0.0, 0.0)], 16, at, true, Color.WHITE, 5)
	# Navigation lights: port red, starboard green, tail strobe white; leading-edge glow strips.
	for row in design.wings:
		var tip_x := float(row[3])
		var rise := (tip_x - float(row[0])) * float(row[7])
		var tip_front := float(row[5])
		for side in [1.0, -1.0]:
			var nav := Color("#ff2d4a") if side > 0 else Color("#3dff8a")
			CarMesh._cuboid(lights, Vector3(side * (tip_x + .03), float(row[6]) + rise, tip_front - .15), Vector3(.06, .05, .22), Color(nav, .25))
			var a := Vector3(side * float(row[0]), float(row[6]) + .01, float(row[2]) - .02)
			var b := Vector3(side * tip_x, float(row[6]) + rise + .01, tip_front - .02)
			var steps := 10
			for k in range(steps):
				var p := a.lerp(b, (k + .5) / steps)
				CarMesh._cuboid(lights, p, Vector3(a.distance_to(b) / steps * .9, .018, .03), Color(glow, 0.0), Basis(Vector3.UP, atan2(b.z - a.z, b.x - a.x) * -1.0))
	var tail := CarMesh.point(hulls[0], length, 0.0, 0.0)
	CarMesh._cuboid(lights, tail + Vector3(0, .05, -.05), Vector3(.12, .05, .08), Color(Color.WHITE, 1.0))
	trim.generate_normals()
	CarMesh._instance(root, trim.commit(), materials.trim)
	lights.generate_normals()
	CarMesh._instance(root, lights.commit(), materials.lights, false)
	var span := 0.0
	for row in design.wings: span = maxf(span, float(row[3]) * 2.0)
	return {"root": root, "paint": materials.paint, "lights": materials.lights, "plumes": plumes, "length": length, "span": span}

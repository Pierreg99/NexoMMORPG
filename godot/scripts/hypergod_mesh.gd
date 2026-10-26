extends RefCounted
## Procedural Hypergod: an armored titan about 9 m tall that floats above the arena. A sculpted
## cuirass (pectorals, abdominal plates, a sigil with the core gem), layered pauldrons with gold trim,
## a gorget and a sculpted helm-mask (brow, nose ridge, cheekbones, glowing eye slits) under a crown
## of spires with temple fins; muscular arms in vambraces ending in five-fingered hands; a pleated
## robe that dissolves into light at the hem, a flowing cape, and an ornate sun halo behind the head.
## Armor, skin, robe and glow colours come from the god's entry in dungeons.json. `animate` floats
## the body, raises the arms with `charge`, pulses the core, turns the halos and orbits the shards.

const FxShader = preload("res://shaders/power_fx.gdshader")
const ClothShader = preload("res://shaders/god_cloth.gdshader")
const TEX := "res://Assets/Textures/"

## Static triangle mesh; normals and tangents from SurfaceTool.
class Mesher:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	func add(p: Vector3, uv: Vector2) -> int:
		verts.append(p)
		uvs.append(uv)
		return verts.size() - 1

	func tri(a: int, b: int, c: int) -> void:
		indices.append(a)
		indices.append(b)
		indices.append(c)

	func stitch(a: PackedInt32Array, b: PackedInt32Array) -> void:
		for j in range(a.size() - 1):
			tri(a[j], a[j + 1], b[j])
			tri(a[j + 1], b[j + 1], b[j])

	func cap(ring: PackedInt32Array, center: Vector3, at_start: bool) -> void:
		var middle := add(center, Vector2(.5, .5))
		for j in range(ring.size() - 1):
			if at_start: tri(middle, ring[j + 1], ring[j])
			else: tri(middle, ring[j], ring[j + 1])

	func commit() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = indices
		var tool := SurfaceTool.new()
		tool.create_from_arrays(arrays)
		tool.generate_normals()
		tool.generate_tangents()
		return tool.commit()

## Vertical loft from the lowest to the highest height; `shape.call(y, theta)` returns the point.
## Theta 0 faces +Z (the front), increasing toward -X.
static func _vloft(m: Mesher, heights: Array, shape: Callable, sides: int, u_scale: float, v_scale: float) -> Array:
	var rings: Array = []
	for i in range(heights.size()):
		var y: float = heights[i]
		var ring := PackedInt32Array()
		for j in range(sides + 1):
			var a := float(j) / sides * TAU
			ring.append(m.add(shape.call(y, a), Vector2(float(j) / sides * u_scale, y * v_scale)))
		rings.append(ring)
	for i in range(rings.size() - 1): m.stitch(rings[i], rings[i + 1])
	return rings

## Tube through `points` with half extents `sizes`, using parallel-transported frames.
static func _tube(m: Mesher, points: Array, sizes: Array, sides: int, ref: Vector3) -> Array:
	var rings: Array = []
	var right := Vector3.ZERO
	var v := 0.0
	for i in range(points.size()):
		var p: Vector3 = points[i]
		var tangent: Vector3 = ((points[mini(i + 1, points.size() - 1)] as Vector3) - (points[maxi(i - 1, 0)] as Vector3)).normalized()
		if i == 0:
			right = ref.cross(tangent)
			if right.length() < .01: right = Vector3.RIGHT.cross(tangent)
		right = (right - tangent * right.dot(tangent)).normalized()
		var up := tangent.cross(right)
		var size: Vector2 = sizes[i]
		if i > 0: v += (p - (points[i - 1] as Vector3)).length()
		var ring := PackedInt32Array()
		for j in range(sides + 1):
			var a := float(j) / sides * TAU
			ring.append(m.add(p + right * sin(a) * size.x + up * cos(a) * size.y, Vector2(float(j) / sides * 2.0, v * 2.0)))
		rings.append(ring)
	for i in range(rings.size() - 1): m.stitch(rings[i], rings[i + 1])
	return rings

static func _spike(m: Mesher, a: Vector3, b: Vector3, c: Vector3, radius: float, sides: int = 6, flat: Vector2 = Vector2.ONE) -> void:
	var points: Array = []
	var sizes: Array = []
	for k in range(6):
		var f := k / 5.0
		points.append(a.lerp(b, f).lerp(b.lerp(c, f), f))
		sizes.append(Vector2(flat.x, flat.y) * radius * pow(1.0 - f, .8))
	_tube(m, points, sizes, sides, Vector3.UP)

static func _gauss(x: float, width: float) -> float:
	return exp(-x * x / (width * width))

static func _lerp_table(table: Array, y: float, column: int) -> float:
	if y <= float(table[0][0]): return float(table[0][column])
	for i in range(table.size() - 1):
		var y0 := float(table[i][0])
		var y1 := float(table[i + 1][0])
		if y <= y1: return lerpf(float(table[i][column]), float(table[i + 1][column]), smoothstep(0.0, 1.0, (y - y0) / (y1 - y0)))
	return float(table[-1][column])

static func _steps(from: float, to: float, step: float) -> Array:
	var out: Array = []
	var y := from
	while y < to - .0001:
		out.append(y)
		y += step
	out.append(to)
	return out

# ---------------------------------------------------------------- materials

static func _tex(name: String) -> Texture2D:
	return load(TEX + name) if ResourceLoader.exists(TEX + name) else null

static func _engraved(color: Color, trim: Color, glow: Color, roughness_bias: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/god_armor.gdshader")
	material.set_shader_parameter("metal_color", color)
	material.set_shader_parameter("inlay_color", trim)
	material.set_shader_parameter("glow_color", glow)
	material.set_shader_parameter("roughness", clampf(.28 + roughness_bias, .08, .9))
	material.set_shader_parameter("engraving", 1.0)
	material.set_shader_parameter("glow", .35)
	material.set_shader_parameter("uv_scale", Vector2(.8, .8))
	material.set_shader_parameter("plate_normal", _tex("metal_plate-nor_gl.jpg"))
	material.set_shader_parameter("plate_rough", _tex("metal_plate-rough.jpg"))
	return material

static func _armor(color: Color, roughness_bias: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = .88
	material.roughness = clampf(.42 + roughness_bias, .1, 1.0)
	material.roughness_texture = _tex("metal_plate-rough.jpg")
	material.normal_enabled = true
	material.normal_texture = _tex("metal_plate-nor_gl.jpg")
	material.normal_scale = .45
	material.uv1_scale = Vector3(.4, .4, 1)
	material.rim_enabled = true
	material.rim = .2
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return material

static func _gold(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 1.0
	material.roughness = .24
	material.normal_enabled = true
	material.normal_texture = _tex("alloy-normal.png")
	material.normal_scale = .35
	return material

static func _skin(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color.darkened(.28)
	material.roughness = .58
	material.rim_enabled = true
	material.rim = .18
	material.rim_tint = .5
	material.normal_enabled = true
	material.normal_texture = _tex("brown_leather-nor_gl.jpg")
	material.normal_scale = .25
	return material

static func _emissive(color: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	material.roughness = .3
	return material

static func _energy(color: Color, bands: float, speed: float, fade: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = FxShader
	material.set_shader_parameter("tint", color)
	material.set_shader_parameter("bands", bands)
	material.set_shader_parameter("speed", speed)
	material.set_shader_parameter("fade", fade)
	return material

static func _cloth(color: Color, trim: Color, sway: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = ClothShader
	material.set_shader_parameter("cloth_color", color)
	material.set_shader_parameter("lining_color", color.darkened(.55))
	material.set_shader_parameter("trim_color", trim)
	material.set_shader_parameter("weave", _tex("denim_fabric-nor_gl.jpg"))
	material.set_shader_parameter("sway", sway)
	return material

static func _instance(parent: Node3D, mesh: Mesh, material: Material, at: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	if material is ShaderMaterial and (material as ShaderMaterial).shader == FxShader: node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

# ---------------------------------------------------------------- the figure

const TORSO := [[4.05, .8, .6], [4.6, .84, .6], [5.1, .98, .64], [5.6, 1.15, .7], [6.05, 1.28, .64], [6.4, 1.0, .5], [6.62, .42, .34]]
const HELM := [[6.9, .2, .24], [7.08, .29, .35], [7.32, .33, .39], [7.55, .35, .41], [7.76, .33, .38], [7.92, .26, .3], [8.02, .14, .16], [8.07, .02, .02]]

static func _robe(m: Mesher) -> void:
	var heights := _steps(0.0, 4.15, .1)
	var rings := _vloft(m, heights, func(y: float, a: float) -> Vector3:
		var k := 1.0 - y / 4.15
		var r := lerpf(.82, 1.95, pow(k, 1.5))
		var fold := .075 * pow(k, .8)
		r *= 1.0 + fold * sin(9.0 * a + y * .7) + fold * .45 * sin(17.0 * a + 1.3)
		var hem := (.14 * sin(5.0 * a + .4) + .1) * pow(k, 6.0)
		return Vector3(-sin(a) * r, y + hem, cos(a) * r * .9), 40, 4.0, 1.0)
	# The robe's UV.y runs from the waist (0) to the hem (1) for the cloth shader.
	for ring in rings:
		for index in ring: m.uvs[index].y = 1.0 - m.verts[index].y / 4.15

static func _torso(m: Mesher) -> void:
	var rings := _vloft(m, _steps(4.05, 6.62, .07), func(y: float, a: float) -> Vector3:
		var w := _lerp_table(TORSO, y, 1)
		var d := _lerp_table(TORSO, y, 2)
		var x := -sin(a) * w
		var front := maxf(cos(a), 0.0)
		var z := cos(a) * d
		# Pectorals, abdominal plates, the sternum groove and a spine channel at the back.
		var pec := .085 * _gauss(absf(x) - .42, .2) * _gauss(y - 5.72, .28)
		var abs_rows := .03 * _gauss(absf(x) - .17, .1) * maxf(0.0, sin((y - 4.3) * 13.0)) * _gauss(y - 4.75, .45)
		var groove := -.03 * _gauss(x, .06) * _gauss(y - 5.4, .7)
		z += (pec + abs_rows + groove) * pow(front, .6)
		z -= .03 * _gauss(x, .08) * maxf(-cos(a), 0.0)
		return Vector3(x, y, z), 36, 4.0, 1.2)
	m.cap(rings[-1], Vector3(0, 6.64, 0), false)
	m.cap(rings[0], Vector3(0, 4.04, 0), true)

static func _helm(m: Mesher) -> void:
	var rings := _vloft(m, _steps(6.9, 8.07, .018), func(y: float, a: float) -> Vector3:
		var w := _lerp_table(HELM, y, 1)
		var d := _lerp_table(HELM, y, 2)
		var x := -sin(a) * w
		var front := maxf(cos(a), 0.0)
		var z := cos(a) * d
		# A sculpted face plate: brow ridge, eye sockets, nose ridge, cheekbones, mouth line and chin.
		var face := .07 * _gauss(absf(x), .04) * smoothstep(7.18, 7.3, y) * (1.0 - smoothstep(7.5, 7.58, y))
		face += .055 * _gauss(y - 7.56, .035) * smoothstep(.34, .2, absf(x))
		face -= .075 * _gauss(absf(x) - .13, .065) * _gauss(y - 7.46, .055)
		face += .04 * _gauss(absf(x) - .22, .07) * _gauss(y - 7.3, .07)
		face += .025 * _gauss(absf(x), .075) * _gauss(y - 7.2, .018)
		face -= .03 * _gauss(absf(x), .1) * _gauss(y - 7.165, .012)
		face += .03 * _gauss(absf(x), .07) * _gauss(y - 7.13, .02)
		face += .035 * _gauss(absf(x), .09) * _gauss(y - 6.98, .05)
		z += face * pow(front, 2.0)
		return Vector3(x, y, z), 56, 2.0, 2.0)
	m.cap(rings[0], Vector3(0, 6.9, 0), true)

static func _arm(s: float, skin: Material, armor: Material, gold: Material) -> Dictionary:
	var shoulder := Node3D.new()
	var upper := Mesher.new()
	var points: Array = []
	var sizes: Array = []
	for k in range(9):
		var f := k / 8.0
		points.append(Vector3(0, -1.25 * f, 0))
		var r := lerpf(.3, .21, f) * (1.0 + .18 * _gauss(f - .3, .2))
		sizes.append(Vector2(r, r * .92))
	_tube(upper, points, sizes, 18, Vector3.FORWARD)
	_instance(shoulder, upper.commit(), skin)
	var elbow := Node3D.new()
	elbow.position = Vector3(0, -1.25, 0)
	shoulder.add_child(elbow)
	var joint := SphereMesh.new()
	joint.radius = .22
	joint.height = .44
	_instance(elbow, joint, skin)
	# Forearm in a flared vambrace.
	var fore := Mesher.new()
	points = []
	sizes = []
	for k in range(8):
		var f := k / 7.0
		points.append(Vector3(0, -1.12 * f, 0))
		var r := lerpf(.23, .2, f) + .05 * smoothstep(.75, 1.0, f)
		sizes.append(Vector2(r, r * .9))
	_tube(fore, points, sizes, 18, Vector3.FORWARD)
	_instance(elbow, fore.commit(), armor)
	var cuff := TorusMesh.new()
	cuff.inner_radius = .2
	cuff.outer_radius = .28
	_instance(elbow, cuff, gold, Vector3(0, -1.08, 0))
	var wrist := Node3D.new()
	wrist.position = Vector3(0, -1.14, 0)
	elbow.add_child(wrist)
	_instance(wrist, _hand(s), skin).scale = Vector3.ONE * 1.55
	return {"shoulder": shoulder, "elbow": elbow, "wrist": wrist}

## A large open hand pointing down -Y: palm, four curled fingers and a thumb.
static func _hand(s: float) -> ArrayMesh:
	var m := Mesher.new()
	var palm: Array = []
	var sizes: Array = []
	for k in range(5):
		var f := k / 4.0
		palm.append(Vector3(0, -.36 * f, .02 * f))
		sizes.append(Vector2(lerpf(.13, .17, f), lerpf(.08, .06, f)))
	_tube(m, palm, sizes, 12, Vector3.FORWARD)
	for finger in range(4):
		var x := lerpf(-.12, .12, finger / 3.0) * s
		var length := [.3, .34, .32, .25][finger] as float
		var base := Vector3(x, -.36, .02)
		var points: Array = [base]
		var direction := Vector3(x * .25, -1, .0).normalized()
		var at := base
		for joint in range(3):
			direction = direction.rotated(Vector3.RIGHT, -.32)
			at += direction * length / 3.0
			points.append(at)
		var radii: Array = [Vector2(.04, .036), Vector2(.036, .032), Vector2(.031, .028), Vector2(.022, .02)]
		_tube(m, points, radii, 8, Vector3.FORWARD)
	var thumb: Array = [Vector3(.13 * s, -.1, .04), Vector3(.2 * s, -.2, .1), Vector3(.22 * s, -.3, .16)]
	_tube(m, thumb, [Vector2(.05, .045), Vector2(.04, .036), Vector2(.026, .024)], 8, Vector3.FORWARD)
	return m.commit()

static func _cape() -> ArrayMesh:
	var m := Mesher.new()
	var rows := 16
	var cols := 14
	var grid: Array = []
	for i in range(rows + 1):
		var v := float(i) / rows
		var row := PackedInt32Array()
		for j in range(cols + 1):
			var u := float(j) / cols
			var half := lerpf(1.05, 1.75, pow(v, .8))
			var x := lerpf(-half, half, u)
			var y := lerpf(6.25, .9, v)
			var z := -.5 - .75 * pow(v, 1.3) - .2 * (1.0 - pow(2.0 * u - 1.0, 2.0)) * v
			z += .1 * sin(u * TAU * 3.0 + v * 2.0) * v
			row.append(m.add(Vector3(x, y, z), Vector2(u, v)))
		grid.append(row)
	for i in range(rows):
		for j in range(cols):
			m.tri(grid[i][j], grid[i][j + 1], grid[i + 1][j])
			m.tri(grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j])
	return m.commit()

static func build(spec: Dictionary) -> Dictionary:
	var core_color := Color(str(spec.core))
	var halo_color := Color(str(spec.halo))
	var armor_color := Color(str(spec.get("armor", "#c8a24a")))
	var trim_color := Color(str(spec.get("trim", "#d4a945")))
	var robe_color := Color(str(spec.get("robe", "#1d2a4a")))
	var root := Node3D.new()
	root.name = "Hypergod_" + str(spec.id)
	var body := Node3D.new()
	body.position.y = 2.2
	root.add_child(body)
	var armor := _engraved(armor_color, trim_color, halo_color, float(spec.get("roughness", 0.0)))
	var gold := _gold(trim_color)
	var skin := _skin(Color(str(spec.get("skin", "#d9d2c3"))))
	var core_glow := _emissive(core_color.lerp(halo_color, .5), 1.2)
	var halo_glow := _emissive(halo_color, 2.2)
	var eye_glow := _emissive(halo_color.lightened(.3), 4.0)
	var shell := _energy(halo_color, .7, 5.0, .35)
	# Robe with an embroidered hem, a belt, and light pouring from under it.
	var robe := Mesher.new()
	_robe(robe)
	_instance(body, robe.commit(), _cloth(robe_color, trim_color, .25))
	var belt := TorusMesh.new()
	belt.inner_radius = .78
	belt.outer_radius = .92
	belt.rings = 48
	_instance(body, belt, gold, Vector3(0, 4.12, 0)).scale = Vector3(1, .9, .82)
	var aura_mesh := CylinderMesh.new()
	aura_mesh.top_radius = 1.85
	aura_mesh.bottom_radius = .2
	aura_mesh.height = 2.2
	aura_mesh.cap_top = false
	aura_mesh.cap_bottom = false
	_instance(body, aura_mesh, shell, Vector3(0, -1.0, 0))
	# Cuirass with the chest sigil around the core gem.
	var torso := Mesher.new()
	_torso(torso)
	_instance(body, torso.commit(), armor)
	for k in range(3):
		var lame := TorusMesh.new()
		lame.inner_radius = .8 + k * .015
		lame.outer_radius = .875 + k * .015
		lame.rings = 48
		_instance(body, lame, armor, Vector3(0, 4.3 + k * .2, 0)).scale = Vector3(1, .55, .74)
	var core := Node3D.new()
	core.position = Vector3(0, 5.42, .74)
	body.add_child(core)
	var gem := SphereMesh.new()
	gem.radius = .17
	gem.height = .34
	gem.radial_segments = 8
	gem.rings = 4
	_instance(core, gem, core_glow).scale = Vector3(1, 1.3, .6)
	var setting := TorusMesh.new()
	setting.inner_radius = .19
	setting.outer_radius = .26
	setting.ring_segments = 8
	_instance(core, setting, gold).rotation.x = PI / 2
	for k in range(4):
		var a := k * TAU / 4 + PI / 4
		var ray := _instance(core, BoxMesh.new(), halo_glow, Vector3(cos(a), sin(a), 0) * .42)
		ray.scale = Vector3(.025, .32, .02)
		ray.rotation.z = a - PI / 2
	# Gorget and helm with eye slits, crown spires and temple fins.
	var gorget := CylinderMesh.new()
	gorget.top_radius = .3
	gorget.bottom_radius = .44
	gorget.height = .45
	_instance(body, gorget, gold, Vector3(0, 6.68, 0))
	var head := Node3D.new()
	body.add_child(head)
	var helm := Mesher.new()
	_helm(helm)
	_instance(head, helm.commit(), armor)
	var ornaments := Mesher.new()
	for k in range(7):
		var a := (k - 3) * .42
		var base := Vector3(sin(a) * .26, 7.88, -cos(a) * .12)
		var tall := .55 + (.5 if k == 3 else 0.0) - absf(k - 3) * .08
		_spike(ornaments, base, base + Vector3(sin(a) * .12, tall * .6, -.05), base + Vector3(sin(a) * .26, tall, -.12), .065, 6)
	for s in [-1.0, 1.0]:
		var temple := Vector3(.31 * s, 7.6, -.05)
		_spike(ornaments, temple, temple + Vector3(.2 * s, .25, -.25), temple + Vector3(.28 * s, .65, -.62), .09, 6, Vector2(.35, 1.0))
	_instance(head, ornaments.commit(), gold)
	# Eyes burn deep in the sockets of the mask.
	for s in [-1.0, 1.0]:
		var orb := SphereMesh.new()
		orb.radius = .045
		orb.height = .09
		var eye_node := _instance(head, orb, eye_glow, Vector3(.13 * s, 7.46, .33))
		eye_node.scale = Vector3(1.3, .6, .5)
	# Pauldrons: three overlapping plates per shoulder with gold rims, and a horn fin on top.
	var plates := Mesher.new()
	var rims := Mesher.new()
	for s in [-1.0, 1.0]:
		for layer in range(3):
			var center := Vector3((1.18 + layer * .14) * s, 6.28 - layer * .26, 0)
			var radius := .62 - layer * .06
			var basis := Basis(Vector3.BACK, -(.35 + layer * .18) * s)
			_vloft(plates, _steps(0.0, 1.0, .1), func(f: float, a: float) -> Vector3:
				var polar := lerpf(.05, PI * .55, 1.0 - f)
				return center + basis * Vector3(-sin(a) * radius * sin(polar) * 1.05, radius * .55 * cos(polar), cos(a) * radius * sin(polar) * .95), 24, 2.0, 2.0)
			var edge: Array = []
			var edge_sizes: Array = []
			for j in range(25):
				var a := j / 24.0 * TAU
				var r := radius * sin(PI * .55)
				edge.append(center + basis * Vector3(-sin(a) * r * 1.05, radius * .55 * cos(PI * .55), cos(a) * r * .95))
				edge_sizes.append(Vector2(.035, .035))
			_tube(rims, edge, edge_sizes, 6, Vector3.UP)
		_spike(rims, Vector3(1.22 * s, 6.55, -.05), Vector3(1.4 * s, 6.95, -.2), Vector3(1.36 * s, 7.35, -.45), .1, 6, Vector2(.4, 1.0))
	_instance(body, plates.commit(), armor)
	_instance(body, rims.commit(), gold)
	# Arms, posed out from the body; the shoulders are the animated joints.
	var arms: Array = []
	for s in [-1.0, 1.0]:
		var arm := _arm(s, skin, armor, gold)
		var shoulder: Node3D = arm.shoulder
		shoulder.position = Vector3(1.2 * s, 6.05, 0)
		body.add_child(shoulder)
		arms.append(arm)
	_instance(body, _cape(), _cloth(robe_color.darkened(.15), trim_color, 1.0))
	# Sun halo: a main ring with radiating rays, an outer ring and a tilted inner ring.
	var halos: Array = []
	for k in range(3):
		var halo := Node3D.new()
		halo.position = Vector3(0, 7.55, -.85)
		body.add_child(halo)
		var ring := TorusMesh.new()
		ring.inner_radius = [1.52, 2.26, 1.15][k]
		ring.outer_radius = ring.inner_radius + [.12, .05, .05][k]
		ring.rings = 96
		ring.ring_segments = 8
		_instance(halo, ring, halo_glow if k != 2 else core_glow).rotation.x = PI / 2
		if k == 0:
			var rays := Mesher.new()
			for r in range(24):
				var a := r * TAU / 24
				var out := Vector3(cos(a), sin(a), 0)
				var length := .55 if r % 2 == 0 else .3
				_spike(rays, out * 1.62, out * (1.62 + length * .5), out * (1.62 + length), .05, 4, Vector2(1.0, .4))
			_instance(halo, rays.commit(), halo_glow)
		if k == 2: halo.rotation.x = .5
		halos.append(halo)
	# Orbiting rune shards.
	var orbit := Node3D.new()
	orbit.position.y = 4.4
	body.add_child(orbit)
	for k in range(6):
		var a := k * TAU / 6
		var shard := _instance(orbit, BoxMesh.new(), halo_glow if k % 2 == 0 else gold, Vector3(cos(a) * 3.2, sin(k * 1.7) * .6, sin(a) * 3.2))
		shard.scale = Vector3(.12, .7, .3)
		shard.rotation = Vector3(.2, a, .3)
	return {"root": root, "body": body, "core": core, "head": head, "halos": halos, "hands": arms, "orbit": orbit,
		"core_glow": core_glow, "halo_glow": halo_glow, "eye_glow": eye_glow, "shell": shell, "halo_color": halo_color}

static func animate(parts: Dictionary, t: float, charge: float, enraged: bool, motion: bool) -> void:
	var m := 1.0 if motion else 0.0
	(parts.body as Node3D).position.y = 2.2 + sin(t * 1.1) * .25 * m
	var core: Node3D = parts.core
	core.scale = Vector3.ONE * (1.0 + sin(t * 3.0) * .05 * m + charge * .4)
	(parts.head as Node3D).rotation.y = sin(t * .4) * .12 * m
	var i := 0
	for halo in parts.halos:
		(halo as Node3D).rotation.z = t * (.12 + i * .1) * (1.8 if enraged else 1.0) * m * (1.0 if i % 2 == 0 else -1.0)
		i += 1
	(parts.orbit as Node3D).rotation.y = t * (.45 if not enraged else 1.0) * m
	# Arms rest out from the body and rise overhead as a hyper-ability charges.
	var j := 0
	for arm in parts.hands:
		var side := -1.0 if j == 0 else 1.0
		(arm.shoulder as Node3D).rotation = Vector3(-.25 - charge * .6 + sin(t * 1.3 + j) * .05 * m, 0, side * (.42 + charge * 1.6))
		(arm.elbow as Node3D).rotation = Vector3(-.55 + charge * .35, 0, 0)
		(arm.wrist as Node3D).rotation = Vector3(-.2 - charge * .5, 0, side * -.15)
		j += 1
	(parts.core_glow as StandardMaterial3D).emission_energy_multiplier = 1.2 + charge * 3.0
	(parts.shell as ShaderMaterial).set_shader_parameter("fade", .35 + charge * .8)
	var tone: Color = Color("#ff3048") if enraged else parts.halo_color
	var halo_glow: StandardMaterial3D = parts.halo_glow
	halo_glow.albedo_color = tone
	halo_glow.emission = tone
	(parts.eye_glow as StandardMaterial3D).emission = Color("#ff3048") if enraged else (parts.halo_color as Color).lightened(.3)

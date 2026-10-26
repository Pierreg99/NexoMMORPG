extends RefCounted
## Boss dungeons. Every region holds a Hyper-Riss, a rift gate that lifts the traveler onto a sky
## arena floating 420 m above the region. Three waves wait there: rift guards, a Hyperdrache with two
## escorts, then one of four Hypergods with telegraphed hyper-abilities. Prismenstrahl is a low beam
## that sweeps the island (jump it), Meteorhagel drops marked impacts, Singularität pulls toward a
## collapsing star (sprint out before the nova), Zeitbruch is a pulse that slows and blinks the god
## away, and Echo-Klone summon copies. Each god favours its signature ability and takes its enraged
## Hyperform below half health. Tuning comes from dungeons.json.

const OW = preload("res://scripts/open_world_rules.gd")
const GodMesh = preload("res://scripts/hypergod_mesh.gd")
const STAGED := "res://Data/dungeons.json"
const SOURCE := "res://../unreal/Content/Data/dungeons.json"
const DANGER := Color("#ff3048")
const GATE_REACH := 3.4
const ABILITIES := ["prismenstrahl", "meteorhagel", "singularitaet", "zeitbruch"]

var game: Node3D
var data: Dictionary = {}
var sites := {}
var gate: Node3D
var gate_parts: Dictionary = {}
var arena: Node3D
var arena_parts: Dictionary = {}
var center := Vector3.ZERO
var exit_at := Vector3.ZERO
var active := false
var wave := 0
var wave_at := -1.0
var foes: Array = []
var god: Dictionary = {}
var drake: Dictionary = {}
var parts: Dictionary = {}
var phase := ""
var phase_start := 0.0
var plan: Dictionary = {}
var last_ability := ""
var echo_at := 0.0
var random := RandomNumberGenerator.new()
var mood_saved: Dictionary = {}

func _init(owner: Node3D) -> void:
	game = owner
	for path in [STAGED, ProjectSettings.globalize_path(SOURCE)]:
		if not FileAccess.file_exists(path): continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary and parsed.get("gods", []) is Array and not parsed.gods.is_empty():
			data = parsed
			break

## The region's Hypergod: the four gods rotate through the twelve regions.
func spec() -> Dictionary:
	return data.gods[game.selected_world % data.gods.size()] if not data.is_empty() else {}

func _ability(kind: String) -> Dictionary:
	return data.abilities[kind]

func _state() -> Dictionary:
	return game.open_world.state()

func cleared() -> bool:
	return bool(_state().get("dungeon", false))

func inside() -> bool:
	return active

# ---------------------------------------------------------------- building blocks

func _part(parent: Node3D, mesh: Mesh, material: Material, at: Vector3, scale: Vector3 = Vector3.ONE, rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.scale = scale
	node.rotation = rotation
	if material is ShaderMaterial: node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func _cylinder(top: float, bottom: float, height: float, sides: int) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	return mesh

func _torus(radius: float, thickness: float) -> TorusMesh:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - thickness
	mesh.outer_radius = radius + thickness
	mesh.rings = 64
	mesh.ring_segments = 6
	return mesh

func _gem(radius: float, sides: int) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = sides
	mesh.rings = 3
	return mesh

func _glow(color: Color, bands: float = 0.0, speed: float = 4.0, fade: float = 1.0) -> ShaderMaterial:
	var material: ShaderMaterial = game.fx._material(color, bands, speed)
	material.set_shader_parameter("fade", fade)
	return material

## Opaque self-lit material for crystals that sit against the sky, where additive glow turns white.
func _lit(color: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	material.roughness = .3
	return material

func _metal(color: Color, metallic: float = .75, roughness: float = .28) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material

## A hexagon outline of thin bars; `radius` is the corner radius.
func _hex(parent: Node3D, radius: float, width: float, material: Material, y: float) -> void:
	for k in range(6):
		var a := k * TAU / 6 + TAU / 12
		var apothem := radius * cos(PI / 6)
		_part(parent, BoxMesh.new(), material, Vector3(cos(a) * apothem, y, sin(a) * apothem), Vector3(radius, .03, width), Vector3(0, -(a + PI / 2), 0))

func _label(text: String, color: Color, height: float, size: int = 30) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font = game.Holo.body_font
	label.font_size = size
	label.outline_size = 8
	label.pixel_size = .006
	label.modulate = color
	label.position.y = height
	return label

## Rising motes that never stop, for the gate and the arena pylons.
func _motes(parent: Node3D, color: Color, at: Vector3, extent: Vector3, amount: int) -> void:
	var particles := CPUParticles3D.new()
	particles.amount = maxi(6, amount / (2 if int(game.quality) == 0 else 1))
	particles.lifetime = 2.6
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = extent
	particles.direction = Vector3.UP
	particles.spread = 25
	particles.initial_velocity_min = .4
	particles.initial_velocity_max = 1.2
	particles.gravity = Vector3(0, .25, 0)
	particles.scale_amount_min = .5
	particles.scale_amount_max = 1.3
	var ramp := Gradient.new()
	ramp.set_color(0, Color(color.lightened(.4), 1))
	ramp.set_color(1, Color(color, 0))
	particles.color_ramp = ramp
	var quad := QuadMesh.new()
	quad.size = Vector2(.14, .14)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = game.PowerFX._soft_dot()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	particles.mesh = quad
	particles.material_override = material
	particles.position = at
	parent.add_child(particles)

# ---------------------------------------------------------------- the gate in the region

## Flat gate site clear of the camp, portal, anchors, points of interest, outpost and parking.
func site() -> Variant:
	if data.is_empty() or game.open_world == null: return null
	var world: int = game.selected_world
	if sites.has(world): return sites[world]
	var biome := int(game.worlds[world].biome)
	var blocked: Array = [[OW.CAMP, 11.0], [OW.PORTAL, 8.0]]
	for anchor in OW.ANCHORS: blocked.append([anchor, 7.0])
	for poi in game.open_world.layout_for(world): blocked.append([poi.at, 7.0])
	var outpost: Variant = game._outpost_site()
	if outpost != null: blocked.append([outpost, 15.0])
	if game.vehicles != null:
		for spot in game.vehicles._spots(): blocked.append([spot[0], 6.0])
	if game.aircraft != null:
		var meadow: Variant = game.aircraft._spot()
		if meadow != null: blocked.append([meadow[0], 10.0])
	var reach := OW.explorable_radius(biome)
	var found: Variant = null
	for r in [reach * .55, reach * .7, reach * .42, reach * .82]:
		for k in range(32):
			var p: Vector2 = Vector2.from_angle(PI * 1.15 + k * TAU / 32) * float(r)
			var clear: bool = OW.walkable(biome, p.x, p.y) and not OW.in_lava(biome, p.x, p.y) and game._ground(p.x, p.y) > -.8 and OW.connected(biome, p)
			for row in blocked: clear = clear and p.distance_to(row[0]) > float(row[1])
			if clear:
				found = p
				break
		if found != null: break
	sites[world] = found
	return found

## Called before the region is rebuilt; every node lives under world_root and goes with it.
func reset() -> void:
	mood_saved = {}
	active = false
	gate = null
	gate_parts = {}
	arena = null
	arena_parts = {}
	foes.clear()
	god = {}
	drake = {}
	parts = {}
	wave = 0
	wave_at = -1.0
	phase = ""
	plan = {}
	game.time_slow_until = 0.0

func build() -> void:
	reset()
	var at: Variant = site()
	if at == null: return
	var god_spec := spec()
	var halo := Color(str(god_spec.halo))
	var core := Color(str(god_spec.core))
	var p: Vector2 = at
	gate = Node3D.new()
	gate.name = "HyperRift"
	game.world_root.add_child(gate)
	gate.position = Vector3(p.x, game._ground(p.x, p.y), p.y)
	gate.rotation.y = atan2(-p.x, -p.y)
	var metal := _metal(Color("#1b1d29"), .8, .26)
	var obsidian := _metal(Color("#0e0b16"), .35, .1)
	obsidian.rim_enabled = true
	obsidian.rim = .6
	var glow := _glow(halo, .6, 6.0)
	# Hexagonal plinth in two steps with a glowing seam.
	_part(gate, _cylinder(2.8, 3.2, .5, 6), metal, Vector3(0, .2, 0))
	_part(gate, _cylinder(2.2, 2.4, .25, 6), metal, Vector3(0, .55, 0))
	_part(gate, _torus(2.62, .05), glow, Vector3(0, .47, 0), Vector3.ONE, Vector3(0, TAU / 12, 0))
	_hex(gate, 2.3, .06, glow, .69)
	# Two leaning obsidian monoliths frame the tear; light runs along their inner edges.
	for side in [-1.0, 1.0]:
		_part(gate, _cylinder(.16, .5, 5.8, 4), obsidian, Vector3(side * 1.85, 3.5, 0), Vector3(1, 1, 1.6), Vector3(0, PI / 4, side * .15))
		_part(gate, BoxMesh.new(), glow, Vector3(side * 1.5, 3.4, 0), Vector3(.05, 4.8, .05), Vector3(0, 0, side * .15))
		game._solid_box(gate.to_global(Vector3(side * 1.85, 1.6, 0)), Vector3(.9, 3.2, .9))
	_part(gate, _gem(.45, 6), _lit(core.lerp(halo, .6), 1.2), Vector3(0, 6.6, 0), Vector3(1, 1.6, 1))
	# The rift: an almond-shaped tear with a white heart and a gyroscope ring.
	var tear := _part(gate, SphereMesh.new(), _glow(halo, .9, 9.0, .75), Vector3(0, 3.2, 0), Vector3(2.1, 4.6, .1))
	_part(gate, SphereMesh.new(), _glow(Color.WHITE, 0.0, 4.0, .7), Vector3(0, 3.2, 0), Vector3(.5, 3.2, .06))
	var ring := Node3D.new()
	ring.position = Vector3(0, 3.2, 0)
	gate.add_child(ring)
	_part(ring, _torus(1.75, .045), glow, Vector3.ZERO, Vector3(1, 1.4, 1), Vector3(PI / 2, 0, 0))
	var orbit := Node3D.new()
	orbit.position.y = 3.2
	gate.add_child(orbit)
	for k in range(6):
		var a := k * TAU / 6
		_part(orbit, _gem(.18, 4), glow, Vector3(cos(a) * 2.7, sin(a * 2.0) * .7, sin(a) * 1.1), Vector3(.6, 1.8, .6))
	_motes(gate, halo, Vector3(0, 1.2, 0), Vector3(1.6, .6, .8), 28)
	var light := OmniLight3D.new()
	light.light_color = halo
	light.light_energy = 2.2
	light.omni_range = 10.0
	light.position = Vector3(0, 3.2, 1.3)
	gate.add_child(light)
	var label := _label("HYPER-RISS · %s" % str(god_spec.name).to_upper(), halo.lightened(.35), 7.6, 32)
	label.visibility_range_end = 30.0
	gate.add_child(label)
	gate_parts = {"tear": tear, "ring": ring, "orbit": orbit, "label": label}

func animate(seconds: float) -> void:
	if not gate_parts.is_empty() and is_instance_valid(gate):
		(gate_parts.ring as Node3D).rotation.y = sin(seconds * .7) * .6
		(gate_parts.orbit as Node3D).rotation.y = seconds * .5
		(gate_parts.tear as Node3D).scale = Vector3(2.1 + sin(seconds * 2.6) * .1, 4.6, .1)
		(gate_parts.label as Label3D).text = "HYPER-RISS · %s%s" % [str(spec().name).to_upper(), " · BEZWUNGEN" if cleared() else ""]
	if not arena_parts.is_empty() and is_instance_valid(arena):
		for crystal in arena_parts.crystals: (crystal as Node3D).rotation.y = seconds * 1.1
		var k := 0
		for rock in arena_parts.rubble:
			var node: Node3D = rock.node
			node.position = rock.at + Vector3(0, sin(seconds * .35 + k) * .8, 0)
			node.rotation.y = seconds * float(rock.spin)
			k += 1
		(arena_parts.exit_ring as Node3D).rotation.z = seconds * .9

# ---------------------------------------------------------------- the sky arena

func _build_arena(god_spec: Dictionary) -> void:
	if is_instance_valid(arena): arena.queue_free()
	var radius := float(data.arena.radius)
	var halo := Color(str(god_spec.halo))
	var core := Color(str(god_spec.core))
	center = Vector3(0, float(data.arena.altitude), 0)
	arena = Node3D.new()
	arena.name = "SkyArena"
	game.world_root.add_child(arena)
	arena.position = center
	var deck := _metal(Color("#1c1f2c"), .55, .34)
	var trim := _metal(Color("#3a3f55"), .85, .2)
	var rock: Material = game._texture_material("dark_rock_02")
	var glow := _glow(halo, .5, 5.0)
	var soft := _glow(halo, 0.0, 4.0, .45)
	# Deck, rim and an inlaid hex dais with spokes and concentric hex rings.
	_part(arena, _cylinder(radius + 1.5, radius + 1.1, .8, 64), deck, Vector3(0, -.4, 0))
	_part(arena, _torus(radius + 1.45, .1), glow, Vector3(0, -.05, 0))
	_part(arena, _cylinder(radius + 1.25, radius + 1.25, .9, 64), trim, Vector3(0, -.85, 0))
	_part(arena, _cylinder(radius * .78, radius * .8, .06, 6), trim, Vector3(0, .03, 0), Vector3.ONE, Vector3(0, TAU / 12, 0))
	for r in [4.0, 8.5, 13.5]: _hex(arena, float(r), .09, glow, .07)
	for k in range(6):
		var a := k * TAU / 6
		_part(arena, BoxMesh.new(), soft, Vector3(cos(a) * 8.75, .07, sin(a) * 8.75), Vector3(9.5, .03, .07), Vector3(0, -a, 0))
	_part(arena, _cylinder(2.4, 2.4, .04, 6), soft, Vector3(0, .08, 0))
	# The underside: a rock keel with hanging crystal spurs.
	_part(arena, _cylinder(radius + 1.1, 2.0, 18.0, 14), rock, Vector3(0, -10.2, 0))
	for k in range(5):
		var a := k * TAU / 5 + .4
		var spur := Vector3(cos(a) * radius * .5, -14.0 - k % 2 * 3.0, sin(a) * radius * .5)
		_part(arena, _cylinder(1.6, .3, 8.0, 7), rock, spur)
		_part(arena, _gem(.7, 5), glow, spur + Vector3(0, -4.6, 0), Vector3(.8, 2.2, .8))
	# Six pylons on the rim with floating crystals.
	var crystals: Array = []
	for k in range(6):
		var a := k * TAU / 6 + TAU / 12
		var at := Vector3(cos(a) * (radius + .5), 0, sin(a) * (radius + .5))
		_part(arena, _cylinder(.22, .6, 6.4, 4), trim, at + Vector3(0, 3.2, 0), Vector3.ONE, Vector3(0, -a + PI / 4, 0))
		_part(arena, BoxMesh.new(), glow, at + Vector3(-cos(a) * .3, 3.0, -sin(a) * .3), Vector3(.05, 5.2, .05))
		var crystal := _part(arena, _gem(.55, 6), _lit(core.lerp(halo, .6), 1.2), at + Vector3(0, 7.7, 0), Vector3(.8, 1.7, .8))
		crystals.append(crystal)
		_part(arena, _torus(.95, .04), glow, at + Vector3(0, 7.7, 0))
		if k % 2 == 0: _motes(arena, halo, at + Vector3(0, 7.0, 0), Vector3(.4, .4, .4), 10)
	# Energy wall: an open cylinder that keeps the fight on the island.
	var wall_mesh := CylinderMesh.new()
	wall_mesh.top_radius = radius + .3
	wall_mesh.bottom_radius = radius + .3
	wall_mesh.height = 6.0
	wall_mesh.cap_top = false
	wall_mesh.cap_bottom = false
	wall_mesh.radial_segments = 64
	wall_mesh.rings = 1
	var wall := _glow(DANGER.lerp(halo, .35), .9, 3.0, .2)
	_part(arena, wall_mesh, wall, Vector3(0, 3.0, 0))
	# Collision: the deck and a ring of wall boxes.
	var body := StaticBody3D.new()
	body.name = "ArenaColliders"
	arena.add_child(body)
	var floor_shape := CylinderShape3D.new()
	floor_shape.radius = radius + 1.5
	floor_shape.height = .8
	var floor_collider := CollisionShape3D.new()
	floor_collider.shape = floor_shape
	floor_collider.position.y = -.4
	body.add_child(floor_collider)
	for k in range(36):
		var a := k * TAU / 36
		var shape := BoxShape3D.new()
		shape.size = Vector3(TAU * (radius + .6) / 36 + .3, 9.0, .6)
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position = Vector3(cos(a) * (radius + .6), 4.5, sin(a) * (radius + .6))
		collider.rotation.y = -(a + PI / 2)
		body.add_child(collider)
	# Floating rubble around the island.
	var rubble: Array = []
	var rocks: Array = []
	for variant in range(3): rocks.append(game._rock_mesh(9100 + variant * 53))
	for k in range(6 if int(game.quality) == 0 else 12):
		var a := k * 2.399963 + .3
		var at := Vector3(cos(a) * random.randf_range(radius + 7, radius + 22), random.randf_range(-12, 7), sin(a) * random.randf_range(radius + 7, radius + 22))
		var node := _part(arena, rocks[k % rocks.size()], rock, at, Vector3.ONE * random.randf_range(1.4, 4.2), Vector3(random.randf(), 0, random.randf()))
		rubble.append({"node": node, "at": at, "spin": random.randf_range(-.12, .12)})
	# Light from above in the god's colour.
	var light := OmniLight3D.new()
	light.light_color = halo
	light.light_energy = 1.6
	light.omni_range = 36.0
	light.position = Vector3(0, 10, -4)
	arena.add_child(light)
	# The exit: a ring at the entry edge that brightens once the god falls.
	exit_at = center + Vector3(0, 0, radius - 2.6)
	var exit_ring := Node3D.new()
	exit_ring.position = exit_at - center + Vector3(0, 1.7, 0)
	arena.add_child(exit_ring)
	_part(exit_ring, _torus(1.35, .07), glow, Vector3.ZERO, Vector3.ONE, Vector3(PI / 2, 0, 0))
	var exit_tear := _part(arena, SphereMesh.new(), _glow(halo, .9, 9.0, .35), exit_at - center + Vector3(0, 1.7, 0), Vector3(1.9, 2.6, .06))
	_part(arena, _cylinder(1.6, 1.8, .12, 6), trim, exit_at - center + Vector3(0, .06, 0))
	arena_parts = {"crystals": crystals, "rubble": rubble, "wall": wall, "exit_ring": exit_ring, "exit_tear": exit_tear}

func _inside(at: Vector3, limit: float) -> Vector3:
	var planar := Vector2(at.x - center.x, at.z - center.z).limit_length(limit)
	return Vector3(center.x + planar.x, center.y, center.z + planar.y)

# ---------------------------------------------------------------- entering and leaving

func prompt() -> String:
	if data.is_empty(): return ""
	var player: Vector3 = game.player.position
	if active:
		if player.distance_to(exit_at) > 2.6: return ""
		return "E / Y · Zurück nach %s" % game.worlds[game.selected_world].name if wave >= 4 else "E / Y · Rückzug aus dem Hyper-Riss"
	if not is_instance_valid(gate) or player.distance_to(gate.position + Vector3.UP) > GATE_REACH: return ""
	var god_spec := spec()
	return "E / Y · Hyper-Riss betreten · %s, %s%s" % [god_spec.name, god_spec.title, " · bezwungen" if cleared() else ""]

func interact() -> bool:
	if prompt().is_empty(): return false
	if active:
		_leave("Zurück in %s." % game.worlds[game.selected_world].name if wave >= 4 else "Rückzug · der Hyper-Riss bleibt offen.", true)
	else: _enter()
	return true

func _banner(main: String, sub: String) -> void:
	game.title_main.text = main
	game.title_sub.text = sub
	game.title_at = game.clock

func _enter() -> void:
	var god_spec := spec()
	random.seed = 9001 + game.selected_world * 31 + int(game.clock * 10.0)
	_build_arena(god_spec)
	active = true
	wave = 0
	wave_at = float(game.clock) + 2.0
	foes.clear()
	god = {}
	drake = {}
	game.player.position = center + Vector3(0, .5, float(data.arena.radius) - 6.0)
	game.player.velocity = Vector3.ZERO
	game.camera_rig.rotation.y = 0.0
	game.visual.rotation.y = PI
	_banner("HYPER-RISS", "%s · %s · DREI WELLEN" % [str(god_spec.name).to_upper(), str(god_spec.title).to_upper()])
	game.notice = "Der Riss trägt dich in die Himmelsarena über %s." % game.worlds[game.selected_world].name
	game.fx._shockwave(game.player.position, 4.0, Color(str(god_spec.halo)), .7, .2)
	_mood(true, Color(str(god_spec.halo)))

## Inside the rift the sky darkens to a storm in the god's colour under a low, hard sun.
func _mood(on: bool, halo: Color = Color.WHITE) -> void:
	if not is_instance_valid(game.env) or not is_instance_valid(game.sunlight): return
	var environment: Environment = game.env.environment
	var sky: ShaderMaterial = environment.sky.sky_material
	if on:
		if mood_saved.is_empty():
			mood_saved = {"zenith": sky.get_shader_parameter("zenith"), "horizon": sky.get_shader_parameter("horizon"),
				"ambient": environment.ambient_light_energy, "fog": environment.fog_light_color, "contrast": environment.adjustment_contrast,
				"sun_rotation": game.sunlight.rotation_degrees, "sun_color": game.sunlight.light_color, "sun_energy": game.sunlight.light_energy}
		sky.set_shader_parameter("zenith", Color("#0b0814").lerp(halo, .08))
		sky.set_shader_parameter("horizon", halo.darkened(.55))
		environment.ambient_light_energy = .35
		environment.fog_light_color = halo.darkened(.6)
		environment.adjustment_contrast = 1.18
		game.sunlight.rotation_degrees = Vector3(-14, 150, 0)
		game.sunlight.light_color = halo.lightened(.2)
		game.sunlight.light_energy = 1.7
	elif not mood_saved.is_empty():
		sky.set_shader_parameter("zenith", mood_saved.zenith)
		sky.set_shader_parameter("horizon", mood_saved.horizon)
		environment.ambient_light_energy = mood_saved.ambient
		environment.fog_light_color = mood_saved.fog
		environment.adjustment_contrast = mood_saved.contrast
		game.sunlight.rotation_degrees = mood_saved.sun_rotation
		game.sunlight.light_color = mood_saved.sun_color
		game.sunlight.light_energy = mood_saved.sun_energy
		mood_saved = {}
	sky.set_shader_parameter("sun_direction", game.sunlight.transform.basis.z)

func _leave(text: String, move_player: bool) -> void:
	if not game.combat.lock_target.is_empty() and game.combat.lock_target.get("dungeon", false): game.combat.lock_target = {}
	for index in range(game.patrols.size() - 1, -1, -1):
		var entry: Dictionary = game.patrols[index]
		if not entry.get("dungeon", false): continue
		if is_instance_valid(entry.body): (entry.body as Node).queue_free()
		game.patrols.remove_at(index)
	_end_phase()
	foes.clear()
	god = {}
	drake = {}
	parts = {}
	if is_instance_valid(arena): arena.queue_free()
	arena = null
	arena_parts = {}
	active = false
	wave = 0
	wave_at = -1.0
	phase = ""
	game.time_slow_until = 0.0
	_mood(false)
	if move_player and is_instance_valid(gate):
		var out: Vector3 = gate.position + gate.global_basis.z * 3.8
		game.player.position = Vector3(out.x, game._ground(out.x, out.z) + .3, out.z)
		game.player.velocity = Vector3.ZERO
	game.notice = text

## Defeat inside the rift sends the traveler back to camp and closes the run.
func on_respawn() -> void:
	if active: _leave("Der Hyper-Riss hat dich ausgespien. Sammle Kraft und versuche es erneut.", false)

# ---------------------------------------------------------------- waves

func _spawn_wave(index: int) -> void:
	var god_spec := spec()
	match index:
		1:
			var count := int(data.waves.minions)
			for k in range(count):
				var a := PI * 1.5 + (k - (count - 1) * .5) * .6
				_minion(center + Vector3(cos(a) * 8.0, .1, sin(a) * 8.0), false, "Risswächter")
			_banner("WELLE 1 / 3", "RISSWÄCHTER")
		2:
			_spawn_drake()
			for side in [-1.0, 1.0]: _minion(center + Vector3(side * 6.5, .1, -4.0), true, "Drachengarde")
			_banner("WELLE 2 / 3", str(drake.name).to_upper())
		3:
			_spawn_god(god_spec)
			_banner(str(god_spec.name).to_upper(), "%s · HYPERGOTT" % str(god_spec.title).to_upper())
			game.notice = "%s steigt herab!" % god_spec.name

func _minion(at: Vector3, elite: bool, title: String) -> Dictionary:
	var halo := Color(str(spec().halo))
	var entry: Dictionary = game._spawn_creature(at, elite, -1)
	# Rift guards are humanoid regardless of the region's wildlife.
	(entry.visual as Node3D).queue_free()
	var model: Node3D = game._warden(entry.body, {"boss": elite, "style": "gothic", "accent": halo, "metal": Color("#1e2230"), "trim": halo.darkened(.2), "cape": halo.darkened(.7), "engraving": .8})
	model.scale = Vector3.ONE * (.92 if elite else .78)
	game.ActorLook.apply(game, model, "elite" if elite else "enemy", halo)
	entry.visual = model
	entry.dungeon = true
	entry.name = title
	entry.level = int(entry.level) + 2
	entry.max_health = float(entry.max_health) * 1.3
	entry.health = entry.max_health
	foes.append(entry)
	game.fx._shockwave(at, 2.2, halo, .5, .2)
	game.fx.sparks(at + Vector3.UP, halo, true)
	return entry

func _wave_clear() -> bool:
	for entry in foes:
		if float(entry.health) > 0: return false
	return true

func _boss_body(title: String, radius: float, height: float) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	body.name = title
	body.collision_layer = 4
	body.collision_mask = 0
	var shape := CapsuleShape3D.new()
	shape.radius = radius
	shape.height = height
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = height * .5
	body.add_child(collider)
	game.world_root.add_child(body)
	return body

func _entry(body: CharacterBody3D, visual: Node3D, label: Label3D, health: float, title: String, level: int) -> Dictionary:
	return {"body": body, "visual": visual, "health": health, "max_health": health, "label": label, "boss": true, "elite": true,
		"scripted": true, "dungeon": true, "respawn_at": 0.0, "root_until": 0.0, "slow_until": 0.0, "attack_at": 0.0, "dead": false,
		"name": title, "level": level, "home": center}

func update(delta: float) -> void:
	if not active: return
	var now := float(game.clock)
	var player: Vector3 = game.player.position
	var radius := float(data.arena.radius)
	# The rift holds the traveler on the island: a fall returns to the entry, the wall keeps flights in.
	if player.y < center.y - 10.0 and float(game.health) > 0:
		game.player.position = center + Vector3(0, .5, radius - 6.0)
		game.player.velocity = Vector3.ZERO
		game.notice = "Der Riss fängt dich auf und setzt dich zurück auf die Arena."
	var planar := Vector2(player.x - center.x, player.z - center.z)
	if planar.length() > radius + .5:
		planar = planar.limit_length(radius - .2)
		game.player.position.x = center.x + planar.x
		game.player.position.z = center.z + planar.y
	if wave < 3 and wave_at > 0 and now >= wave_at:
		wave_at = -1.0
		wave += 1
		_spawn_wave(wave)
	elif wave in [1, 2] and wave_at < 0 and _wave_clear():
		wave_at = now + 3.0
		game.notice = "Welle %d bezwungen · die nächste naht …" % wave
	if not drake.is_empty(): _update_drake(delta, now)
	if not god.is_empty(): _update_god(delta, now)

# ---------------------------------------------------------------- telegraphs

func _floor(at: Vector3) -> Vector3:
	return Vector3(at.x, center.y + .07, at.z)

func _ring(at: Vector3, radius: float, life: float, color: Color = DANGER) -> void:
	var root: Node3D = game.fx._root(_floor(at))
	var material: ShaderMaterial = game.fx._material(color)
	var disc := MeshInstance3D.new()
	disc.mesh = _cylinder(1.0, 1.0, .02, 48)
	disc.material_override = material
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(disc)
	var edge := MeshInstance3D.new()
	edge.mesh = _torus(1.0, .025)
	edge.material_override = material
	root.add_child(edge)
	game.fx._add(root, life, func(_node: Node3D, t: float) -> void:
		disc.scale = Vector3.ONE * radius * lerpf(.2, 1.0, ease(t, .4))
		edge.scale = Vector3.ONE * radius
		material.set_shader_parameter("fade", .3 + .4 * absf(sin(t * 12.0))))

func _lane(at: Vector3, size: Vector3, yaw: float, life: float) -> void:
	var root: Node3D = game.fx._root(_floor(at))
	root.rotation.y = yaw
	var material: ShaderMaterial = game.fx._material(DANGER)
	var plate := MeshInstance3D.new()
	plate.mesh = BoxMesh.new()
	plate.material_override = material
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(plate)
	game.fx._add(root, life, func(_node: Node3D, t: float) -> void:
		plate.scale = Vector3(size.x * lerpf(.35, 1.0, ease(t, .5)), .03, size.z)
		material.set_shader_parameter("fade", .35 + .45 * absf(sin(t * 14.0))))

func _hit(attacker: Dictionary, amount: float) -> void:
	game.combat.receive_hit(amount, attacker)

func _face(body: Node3D, direction: Vector3, rate: float = .12) -> void:
	if Vector2(direction.x, direction.z).length() > .01:
		body.rotation.y = lerp_angle(body.rotation.y, atan2(direction.x, direction.z), rate)

func _forward(body: Node3D) -> Vector3:
	return Vector3(sin(body.rotation.y), 0, cos(body.rotation.y))

func _shake(amount: float) -> void:
	if not game.reduced_motion: game.combat.shake = maxf(game.combat.shake, amount)

# ---------------------------------------------------------------- the Hyperdrache

func _spawn_drake() -> void:
	var world: int = game.selected_world
	var species: Dictionary = game.dragons._species(str(game.worlds[world].dragon))
	var tuning: Dictionary = data.hyperdragon
	var body := _boss_body("Hyperdrache", 1.6, 3.4)
	body.position = center + Vector3(0, 16, -6)
	var model: Node3D = game._dread(str(species.id), body, Vector3.ZERO, "Fly", "elder") if game.dragons.has_species(str(species.id)) else game._model(str(species.id), body, Vector3.ZERO, "Fly")
	model.scale = Vector3.ONE * float(tuning.scale) * float(species.get("scale", 1.0))
	game.ActorLook.apply(game, model, "boss", Color(str(species.breath)))
	var label := _label("", Color("#ff9ad8"), 5.8, 34)
	body.add_child(label)
	drake = _entry(body, model, label, float(tuning.healthBase) + float(tuning.healthPerRegion) * world, "Hyperdrache " + str(species.name), 8 + world * 2)
	drake.merge({"species": species, "state": "land", "since": float(game.clock), "plan": {}})
	game.patrols.append(drake)
	foes.append(drake)

func _drake_state(next: String) -> void:
	drake.state = next
	drake.since = float(game.clock)
	drake.plan = {}

func _update_drake(delta: float, now: float) -> void:
	var body: CharacterBody3D = drake.body
	if not is_instance_valid(body): return
	var model: Node3D = drake.visual
	var breath := Color(str(drake.species.breath))
	if float(drake.health) <= 0:
		if not drake.dead:
			drake.dead = true
			drake.label.text = ""
			game._play_animation(model, "Death")
			game.fx._shockwave(body.position, 7.0, breath, .8, .2)
		body.position.y = move_toward(body.position.y, center.y, delta * 8.0)
		return
	drake.label.text = "%s · Stufe %d · %d" % [drake.name, int(drake.level), int(drake.health)]
	var player: Vector3 = game.player.position
	var to := Vector3(player.x - body.position.x, 0, player.z - body.position.z)
	var distance := to.length()
	var age := now - float(drake.since)
	var step: Dictionary = drake.plan
	var damage: float = float(data.hyperdragon.damage) * (1.0 + game.selected_world * .08)
	match str(drake.state):
		"land":
			_face(body, to)
			body.position.y = move_toward(body.position.y, center.y, delta * 9.0)
			if body.position.y - center.y < .05:
				game.fx._shockwave(body.position, 6.0, breath, .6, .22)
				_shake(.3)
				_drake_state("chase")
		"chase":
			_face(body, to)
			var walking := now >= float(drake.root_until) and distance > 3.8
			if walking: body.position += to.normalized() * 3.6 * (.5 if now < float(drake.slow_until) else 1.0) * delta
			game._play_animation(model, "Walk" if walking else "Idle")
			if age > 5.5 and distance < 14.0: _drake_state("breath")
			elif distance < 4.8 and now >= float(drake.attack_at) and now >= float(drake.root_until):
				drake.attack_at = now + 1.9
				_drake_state("tail" if to.normalized().dot(_forward(body)) < -.2 else "bite")
		"bite":
			var front := body.position + _forward(body) * 3.0
			if step.is_empty():
				step.hit = now + .6
				_ring(front, 2.8, .6)
				game.combat.damage_number(body.position + Vector3.UP * 5.0, "!", DANGER)
				game._play_animation(model, "Attack_A")
			elif now >= float(step.hit):
				if Vector2(player.x - front.x, player.z - front.z).length() < 2.9: _hit(drake, damage)
				_drake_state("chase")
		"tail":
			if step.is_empty():
				step.hit = now + .7
				_ring(body.position, 5.0, .7)
				game._play_animation(model, "Attack_A")
			elif now >= float(step.hit):
				game.fx._shockwave(body.position, 5.0, breath, .45, .25)
				if distance < 5.0: _hit(drake, damage * .8)
				_drake_state("chase")
		"breath":
			if step.is_empty():
				var aim := to.normalized() if distance > .1 else _forward(body)
				step.merge({"dir": aim, "fire": now + 1.0, "tick": 0.0, "hurt": 0.0})
				_lane(body.position + aim * 8.0, Vector3(3.4, 0, 13.0), atan2(aim.x, aim.z), 2.2)
			var aim: Vector3 = step.dir
			_face(body, aim, .3)
			if now >= float(step.fire):
				game._play_animation(model, "Attack_A")
				if now >= float(step.tick):
					step.tick = now + .25
					var origin: Array = game.dragons.mouth(model, body.position + aim * 2.8 + Vector3.UP * 1.6, (aim + Vector3.DOWN * .25).normalized())
					game.dragons._breath(origin[0], (aim + Vector3.DOWN * .25).normalized(), breath, 40)
				var rel := player - body.position
				var along := rel.dot(aim)
				var across := Vector2((rel - aim * along).x, (rel - aim * along).z).length()
				if along > 0 and along < 14.5 and across < 1.8 and now >= float(step.hurt):
					step.hurt = now + .5
					_hit(drake, damage * .7)
				if now >= float(step.fire) + 1.2: _drake_state("chase")

# ---------------------------------------------------------------- the Hypergod

func _spawn_god(god_spec: Dictionary) -> void:
	var world: int = game.selected_world
	var tuning: Dictionary = data.god
	var body := _boss_body("Hypergod", 1.3, 6.0)
	body.position = center + Vector3(0, 28, -7)
	parts = GodMesh.build(god_spec)
	var model: Node3D = parts.root
	body.add_child(model)
	var halo := Color(str(god_spec.halo))
	var label := _label("", halo.lightened(.35), 12.2, 38)
	body.add_child(label)
	var light := OmniLight3D.new()
	light.light_color = halo
	light.light_energy = 2.4
	light.omni_range = 14.0
	light.position = Vector3(0, 6.5, 2.0)
	body.add_child(light)
	god = _entry(body, model, label, float(tuning.healthBase) + float(tuning.healthPerRegion) * world, "%s, %s" % [god_spec.name, god_spec.title], 10 + world * 2)
	god.merge({"spec": god_spec, "enraged": false, "last_health": god.health, "hurt_at": -10.0, "fall": 0.0})
	game.patrols.append(god)
	foes.append(god)
	echo_at = float(game.clock) + 12.0
	last_ability = ""
	_god_phase("descend")

func _end_phase() -> void:
	if plan.has("beam") and is_instance_valid(plan.beam): (plan.beam as Node).queue_free()
	plan = {}

func _god_phase(next: String) -> void:
	_end_phase()
	phase = next
	phase_start = float(game.clock)
	if next in ABILITIES or next == "echos":
		var title := str(_ability(next).name)
		game.combat.damage_number(god.body.position + Vector3.UP * 10.0, title.to_upper(), Color(str(god.spec.halo)).lightened(.3))
		game.notice = "%s wirkt %s!" % [god.spec.name, title]

func _choose(now: float) -> String:
	if god.enraged and now >= echo_at:
		echo_at = now + 16.0
		return "echos"
	var signature := str(god.spec.signature)
	var pool: Array = []
	for kind in ABILITIES:
		if kind == last_ability: continue
		pool.append(kind)
		# The god's signature ability comes up three times as often.
		if kind == signature: pool.append_array([kind, kind])
	var pick: String = pool[random.randi() % pool.size()]
	last_ability = pick
	return pick

func _dmg(base: float) -> float:
	return base * (1.0 + game.selected_world * .08) * (1.25 if god.enraged else 1.0)

func _update_god(delta: float, now: float) -> void:
	var body: CharacterBody3D = god.body
	if not is_instance_valid(body): return
	var god_spec: Dictionary = god.spec
	var halo := Color(str(god_spec.halo))
	if float(god.health) < float(god.last_health): god.hurt_at = now
	god.last_health = god.health
	if float(god.health) <= 0:
		_god_defeat(delta, now)
		return
	var player: Vector3 = game.player.position
	var to := Vector3(player.x - body.position.x, 0, player.z - body.position.z)
	var distance := to.length()
	var radius := float(data.arena.radius)
	if not god.enraged and float(god.health) < float(god.max_health) * float(data.god.phaseTwoBelow):
		god.enraged = true
		echo_at = now
		_banner("HYPERFORM", "%s ENTFESSELT SICH" % str(god_spec.name).to_upper())
		game.fx._shockwave(body.position, 12.0, DANGER, .9, .2)
		_shake(.4)
		(arena_parts.wall as ShaderMaterial).set_shader_parameter("tint", DANGER)
		(arena_parts.wall as ShaderMaterial).set_shader_parameter("fade", .32)
	var enraged: bool = god.enraged
	var pace := .65 if enraged else 1.0
	var age := now - phase_start
	var charge := 0.0
	god.label.text = "%s · Stufe %d · %d%s" % [god_spec.name, int(god.level), int(god.health), " · HYPERFORM" if enraged else ""]
	match phase:
		"descend":
			var k := clampf(age / 3.0, 0, 1)
			body.position = center + Vector3(0, 28.0 * (1.0 - ease(k, .4)), -7)
			_face(body, to)
			charge = 1.0 - k
			if k >= 1.0:
				game.fx._shockwave(body.position, 9.0, halo, .8, .2)
				game.fx.sparks(body.position + Vector3.UP * 5.0, halo, true)
				_shake(.35)
				_god_phase("idle")
		"idle":
			_face(body, to)
			if now >= float(god.root_until):
				# Keep casting distance and drift sideways so the fight moves around the island.
				var away := -to.normalized() if distance > .1 else Vector3.BACK
				var goal := _inside(player + away * 8.5 + Vector3(-away.z, 0, away.x) * sin(now * .4) * 3.0, radius - 3.5)
				var travel := Vector3(goal.x - body.position.x, 0, goal.z - body.position.z)
				var speed := 2.4 * (.5 if now < float(god.slow_until) else 1.0)
				if travel.length() > .3: body.position += travel.normalized() * minf(travel.length(), speed * delta)
			if distance < 4.2 and now >= float(god.attack_at): _god_phase("palm")
			elif age > float(data.god.cadence) * pace: _god_phase(_choose(now))
		"palm":
			# Close-range answer to melee: a palm slam around the god.
			if plan.is_empty():
				plan.hit = now + .75 * pace
				god.attack_at = now + 3.0 * pace
				_ring(body.position, 4.4, .75 * pace)
				game.combat.damage_number(body.position + Vector3.UP * 9.0, "!", DANGER)
			charge = clampf(age / (.75 * pace), 0, 1)
			if now >= float(plan.hit):
				game.fx._shockwave(body.position, 4.4, halo, .5, .25)
				_shake(.25)
				if distance < 4.4: _hit(god, _dmg(18.0))
				_god_phase("idle")
		"prismenstrahl": charge = _beam(now, age, pace, enraged, halo)
		"meteorhagel": charge = _meteors(now, pace, enraged, halo)
		"singularitaet": charge = _singularity(delta, now, age, enraged, halo)
		"zeitbruch": charge = _time_break(now, age, pace, halo)
		"echos":
			if plan.is_empty():
				plan.done = true
				for k in range(int(_ability("echos").count) + (1 if game.selected_world >= 6 else 0)):
					var side := -1.0 if k % 2 == 0 else 1.0
					var echo := _minion(_inside(body.position + Vector3(side * 3.5, 0, 1.5 + k), radius - 2.0) + Vector3.UP * .1, false, "Echo von %s" % god_spec.name)
					echo.max_health = float(echo.max_health) * .7
					echo.health = echo.max_health
			charge = .8
			if age > 1.0: _god_phase("idle")
	var flash := clampf(1.0 - (now - float(god.hurt_at)) / .25, 0, 1) * .3
	GodMesh.animate(parts, now, maxf(charge, flash), enraged, not game.reduced_motion)

## Prismenstrahl: a low beam from the god that sweeps the island; jump it or dodge through it.
func _beam(now: float, age: float, pace: float, enraged: bool, halo: Color) -> float:
	var a := _ability("prismenstrahl")
	var body: CharacterBody3D = god.body
	var player: Vector3 = game.player.position
	var reach := float(a.range)
	var warn := .9 * pace
	var seconds := float(a.seconds)
	if plan.is_empty():
		var aim := atan2(player.x - body.position.x, player.z - body.position.z)
		var turn := 1.0 if random.randf() < .5 else -1.0
		plan.start = aim - turn * .7
		plan.sweep = float(a.sweep) * (1.35 if enraged else 1.0) * turn
		plan.tick = 0.0
		var start := float(plan.start)
		_lane(body.position + Vector3(sin(start), 0, cos(start)) * reach * .5, Vector3(.9, 0, reach), start, warn)
		var beam := Node3D.new()
		arena.add_child(beam)
		_part(beam, BoxMesh.new(), _glow(halo, .8, 14.0, 1.4), Vector3(0, 0, reach * .5), Vector3(.55, .55, reach))
		_part(beam, BoxMesh.new(), _glow(Color.WHITE), Vector3(0, 0, reach * .5), Vector3(.16, .16, reach))
		_part(beam, _gem(.7, 8), _glow(Color.WHITE), Vector3(0, 0, 1.4))
		beam.visible = false
		plan.beam = beam
	var yaw := float(plan.start)
	if age >= warn: yaw += float(plan.sweep) * clampf((age - warn) / seconds, 0, 1)
	body.rotation.y = lerp_angle(body.rotation.y, yaw, .3)
	var beam: Node3D = plan.beam
	beam.position = body.position - center + Vector3(0, .55, 0)
	beam.rotation.y = yaw
	beam.visible = age >= warn
	if age >= warn and now >= float(plan.tick):
		var rel := Vector2(player.x - body.position.x, player.z - body.position.z)
		var off := absf(wrapf(atan2(rel.x, rel.y) - yaw, -PI, PI))
		if rel.length() < reach and off < float(a.width) + atan2(.45, maxf(rel.length(), .1)) and player.y - center.y < float(a.jumpClear):
			plan.tick = now + .5
			_hit(god, _dmg(float(a.damage)))
	if age >= warn + seconds: _god_phase("idle")
	return 1.0 if age >= warn else age / warn

## Meteorhagel: marked circles, then meteors from the sky; the first always targets the traveler.
func _meteors(now: float, pace: float, enraged: bool, halo: Color) -> float:
	var a := _ability("meteorhagel")
	var player: Vector3 = game.player.position
	var radius := float(a.radius)
	if plan.is_empty():
		plan.total = int(a.count) + (3 if enraged else 0)
		plan.left = plan.total
		plan.next = float(game.clock) + .2
		plan.falling = []
	if int(plan.left) > 0 and now >= float(plan.next):
		var first := int(plan.left) == int(plan.total)
		plan.left = int(plan.left) - 1
		plan.next = now + float(a.interval) * pace
		var target := player if first else player + Vector3(random.randf_range(-4.5, 4.5), 0, random.randf_range(-4.5, 4.5))
		target = _inside(target, float(data.arena.radius) - 1.0)
		var warn := float(a.warn)
		_ring(target, radius, warn)
		_meteor(target, warn, halo)
		(plan.falling as Array).append({"at": target, "hit": now + warn})
	for meteor in (plan.falling as Array).duplicate():
		if now < float(meteor.hit): continue
		(plan.falling as Array).erase(meteor)
		var at: Vector3 = meteor.at
		game.fx._shockwave(at, radius, halo, .5, .3)
		game.fx.sparks(at + Vector3.UP * .5, Color("#ffb067"), true)
		_shake(.2)
		if Vector2(player.x - at.x, player.z - at.z).length() < radius and player.y - center.y < 2.5: _hit(god, _dmg(float(a.damage)))
	if int(plan.left) <= 0 and (plan.falling as Array).is_empty(): _god_phase("idle")
	return .6

func _meteor(target: Vector3, life: float, color: Color) -> void:
	var drift := Vector3(4.0, 26.0, 0)
	var root: Node3D = game.fx._root(target + drift)
	root.rotation.z = -atan2(drift.x, drift.y)
	var head := MeshInstance3D.new()
	head.mesh = _gem(.75, 7)
	head.material_override = _glow(Color.WHITE.lerp(color, .4), .5, 8.0)
	root.add_child(head)
	var trail := MeshInstance3D.new()
	trail.mesh = _cylinder(.7, .05, 7.0, 8)
	trail.material_override = _glow(color, .9, 12.0, .7)
	trail.position.y = 3.6
	root.add_child(trail)
	game.fx._add(root, life, func(node: Node3D, t: float) -> void:
		node.position = target + drift * (1.0 - t * t)
		head.rotation.y = t * 9.0)

## Singularität: a collapsing star pulls the traveler in, then bursts; sprint out of the ring.
func _singularity(delta: float, now: float, age: float, enraged: bool, halo: Color) -> float:
	var a := _ability("singularitaet")
	var body: CharacterBody3D = god.body
	var player: Vector3 = game.player.position
	var seconds := float(a.seconds) * (.9 if enraged else 1.0)
	var radius := float(a.radius)
	if plan.is_empty():
		var toward := Vector3(player.x - body.position.x, 0, player.z - body.position.z).normalized()
		var point := _inside(body.position + toward * 4.0, float(data.arena.radius) - 4.0)
		plan.point = point
		_ring(point, radius, seconds)
		_star(point, seconds, halo)
	var point: Vector3 = plan.point
	var pull := Vector3(point.x - player.x, 0, point.z - player.z)
	if age < seconds:
		if float(game.health) > 0 and not game.combat.dodging() and pull.length() > .9:
			game.player.position += pull.normalized() * float(a.pull) * (1.3 if enraged else 1.0) * delta
	else:
		game.fx._shockwave(point, radius, halo, .7, .2)
		game.fx._shockwave(point, radius * .6, Color.WHITE, .5, .3)
		game.fx.sparks(point + Vector3.UP * 1.6, halo, true)
		_shake(.45)
		if pull.length() < radius and player.y - center.y < 4.0: _hit(god, _dmg(float(a.damage)))
		_god_phase("idle")
	return clampf(age / seconds, 0, 1)

func _star(point: Vector3, life: float, color: Color) -> void:
	var root: Node3D = game.fx._root(point + Vector3.UP * 1.8)
	var void_material := StandardMaterial3D.new()
	void_material.albedo_color = Color.BLACK
	void_material.metallic = 1.0
	void_material.roughness = 0.0
	void_material.rim_enabled = true
	void_material.rim = 1.0
	var core := MeshInstance3D.new()
	core.mesh = _gem(1.0, 24)
	core.material_override = void_material
	root.add_child(core)
	var disk := MeshInstance3D.new()
	disk.mesh = _torus(2.3, .28)
	disk.material_override = _glow(color, .9, 10.0)
	disk.rotation.x = .35
	root.add_child(disk)
	var outer := MeshInstance3D.new()
	outer.mesh = _torus(3.4, .06)
	outer.material_override = _glow(Color.WHITE.lerp(color, .5))
	outer.rotation.x = -.5
	root.add_child(outer)
	game.fx._add(root, life, func(_node: Node3D, t: float) -> void:
		core.scale = Vector3.ONE * lerpf(.25, 1.25, t)
		disk.rotation.y = t * 14.0
		disk.scale = Vector3.ONE * lerpf(1.4, .7, t)
		outer.rotation.y = -t * 9.0
		outer.scale = Vector3.ONE * lerpf(1.6, .5, t))

## Zeitbruch: a time pulse around the god that slows whoever it hits; the god blinks away after.
func _time_break(now: float, age: float, pace: float, halo: Color) -> float:
	var a := _ability("zeitbruch")
	var body: CharacterBody3D = god.body
	var player: Vector3 = game.player.position
	var warn := 1.1 * pace
	var radius := float(a.radius)
	if plan.is_empty():
		plan.pulsed = false
		_ring(body.position, radius, warn)
		_clock_rings(body.position, warn, halo)
	if age >= warn and not plan.pulsed:
		plan.pulsed = true
		game.fx._shockwave(body.position, radius, halo, .8, .12)
		game.fx._shockwave(body.position, radius * .7, Color.WHITE, .6, .08)
		if Vector2(player.x - body.position.x, player.z - body.position.z).length() < radius:
			var before := float(game.health)
			_hit(god, _dmg(float(a.damage)))
			if float(game.health) < before:
				game.time_slow_until = now + float(a.seconds)
				game.time_slow = float(a.slow)
				game.notice = "Zeitbruch! Du bist %.1f s verlangsamt." % float(a.seconds)
		# Blink to a spot away from the traveler.
		var spot := body.position
		for _attempt in range(8):
			var candidate := _inside(center + Vector3(random.randf_range(-1, 1), 0, random.randf_range(-1, 1)) * float(data.arena.radius) * .6, float(data.arena.radius) - 4.0)
			spot = candidate
			if Vector2(candidate.x - player.x, candidate.z - player.z).length() > 7.0: break
		game.fx.sparks(body.position + Vector3.UP * 5.0, halo, true)
		body.position = spot
		game.fx.sparks(spot + Vector3.UP * 5.0, halo, true)
	if age >= warn + .6: _god_phase("idle")
	return clampf(age / warn, 0, 1)

func _clock_rings(at: Vector3, life: float, color: Color) -> void:
	var root: Node3D = game.fx._root(_floor(at) + Vector3.UP * .3)
	var rings: Array = []
	for k in range(3):
		var ring := MeshInstance3D.new()
		ring.mesh = _torus(2.0 + k * 1.6, .05)
		ring.material_override = _glow(Color.WHITE.lerp(color, .3 + k * .25), .6, 6.0)
		root.add_child(ring)
		for tick in range(12):
			var a := tick * TAU / 12
			var mark := MeshInstance3D.new()
			mark.mesh = BoxMesh.new()
			mark.material_override = ring.material_override
			mark.scale = Vector3(.08, .04, .45 if tick % 3 == 0 else .25)
			mark.position = Vector3(sin(a), 0, cos(a)) * (2.0 + k * 1.6)
			mark.rotation.y = a
			ring.add_child(mark)
		rings.append(ring)
	game.fx._add(root, life, func(_node: Node3D, t: float) -> void:
		for k in range(rings.size()):
			(rings[k] as Node3D).rotation.y = t * (2.0 + k) * (1.0 if k % 2 == 0 else -1.0)
			(rings[k] as Node3D).position.y = t * (.6 + k * .5))

func _god_defeat(delta: float, now: float) -> void:
	var body: CharacterBody3D = god.body
	var god_spec: Dictionary = god.spec
	var halo := Color(str(god_spec.halo))
	if not god.dead:
		god.dead = true
		god.label.text = ""
		_end_phase()
		phase = "dead"
		wave = 4
		# Echo clones fade with their god.
		for entry in foes:
			if not entry.get("scripted", false) and float(entry.health) > 0: entry.health = 0.0
		var world: int = game.selected_world
		var tuning: Dictionary = data.god
		var first := not cleared()
		var gold_amount := int(tuning.rewardGold) + int(tuning.rewardGoldPerRegion) * world
		var xp_amount := int(tuning.rewardXp) + world * 60
		# Repeat clears pay a quarter; the artifact and crystals come once per region.
		if not first:
			gold_amount /= 4
			xp_amount /= 4
		game.gold += gold_amount
		game._grant_xp(xp_amount)
		if first:
			game.inventory["item-artifact"] = mini(999, int(game.inventory.get("item-artifact", 0)) + 1)
			game.inventory["item-crystal"] = mini(999, int(game.inventory.get("item-crystal", 0)) + 3)
			_state().dungeon = true
		game.time_slow_until = 0.0
		game.fx._shockwave(body.position, 14.0, halo, 1.2, .2)
		game.fx._shockwave(body.position, 8.0, Color.WHITE, .8, .3)
		game.fx.sparks(body.position + Vector3.UP * 5.0, halo, true)
		_shake(.5)
		_banner("%s BEZWUNGEN" % str(god_spec.name).to_upper(), "+%d GOLD · +%d EP%s" % [gold_amount, xp_amount, " · ARTEFAKT" if first else ""])
		game.notice = "%s fällt! Der Ausgang am Rand der Arena ist offen." % god_spec.name
		(arena_parts.wall as ShaderMaterial).set_shader_parameter("tint", halo)
		(arena_parts.wall as ShaderMaterial).set_shader_parameter("fade", .08)
		((arena_parts.exit_tear as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("fade", 1.4)
		game._save_progress()
	# The god dissolves into light.
	god.fall = float(god.fall) + delta
	var k := clampf(float(god.fall) / 2.5, 0, 1)
	var model: Node3D = god.visual
	model.scale = Vector3.ONE * maxf(.02, 1.0 - k)
	model.visible = k < 1.0
	GodMesh.animate(parts, now, 1.0 - k, false, not game.reduced_motion)

## Map row for the gate: [position, color, size, label].
func markers() -> Array:
	if not is_instance_valid(gate): return []
	return [[gate.position, Color(str(spec().halo)), 5.0, "Hyper-Riss · %s%s" % [spec().name, " ✓" if cleared() else ""]]]

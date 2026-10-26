extends RefCounted
## Role-based look for imported actors without touching their GLBs: a fresnel rim overlay in the
## role colour on every mesh (bosses pulse), plus for bosses and camp leaders a rotating rune ring
## on the ground and rising embers. Detail follows the graphics profile; the Performance profile
## keeps only boss rims so mobile pays one extra pass at most per boss mesh.

const RimShader = preload("res://shaders/actor_rim.gdshader")
const FxShader = preload("res://shaders/power_fx.gdshader")

const ROLES := {
	"boss": {"tint": "#ff3a4a", "power": 2.0, "strength": .9, "pulse": 1.0, "min_quality": 0},
	"guardian": {"tint": "#ff6a3a", "power": 2.4, "strength": .65, "pulse": .6, "min_quality": 0},
	"elite": {"tint": "#ffa04a", "power": 2.3, "strength": .7, "pulse": .5, "min_quality": 0},
	"enemy": {"tint": "#ff8a6a", "power": 3.0, "strength": .38, "pulse": 0.0, "min_quality": 1},
	"dragon": {"tint": "", "power": 2.2, "strength": .55, "pulse": .2, "min_quality": 1},
	"hero": {"tint": "#4ff3ff", "power": 3.0, "strength": .42, "pulse": 0.0, "min_quality": 1},
	"npc": {"tint": "#7fe9a8", "power": 3.0, "strength": .4, "pulse": 0.0, "min_quality": 1},
	"animal": {"tint": "#fff1c9", "power": 3.4, "strength": .28, "pulse": 0.0, "min_quality": 1},
}

## Applies the role look to `node`. `color` overrides the role tint (dragons use their element).
static func apply(game: Node3D, node: Node3D, role: String, color: Color = Color(0, 0, 0, 0)) -> void:
	if not is_instance_valid(node) or not ROLES.has(role): return
	var spec: Dictionary = ROLES[role]
	# The procedural dragons carry their own rim and ember light; bosses only add rage and presence.
	if node.has_meta("dread_dragon") or node.has_meta("procedural_actor"):
		if role == "boss": node.set_rage(true)
		if role in ["boss", "guardian", "elite"]: _presence(game, node, Color(str(spec.tint)), role == "boss")
		return
	if int(game.quality) < int(spec.min_quality): return
	var material := ShaderMaterial.new()
	material.shader = RimShader
	material.set_shader_parameter("tint", color if color.a > 0 else Color(str(spec.tint)))
	material.set_shader_parameter("power", float(spec.power))
	material.set_shader_parameter("strength", float(spec.strength))
	material.set_shader_parameter("pulse", float(spec.pulse))
	material.set_shader_parameter("motion", 0.0 if game.reduced_motion else 1.0)
	for mesh in node.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).material_overlay = material
	if role in ["boss", "guardian", "elite"]: _presence(game, node, Color(str(spec.tint)), role == "boss")

## Ground rune ring and embers that mark a boss or leader from afar.
static func _presence(game: Node3D, node: Node3D, color: Color, large: bool) -> void:
	var holder := Node3D.new()
	holder.name = "Presence"
	node.add_child(holder)
	var scale := 1.0 / maxf(.01, node.scale.x)
	holder.scale = Vector3.ONE * scale
	var ring := TorusMesh.new()
	ring.inner_radius = (1.55 if large else 1.05)
	ring.outer_radius = (1.65 if large else 1.12)
	ring.rings = 48
	ring.ring_segments = 4
	var glow := ShaderMaterial.new()
	glow.shader = FxShader
	glow.set_shader_parameter("tint", color)
	glow.set_shader_parameter("bands", .8)
	glow.set_shader_parameter("speed", 5.0)
	glow.set_shader_parameter("fade", .7)
	for k in range(2):
		var band := MeshInstance3D.new()
		band.mesh = ring
		band.material_override = glow
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		band.position.y = .06
		band.scale = Vector3(1, .2, 1) * (1.0 if k == 0 else .72)
		holder.add_child(band)
	if int(game.quality) == 0 or game.reduced_motion: return
	var embers := CPUParticles3D.new()
	embers.amount = 24 if large else 12
	embers.lifetime = 1.8
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	embers.emission_ring_axis = Vector3.UP
	embers.emission_ring_radius = 1.5 if large else 1.0
	embers.emission_ring_inner_radius = .6
	embers.emission_ring_height = .1
	embers.direction = Vector3.UP
	embers.spread = 12.0
	embers.initial_velocity_min = .8
	embers.initial_velocity_max = 1.8
	embers.gravity = Vector3(0, .4, 0)
	embers.scale_amount_min = .5
	embers.scale_amount_max = 1.2
	var ramp := Gradient.new()
	ramp.set_color(0, color.lightened(.4))
	ramp.set_color(1, Color(color, 0))
	embers.color_ramp = ramp
	var quad := QuadMesh.new()
	quad.size = Vector2(.12, .12)
	var sprite := StandardMaterial3D.new()
	sprite.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sprite.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sprite.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sprite.vertex_color_use_as_albedo = true
	sprite.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sprite.albedo_texture = game.fx._soft_dot()
	embers.mesh = quad
	embers.material_override = sprite
	holder.add_child(embers)

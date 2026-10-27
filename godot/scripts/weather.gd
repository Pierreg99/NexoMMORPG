extends Node3D
## Region weather around the camera: snowfall over the peaks, drizzle and fireflies in the mire, ash and
## rising embers over lava, blowing sand in the desert, pollen and falling leaves in the green regions,
## sparkles and motes in the sky and Nexus regions. One or two CPU particle layers in world space follow
## the camera, so the air stays full wherever the traveler goes. Amounts follow the graphics profile;
## reduced motion stops them.

const PowerFX = preload("res://scripts/power_fx.gd")

## kind -> [count per profile (Balanced), size, colour, velocity, spread/gravity mode]
const LAYERS := {
	"snow": {"amount": 900, "size": .07, "color": "#f4f8ff", "fall": Vector3(.4, -1.6, .2), "spread": .6, "life": 9.0},
	"rain": {"amount": 1100, "size": .03, "color": "#b9c8d4", "fall": Vector3(.3, -11.0, .1), "spread": .05, "life": 2.2, "streak": true},
	"ash": {"amount": 500, "size": .06, "color": "#6b6460", "fall": Vector3(.6, -.6, .3), "spread": .8, "life": 10.0},
	"embers": {"amount": 260, "size": .05, "color": "#ff7a2a", "fall": Vector3(.2, 1.2, .1), "spread": .7, "life": 6.0, "glow": true},
	"sand": {"amount": 700, "size": .04, "color": "#e3c690", "fall": Vector3(7.0, -.3, 2.0), "spread": .25, "life": 3.5},
	"pollen": {"amount": 260, "size": .035, "color": "#fff3b0", "fall": Vector3(.25, .05, .15), "spread": 1.0, "life": 12.0, "glow": true},
	"leaves": {"amount": 140, "size": .09, "color": "#b5a03c", "fall": Vector3(.6, -.9, .3), "spread": .7, "life": 12.0},
	"fireflies": {"amount": 160, "size": .05, "color": "#d6ff7a", "fall": Vector3(0, .05, 0), "spread": 1.0, "life": 8.0, "glow": true},
	"sparkles": {"amount": 300, "size": .045, "color": "#cfc8ff", "fall": Vector3(0, .1, 0), "spread": 1.0, "life": 7.0, "glow": true},
	"motes": {"amount": 260, "size": .06, "color": "#79eaff", "fall": Vector3(0, .25, 0), "spread": 1.0, "life": 9.0, "glow": true},
	# Realms: glowing spores rising in the dark, and slow cloud wisps drifting past the plateaus.
	"spores": {"amount": 320, "size": .07, "color": "#5af0d0", "fall": Vector3(.05, .35, .05), "spread": 1.0, "life": 10.0, "glow": true},
	"clouds": {"amount": 90, "size": 2.4, "color": "#ffffff", "fall": Vector3(1.4, .02, .4), "spread": .3, "life": 16.0}}
const REGION := {"auralis": ["pollen"], "verdant": ["leaves", "pollen"], "frostspire": ["snow"], "emberforge": ["ash", "embers"],
	"tideglass": ["pollen"], "umbral": ["rain", "fireflies"], "sunscar": ["sand"], "celestial": ["sparkles"],
	"hyper-dimension": ["motes"], "quantum-realms": ["motes"], "devil-haze-sky": ["embers", "ash"], "endworld": ["ash", "sparkles"]}

var layers: Array = []

func setup(region: String, accent: Color, quality: int, kinds: Variant = []) -> void:
	name = "Weather"
	var chosen: Array = kinds if kinds is Array and not (kinds as Array).is_empty() else REGION.get(region, [])
	for kind in chosen:
		if not LAYERS.has(kind): continue
		var spec: Dictionary = LAYERS[kind]
		var particles := CPUParticles3D.new()
		particles.name = kind.capitalize()
		particles.local_coords = false
		particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		particles.emission_box_extents = Vector3(32, 14, 32)
		particles.lifetime = float(spec.life)
		particles.preprocess = float(spec.life)
		var fall: Vector3 = spec.fall
		particles.direction = fall.normalized() if fall.length() > .01 else Vector3.UP
		particles.initial_velocity_min = fall.length() * .7
		particles.initial_velocity_max = fall.length() * 1.2
		particles.spread = float(spec.spread) * 180.0
		particles.gravity = Vector3.ZERO
		particles.scale_amount_min = .6
		particles.scale_amount_max = 1.4
		var color := Color(str(spec.color))
		if kind in ["motes", "sparkles", "spores"]: color = color.lerp(accent, .5)
		var ramp := Gradient.new()
		ramp.set_color(0, Color(color, 0.0))
		ramp.add_point(.15, Color(color, .9))
		ramp.add_point(.85, Color(color, .9))
		ramp.set_color(ramp.get_point_count() - 1, Color(color, 0.0))
		particles.color_ramp = ramp
		var quad := QuadMesh.new()
		var size: float = spec.size
		quad.size = Vector2(size, size * 14.0) if spec.get("streak", false) else Vector2(size, size)
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if spec.get("streak", false) else BaseMaterial3D.BILLBOARD_PARTICLES
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.vertex_color_use_as_albedo = true
		material.albedo_texture = PowerFX._soft_dot()
		if spec.get("glow", false): material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		quad.material = material
		particles.mesh = quad
		particles.set_meta("amount", int(spec.amount))
		add_child(particles)
		layers.append(particles)
	set_quality(quality, false)

func set_quality(quality: int, reduced_motion: bool) -> void:
	for particles in layers:
		var amount: int = int(particles.get_meta("amount")) * [0, 1, 2][clampi(quality, 0, 2)] / 2
		particles.emitting = amount > 0 and not reduced_motion
		particles.visible = particles.emitting
		if amount > 0: particles.amount = amount

func follow(eye: Vector3) -> void:
	global_position = eye

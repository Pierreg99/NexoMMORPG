extends RefCounted
## Slice G1 — Hyper-Realism Rendering Controller (GL Compatibility safe).
## Provides ACES-Filmic tonemapping, physically calibrated atmosphere presets,
## height- and distance-based fog, subtle HDR glow, biome color grading, and
## shader parameter sync for terrain and water without Forward+-only features.

const PRESET_ORDER := ["golden_hour", "midday", "dusk", "starry_night", "storm"]

const PRESETS := {
	"golden_hour": {
		"label": "Goldene Stunde",
		"sun_angles": Vector3(-16.0, -42.0, 0.0),
		"sun_color": Color("#ffd099"),
		"sun_energy": 1.55,
		"zenith": Color("#214778"),
		"horizon": Color("#e4b487"),
		"cloud_tint": Color("#ffe2c4"),
		"fog_color": Color("#d4b49a"),
		"fog_density_scale": 0.95,
		"fog_aerial": 0.68,
		"fog_sun_scatter": 0.42,
		"ambient_energy": 0.54,
		"exposure": 1.06,
		"contrast": 1.08,
		"saturation": 1.12,
		"wetness": 0.08,
	},
	"midday": {
		"label": "Klares Tageslicht",
		"sun_angles": Vector3(-48.0, -30.0, 0.0),
		"sun_color": Color("#fff2de"),
		"sun_energy": 1.48,
		"zenith": Color("#1d4c8a"),
		"horizon": Color("#bed8ef"),
		"cloud_tint": Color("#f5f8fc"),
		"fog_color": Color("#b4cde4"),
		"fog_density_scale": 0.80,
		"fog_aerial": 0.64,
		"fog_sun_scatter": 0.24,
		"ambient_energy": 0.58,
		"exposure": 1.04,
		"contrast": 1.06,
		"saturation": 1.08,
		"wetness": 0.0,
	},
	"dusk": {
		"label": "Daemmerung",
		"sun_angles": Vector3(-8.5, -66.0, 0.0),
		"sun_color": Color("#ff9468"),
		"sun_energy": 1.15,
		"zenith": Color("#161b42"),
		"horizon": Color("#cf7c76"),
		"cloud_tint": Color("#e8a69e"),
		"fog_color": Color("#8e6c7c"),
		"fog_density_scale": 1.15,
		"fog_aerial": 0.58,
		"fog_sun_scatter": 0.48,
		"ambient_energy": 0.46,
		"exposure": 1.08,
		"contrast": 1.10,
		"saturation": 1.15,
		"wetness": 0.12,
	},
	"starry_night": {
		"label": "Sternennacht",
		"sun_angles": Vector3(-34.0, 48.0, 0.0),
		"sun_color": Color("#9ab8e6"),
		"sun_energy": 0.52,
		"zenith": Color("#070b1a"),
		"horizon": Color("#1d2c4a"),
		"cloud_tint": Color("#465d82"),
		"fog_color": Color("#17243b"),
		"fog_density_scale": 1.10,
		"fog_aerial": 0.42,
		"fog_sun_scatter": 0.18,
		"ambient_energy": 0.36,
		"exposure": 1.12,
		"contrast": 1.12,
		"saturation": 1.05,
		"wetness": 0.15,
	},
	"storm": {
		"label": "Gewittersturm",
		"sun_angles": Vector3(-28.0, -20.0, 0.0),
		"sun_color": Color("#98a8b8"),
		"sun_energy": 0.68,
		"zenith": Color("#1b2530"),
		"horizon": Color("#5c6d7a"),
		"cloud_tint": Color("#6e7e8c"),
		"fog_color": Color("#546470"),
		"fog_density_scale": 1.65,
		"fog_aerial": 0.72,
		"fog_sun_scatter": 0.10,
		"ambient_energy": 0.52,
		"exposure": 1.02,
		"contrast": 1.09,
		"saturation": 0.94,
		"wetness": 0.85,
	},
}

static func preset_ids() -> Array:
	return PRESET_ORDER.duplicate()

static func get_preset(preset_id: String) -> Dictionary:
	if PRESETS.has(preset_id):
		return PRESETS[preset_id]
	return PRESETS["golden_hour"]

static func is_hyperreal(quality: int) -> bool:
	return quality >= 3

## Applies GL-Compatibility-safe ACES tonemapping, atmospheric fog, HDR glow and
## biome color grading. When preset_id is empty, enhances the world's authored palette
## without overwriting realm-specific sky/sun intent.
static func apply_environment(
	environment: Environment,
	sunlight: DirectionalLight3D,
	sky_material: ShaderMaterial,
	world: Dictionary,
	quality: int,
	preset_id: String = "",
	has_terrain: bool = true
) -> void:
	if environment == null:
		return
	var hyper := is_hyperreal(quality)
	# Never enable Forward+-only features on GL Compatibility / Android.
	environment.sdfgi_enabled = false
	environment.volumetric_fog_enabled = false

	if hyper:
		environment.tonemap_mode = Environment.TONE_MAPPER_ACES
		environment.tonemap_exposure = 1.05
		environment.tonemap_white = 6.0
		environment.glow_enabled = true
		environment.glow_intensity = 0.48
		environment.glow_strength = 0.88
		environment.glow_bloom = 0.035
		environment.glow_hdr_threshold = 1.08
		environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
		environment.adjustment_enabled = true
		environment.adjustment_contrast = maxf(environment.adjustment_contrast, 1.08)
		environment.fog_aerial_perspective = maxf(environment.fog_aerial_perspective, 0.62 if has_terrain else 0.35)
		environment.fog_sun_scatter = maxf(environment.fog_sun_scatter, 0.30)
	else:
		environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		environment.tonemap_exposure = 1.0
		environment.glow_enabled = quality > 0

	if not preset_id.is_empty() and PRESETS.has(preset_id):
		var preset: Dictionary = PRESETS[preset_id]
		environment.tonemap_exposure = float(preset.exposure) if hyper else 1.0
		environment.adjustment_enabled = true
		environment.adjustment_contrast = float(preset.contrast)
		environment.adjustment_saturation = float(preset.saturation)
		environment.fog_light_color = Color(preset.fog_color)
		environment.fog_aerial_perspective = float(preset.fog_aerial)
		environment.fog_sun_scatter = float(preset.fog_sun_scatter)
		environment.ambient_light_energy = float(preset.ambient_energy)
		if has_terrain:
			environment.fog_density = clampf(environment.fog_density * float(preset.fog_density_scale), 0.0003, 0.0045)
		if sunlight != null:
			sunlight.rotation_degrees = Vector3(preset.sun_angles)
			sunlight.light_color = Color(preset.sun_color)
			sunlight.light_energy = float(preset.sun_energy)
		if sky_material != null:
			sky_material.set_shader_parameter("zenith", Color(preset.zenith))
			sky_material.set_shader_parameter("horizon", Color(preset.horizon))
			sky_material.set_shader_parameter("cloud_tint", Color(preset.cloud_tint))
			if sunlight != null:
				sky_material.set_shader_parameter("sun_direction", sunlight.transform.basis.z)
	elif world.has("biome") and hyper:
		var biome := int(world.biome)
		# Gentle biome color grading polish in Hyperreal PC mode
		if biome == 1:
			environment.adjustment_saturation = 1.03
		elif biome in [2, 9]:
			environment.adjustment_contrast = 1.11

static func apply_terrain_uniforms(material: ShaderMaterial, quality: int, wetness: float = 0.0) -> void:
	if material == null:
		return
	var hyper := 1.0 if is_hyperreal(quality) else (0.45 if quality == 2 else 0.0)
	material.set_shader_parameter("hyperreal_detail", hyper)
	material.set_shader_parameter("rain_wetness", clampf(wetness, 0.0, 1.0))
	material.set_shader_parameter("micro_detail_strength", 0.72 if is_hyperreal(quality) else 0.45)

static func apply_water_uniforms(
	material: ShaderMaterial,
	quality: int,
	sunlight: DirectionalLight3D = null,
	horizon_color: Color = Color("#aec7dc")
) -> void:
	if material == null or material.get_shader_parameter("lava") == true:
		return
	var hyper := 1.0 if is_hyperreal(quality) else (0.5 if quality == 2 else 0.0)
	material.set_shader_parameter("hyperreal_water", hyper)
	material.set_shader_parameter("sky_horizon_color", Vector3(horizon_color.r, horizon_color.g, horizon_color.b))
	if sunlight != null:
		var sun_dir := sunlight.global_transform.basis.z.normalized()
		material.set_shader_parameter("sun_direction", sun_dir)
		var sc: Color = sunlight.light_color
		material.set_shader_parameter("sun_color", Vector3(sc.r, sc.g, sc.b))

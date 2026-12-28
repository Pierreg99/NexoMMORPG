extends SceneTree
## Slice G1 — Automated contract and runtime test for Hyperreal PC profile,
## ACES tonemapping, GL Compatibility safety, and terrain/water shader parameters.

const Display = preload("res://scripts/display.gd")
const HyperRealism = preload("res://scripts/hyper_realism.gd")
const TerrainShader = preload("res://shaders/terrain.gdshader")
const CoastalShader = preload("res://shaders/coastal_water.gdshader")
const ReflectiveShader = preload("res://shaders/reflective_water.gdshader")

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition:
		push_error("HYPERREAL FAIL: " + message)
		failures += 1

func _run() -> void:
	# 1. Display profiles preserve existing 0..4 and add Hyperreal PC at index 5
	_check(Display.PROFILES.size() == 6, "Expected 6 display profiles including Hyperreal PC")
	_check(Display.PROFILES[0].name == "Akku · Android" and int(Display.PROFILES[0].quality) == 0, "Android battery profile unchanged")
	_check(Display.PROFILES[4].name == "Ultra · PC" and int(Display.PROFILES[4].quality) == 2, "Ultra PC profile unchanged")
	_check(Display.PROFILES[5].name == "Hyperreal · PC" and int(Display.PROFILES[5].quality) == 3, "Hyperreal PC profile added with quality 3")
	_check(int(Display.PROFILES[5].msaa) == 2 and is_equal_approx(float(Display.PROFILES[5].render_scale), 1.0), "Hyperreal PC uses 4x MSAA and 1.0 scale")
	_check(Display.CUSTOM == 6, "CUSTOM index updated to 6")
	_check(Display.DETAIL_NAMES.size() == 4 and Display.DETAIL_NAMES[3] == "Hyperreal", "DETAIL_NAMES includes Hyperreal")

	# 2. All 5 atmosphere presets are valid
	var presets := HyperRealism.preset_ids()
	_check(presets.size() == 5, "Expected 5 atmosphere presets")
	for pid in presets:
		var p := HyperRealism.get_preset(pid)
		_check(p.has("sun_color") and p.has("zenith") and p.has("horizon") and p.has("wetness"), "Preset %s has required keys" % pid)

	# 3. Shaders compile cleanly into ShaderMaterials
	var t_mat := ShaderMaterial.new()
	t_mat.shader = TerrainShader
	HyperRealism.apply_terrain_uniforms(t_mat, 3, 0.75)
	_check(is_equal_approx(float(t_mat.get_shader_parameter("hyperreal_detail")), 1.0), "Terrain hyperreal_detail = 1.0 at quality 3")
	_check(is_equal_approx(float(t_mat.get_shader_parameter("rain_wetness")), 0.75), "Terrain rain_wetness synced")

	var w_mat := ShaderMaterial.new()
	w_mat.shader = ReflectiveShader
	HyperRealism.apply_water_uniforms(w_mat, 3, null, Color("#99bbdd"))
	_check(is_equal_approx(float(w_mat.get_shader_parameter("hyperreal_water")), 1.0), "Water hyperreal_water = 1.0 at quality 3")

	var c_mat := ShaderMaterial.new()
	c_mat.shader = CoastalShader
	HyperRealism.apply_water_uniforms(c_mat, 1, null, Color("#99bbdd"))
	_check(is_equal_approx(float(c_mat.get_shader_parameter("hyperreal_water")), 0.0), "Water hyperreal_water = 0.0 at mobile quality 1")

	# 4. Full Game scene switches across profiles 0..5 cleanly with GL Compatibility invariants
	var game := load("res://main.tscn").instantiate() as Node3D
	game.test_mode = true
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)

	game.display.use_profile(5)
	game._apply_quality()
	_check(game.quality == 3, "Game quality is 3 under Hyperreal PC profile")
	_check(game.env != null and game.env.environment != null, "WorldEnvironment exists")
	var env_res: Environment = game.env.environment
	_check(env_res.tonemap_mode == Environment.TONE_MAPPER_ACES, "ACES tonemapper enabled in Hyperreal PC")
	_check(env_res.glow_enabled, "HDR glow enabled in Hyperreal PC")
	_check(not env_res.sdfgi_enabled and not env_res.volumetric_fog_enabled, "No Forward+-only SDFGI/VolumetricFog enabled")
	if game.terrain_material != null:
		_check(is_equal_approx(float(game.terrain_material.get_shader_parameter("hyperreal_detail")), 1.0), "Active terrain material has hyperreal_detail = 1.0")
	for wm in game.water_materials:
		if wm.get_shader_parameter("lava") != true:
			_check(is_equal_approx(float(wm.get_shader_parameter("hyperreal_water")), 1.0), "Active water material has hyperreal_water = 1.0")

	# Apply each atmosphere preset and confirm no Forward+ drift
	var sky_mat := env_res.sky.sky_material as ShaderMaterial if env_res.sky != null else null
	for pid in presets:
		HyperRealism.apply_environment(env_res, game.sunlight, sky_mat, game.worlds[game.selected_world], 3, pid, game.terrain_field != null)
		_check(not env_res.sdfgi_enabled and not env_res.volumetric_fog_enabled, "Preset %s stays GL Compatibility safe" % pid)

	# Switch back to Android battery profile (0) to verify clean downgrade
	game.display.use_profile(0)
	game._apply_quality()
	_check(game.quality == 0, "Game switches cleanly back to Android battery profile (0)")
	_check(env_res.tonemap_mode == Environment.TONE_MAPPER_FILMIC, "Filmic tonemapper restored at quality 0")
	_check(not env_res.glow_enabled, "Glow disabled at quality 0 for Android battery")

	if failures == 0:
		print("PASS: hyperreal_test (all G1 contracts verified)")
	else:
		print("FAIL: hyperreal_test (%d failures)" % failures)
	quit(1 if failures > 0 else 0)

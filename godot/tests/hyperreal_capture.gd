extends SceneTree
## Slice G1 — Renders a 1280x800 Hyperreal PC Golden Hour frame for visual verification.
## Run with: godot --path godot --script res://tests/hyperreal_capture.gd

const HyperRealism = preload("res://scripts/hyper_realism.gd")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var game := load("res://main.tscn").instantiate() as Node3D
	game.test_mode = true
	root.add_child(game)
	game.display.use_profile(5)
	game._apply_quality()
	if game.env != null and game.env.environment != null:
		var env_res: Environment = game.env.environment
		var sky_mat := env_res.sky.sky_material as ShaderMaterial if env_res.sky != null else null
		HyperRealism.apply_environment(env_res, game.sunlight, sky_mat, game.worlds[game.selected_world], 3, "golden_hour", game.terrain_field != null)
	if game.terrain_material != null:
		HyperRealism.apply_terrain_uniforms(game.terrain_material, 3, 0.12)
	for wm in game.water_materials:
		HyperRealism.apply_water_uniforms(wm, 3, game.sunlight, Color("#e4b487"))
	await process_frame
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	if img != null and img.get_width() > 0:
		var out_path := OS.get_environment("HYPERREAL_CAPTURE_OUT")
		if out_path.is_empty():
			out_path = "/tmp/nexo-g1-hyperreal.png"
		img.save_png(out_path)
		print("SAVED: %s (%dx%d)" % [out_path, img.get_width(), img.get_height()])
	quit(0)

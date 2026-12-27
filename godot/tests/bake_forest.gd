extends SceneTree
## Offline silhouettes from the same trees as the near forest. R is crown shading,
## G is wood. Use a GL display and --resolution 2048x512 --script res://tests/bake_forest.gd.
const Flora = preload("res://scripts/biome_flora.gd")

func _initialize() -> void:
	_bake.call_deferred()

func _bake() -> void:
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	var viewport := SubViewport.new()
	viewport.size = Vector2i(2048, 512)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 10.5
	camera.position = Vector3(0, 5.25, 16)
	viewport.add_child(camera)
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform bool bark;
uniform bool masked;
uniform sampler2D atlas : filter_linear_mipmap;
void fragment() {
	vec4 tex = texture(atlas, UV);
	if (masked && tex.a < 0.3) discard;
	float shade = clamp(0.7 + 0.3 * NORMAL.y, 0.36, 1.0);
	ALBEDO = bark ? vec3(0.0, 1.0, 0.0) : vec3(shade * COLOR.r, 0.0, 0.0);
}"""
	var trees := [
		Flora.broadleaf(721, Color.WHITE, Color.WHITE, 7.6, true),
		Flora.broadleaf(249, Color.WHITE, Color.WHITE, 6.7, true),
		Flora.conifer(831, Color.WHITE, Color.WHITE, false, 10.0, true),
		Flora.palm(132, Color.WHITE, Color.WHITE, 7.6),
	]
	for i in range(trees.size()):
		var tree := MeshInstance3D.new()
		tree.mesh = trees[i]
		tree.position.x = (i - 1.5) * camera.size
		viewport.add_child(tree)
		for surface in range(2):
			var mat := ShaderMaterial.new()
			mat.shader = shader
			mat.set_shader_parameter("bark", surface == 0)
			mat.set_shader_parameter("masked", surface == 1 and i != 3)
			mat.set_shader_parameter("atlas", load(Flora.CUTOUTS.conifer if i == 2 else Flora.CUTOUTS.broadleaf))
			tree.set_surface_override_material(surface, mat)
	for i in range(3): await process_frame
	await RenderingServer.frame_post_draw
	var frame := viewport.get_texture().get_image()
	if frame.is_empty():
		quit(1)
		return
	frame.resize(1024, 256, Image.INTERPOLATE_BILINEAR)
	quit(frame.save_png("res://landscape/treeline.png"))

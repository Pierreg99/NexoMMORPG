extends RefCounted
## A small, domed cornea with a recessed rim. The pupil and iris share its UVs.
## All the eyes on one animal are a single skinned surface.
const DD = preload("res://scripts/dread_dragon.gd")
const EyeShader = preload("res://shaders/animal_eye.gdshader")

static func material(spec: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = EyeShader
	mat.set_shader_parameter("iris", Color(str(spec.get("eye", "#bf8b2f"))))
	mat.set_shader_parameter("light", float(spec.get("eye_glow", 0.0)))
	mat.set_shader_parameter("pupil", spec.get("pupil", Vector2(.53, .59)))
	return mat

static func lens(surface: DD.Surface, at: Vector3, out: Vector3, width: float, height: float,
		weight: Dictionary, tier: int, tilt := 0.0) -> void:
	var basis := Basis.looking_at(-out.normalized(), Vector3.UP) * Basis(Vector3.BACK, tilt)
	var count := 14 if tier > 0 else 8
	var center := surface.add(at + basis.z * width * .51, Vector2(.5, .5), Color.WHITE, weight)
	var last := PackedInt32Array()
	for step in [Vector2(.58, .38), Vector2(.9, .18), Vector2(1.0, -.07), Vector2(.86, -.54)]:
		var row := PackedInt32Array()
		for j in count + 1:
			var a := TAU * j / count
			var uv: Vector2 = Vector2(sin(a), cos(a)) * step.x
			var p := at + basis * Vector3(width * uv.x, height * uv.y, width * step.y)
			row.append(surface.add(p, Vector2(.5, .5) + uv * .5, Color.WHITE, weight))
		if last.is_empty():
			for j in count: surface.tri(center, row[j], row[j + 1])
		else: DD._stitch(surface, row, last)
		last = row

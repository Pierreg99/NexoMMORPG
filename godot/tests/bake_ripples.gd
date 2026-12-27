extends SceneTree
# Bake a tileable linear slope/height field for wind ripples. Whole numbers of
# cycles, with the longer waves biased along the prevailing wind direction.
func _initialize() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 80013
	const SIDE := 256
	var waves := PackedVector4Array()
	for band in range(5):
		for part in range(18):
			var k := Vector2.from_angle(rng.randfn(.3, .48)) * rng.randf_range(3.0, 5.8) * pow(2.0, band)
			k = k.round()
			waves.append(Vector4(k.x, k.y, rng.randf() * TAU, 1.0 / pow(k.length(), 1.18)))
	var field := Image.create(SIDE, SIDE, false, Image.FORMAT_RGB8)
	for y in range(SIDE):
		for x in range(SIDE):
			var uv := Vector2(x, y) * (TAU / SIDE)
			var sample := Vector3.ZERO
			for wave in waves:
				var phase := wave.x * uv.x + wave.y * uv.y + wave.z
				var slope := cos(phase) * wave.w
				sample += Vector3(wave.x * slope, wave.y * slope, sin(phase) * wave.w)
			field.set_pixel(x, y, Color(.5 + sample.x * .045, .5 + sample.y * .045, .5 + sample.z * .21))
	quit(field.save_png("res://landscape/ripples.png"))

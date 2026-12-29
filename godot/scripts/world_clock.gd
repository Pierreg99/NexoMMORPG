extends RefCounted
## One shared solar clock. Each world's noon is its original authored lighting.
## The sky is deliberately updated less often than the directional light.
const DAY_SECONDS := 1800.0
const FIRE_XZ := Vector2(-1.5, 3.5)
var game: Node3D
var hour := 12.0
var running := true
var night := 0.0
var dusk := 0.0
var fire: OmniLight3D
var base := {}
var last_light := -1.0
var last_sky := -1.0

func _init(owner: Node3D) -> void:
	game = owner

func bind() -> void:
	var env: Environment = game.env.environment
	base = {"sun": game.sunlight.light_color, "energy": game.sunlight.light_energy,
		"angle": game.sunlight.rotation_degrees, "fill": game.fill_light.light_energy,
		"ambient": env.ambient_light_energy, "ambient_color": env.ambient_light_color,
		"fog": env.fog_light_color}
	fire = OmniLight3D.new()
	fire.name = "Lagerlicht"
	fire.light_color = Color("#ff9147")
	fire.omni_range = 10.0
	fire.position = hearth() + Vector3.UP * 1.15
	game.world_root.add_child(fire)
	apply(true)

func hearth() -> Vector3:
	return Vector3(FIRE_XZ.x, game._ground(FIRE_XZ.x, FIRE_XZ.y), FIRE_XZ.y)

func time_text() -> String:
	var minutes := int(hour * 60.0)
	return "%02d:%02d" % [minutes / 60, minutes % 60]

func is_night() -> bool:
	return hour >= 19.0 or hour < 5.0

func tick(delta: float) -> void:
	if not running or game.menu_open or game.photo or game.warp.active() or game.dungeons.inside(): return
	hour = fposmod(hour + delta * 24.0 / DAY_SECONDS, 24.0)
	if absf(hour - last_light) >= .006: apply()

func fog(color: Color) -> Color:
	return color.lerp(Color("#dc8e65"), dusk * .55).lerp(Color("#253b62"), night * .86)

func apply(force := false) -> void:
	if base.is_empty() or not game.dungeons.mood_saved.is_empty(): return
	last_light = hour
	var solar := cos((hour - 12.0) * TAU / 24.0)
	night = 1.0 - smoothstep(-.28, .18, solar)
	dusk = 1.0 - smoothstep(.0, .45, absf(solar))
	var env: Environment = game.env.environment
	env.ambient_light_color = base.ambient_color.lerp(Color("#97b3ef"), night * .68)
	env.ambient_light_energy = base.ambient * (1.0 - .29 * night)
	env.fog_light_color = fog(base.fog)
	var angle: Vector3 = base.angle
	angle.x = lerpf(-10.0, angle.x, absf(solar))
	angle.y += 66.0 * sin((hour - 12.0) * TAU / 24.0)
	game.sunlight.rotation_degrees = angle
	game.sunlight.light_color = base.sun.lerp(Color("#ff9958"), dusk).lerp(Color("#95b8ff"), night)
	game.sunlight.light_energy = base.energy * (1.0 - .65 * night) * (1.0 - .19 * dusk)
	game.fill_light.light_energy = base.fill * (1.0 - .44 * night)
	fire.visible = night + dusk > .05
	fire.light_energy = (night + dusk * .7) * 2.4
	# Avoid rebuilding the radiance cubemap every frame, especially on mobile.
	if force or absf(hour - last_sky) >= (.1 if game.quality == 0 else .045):
		last_sky = hour
		var sky: ShaderMaterial = env.sky.sky_material
		sky.set_shader_parameter("solar_phase", Vector2(night, dusk))
		sky.set_shader_parameter("sun_direction", game.sunlight.transform.basis.z)

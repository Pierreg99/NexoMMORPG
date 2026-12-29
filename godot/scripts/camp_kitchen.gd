extends RefCounted
## A meal is paid for once at the fire. Its timer counts active play, even if
## the sun is held still. One slot prevents stacking or wasting ingredients.
const Holo = preload("res://scripts/holo_theme.gd")
const PowerFX = preload("res://scripts/power_fx.gd")
const DURATION := 300.0
const MASTER_DURATION := 480.0
const RECIPES := [
	{"name": "Wandersuppe", "cost": ["item-food"], "effect": "+1 Leben/s nach 6 s ohne Treffer"},
	{"name": "Eisenbrühe", "cost": ["item-food", "item-potion"], "effect": "−15 % erlittener Kampfschaden"},
	{"name": "Runenbrot", "cost": ["item-food", "item-scroll"], "effect": "+12 % Schaden gegen Gegner"}
]
const SOUP := 0
const BROTH := 1
const BREAD := 2

var game: Node3D
var meal := -1
var remaining := 0.0
var status: Label
var buttons: Array[Button] = []
var sparks: CPUParticles3D

func _init(owner: Node3D) -> void:
	game = owner

func duration() -> float:
	return MASTER_DURATION if game.watch.total() >= 12 else DURATION

func to_save() -> Dictionary:
	return {"meal": meal, "seconds": remaining}

func load_save(data: Variant) -> void:
	meal = -1
	remaining = 0.0
	if not data is Dictionary: return
	var index: Variant = data.get("meal")
	var seconds: Variant = data.get("seconds")
	if not (index is float or index is int) or not (seconds is float or seconds is int): return
	if index >= 0 and index < RECIPES.size() and int(index) == index and seconds > 0 and seconds <= duration():
		meal = int(index)
		remaining = float(seconds)

func tick(delta: float) -> void:
	if meal < 0 or game.menu_open or game.photo or game.warp.active() or game.health <= 0: return
	if meal == SOUP and game.clock - game.combat.flinch_at >= 6.0:
		game.health = minf(game._max_health(game._player_level()), game.health + minf(delta, remaining))
	remaining = maxf(0, remaining - delta)
	if remaining <= 0:
		meal = -1
		game._save_progress()

func timer() -> String:
	if meal < 0: return ""
	var seconds := ceili(remaining)
	return "%s · %d:%02d" % [RECIPES[meal].name, seconds / 60, seconds % 60]

func can_pay(index: int) -> bool:
	if index < 0 or index >= RECIPES.size() or meal >= 0: return false
	for key in RECIPES[index].cost:
		if int(game.inventory.get(key, 0)) < 1: return false
	return true

func cook(index: int) -> bool:
	if not can_pay(index) or not game.watch.safe(): return false
	for key in RECIPES[index].cost:
		game.inventory[key] = int(game.inventory[key]) - 1
		if game.equipped == key and game.inventory[key] == 0:
			game.equipped = ""
			game._apply_equipment()
	meal = index
	remaining = duration()
	game.notice = "%s · %s" % [timer(), RECIPES[index].effect]
	game.soundscape.cue("glass", .4, .72)
	game._save_progress()
	game._refresh_ui()
	return true

func setup(parent: VBoxContainer) -> void:
	Holo.title(game._label("LAGERKÜCHE", parent, 16), 16)
	status = game._label("", parent, 14)
	status.add_theme_color_override("font_color", Holo.GOLD)
	for i in RECIPES.size():
		var button: Button = game._button("", parent, cook.bind(i))
		button.custom_minimum_size.y = 58
		button.add_theme_font_size_override("font_size", 14)
		buttons.append(button)

func refresh() -> void:
	var safe: bool = game.watch.safe()
	status.text = ("Eine Mahlzeit wirkt %d Spielminuten." % int(duration() / 60)) if safe else "Zum Kochen brauchst du ein sicheres Lagerfeuer."
	if meal >= 0: status.text = "%s · %s" % [timer(), RECIPES[meal].effect]
	for i in buttons.size():
		var recipe: Dictionary = RECIPES[i]
		var list := PackedStringArray()
		for key in recipe.cost:
			list.append("%s %d/1" % [game._item_label(key), int(game.inventory.get(key, 0))])
		buttons[i].text = "%s · %s\n%s" % [recipe.name, " + ".join(list), recipe.effect]
		buttons[i].disabled = not safe or not can_pay(i)

## Merge the iron parts into one draw call. All points are local to the
## existing campfire. No new physics body in the spawn clearing.
func _part(st: SurfaceTool, mesh: PrimitiveMesh, pos: Vector3, basis := Basis.IDENTITY) -> void:
	st.append_from(mesh, 0, Transform3D(basis, pos))

func _rod(st: SurfaceTool, a: Vector3, b: Vector3, radius: float) -> void:
	var rod := CylinderMesh.new()
	rod.radial_segments = 6
	rod.rings = 1
	rod.top_radius = radius
	rod.bottom_radius = radius
	rod.height = a.distance_to(b)
	_part(st, rod, (a + b) * .5, Basis(Quaternion(Vector3.UP, (b - a).normalized())))

func build() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var foot := Vector3(.91, 0, 0).rotated(Vector3.UP, i * TAU / 3.0 - .33)
		_rod(st, foot, Vector3.UP * 1.94 - foot * .09, .031)
	_rod(st, Vector3.UP * 1.48, Vector3.UP * 1.89, .017)
	var pot := CylinderMesh.new()
	pot.top_radius = .34
	pot.bottom_radius = .25
	pot.height = .32
	pot.radial_segments = 18
	_part(st, pot, Vector3.UP * 1.025)
	var rim := TorusMesh.new()
	rim.inner_radius = .317
	rim.outer_radius = .365
	rim.rings = 18
	rim.ring_segments = 6
	_part(st, rim, Vector3.UP * 1.19)
	for side in [-1, 1]:
		_rod(st, Vector3(side * .34, 1.17, 0), Vector3.UP * 1.51, .014)
	var iron := MeshInstance3D.new()
	iron.name = "Lagerküche"
	iron.mesh = st.commit()
	iron.position = game.solar.hearth()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#544841")
	material.roughness = .58
	material.metallic = .48
	iron.material_override = material
	iron.visibility_range_end = 48
	game.world_root.add_child(iron)
	sparks = CPUParticles3D.new()
	sparks.name = "Funken"
	sparks.position = Vector3.UP * .53
	sparks.amount = 18
	sparks.lifetime = 1.65
	sparks.direction = Vector3.UP
	sparks.gravity = Vector3(.19, .45, -.11)
	sparks.spread = 28
	sparks.initial_velocity_min = .32
	sparks.initial_velocity_max = 1.32
	sparks.scale_amount_min = .35
	sparks.scale_amount_max = 1
	var ramp := Gradient.new()
	ramp.set_color(0, Color("#ffdc7f"))
	ramp.set_color(1, Color(1, .2, .03, 0))
	sparks.color_ramp = ramp
	var quad := QuadMesh.new()
	quad.size = Vector2(.051, .098)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.vertex_color_use_as_albedo = true
	glow.albedo_texture = PowerFX._soft_dot()
	quad.material = glow
	sparks.mesh = quad
	iron.add_child(sparks)

func quality() -> void:
	if not is_instance_valid(sparks): return
	sparks.emitting = game.quality > 0 and not game.reduced_motion
	sparks.visible = sparks.emitting

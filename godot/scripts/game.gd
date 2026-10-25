extends Node3D
## Offline, native Godot exploration client using the shared NEXO catalogs.

const Rules = preload("res://scripts/world_rules.gd")
const TerrainShader = preload("res://shaders/terrain.gdshader")
const WaterShader = preload("res://shaders/water.gdshader")
const EnergyShader = preload("res://shaders/energy.gdshader")
const QuantumFieldShader = preload("res://shaders/quantum_field.gdshader")
const Architecture = preload("res://scripts/architecture.gd")
const RealmArt = preload("res://scripts/realm_art.gd")
const ClassArt = preload("res://scripts/class_art.gd")
const BiomeFlora = preload("res://scripts/biome_flora.gd")
const CombatRules = preload("res://scripts/combat_rules.gd")
const CombatPose = preload("res://scripts/combat_pose.gd")
const Combat = preload("res://scripts/combat.gd")
const AtmosphereShader = preload("res://shaders/atmosphere.gdshader")
const SAVE_PATH := "user://nexo_progress_v1.json"
const ANCHORS := [Vector2(6, 5), Vector2(14, -7), Vector2(-9, -10)]
const PORTAL := Vector2(16, 0)
const CAMP := Vector2(-6, 0)

var worlds: Array = []
var models: Array = []
var palettes: Array = []
var skills: Array = []
var avatars: Array = []
var items: Array = []
var model_cache: Dictionary = {}
var polished_materials: Dictionary = {}
var progress: Dictionary = {}
var inventory: Dictionary = {}
var cooldowns: Dictionary = {}
var selected_world := 0
var selected_avatar := "nexus-scout-full-pilot"
var selected_palette := -1
var selected_class := "Scout"
var class_styles: Array = []
var selected_skill := 0
var equipped := ""
var quality := 0 if OS.has_feature("android") else 1
var reduced_motion := false
var essence := 0
var xp := 0
var worldscale: Dictionary = {}
var flora: Dictionary = {}
var patrols: Array = []
var wildlife: Array = []
var patrol_random := RandomNumberGenerator.new()
var combat: RefCounted
var pose: SkeletonModifier3D
# Skill slots for keys 3 and 4 (Q uses the selected skill, 1 Shade Step, 2 Rime Barrier).
var hotbar := [1, 8]
var combat_text: Label
var stamina_bar: ProgressBar
var hotbar_select: Array = []
var health := 100.0
var shield_until := 0.0
var dash_until := 0.0
var clock := 0.0
var photo := false
var photo_snapshot: Dictionary = {}
var photo_shot := 1
var photo_clip := "Idle"
var photo_orbit := false
var photo_paused := false
var photo_target_height := 1.0
var photo_panel: PanelContainer
var photo_status: Label
var camera_arm: SpringArm3D
var capture_busy := false
var menu_open := false
var notice := "WASD / Touch · E: Anker · Q: Fähigkeit · rechte Maustaste: Kamera"
var test_mode := false
var loading := false
var test_failures := 0
var save_path := SAVE_PATH
var world_root: Node3D
var player: CharacterBody3D
var visual: Node3D
var equipment: Node3D
var camera_rig: Node3D
var camera_pitch: Node3D
var camera: Camera3D
var env: WorldEnvironment
var sunlight: DirectionalLight3D
var fill_light: DirectionalLight3D
var accent_lights: Array[OmniLight3D] = []
var water_materials: Array[ShaderMaterial] = []
var quantum_fields: Array[ShaderMaterial] = []
var quantum_panels: Array[MeshInstance3D] = []
var quantum_detail: Array[Node3D] = []
var terrain_material: ShaderMaterial
var enemies: Array = []
var animated: Array = []
var decorative: Array = []
var anchor_nodes: Array = []
var active_effects: Array = []
var touch_points: Dictionary = {}
var look_pointer := -1
var touch_buttons: Dictionary = {}
var ui: Control
var hud: PanelContainer
var hud_text: Label
var message_text: Label
var objective_text: Label
var journal_text: Label
var campaign_button: Button
var objective_marker: MeshInstance3D
var objective_caption: Label3D
var journal_signature := ""
var menu: PanelContainer
var menu_button: Button
var restore_button: Button
var world_select: OptionButton
var avatar_select: OptionButton
var palette_select: OptionButton
var class_select: OptionButton
var skill_select: OptionButton
var quality_select: OptionButton
var inventory_select: OptionButton
var movement_pad: GridContainer
var action_pad: GridContainer
var motion_check: CheckBox

func _ready() -> void:
	var smoke: bool = has_meta("run_smoke") or "--smoke-test" in OS.get_cmdline_user_args()
	test_mode = test_mode or smoke or "--visual-test" in OS.get_cmdline_user_args()
	worlds = _read_catalog("worlds", "worlds")
	models = _read_catalog("models", "models")
	palettes = _read_catalog("skins", "skins")
	skills = _read_catalog("abilities", "abilities")
	class_styles = _read_catalog("overdrive", "classes")
	var shared: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://Data/worldscale.json"))
	if shared is Dictionary: worldscale = shared
	for model in models:
		if model.category == "avatar": avatars.append(model)
		if model.category == "item": items.append(model)
	if worlds.size() != 12 or avatars.size() != 4 or skills.size() != 9 or class_styles.size()!=10 or worldscale.get("kits", {}).size() != 12:
		push_error("NEXO catalog missing: run the asset sync tool before importing/exporting.")
		get_tree().quit(2)
		return
	_bind_inputs()
	combat = Combat.new(self)
	if not test_mode: _load_progress()
	_create_player()
	_build_ui()
	_build_world()
	get_viewport().size_changed.connect(_layout_ui)
	_layout_ui()
	if smoke: _smoke_test.call_deferred()

func _read_catalog(file: String, key: String) -> Array:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://Data/" + file + ".json"))
	return data.get(key, []) if data is Dictionary else []

func _bind_inputs() -> void:
	var key_map := {
		"forward": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN],
		"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE], "sprint": [KEY_SHIFT], "interact": [KEY_E],
		"cast": [KEY_Q], "dash": [KEY_1], "shield": [KEY_2],
		"menu": [KEY_ESCAPE], "photo": [KEY_H],
		"attack": [KEY_F], "dodge": [KEY_C, KEY_ALT], "block": [KEY_CTRL, KEY_V], "lock": [KEY_TAB],
		"heal": [KEY_R], "weapon": [KEY_T], "skill3": [KEY_3], "skill4": [KEY_4]
	}
	for action in key_map:
		if not InputMap.has_action(action): InputMap.add_action(action, .18)
		for key in key_map[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
	var axes := {"forward": [JOY_AXIS_LEFT_Y, -1.0], "back": [JOY_AXIS_LEFT_Y, 1.0], "left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0]}
	for action in axes:
		var event := InputEventJoypadMotion.new()
		event.axis = axes[action][0]
		event.axis_value = axes[action][1]
		InputMap.action_add_event(action, event)
	# Gamepad: X light/hold heavy, B dodge, LT guard, RT selected skill, Y anchor/portal, R3 lock-on, D-pad heal/weapon/slots 3-4.
	var triggers := {"block": JOY_AXIS_TRIGGER_LEFT, "cast": JOY_AXIS_TRIGGER_RIGHT}
	for action in triggers:
		if not InputMap.has_action(action): InputMap.add_action(action, .18)
		var trigger := InputEventJoypadMotion.new()
		trigger.axis = triggers[action]
		trigger.axis_value = 1.0
		InputMap.action_add_event(action, trigger)
	var buttons := {"jump": JOY_BUTTON_A, "interact": JOY_BUTTON_Y, "attack": JOY_BUTTON_X, "dodge": JOY_BUTTON_B, "sprint": JOY_BUTTON_LEFT_STICK, "menu": JOY_BUTTON_START, "photo": JOY_BUTTON_BACK, "dash": JOY_BUTTON_RIGHT_SHOULDER, "shield": JOY_BUTTON_LEFT_SHOULDER,
		"lock": JOY_BUTTON_RIGHT_STICK, "heal": JOY_BUTTON_DPAD_DOWN, "weapon": JOY_BUTTON_DPAD_UP, "skill3": JOY_BUTTON_DPAD_LEFT, "skill4": JOY_BUTTON_DPAD_RIGHT}
	for action in buttons:
		var event := InputEventJoypadButton.new()
		event.button_index = buttons[action]
		InputMap.action_add_event(action, event)

func _create_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.collision_layer = 2
	player.collision_mask = 1 | 4 | BiomeFlora.FLORA_LAYER
	player.floor_snap_length = .4
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = .34
	capsule.height = 1.8
	collider.shape = capsule
	collider.position.y = .9
	player.add_child(collider)
	add_child(player)
	camera_rig = Node3D.new()
	add_child(camera_rig)
	camera_pitch = Node3D.new()
	camera_pitch.rotation.x = -.18
	camera_rig.add_child(camera_pitch)
	var arm := SpringArm3D.new()
	camera_arm = arm
	arm.spring_length = 5.4
	arm.collision_mask = 1
	camera_pitch.add_child(arm)
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 62
	arm.add_child(camera)
	_apply_avatar()

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = .72
	return material

func _energy_material(color: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = EnergyShader
	material.set_shader_parameter("tint", color)
	return material

func _texture_material(ground: String) -> StandardMaterial3D:
	var material := _material(Color.WHITE)
	var base := "res://Assets/Textures/" + ground
	if ResourceLoader.exists(base + "-diff.jpg"): material.albedo_texture = load(base + "-diff.jpg")
	if ResourceLoader.exists(base + "-nor_gl.jpg"):
		material.normal_enabled = true
		material.normal_texture = load(base + "-nor_gl.jpg")
	if ResourceLoader.exists(base + "-rough.jpg"):
		material.roughness = 1.0
		material.roughness_texture = load(base + "-rough.jpg")
		material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return material

func _terrain_material(world: Dictionary) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = TerrainShader
	var base := "res://Assets/Textures/" + str(world.ground)
	material.set_shader_parameter("albedo_map", load(base + "-diff.jpg"))
	material.set_shader_parameter("normal_map", load(base + "-nor_gl.jpg"))
	material.set_shader_parameter("roughness_map", load(base + "-rough.jpg"))
	material.set_shader_parameter("roughness_bias", -.18 if int(world.biome) == 5 else .04)
	material.set_shader_parameter("rock_albedo", load("res://Assets/Textures/dark_rock_02-diff.jpg"))
	material.set_shader_parameter("rock_normal", load("res://Assets/Textures/dark_rock_02-nor_gl.jpg"))
	# Region ground layers: patch tint, exposed-rock color and the damp shoreline band.
	var layers := {"auralis": ["#7f9a52", .55, "#a49f96"], "verdant": ["#5b8a3a", .75, "#8f9a86"],
		"frostspire": ["#dfe8ec", .2, "#8d97a3"], "tideglass": ["#d8c79a", .25, "#b7aa98"],
		"umbral": ["#4f5d3b", .5, "#77786b"], "sunscar": ["#d0a46a", .35, "#c49a72"],
		"celestial": ["#9086c4", .35, "#a8a3c0"], "emberforge": ["#4a2f26", .3, "#6d625e"],
		"devil-haze-sky": ["#5a2a2c", .35, "#7a6466"]}
	var layer: Array = layers.get(str(world.id), ["#ffffff", 0.0, "#9a98a6"])
	material.set_shader_parameter("ground_tint", Color(layer[0]))
	material.set_shader_parameter("tint_amount", layer[1])
	material.set_shader_parameter("rock_tint", Color(layer[2]))
	material.set_shader_parameter("wet_level", -.7 if int(world.biome) in [3, 5] else -100.0)
	# Snowfields are naturally bumpy: rock only shows through on genuinely steep mountain faces.
	material.set_shader_parameter("slope_start", .3 if int(world.biome) == 1 else .18)
	material.set_shader_parameter("slope_end", .5 if int(world.biome) == 1 else .36)
	return material

func _mesh(parent: Node3D, mesh: Mesh, position: Vector3, size: Vector3, material: Material = null) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = position
	instance.scale = size
	instance.material_override = material
	parent.add_child(instance)
	return instance

func _box(parent: Node3D, position: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	return _mesh(parent, BoxMesh.new(), position, size, material)

func _sphere(parent: Node3D, position: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 16
	mesh.rings = 8
	return _mesh(parent, mesh, position, size, material)

func _ring(parent: Node3D, position: Vector3, radius: float, material: Material, vertical_angle: float = 0.0) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - .09
	mesh.outer_radius = radius + .09
	mesh.rings = 40
	mesh.ring_segments = 6
	var node := _mesh(parent, mesh, position, Vector3.ONE, material)
	node.rotation.z = vertical_angle
	return node

func _model(id: String, parent: Node3D, position: Vector3, clip: String = "Idle") -> Node3D:
	var path := "res://Assets/Models/" + id + ".glb"
	var scene: PackedScene = model_cache.get(id)
	if scene == null and ResourceLoader.exists(path):
		scene = load(path)
		model_cache[id] = scene
	var node: Node3D
	if scene != null:
		node = scene.instantiate()
	else:
		node = Node3D.new()
		_sphere(node, Vector3(0, .8, 0), Vector3(.7, 1.5, .7), _material(Color.MAGENTA))
		notice = "Modelldatei fehlt: " + id
	parent.add_child(node)
	node.position = position
	node.set_meta("model_id", id)
	_polish_surfaces(node)
	_play_animation(node, clip)
	return node

func _polish_surfaces(node: Node) -> void:
	if node is MeshInstance3D:
		for surface in range(node.mesh.get_surface_count()):
			var original: Material = node.mesh.surface_get_material(surface)
			if not original is StandardMaterial3D:continue
			var key := original.get_instance_id()
			if not polished_materials.has(key):
				var material: StandardMaterial3D = original.duplicate()
				material.set_meta("nexo_surface_polish",true)
				material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				material.rim_enabled=quality>0
				material.rim=.035 if material.metallic>.5 else .09
				material.rim_tint=.15
				if material.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED:
					material.roughness=maxf(material.roughness,.38)
				material.normal_scale=minf(material.normal_scale,.7)
				polished_materials[key]=material
			node.set_surface_override_material(surface,polished_materials[key])
	for child in node.get_children():_polish_surfaces(child)

func _rim_quality(node: Node) -> void:
	if node is MeshInstance3D:
		for surface in range(node.mesh.get_surface_count()):
			var material: Material = node.get_surface_override_material(surface)
			if material is StandardMaterial3D and material.get_meta("nexo_surface_polish",false):material.rim_enabled=quality>0
	for child in node.get_children():_rim_quality(child)

func _animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer: return node
	for child in node.get_children():
		var found := _animation_player(child)
		if found != null: return found
	return null

func _play_animation(node: Node, clip: String) -> void:
	var animator := _animation_player(node)
	if animator == null or node.get_meta("clip", "") == clip: return
	for name in animator.get_animation_list():
		if name == clip or str(name).ends_with("/" + clip):
			var animation := animator.get_animation(name)
			animation.loop_mode = Animation.LOOP_LINEAR if clip in ["Idle", "Walk", "Run", "Fly", "Wave", "Loop", "Spin"] else Animation.LOOP_NONE
			animator.play(name, .15)
			node.set_meta("clip", clip)
			return

func _apply_avatar() -> void:
	if is_instance_valid(visual): visual.queue_free()
	visual = _model(selected_avatar, player, Vector3.ZERO)
	_apply_palette(visual)
	for style in class_styles:
		if style.id==selected_class:ClassArt.build(self,visual,style)
	# Procedural action poses run after the imported clips on the avatar's own skeleton.
	pose = null
	var skeletons := visual.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		pose = CombatPose.new()
		pose.name = "CombatPose"
		pose.model_root = visual
		skeletons[0].add_child(pose)
	_apply_equipment()

func _apply_palette(node: Node) -> void:
	if node is MeshInstance3D:
		for surface in range(node.mesh.get_surface_count()):
			var original: Material = node.mesh.surface_get_material(surface)
			if node.get_surface_override_material(surface)!=null:original=node.get_surface_override_material(surface)
			if original is StandardMaterial3D and selected_palette >= 0 and selected_palette < palettes.size():
				var material: StandardMaterial3D = original.duplicate()
				var slot := material.resource_name.to_lower()
				var palette: Dictionary = palettes[selected_palette].palette
				if not ("skin" in slot or "leather" in slot or "boot" in slot):
					material.albedo_color = Color(palette.secondary if "cloth" in slot or "fabric" in slot or "mantle" in slot else palette.trim if "gold" in slot or "trim" in slot else palette.primary)
				node.set_surface_override_material(surface, material)
	for child in node.get_children(): _apply_palette(child)

func _weapon_socket() -> Node3D:
	var sockets := visual.find_children("socket_hand_r","Node3D",true,false)
	if not sockets.is_empty():return sockets[0]
	# The Scout pilots expose hand bones rather than imported socket nodes.
	for skeleton in visual.find_children("*","Skeleton3D",true,false):
		for bone in ["Hand_R","hand_r"]:
			if skeleton.find_bone(bone)<0:continue
			var attachment := BoneAttachment3D.new()
			attachment.bone_name=bone
			skeleton.add_child(attachment)
			var grip := Node3D.new()
			grip.name="socket_hand_r"
			attachment.add_child(grip)
			return grip
	return null

func _apply_equipment() -> void:
	if is_instance_valid(equipment): equipment.queue_free()
	if equipped.is_empty(): return
	if equipped in ["item-riftblade","item-hellglaive"]:
		var socket := _weapon_socket()
		if socket!=null:
			equipment=_model(equipped,socket,Vector3.ZERO,"")
			var grip := equipment.find_child("socket_attach",true,false) as Node3D
			if grip!=null:equipment.position=-equipment.to_local(grip.global_position)
			return
	equipment = _model(equipped, player, Vector3(.42, 1.0, -.15), "Spin")
	# A carried-item display, not a fitted armor/retargeting system.
	equipment.scale = Vector3.ONE * .75

func _ground(x: float, z: float) -> float:
	return Rules.height(int(worlds[selected_world].biome), x, z)

func _build_world() -> void:
	if is_instance_valid(world_root):
		remove_child(world_root)
		world_root.queue_free()
	world_root = Node3D.new()
	world_root.name = "World_" + str(worlds[selected_world].id)
	add_child(world_root)
	enemies.clear()
	animated.clear()
	decorative.clear()
	active_effects.clear()
	anchor_nodes.clear()
	accent_lights.clear()
	water_materials.clear()
	quantum_fields.clear()
	quantum_panels.clear()
	quantum_detail.clear()
	patrols.clear()
	wildlife.clear()
	if combat != null: combat.reset_world()
	var world: Dictionary = worlds[selected_world]
	var accent := Color(world.accent)
	var glow := _energy_material(accent)
	var rock := _texture_material("dark_rock_02")
	terrain_material = _terrain_material(world)
	_create_terrain(world_root, terrain_material)
	_create_lighting(world)
	var random := RandomNumberGenerator.new()
	random.seed = 8171 + selected_world * 137
	var rock_shapes: Array[ArrayMesh] = []
	for variant in range(8): rock_shapes.append(_rock_mesh(8171 + variant * 137))
	for i in range(66):
		var angle := i * 2.399963
		var radius := random.randf_range(34, 76)
		var x := cos(angle) * radius
		var z := sin(angle) * radius
		var size := random.randf_range(2, 6)
		var stone := _mesh(world_root, rock_shapes[i % rock_shapes.size()], Vector3(x, _ground(x, z) + size * .12, z), Vector3(size, size * .7, size * .85), rock)
		stone.rotation = Vector3(random.randf_range(-.4, .4), angle, random.randf_range(-.3, .3))
		decorative.append(stone)
	if int(world.biome) in [2, 3, 5, 9]: _create_water(int(world.biome) in [2, 9])
	var portal_at := Vector3(PORTAL.x, _ground(PORTAL.x, PORTAL.y) + 1.5, PORTAL.y)
	_ring(world_root, portal_at, 1.9, glow, PI / 2)
	_ring(world_root, portal_at, 2.2, glow, PI / 2)
	_box(world_root, portal_at - Vector3(0, 1.5, 0), Vector3(3.8, .25, 1.6), rock)
	_accent_light(portal_at, accent)
	var progress_here := _progress_for(str(world.id))
	for i in range(3):
		var a: Vector2 = ANCHORS[i]
		var at := Vector3(a.x, _ground(a.x, a.y), a.y)
		_box(world_root, at, Vector3(1.3, .25, 1.3), rock)
		var crystal := _box(world_root, at + Vector3(0, 1.1, 0), Vector3(.48, 1.7, .48), glow)
		crystal.rotation.z = .2
		anchor_nodes.append(crystal)
		_ring(world_root, at + Vector3(0, .15, 0), .8, glow)
		_accent_light(at + Vector3.UP * 1.7, accent)
		_spawn_enemy(at + Vector3(0, .1, 2.3), false, i)
		if (int(progress_here.get("defeated", 0)) | int(progress_here.anchors)) & (1 << i): enemies[i].health = 0.0
	if str(world.id) == "endworld":
		_spawn_enemy(portal_at + Vector3(-3.5, -1.4, 0), true, 3)
		if progress_here.get("boss_defeated", false) or progress_here.claimed: enemies[3].health = 0.0
	objective_marker = _ring(world_root, Vector3.ZERO, 1.15, _energy_material(Color("#f5d38b")))
	objective_caption = Label3D.new()
	objective_caption.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	objective_caption.font_size = 32
	objective_caption.pixel_size = .006
	objective_caption.modulate = Color("#ffe3aa")
	world_root.add_child(objective_caption)
	_model(str(world.dragon), world_root, Vector3(6, _ground(6, -6), -6)).rotation.y = 2.8
	var mounts := ["mount-tidestrider", "mount-emberhound", "mount-tidestrider-blocky"]
	_model(mounts[selected_world % 3], world_root, Vector3(-11, _ground(-11, 5), 5))
	if selected_world >= 8:
		var visitors := ["terragon", "nyxflame", "pyrax-blocky", "sylvara-blocky"]
		_model(visitors[selected_world - 8], world_root, Vector3(-17, _ground(-17, 6), 6))
	var fauna := "fauna-frog" if int(world.biome) in [3, 5] else "fauna-beetle" if int(world.biome) == 4 else "fauna-fox"
	_model(fauna, world_root, Vector3(-10, _ground(-10, -6.5), -6.5))
	_model("fauna-bird", world_root, Vector3(3, _ground(3, 9.5) + 4.2, 9.5), "Fly")
	var camp := ["prop-crate", "prop-barrel", "prop-signpost", "prop-lantern", "prop-banner", "prop-campfire", "prop-chest"]
	var clips := ["", "", "", "", "Wave", "Loop", ""]
	for i in range(camp.size()):
		var x := -4.5 + (i % 3) * 1.5
		var z := 2.0 + (i / 3) * 1.5
		_model(camp[i], world_root, Vector3(x, _ground(x, z), z), clips[i])
	_create_landmarks(int(world.biome), glow, rock, random)
	_create_flora(world)
	_spawn_patrols()
	_spawn_wildlife()
	player.position = Vector3(-6, _ground(-6, 0) + .2, 0)
	player.velocity = Vector3.ZERO
	camera_rig.rotation.y = -PI / 2
	_apply_quality()
	_refresh_ui()

func _create_terrain(parent: Node3D, material: Material) -> void:
	# Indexed 128 x 128 grid (1.25 m cells): four times the triangles of the former
	# 64-cell mesh with shared vertices and smooth normals.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGMENTS := 128
	const SPAN := 160.0
	for z in range(SEGMENTS + 1):
		for x in range(SEGMENTS + 1):
			var px := (float(x) / SEGMENTS - .5) * SPAN
			var pz := (float(z) / SEGMENTS - .5) * SPAN
			surface.set_uv(Vector2(px, pz) / 6.0)
			surface.add_vertex(Vector3(px, _ground(px, pz), pz))
	for z in range(SEGMENTS):
		for x in range(SEGMENTS):
			var i := z * (SEGMENTS + 1) + x
			for index in [i, i + 1, i + SEGMENTS + 1, i + 1, i + SEGMENTS + 2, i + SEGMENTS + 1]: surface.add_index(index)
	surface.generate_normals()
	surface.generate_tangents()
	var terrain := MeshInstance3D.new()
	terrain.name = "Terrain"
	terrain.mesh = surface.commit()
	terrain.material_override = material
	parent.add_child(terrain)
	terrain.create_trimesh_collision()

func _rock_mesh(seed_value: int) -> ArrayMesh:
	# Reused, deformed geometry gives rocks actual broken silhouettes and a grounded base.
	var sphere := SphereMesh.new()
	sphere.radius = .5
	sphere.height = 1
	sphere.radial_segments = 24
	sphere.rings = 14
	var arrays := sphere.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 3.8
	for index in range(vertices.size()):
		var point := vertices[index]
		var detail := noise.get_noise_3dv(point)
		point *= .9 + detail * .38
		point.x += point.y * .16
		point.y = maxf(point.y, -.32)
		vertices[index] = point
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var surface := SurfaceTool.new()
	surface.create_from(mesh, 0)
	surface.generate_normals()
	surface.generate_tangents()
	return surface.commit()

func _create_lighting(world: Dictionary) -> void:
	env = WorldEnvironment.new()
	var environment := Environment.new()
	var sky := Sky.new()
	var sky_material := ShaderMaterial.new()
	sky_material.shader=AtmosphereShader
	var biome := int(world.biome)
	var sky_colors := {
		0: ["#305978", "#b6c9b7"], 1: ["#425e7a", "#dae4e5"],
		2: ["#311f32", "#b37562"], 3: ["#285c83", "#b9d9d8"],
		4: ["#496078", "#ddc59b"], 5: ["#263943", "#718986"],
		6: ["#211e4a", "#a29ac3"], 7: ["#0c102d", "#605c86"],
		8: ["#051a32", "#497e8c"], 9: ["#210e2c", "#b06b69"],
		10: ["#100f25", "#756386"]}
	sky_material.set_shader_parameter("zenith",Color(sky_colors[biome][0]))
	sky_material.set_shader_parameter("horizon",Color(sky_colors[biome][1]))
	sky_material.set_shader_parameter("cloud_tint",Color("#d9e1ea") if biome<7 else Color(sky_colors[biome][1]).lightened(.25))
	sky_material.set_shader_parameter("cloud_detail",quality>0)
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_256 if quality == 2 else Sky.RADIANCE_SIZE_128
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.ambient_light_color = Color("#b5c5dc") if biome >= 6 else Color("#c2d1ce")
	environment.ambient_light_sky_contribution = .55
	environment.ambient_light_energy = .62 if biome >= 6 else .58
	environment.fog_enabled = true
	environment.fog_light_color = Color(world.fog)
	environment.fog_density = .005 if biome in [5, 9] else .002
	environment.fog_sky_affect = .10
	environment.fog_sun_scatter = .15
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = environment
	world_root.add_child(env)
	sunlight = DirectionalLight3D.new()
	sunlight.rotation_degrees = Vector3(-28 if biome >= 6 else -38, -35, 0)
	sunlight.light_energy = 1.0 if biome >= 6 else 1.4
	sunlight.light_color = Color("#ffad7a") if biome in [2, 9] else Color("#f5e7cf")
	sunlight.directional_shadow_max_distance = 45
	world_root.add_child(sunlight)
	sky_material.set_shader_parameter("sun_direction",sunlight.transform.basis.z)
	fill_light = DirectionalLight3D.new()
	fill_light.rotation_degrees = Vector3(-24, 145, 0)
	fill_light.light_color = Color("#8cb8e8") if biome != 9 else Color("#b5a2ed")
	fill_light.light_energy = .36 if biome >= 6 else .30
	fill_light.shadow_enabled = false
	world_root.add_child(fill_light)

func _accent_light(position: Vector3, color: Color) -> void:
	var light := OmniLight3D.new()
	light.position = position
	light.light_color = color
	light.light_energy = .7
	light.omni_range = 6.5
	light.omni_attenuation = 1.6
	light.shadow_enabled = false
	world_root.add_child(light)
	accent_lights.append(light)

func _point(value: Array) -> Vector2:
	return Vector2(float(value[0]), float(value[1]))

func _patrol_homes() -> Array:
	var homes: Array = []
	for home in worldscale.patrol.homes: homes.append(_point(home))
	return homes

func _flora_zones() -> Array:
	# [center, clearance for trees/rocks, clearance for grass/flowers] keep objectives readable.
	var zones: Array = []
	for clearing in worldscale.clearings: zones.append([_point(clearing.at), float(clearing.large), float(clearing.small)])
	for home in _patrol_homes(): zones.append([home, float(worldscale.patrol.clearing), 0.0])
	return zones

func _flora_paths() -> Array:
	# Trails from camp to every anchor and the portal: trees keep their distance, grass leaves a track.
	var trails: Dictionary = worldscale.trails
	var paths: Array = []
	for target in trails.to: paths.append([_point(trails.from), _point(target), float(trails.large), float(trails.small)])
	return paths

func _create_flora(world: Dictionary) -> void:
	var biome := str(int(world.biome))
	var boxes: Array = []
	if worldscale.landmarkBoxes.has(biome):
		var box: Array = worldscale.landmarkBoxes[biome]
		boxes.append(Rect2(box[0], box[1], box[2], box[3]))
	var water: Dictionary = worldscale.water.get(biome, {})
	flora = BiomeFlora.build(self, worldscale, world, selected_world, _flora_zones(), _flora_paths(), boxes, water)

func _patrol_kind() -> Dictionary:
	var biome := int(worlds[selected_world].biome)
	for kind in worldscale.patrol.kinds:
		if kind.biomes.is_empty() or float(biome) in kind.biomes: return kind
	return worldscale.patrol.kinds[-1]

func _spawn_patrols() -> void:
	patrol_random.seed = 4049 + selected_world * 61
	var kind := _patrol_kind()
	var rules: Dictionary = worldscale.patrol
	var homes := _patrol_homes()
	for i in range(int(rules.countByRegion[selected_world])):
		var home2: Vector2 = homes[i]
		var home := Vector3(home2.x, _ground(home2.x, home2.y) + .1, home2.y)
		var body := CharacterBody3D.new()
		body.name = "Patrol_%d" % i
		body.collision_layer = 4
		body.collision_mask = 1 | 2 | 4 | BiomeFlora.FLORA_LAYER
		body.floor_snap_length = .4
		var collider := CollisionShape3D.new()
		var capsule := CapsuleShape3D.new()
		capsule.radius = .4
		capsule.height = 1.4
		collider.shape = capsule
		collider.position.y = .7
		body.add_child(collider)
		world_root.add_child(body)
		body.position = home
		var model := _model(str(kind.model), body, Vector3.ZERO)
		model.scale = Vector3.ONE * float(kind.scale)
		var label := Label3D.new()
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position.y = 2.0
		label.font_size = 26
		label.pixel_size = .006
		label.modulate = Color("#ffd2b0")
		body.add_child(label)
		var max_health := float(rules.baseHealth) + float(rules.healthPerRegion) * selected_world
		patrols.append({"body": body, "visual": model, "health": max_health, "max_health": max_health, "home": home,
			"attack_at": 0.0, "root_until": 0.0, "label": label, "dead": false, "respawn_at": 0.0,
			"target": home, "wander_at": 0.0, "name": str(kind.name), "level": 1 + selected_world * 2, "damage": float(rules.baseDamage) + float(rules.damagePerRegion) * selected_world})

func _spawn_wildlife() -> void:
	# Ambient, non-hostile animals roam the outer meadow; birds circle above the district.
	var biome := int(worlds[selected_world].biome)
	var ground_kind := "fauna-frog" if biome in [3, 5] else "fauna-beetle" if biome in [4, 2, 9] else "fauna-fox"
	var clip := "Hop" if ground_kind == "fauna-frog" else "Walk"
	var random := RandomNumberGenerator.new()
	random.seed = 777 + selected_world
	for i in range(5):
		var center := Vector2.ZERO
		for attempt in range(24):
			var angle := random.randf() * TAU
			center = Vector2(cos(angle), sin(angle)) * random.randf_range(26, 44)
			# Keep the herd on dry land, clear of lava basins and the landmark districts.
			if _ground(center.x, center.y) > -.2 and not (biome in [2, 9] and center.x > 20) and not (biome >= 6 and center.x > 22): break
		var node := _model(ground_kind, world_root, Vector3(center.x, _ground(center.x, center.y), center.y), clip)
		wildlife.append({"node": node, "center": center, "phase": random.randf() * TAU, "radius": random.randf_range(3, 6), "speed": random.randf_range(.12, .2), "flying": false})
	for i in range(3):
		var node := _model("fauna-bird", world_root, Vector3.ZERO, "Fly")
		wildlife.append({"node": node, "center": Vector2(random.randf_range(-10, 10), random.randf_range(-10, 10)), "phase": i * 2.1, "radius": 14.0 + i * 6.0, "speed": .22 - i * .04, "flying": true, "height": 9.0 + i * 2.5})
	_place_wildlife(0.0)

func _place_wildlife(seconds: float) -> void:
	for entry in wildlife:
		if not is_instance_valid(entry.node): continue
		var a: float = entry.phase + seconds * float(entry.speed)
		var at: Vector2 = entry.center + Vector2(cos(a), sin(a)) * float(entry.radius)
		var y := _ground(at.x, at.y) + (float(entry.height) if entry.flying else 0.0)
		entry.node.position = Vector3(at.x, y, at.y)
		entry.node.rotation.y = -a + (0.0 if entry.speed > 0 else PI)

func _create_water(lava: bool) -> void:
	var material := ShaderMaterial.new()
	material.shader = WaterShader
	material.set_shader_parameter("tint", Color(1, .23, .025, 1) if lava else Color(.035, .24, .29, .82))
	material.set_shader_parameter("lava", lava)
	if lava:
		material.set_shader_parameter("crust_albedo", load("res://Assets/Textures/dark_rock_02-diff.jpg"))
		material.set_shader_parameter("crust_normal", load("res://Assets/Textures/dark_rock_02-nor_gl.jpg"))
	water_materials.append(material)
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(70, 140) if lava else Vector2(4000, 4000)
	mesh.subdivide_width = 24
	mesh.subdivide_depth = 24
	# The lava basin begins outside the 24 m walking radius; the water extends to fogged distance.
	_mesh(world_root, mesh, Vector3(61, .65, 0) if lava else Vector3(0, -.7, 0), Vector3.ONE, material)

func _create_landmarks(biome: int, glow: Material, rock: Material, random: RandomNumberGenerator) -> void:
	RealmArt.build(self,biome,rock,glow)
	if biome == 7:
		for layer in range(4):
			var group := Node3D.new()
			group.position = Vector3(30, 13 + layer * 1.9, 0)
			group.rotation = Vector3(layer * .38, layer * .54, layer * .29)
			world_root.add_child(group)
			var radius := 4.6 - layer * .65
			for axis in range(3):
				for a in [-1, 1]:
					for b in [-1, 1]:
						var at := Vector3.ZERO
						var scale_vector := Vector3.ONE * .07
						at[(axis + 1) % 3] = a * radius
						at[(axis + 2) % 3] = b * radius
						scale_vector[axis] = radius * 2
						_box(group, at, scale_vector, glow)
			_animate(group, .12 + layer * .025)
	elif biome == 8:
		_create_quantum_architecture(glow, rock)
		var core := SphereMesh.new()
		core.radial_segments = 48
		core.rings = 24
		_mesh(world_root, core, Vector3(29, 15, 0), Vector3.ONE * 3, glow)
		for i in range(5):
			var orbit := Node3D.new()
			world_root.add_child(orbit)
			orbit.position = Vector3(29, 15, 0)
			orbit.rotation = Vector3(i * .58, 0, i * .66)
			_ring(orbit, Vector3.ZERO, 5.5, glow)
			_sphere(orbit, Vector3(5.5, 0, 0), Vector3.ONE * .8, glow)
			_animate(orbit, .2 + i * .025)
	elif biome in [9, 10]:
		var eclipse := Node3D.new()
		world_root.add_child(eclipse)
		eclipse.position = Vector3(38, 24, 0)
		_ring(eclipse, Vector3.ZERO, 8.5 if biome == 10 else 6.2, glow, PI / 2)
		_sphere(eclipse, Vector3.ZERO, Vector3.ONE * (14 if biome == 10 else 10), _material(Color("#191320")))
		for i in range(14):
			var angle := i * 2.399963
			var radius := random.randf_range(30, 65)
			var island := Node3D.new()
			world_root.add_child(island)
			island.position = Vector3(cos(angle) * radius, random.randf_range(8, 18), sin(angle) * radius)
			var underside := _mesh(island,_rock_mesh(301+i),Vector3.ZERO,Vector3(5,3,5),rock)
			underside.rotation.z = PI
			_mesh(island,Architecture.beveled_box(Vector3(4.5,.35,4.5),.07),Vector3(0,1.4,0),Vector3.ONE,rock)
			_animate(island, .04)
	if biome >= 7:
		for i in range(24):
			var mote := _sphere(world_root, Vector3(random.randf_range(-24, 36), random.randf_range(2, 16), random.randf_range(-28, 28)), Vector3.ONE * .12, glow)
			_animate(mote, .3)
			decorative.append(mote)

func _animate(node: Node3D, speed: float) -> void:
	animated.append({"node": node, "position": node.position, "rotation": node.rotation, "speed": speed})

func _create_quantum_architecture(glow: Material, rock: Material) -> void:
	var deck_material := _texture_material("metal_plate")
	deck_material.metallic=.7
	var alloy := _material(Color("#95abb7"))
	alloy.albedo_color=Color("#95abb7")
	alloy.metallic = .78
	alloy.normal_enabled=true
	alloy.normal_texture=load("res://Assets/Textures/alloy-normal.png")
	alloy.normal_scale = .35
	alloy.roughness=1
	alloy.roughness_texture=load("res://Assets/Textures/alloy-roughness.png")
	alloy.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
	var dark := _material(Color("#14202b"))
	var deck := Architecture.deck()
	var column := Architecture.beveled_box(Vector3(.3,4,.3),.035)
	var module := Architecture.beveled_box(Vector3(1.6,1.85,1.6),.075)
	var hatch := Architecture.beveled_box(Vector3(.045,1.12,1.1),.012)
	var bolt := CylinderMesh.new()
	bolt.radial_segments=6
	bolt.top_radius=.045
	bolt.bottom_radius=.045
	bolt.height=.035
	var violet := _energy_material(Color("#b195ff"))
	# A landmark district outside the walking radius: six floating research terraces.
	var terrace := CylinderMesh.new()
	terrace.top_radius = 4.2
	terrace.bottom_radius = 3.2
	terrace.height = .9
	terrace.radial_segments = 6
	for i in range(6):
		var group := Node3D.new()
		world_root.add_child(group)
		var angle := (i-2.5)*.42
		group.position = Vector3(34+cos(angle)*9, 5+(i%3)*2.0, sin(angle)*25)
		_mesh(group, terrace, Vector3.ZERO, Vector3.ONE, alloy)
		_mesh(group,deck,Vector3(0,.45,0),Vector3.ONE,deck_material)
		var fasteners := Node3D.new()
		group.add_child(fasteners)
		quantum_detail.append(fasteners)
		for j in range(12):
			var a := j*TAU/12
			_mesh(fasteners,bolt,Vector3(cos(a)*3.25,.55,sin(a)*3.25),Vector3.ONE,dark)
		_ring(group, Vector3(0,.5,0), 3.4, violet if i%2 else glow)
		_box(group, Vector3(0,-1.4,0), Vector3(.5,2,.5), glow)
		for side in [-1,1]:
			_mesh(group,column,Vector3(side*2.2,2.1,0),Vector3.ONE,alloy)
			var brace := _mesh(group,column,Vector3(side*1.55,1.5,0),Vector3(.55,.8,.55),alloy)
			brace.rotation.z=side*.4
			_box(group, Vector3(side*2.2,2.1,.18), Vector3(.07,3.6,.07), glow)
		_animate(group,.012 if i%2 else -.012)
	# Twin pylons frame the central orbital core without occupying the playable camp.
	for side in [-1,1]:
		var x := 29.0
		var z: float = side*13.0
		var floor_y := _ground(x,z)
		_box(world_root,Vector3(x,floor_y+6,z),Vector3(1.2,12,1.2),dark)
		for segment in range(6):
			var y := floor_y+1+segment*2
			_mesh(world_root,module,Vector3(x,y,z),Vector3.ONE,alloy)
			_mesh(world_root,hatch,Vector3(x-.81,y,z),Vector3.ONE,dark)
			var detail := Node3D.new()
			world_root.add_child(detail)
			quantum_detail.append(detail)
			for row in range(5):_box(detail,Vector3(x-.84,y-.32+row*.16,z),Vector3(.035,.028,.68),alloy)
			for dy in [-.46,.46]:
				for dz in [-.43,.43]:
					var head := _mesh(detail,bolt,Vector3(x-.85,y+dy,z+dz),Vector3.ONE,alloy)
					head.rotation.z=PI/2
		_box(world_root, Vector3(x-.83,floor_y+6,z+.68), Vector3(.06,10,.07), dark)
		_box(world_root, Vector3(x-.865,floor_y+6,z+.68), Vector3(.025,10,.045), violet)
		_ring(world_root, Vector3(x,floor_y+12,z), 2.3, glow)
		var material := ShaderMaterial.new()
		material.shader = QuantumFieldShader
		material.set_shader_parameter("tint", Color("#8acfff") if side<0 else Color("#b195ff"))
		quantum_fields.append(material)
		var mesh := QuadMesh.new()
		mesh.size = Vector2(12,9)
		var field := _mesh(world_root,mesh,Vector3(33,floor_y+7,side*7),Vector3.ONE,material)
		field.rotation.y = PI/2
		quantum_panels.append(field)
	# Grounded hexagonal bases make the three existing objectives readable.
	var base := CylinderMesh.new()
	base.top_radius = 1.5
	base.bottom_radius = 1.8
	base.height = .22
	base.radial_segments = 6
	for point in ANCHORS:
		var at := Vector3(point.x,_ground(point.x,point.y)-.12,point.y)
		_mesh(world_root,base,at,Vector3.ONE,rock)
		_ring(world_root,at+Vector3.UP*.15,1.65,violet)

func _spawn_enemy(position: Vector3, boss: bool, anchor: int) -> void:
	var body := CharacterBody3D.new()
	body.collision_layer = 4
	body.collision_mask = 1 | 2 | 4 | BiomeFlora.FLORA_LAYER
	body.floor_snap_length = .4
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = .55 if boss else .36
	capsule.height = 2.5 if boss else 1.6
	collider.shape = capsule
	collider.position.y = capsule.height * .5
	body.add_child(collider)
	world_root.add_child(body)
	body.position = position
	var infernal: bool = int(worlds[selected_world].biome) in [2,9,10]
	var model_id := ("enemy-abyssal-archon" if boss else "enemy-infernal-sentinel") if infernal else ("enemy-bogwraith" if boss else "enemy-shardling")
	var model := _model(model_id, body, Vector3.ZERO)
	if boss and not infernal: model.scale = Vector3.ONE * 1.5
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 3.0 if boss else 2.0
	label.font_size = 28
	label.pixel_size = .006
	body.add_child(label)
	enemies.append({"body": body, "visual": model, "health": 300.0 if boss else 70.0, "max_health": 300.0 if boss else 70.0, "home": position, "attack_at": 0.0, "root_until": 0.0, "boss": boss, "anchor": anchor, "label": label, "dead": false})

func _physics_process(delta: float) -> void:
	if player == null or worlds.is_empty(): return
	clock += delta
	var direction := Input.get_vector("left", "right", "forward", "back")
	for entry in touch_points.values():
		match entry.action:
			"forward": direction.y -= 1
			"back": direction.y += 1
			"left": direction.x -= 1
			"right": direction.x += 1
	direction = direction.limit_length()
	if menu_open or photo or health <= 0: direction = Vector2.ZERO
	var moving := camera_rig.global_basis * Vector3(direction.x, 0, direction.y)
	moving.y = 0
	moving = moving.normalized()
	var sprint := Input.is_action_pressed("sprint") or _touch_held("sprint")
	combat.update(delta, moving)
	if combat.dodging():
		player.velocity.x = combat.dodge_dir.x * CombatRules.DODGE_SPEED
		player.velocity.z = combat.dodge_dir.z * CombatRules.DODGE_SPEED
	elif clock >= dash_until:
		# Accelerate toward the target speed instead of snapping; actions slow the traveler down.
		var speed: float = (7.0 if sprint and not combat.blocking else 4.2) * combat.move_factor()
		var planar_velocity := Vector2(player.velocity.x, player.velocity.z).move_toward(Vector2(moving.x, moving.z) * speed, (30.0 if moving.length_squared() > .01 else 38.0) * delta)
		player.velocity.x = planar_velocity.x
		player.velocity.z = planar_velocity.y
	if not player.is_on_floor(): player.velocity.y -= 18 * delta
	if not menu_open and not photo and (Input.is_action_just_pressed("jump") or _touch_held("jump")) and player.is_on_floor(): player.velocity.y = 6
	player.move_and_slide()
	var planar := Vector2(player.position.x, player.position.z)
	if planar.length() > Rules.WALK_RADIUS:
		planar = planar.limit_length(Rules.WALK_RADIUS)
		player.position.x = planar.x
		player.position.z = planar.y
	if player.position.y < _ground(player.position.x, player.position.z) - 2:
		player.position.y = _ground(player.position.x, player.position.z) + .2
	var previous_yaw := visual.rotation.y
	if not combat.lock_target.is_empty() and (combat.blocking or combat.attacking() or moving.length_squared() > .01) and not combat.dodging():
		var to_target: Vector3 = combat.lock_target.body.position - player.position
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(to_target.x, to_target.z), minf(1, delta * 14))
	elif moving.length_squared() > .01 and not combat.attacking() and not combat.dodging():
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(moving.x, moving.z), minf(1, delta * 12))
	# Bank into turns in proportion to speed; the pose layer adds the action on top of the clips.
	var turn_rate := wrapf(visual.rotation.y - previous_yaw, -PI, PI) / maxf(delta, .001)
	var planar_speed := Vector2(player.velocity.x, player.velocity.z).length()
	visual.rotation.z = lerpf(visual.rotation.z, clampf(-turn_rate * .05 * planar_speed / 7.0, -.22, .22), minf(1, delta * 8))
	combat.update_pose(pose, delta)
	if photo:
		_play_animation(visual, photo_clip)
		var animator := _animation_player(visual)
		if animator != null: animator.speed_scale = 0.0 if photo_paused else 1.0
		camera_rig.position = player.position + Vector3(0, photo_target_height, 0)
		if photo_orbit and not reduced_motion: camera_rig.rotation.y += delta * .14
	else:
		# Clip choice and playback rate follow the actual ground speed, so feet do not slide while accelerating.
		var clip := "Run" if planar_speed > 5.3 else "Walk" if planar_speed > .35 else "Idle"
		_play_animation(visual, clip)
		var animator := _animation_player(visual)
		if animator != null: animator.speed_scale = 1.0 if clip == "Idle" else clampf(planar_speed / (7.0 if clip == "Run" else 4.2), .65, 1.3)
		camera_rig.position = player.position + Vector3(0, 1.5, 0)
		if not combat.lock_target.is_empty() and not menu_open:
			var to_lock: Vector3 = combat.lock_target.body.position - player.position
			camera_rig.rotation.y = lerp_angle(camera_rig.rotation.y, atan2(-to_lock.x, -to_lock.z), minf(1, delta * 5))
	if not menu_open:
		var right := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
		if right.length() > .18: _look(right * delta * 2.5)
	if not photo and not menu_open:
		_update_enemies(delta)
		_update_patrols(delta)
	_refresh_ui()

func _process(delta: float) -> void:
	for material in quantum_fields: material.set_shader_parameter("animation_seconds", clock)
	for material in water_materials: material.set_shader_parameter("animation_seconds", clock)
	BiomeFlora.animate(flora, clock)
	if combat != null and camera != null: combat.animate(delta)
	if not reduced_motion: _place_wildlife(clock)
	for index in range(animated.size()):
		var entry: Dictionary = animated[index]
		if not is_instance_valid(entry.node): continue
		entry.node.position = entry.position + Vector3(0, 0 if reduced_motion else sin(clock * .6 + index) * .65, 0)
		entry.node.rotation = entry.rotation if reduced_motion else entry.rotation + Vector3(clock * entry.speed, clock * entry.speed * .7, 0)
	for effect in active_effects.duplicate():
		if not is_instance_valid(effect.node): active_effects.erase(effect); continue
		effect.age += delta
		var p: float = clampf(effect.age / effect.duration, 0, 1)
		effect.node.scale = Vector3.ONE * (1.0 if reduced_motion else lerpf(.5, effect.radius, p))
		effect.node.position.y = effect.position.y + sin(p * PI) * .4
		if p >= 1:
			effect.node.queue_free()
			active_effects.erase(effect)

func _update_enemies(delta: float) -> void:
	for enemy in enemies:
		var body: CharacterBody3D = enemy.body
		if enemy.health <= 0:
			enemy.label.text = ""
			if not enemy.dead:
				enemy.dead = true
				body.collision_layer = 0
				body.collision_mask = 1
				_play_animation(enemy.visual, "Death")
			continue
		enemy.label.text = ("Nexus-Wächter" if enemy.boss else "Ankerwächter") + " · %d" % int(enemy.health)
		var distance := body.position.distance_to(player.position)
		var destination: Vector3 = player.position if distance < 7 and health > 0 else enemy.home
		if body.position.distance_to(enemy.home) > 16: destination = enemy.home
		var move := destination - body.position
		move.y = 0
		var chase := move.length() > 1.5 and clock >= float(enemy.root_until)
		body.velocity.x = move.normalized().x * 2.2 if chase else 0.0
		body.velocity.z = move.normalized().z * 2.2 if chase else 0.0
		if not body.is_on_floor(): body.velocity.y -= delta * 18
		body.move_and_slide()
		if chase: enemy.visual.rotation.y = atan2(move.x, move.z)
		if distance < 1.9 and clock >= float(enemy.attack_at) and health > 0:
			enemy.attack_at = clock + (1.1 if enemy.boss else 1.6)
			_play_animation(enemy.visual, "Attack_A")
			combat.receive_hit(24.0 if enemy.boss else 12.0, enemy)
		elif clock > float(enemy.attack_at) - 1:
			_play_animation(enemy.visual, "Walk" if chase else "Idle")

func _update_patrols(delta: float) -> void:
	for patrol in patrols:
		var body: CharacterBody3D = patrol.body
		if patrol.health <= 0:
			patrol.label.text = ""
			if not patrol.dead:
				patrol.dead = true
				patrol.respawn_at = clock + float(worldscale.patrol.respawnSeconds)
				body.collision_layer = 0
				body.collision_mask = 1
				_play_animation(patrol.visual, "Death")
			elif clock >= float(patrol.respawn_at):
				# Wild patrols return after a while; campaign guardians never do.
				patrol.dead = false
				patrol.health = patrol.max_health
				body.position = patrol.home
				body.collision_layer = 4
				body.collision_mask = 1 | 2 | 4 | BiomeFlora.FLORA_LAYER
				_play_animation(patrol.visual, "Idle")
			continue
		patrol.label.text = "%s · Stufe %d · %d" % [patrol.name, patrol.level, int(patrol.health)]
		var distance := body.position.distance_to(player.position)
		var home: Vector3 = patrol.home
		var aggro := distance < float(worldscale.patrol.aggroMetres) and health > 0 and body.position.distance_to(home) < float(worldscale.patrol.leashMetres)
		if not aggro and clock >= float(patrol.wander_at):
			var a := patrol_random.randf() * TAU
			var r := patrol_random.randf_range(0, float(worldscale.patrol.wanderMetres))
			patrol.target = home + Vector3(cos(a) * r, 0, sin(a) * r)
			patrol.wander_at = clock + patrol_random.randf_range(3, 6)
		var destination: Vector3 = player.position if aggro else patrol.target
		var move := destination - body.position
		move.y = 0
		var moving := move.length() > (1.5 if aggro else .4) and clock >= float(patrol.root_until)
		var speed := 2.6 if aggro else 1.1
		body.velocity.x = move.normalized().x * speed if moving else 0.0
		body.velocity.z = move.normalized().z * speed if moving else 0.0
		if not body.is_on_floor(): body.velocity.y -= delta * 18
		body.move_and_slide()
		if moving: patrol.visual.rotation.y = atan2(move.x, move.z)
		if aggro and distance < 1.9 and clock >= float(patrol.attack_at) and health > 0:
			patrol.attack_at = clock + 1.4
			_play_animation(patrol.visual, "Attack_A")
			combat.receive_hit(float(patrol.damage), patrol)
		elif clock > float(patrol.attack_at) - 1:
			_play_animation(patrol.visual, ("Run" if aggro else "Walk") if moving else "Idle")

func _player_level() -> int:
	return Rules.level_for_xp(xp)

func _grant_xp(amount: int) -> void:
	if amount <= 0: return
	var before := _player_level()
	xp = mini(xp + amount, Rules.xp_for_level(Rules.MAX_LEVEL))
	var after := _player_level()
	if after > before:
		health = Rules.max_health(after)
		notice = "Stufe %d erreicht · mehr Leben und Fähigkeitsschaden" % after
	_save_progress()

func _respawn() -> void:
	if health > 0: return
	notice = "Du bist zum Expeditionslager zurückgekehrt. Dein Fortschritt bleibt erhalten."
	health = Rules.max_health(_player_level())
	player.position = Vector3(-6, _ground(-6, 0) + .3, 0)
	player.velocity = Vector3.ZERO

func _progress_for(id: String) -> Dictionary:
	if not progress.has(id): progress[id] = {"anchors": 0, "claimed": false, "defeated": 0, "boss_defeated": false}
	return progress[id]

func _next_campaign_world() -> int:
	for index in range(worlds.size()):
		var id := str(worlds[index].id)
		if progress.get(id, {}).get("claimed", false): continue
		if id == "endworld" and not Rules.endworld_unlocked(progress): continue
		return index
	return -1

func _current_objective() -> Dictionary:
	var state := _progress_for(str(worlds[selected_world].id))
	if state.claimed:
		return {"kind": "complete" if _next_campaign_world() < 0 else "travel"}
	var nearest: Dictionary = {}
	var nearest_distance := INF
	for index in range(ANCHORS.size()):
		if int(state.anchors) & (1 << index): continue
		var point: Vector2 = ANCHORS[index]
		var position := Vector3(point.x, _ground(point.x, point.y), point.y)
		var guarded: bool = enemies[index].health > 0
		if guarded: position = enemies[index].body.position
		var distance := player.position.distance_squared_to(position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = {"kind": "guardian" if guarded else "anchor", "index": index, "position": position}
	if not nearest.is_empty(): return nearest
	for enemy in enemies:
		if enemy.boss and enemy.health > 0: return {"kind": "boss", "position": enemy.body.position}
	return {"kind": "portal", "position": Vector3(PORTAL.x, _ground(PORTAL.x, PORTAL.y), PORTAL.y)}

func _objective_hint(objective: Dictionary) -> String:
	if objective.kind == "complete": return "Kampagne abgeschlossen · alle zwölf Regionen gesichert!"
	if objective.kind == "travel": return "Weiter nach %s · Kampagnenjournal im Menü" % worlds[_next_campaign_world()].name
	var position: Vector3 = objective.position
	var distance := player.position.distance_to(position)
	var relative: Vector3 = camera_rig.global_basis.inverse() * (position - player.position)
	var direction := "↑" if absf(relative.z) >= absf(relative.x) and relative.z <= 0 else "↓" if absf(relative.z) >= absf(relative.x) else "→" if relative.x > 0 else "←"
	var action := ""
	match objective.kind:
		"boss": action = "Nexus-Wächter besiegen · Q"
		"portal": action = "Portal abschließen · E"
		"anchor": action = "Anker %d aktivieren · E" % (int(objective.index) + 1)
		"guardian": action = "Wächter %d besiegen · Q" % (int(objective.index) + 1)
	return "%s %s · %.0f m" % [direction, action, distance]

func _refresh_journal() -> void:
	var signature := "%d:%s" % [selected_world, JSON.stringify(progress)]
	if signature == journal_signature: return
	journal_signature = signature
	var rows: PackedStringArray = []
	var completed := 0
	for index in range(worlds.size()):
		var world: Dictionary = worlds[index]
		var state: Dictionary = progress.get(world.id, {})
		var locked: bool = world.id == "endworld" and not Rules.endworld_unlocked(progress)
		var bits := int(state.get("anchors", 0))
		var count := int(bool(bits & 1)) + int(bool(bits & 2)) + int(bool(bits & 4))
		var claimed: bool = state.get("claimed", false)
		if claimed: completed += 1
		var status := "abgeschlossen" if claimed else "gesperrt · drei Dimensionen abschließen" if locked else "%d / 3 Anker" % count
		rows.append(("● " if index == selected_world else "") + str(world.name) + " · " + status)
		world_select.set_item_text(index, ("✓ " if claimed else "") + str(world.name))
		world_select.set_item_disabled(index, locked)
	journal_text.text = "KAMPAGNE · %d / %d REGIONEN\n%s\n\n%s" % [completed, worlds.size(), worlds[selected_world].objective, "\n".join(rows)]
	var next := _next_campaign_world()
	campaign_button.text = "Alle Regionen abgeschlossen" if next < 0 else "Nächstes Ziel: " + str(worlds[next].name)
	campaign_button.disabled = next < 0 or next == selected_world

func _travel_to_next_objective() -> void:
	var next := _next_campaign_world()
	if next >= 0 and _switch_world(next):
		menu_open = false
		touch_points.clear()
		look_pointer = -1
		notice = "Neue Expedition: " + str(worlds[next].name)
		_refresh_ui()

func _interact() -> void:
	if menu_open or photo: return
	var state := _progress_for(str(worlds[selected_world].id))
	for i in range(3):
		var a: Vector2 = ANCHORS[i]
		var at := Vector3(a.x, _ground(a.x, a.y), a.y)
		var distance := player.position.distance_to(at)
		if distance <= 2.5:
			if enemies[i].health > 0:
				notice = "Besiege zuerst den Wächter dieses Ankers mit Q."
				return
			if Rules.activate(state, i, distance):
				state.defeated = int(state.get("defeated", 0)) | (1 << i)
				var item: Dictionary = items[(i + selected_world * 3) % items.size()]
				inventory[item.id] = mini(999, int(inventory.get(item.id, 0)) + 1)
				notice = "Anker aktiviert · " + _item_label(str(item.id)) + " aufgenommen."
				_save_progress()
			else: notice = "Diesen Anker hast du bereits aktiviert."
			return
	var distance := player.position.distance_to(Vector3(PORTAL.x, _ground(PORTAL.x, PORTAL.y), PORTAL.y))
	if distance <= 3:
		for enemy in enemies:
			if enemy.boss and enemy.health > 0:
				notice = "Besiege zuerst den Nexus-Wächter."
				return
		if Rules.claim(state, distance):
			essence += 50
			notice = "Gebiet abgeschlossen · +50 Nexus-Essenz! Wähle dein nächstes Ziel im Menü."
			_save_progress()
		else: notice = "Aktiviere drei Anker. Gebietsbelohnungen gibt es einmalig."
		return
	notice = "Gehe zu einem Resonanzanker oder zum leuchtenden Portal. E aktiviert das Ziel in deiner Nähe."

func _cast(index: int) -> bool:
	if menu_open or photo or health <= 0 or index < 0 or index >= skills.size(): return false
	var skill: Dictionary = skills[index]
	if not Rules.can_cast(clock, float(cooldowns.get(skill.id, 0))):
		notice = "Die Fähigkeit lädt noch auf."
		return false
	cooldowns[skill.id] = clock + float(skill.cooldown)
	var mode := int(skill.mode)
	if mode == 2: shield_until = clock + float(skill.duration)
	if mode in [4, 6]:
		var direction := visual.global_basis.z.normalized()
		player.velocity = direction * 16 + Vector3(0, 1, 0)
		dash_until = clock + .18
	var damages := [40, 28, 0, 20, 0, 32, 30, 25, 55]
	var radius := 7.5 if mode in [1, 5, 7] else 5.5
	var damage: float = damages[mode] * Rules.damage_scale(_player_level())
	var root := 4.0 if mode == 3 else 1.0 if mode == 7 else 0.0
	# Coral Surge and Devil Nova push enemies away; Quantum Echo repeats at half strength 0.6 s later.
	var push := 3.0 if mode in [1, 8] else 0.0
	var earned := 0
	if damage > 0:
		for target in patrols + enemies:
			if target.health > 0 and target.body.position.distance_to(player.position) <= radius:
				earned += combat.hit_enemy(target, damage, root, push, mode == 8)
	if mode == 7: combat.queue_pulse(player.position, damage * .5, radius, Color(skill.color))
	if mode not in [4, 6]: combat.cast_at = clock
	var glow := _energy_material(Color(skill.color))
	var effect := _ring(world_root, player.position + Vector3(0, .15, 0), 1, glow)
	active_effects.append({"node": effect, "age": 0.0, "duration": float(skill.duration), "radius": radius, "position": effect.position})
	notice = str(skill.name)
	_grant_xp(earned)
	return true

func _switch_world(index: int) -> bool:
	if index < 0 or index >= worlds.size(): return false
	if worlds[index].id == "endworld" and not Rules.endworld_unlocked(progress):
		notice = "Endworld: Schließe Hyper Dimension, Quantum Realms und Devil Haze Sky ab."
		world_select.select(selected_world)
		return false
	selected_world = index
	world_select.select(index)
	_build_world()
	_save_progress()
	return true

func _apply_quality() -> void:
	for material in polished_materials.values():material.rim_enabled=quality>0
	if is_instance_valid(visual):_rim_quality(visual)
	Engine.max_fps = 30 if quality == 0 else 60
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if quality == 0 else Viewport.MSAA_2X if quality == 1 else Viewport.MSAA_4X
	if sunlight != null: sunlight.shadow_enabled = quality > 0
	if fill_light != null: fill_light.visible = quality > 0
	for index in range(accent_lights.size()): accent_lights[index].visible = index < [0, 2, 4][quality]
	if terrain_material != null: terrain_material.set_shader_parameter("detail_enabled", quality > 0)
	for material in water_materials:
		material.set_shader_parameter("motion_enabled", not reduced_motion)
		material.set_shader_parameter("ripple_strength", .35 if quality == 0 else .7 if quality == 1 else 1.0)
	for material in quantum_fields: material.set_shader_parameter("motion_enabled", not reduced_motion)
	for panel in quantum_panels: panel.visible = quality > 0
	for detail in quantum_detail: detail.visible = quality > 0
	if env != null and env.environment.sky != null:
		env.environment.sky.radiance_size = Sky.RADIANCE_SIZE_256 if quality == 2 else Sky.RADIANCE_SIZE_128
		if env.environment.sky.sky_material is ShaderMaterial:env.environment.sky.sky_material.set_shader_parameter("cloud_detail",quality>0)
	for i in range(decorative.size()):
		if is_instance_valid(decorative[i]): decorative[i].visible = quality == 2 or (i % 4 != 0 if quality == 1 else i % 3 == 0)
	BiomeFlora.apply_quality(flora, quality, reduced_motion)
	if is_instance_valid(world_root): _set_ambient_animation(world_root)
	_save_progress()

func _set_ambient_animation(node: Node) -> void:
	if node is AnimationPlayer: node.speed_scale = 0.0 if reduced_motion else 1.0
	for child in node.get_children(): _set_ambient_animation(child)

func _look(delta: Vector2) -> void:
	camera_rig.rotation.y -= delta.x
	camera_pitch.rotation.x = clampf(camera_pitch.rotation.x - delta.y, -.95, .35)

func _touch_held(action: String) -> bool:
	for point in touch_points.values():
		if point.action == action: return true
	return false

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if not event.pressed:
			touch_points.erase(event.index)
			if look_pointer == event.index: look_pointer = -1
			return
		if photo and photo_panel.get_global_rect().has_point(event.position): return
		if not menu_open and not photo:
			for action in touch_buttons:
				var button: Control = touch_buttons[action]
				if button.is_visible_in_tree() and button.get_global_rect().has_point(event.position):
					touch_points[event.index] = {"action": action}
					combat.press(action)
					if action == "interact": _interact()
					if action == "cast": _cast(selected_skill)
					if action == "dash": _cast(4)
					if action == "shield": _cast(2)
					get_viewport().set_input_as_handled()
					return
		if not menu_open and not menu_button.get_global_rect().has_point(event.position) and not restore_button.get_global_rect().has_point(event.position) and look_pointer < 0:
			look_pointer = event.index
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == look_pointer:
		_look(event.relative * .004)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not menu_open:
		_look(event.relative * .004)
	if event.is_action_pressed("menu"): _toggle_menu()
	if event.is_action_pressed("photo"): _toggle_photo()
	if event.is_action_pressed("interact"): _interact()
	if event.is_action_pressed("cast"): _cast(selected_skill)
	if event.is_action_pressed("dash"): _cast(4)
	if event.is_action_pressed("shield"): _cast(2)

func _unhandled_input(event: InputEvent) -> void:
	# Mouse attacks only count when no interface element took the click; touch screens use the attack button.
	if event is InputEventMouseButton and not DisplayServer.is_touchscreen_available():
		if event.button_index == MOUSE_BUTTON_LEFT:
			combat.mouse_attack = event.pressed and not menu_open and not photo
			if event.pressed: combat.press("attack")
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and not photo:
			camera_arm.spring_length = clampf(camera_arm.spring_length + (-.5 if event.button_index == MOUSE_BUTTON_WHEEL_UP else .5), 2.5, 9.0)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		touch_points.clear()
		look_pointer = -1
		if combat != null: combat.mouse_attack = false
	if what == NOTIFICATION_WM_CLOSE_REQUEST: _save_progress()

func _panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(.025, .055, .075, .94)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(14)
	style.border_color = Color(.2, .5, .52, .65)
	style.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", style)
	return panel

func _label(text: String, parent: Node, size: int = 16) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label

func _button(text: String, parent: Node, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 44
	parent.add_child(button)
	button.pressed.connect(callback)
	return button

func _selector(title: String, values: Array, parent: Node) -> OptionButton:
	_label(title, parent, 14)
	var option := OptionButton.new()
	option.custom_minimum_size.y = 42
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for value in values: option.add_item(str(value))
	parent.add_child(option)
	return option

func _build_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_theme_font_size_override("font_size", 16)
	ui.add_theme_color_override("font_color", Color("#e3eeef"))
	canvas.add_child(ui)
	hud = _panel()
	ui.add_child(hud)
	var hud_column := VBoxContainer.new()
	hud.add_child(hud_column)
	hud_text = _label("", hud_column, 18)
	objective_text = _label("", hud_column, 15)
	objective_text.add_theme_color_override("font_color", Color("#ffe3aa"))
	combat_text = _label("", hud_column, 13)
	combat_text.add_theme_color_override("font_color", Color("#bfe9ff"))
	stamina_bar = ProgressBar.new()
	stamina_bar.max_value = CombatRules.MAX_STAMINA
	stamina_bar.show_percentage = false
	stamina_bar.custom_minimum_size = Vector2(0, 8)
	var stamina_fill := StyleBoxFlat.new()
	stamina_fill.bg_color = Color("#7fe9a8")
	stamina_bar.add_theme_stylebox_override("fill", stamina_fill)
	hud_column.add_child(stamina_bar)
	message_text = _label(notice, hud_column, 13)
	menu_button = _button("Menü · Esc", ui, _toggle_menu)
	restore_button = _button("HUD zeigen", ui, _toggle_photo)
	photo_panel = _panel()
	ui.add_child(photo_panel)
	var photo_scroll := ScrollContainer.new()
	photo_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	photo_panel.add_child(photo_scroll)
	var photo_column := VBoxContainer.new()
	photo_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	photo_scroll.add_child(photo_column)
	_label("FILMISCHE AUFNAHME", photo_column, 20)
	var shots := _selector("Bildaufbau", ["Porträt", "Ganzkörper", "Panorama"], photo_column)
	shots.select(photo_shot)
	shots.item_selected.connect(_set_photo_shot)
	var clips := _selector("Animation im Stand", ["Idle", "Walk", "Run"], photo_column)
	clips.item_selected.connect(func(i: int): photo_clip = ["Idle", "Walk", "Run"][i])
	var pause := CheckBox.new()
	pause.text = "Figurenanimation anhalten"
	photo_column.add_child(pause)
	pause.toggled.connect(func(value: bool): photo_paused = value)
	var orbit := CheckBox.new()
	orbit.text = "Langsame Kamerafahrt"
	photo_column.add_child(orbit)
	orbit.toggled.connect(func(value: bool): photo_orbit = value)
	_button("PNG ohne Bedienelemente speichern", photo_column, _capture_photo)
	photo_status = _label("Ziehen: Kamera · H / Zurück: Spiel\nWeniger Bewegung deaktiviert die Kamerafahrt.", photo_column, 12)
	menu = _panel()
	ui.add_child(menu)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	menu.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	scroll.add_child(column)
	_label("DEINE EXPEDITION", column, 22)
	_label("Lokaler Spielstand · Regionen und Ausrüstung", column, 13)
	var names: Array = []
	for w in worlds: names.append(w.name)
	world_select = _selector("Region", names, column)
	world_select.select(selected_world)
	world_select.item_selected.connect(_switch_world)
	journal_text = _label("", column, 13)
	campaign_button = _button("", column, _travel_to_next_objective)
	_refresh_journal()
	names.clear()
	for avatar in avatars: names.append(_avatar_label(str(avatar.id)))
	avatar_select = _selector("Charaktermodell", names, column)
	for i in range(avatars.size()):
		if avatars[i].id == selected_avatar: avatar_select.select(i)
	avatar_select.item_selected.connect(func(i: int): selected_avatar = str(avatars[i].id); _apply_avatar(); _save_progress())
	names.clear()
	for style in class_styles:names.append(str(style.name))
	class_select=_selector("Klassenstil · kosmetisch",names,column)
	for index in range(class_styles.size()):
		if class_styles[index].id==selected_class:class_select.select(index)
	class_select.item_selected.connect(func(i: int): selected_class=str(class_styles[i].id); _apply_avatar(); _save_progress())
	names = ["Originalfarben"]
	for palette in palettes: names.append(str(palette.name))
	palette_select = _selector("Farbvariante · vorhandene Geometrie", names, column)
	palette_select.select(selected_palette + 1)
	palette_select.item_selected.connect(func(i: int): selected_palette = i - 1; _apply_avatar(); _save_progress())
	names = []
	for skill in skills: names.append(skill.name)
	skill_select = _selector("Fähigkeit · Q", names, column)
	skill_select.item_selected.connect(func(i: int): selected_skill = i)
	hotbar_select.clear()
	for slot in range(2):
		var slot_select := _selector("Fähigkeit · Taste %d" % (slot + 3), names, column)
		slot_select.select(hotbar[slot])
		slot_select.item_selected.connect(func(i: int): hotbar[slot] = i; _save_progress())
		hotbar_select.append(slot_select)
	quality_select = _selector("Grafikprofil", ["Performance · Mobil", "Ausgewogen", "Cinematic · PC"], column)
	quality_select.select(quality)
	quality_select.item_selected.connect(func(i: int): quality = i; _apply_quality())
	motion_check = CheckBox.new()
	motion_check.text = "Weniger Umgebungsbewegung"
	motion_check.button_pressed = reduced_motion
	column.add_child(motion_check)
	motion_check.toggled.connect(func(value: bool): reduced_motion = value; _apply_quality())
	inventory_select = _selector("Inventar", [""], column)
	_button("Ausgewähltes Item tragen", column, _equip_selected)
	_button("Nahrung / Trank benutzen", column, _use_selected)
	_button("Fotomodus · H", column, _toggle_photo)
	_label("Drei Wächter besiegen, Anker mit E aktivieren und das Portal abschließen. Hyper Dimension + Quantum Realms + Devil Haze Sky öffnen Endworld.", column, 13)
	_label("WASD / linker Stick: bewegen · Shift: sprinten · Leertaste: springen · E / Y: Anker · linke Maustaste / F / X: Angriff, halten für schweren Schlag · C / Alt / B: ausweichen · Strg / V / LT: blocken, im richtigen Moment parieren · Q / RT: Fähigkeit · 1–4 / Schultertasten / Steuerkreuz: weitere Fähigkeiten · Tab / R3: Ziel erfassen · T: Waffe wechseln · R: heilen · Mausrad: Zoom · rechte Maustaste / rechter Stick: Kamera", column, 12)
	movement_pad = GridContainer.new()
	movement_pad.columns = 3
	ui.add_child(movement_pad)
	for action in ["", "forward", "", "left", "back", "right", "sprint", "", "jump"]:
		if str(action).is_empty():
			var blank := Control.new()
			blank.custom_minimum_size = Vector2(64, 48)
			movement_pad.add_child(blank)
		else: _touch_button(action, movement_pad)
	action_pad = GridContainer.new()
	action_pad.columns = 3
	ui.add_child(action_pad)
	for action in ["lock", "heal", "interact", "dash", "shield", "cast", "block", "dodge", "attack"]: _touch_button(action, action_pad)
	_refresh_inventory()

func _touch_button(action: String, parent: Node) -> void:
	var names := {"forward": "Vor", "back": "Zurück", "left": "Links", "right": "Rechts", "sprint": "Sprint", "jump": "Sprung", "interact": "Anker · E", "cast": "Wirken · Q", "dash": "Schritt · 1", "shield": "Schild · 2",
		"attack": "Angriff · F", "dodge": "Ausweichen · C", "block": "Block · Strg", "lock": "Ziel · Tab", "heal": "Heilen · R"}
	var button := _button(names[action], parent, func():
		if action == "interact": _interact()
		if action == "cast": _cast(selected_skill)
		if action == "dash": _cast(4)
		if action == "shield": _cast(2)
	)
	button.custom_minimum_size = Vector2(64 if action in ["forward", "back", "left", "right", "sprint", "jump"] else 90, 48)
	button.button_down.connect(func(): touch_points[-int(button.get_instance_id())] = {"action": action}; combat.press(action))
	button.button_up.connect(func(): touch_points.erase(-int(button.get_instance_id())))
	touch_buttons[action] = button

func _layout_ui() -> void:
	if ui == null: return
	var size := get_viewport().get_visible_rect().size
	hud.position = Vector2(16, 16)
	hud.size.x = minf(400, size.x - 160)
	hud.custom_minimum_size.x = hud.size.x
	hud_text.custom_minimum_size.x = hud.size.x - 28
	objective_text.custom_minimum_size.x = hud.size.x - 28
	message_text.custom_minimum_size.x = hud.size.x - 28
	menu_button.position = Vector2(size.x - 140, 16)
	menu_button.size = Vector2(124, 44)
	restore_button.position = menu_button.position
	restore_button.size = menu_button.size
	menu.position = Vector2(maxf(16, size.x - 410), 76)
	menu.size = Vector2(minf(394, size.x - 32), maxf(140, size.y - 92))
	movement_pad.position = Vector2(16, size.y - 170)
	action_pad.position = Vector2(size.x - 16 - action_pad.get_combined_minimum_size().x, size.y - 16 - action_pad.get_combined_minimum_size().y)
	photo_panel.position = Vector2(maxf(16, size.x - 370), 76)
	photo_panel.size = Vector2(minf(354, size.x - 32), maxf(140, size.y - 92))

func _refresh_ui() -> void:
	if hud_text == null or worlds.is_empty(): return
	var world: Dictionary = worlds[selected_world]
	var state := _progress_for(str(world.id))
	var bits := int(state.anchors)
	var count := int(bool(bits & 1)) + int(bool(bits & 2)) + int(bool(bits & 4))
	var skill: Dictionary = skills[selected_skill]
	var left := maxf(0, float(cooldowns.get(skill.id, 0)) - clock)
	var status := "Abgeschlossen" if state.claimed else "Anker %d / 3" % count
	var level := _player_level()
	var next_xp := Rules.xp_for_level(level + 1)
	var xp_text := "max." if level >= Rules.MAX_LEVEL else "%d / %d EP" % [xp, next_xp]
	hud_text.text = "%s\n%s · Leben %d / %d · Essenz %d\nStufe %d · %s\n%s · %s" % [world.name, status, health, Rules.max_health(level), essence, level, xp_text, skill.name, "%.1f s" % left if left > 0 else "bereit"]
	var objective := _current_objective()
	objective_text.text = _objective_hint(objective)
	if is_instance_valid(objective_marker):
		objective_marker.visible = objective.has("position") and not photo
		objective_caption.visible = objective_marker.visible
		if objective_marker.visible:
			var target: Vector3 = objective.position
			objective_marker.position = Vector3(target.x, _ground(target.x, target.z) + .12, target.z)
			objective_caption.position = target + Vector3.UP * 3.5
			objective_caption.text = "NEXUS-WÄCHTER" if objective.kind == "boss" else "PORTAL" if objective.kind == "portal" else "ANKER" if objective.kind == "anchor" else "WÄCHTER"
	var slots := [["Q", selected_skill], ["1", 4], ["2", 2], ["3", hotbar[0]], ["4", hotbar[1]]]
	var parts: PackedStringArray = []
	for slot in slots:
		var slot_skill: Dictionary = skills[int(slot[1])]
		var wait := maxf(0, float(cooldowns.get(slot_skill.id, 0)) - clock)
		parts.append("%s %s%s" % [slot[0], slot_skill.name, " %.0fs" % ceilf(wait) if wait > 0 else ""])
	var weapon_name: String = CombatRules.weapon(combat.weapon_id()).name
	combat_text.text = "%s%s · Ausdauer %d\n%s" % [weapon_name, " · Ziel erfasst" if not combat.lock_target.is_empty() else "", int(combat.stamina), " · ".join(parts)]
	stamina_bar.value = combat.stamina
	message_text.text = notice
	hud.reset_size()
	for i in range(anchor_nodes.size()): anchor_nodes[i].scale.y = .6 if bits & (1 << i) else 1.7
	hud.visible = not photo
	menu_button.visible = not photo
	restore_button.visible = photo
	restore_button.text = "Zurück zum Spiel"
	photo_panel.visible = photo
	for enemy in enemies: enemy.label.visible = not photo
	for patrol in patrols: patrol.label.visible = not photo
	menu.visible = menu_open and not photo
	movement_pad.visible = not menu_open and not photo
	action_pad.visible = not menu_open and not photo
	if menu_open:
		_refresh_inventory()
		_refresh_journal()

func _toggle_menu() -> void:
	if photo: _toggle_photo()
	menu_open = not menu_open
	photo = false
	touch_points.clear()
	look_pointer = -1
	_refresh_ui()

func _toggle_photo() -> void:
	photo = not photo
	if photo:
		photo_snapshot = {"yaw": camera_rig.rotation.y, "pitch": camera_pitch.rotation.x, "fov": camera.fov, "distance": camera_arm.spring_length}
		player.velocity.x = 0
		player.velocity.z = 0
		dash_until = 0
		_set_photo_shot(photo_shot)
	else:
		camera_rig.rotation.y = float(photo_snapshot.get("yaw", camera_rig.rotation.y))
		camera_pitch.rotation.x = float(photo_snapshot.get("pitch", -.18))
		camera.fov = float(photo_snapshot.get("fov", 62))
		camera_arm.spring_length = float(photo_snapshot.get("distance", 5.4))
		var animator := _animation_player(visual)
		if animator != null: animator.speed_scale = 1.0
	menu_open = false
	touch_points.clear()
	look_pointer = -1
	_refresh_ui()

func _set_photo_shot(index: int) -> void:
	photo_shot = clampi(index, 0, 2)
	if not photo: return
	var factor := .62 if selected_avatar == "nexus-scout-mini-pilot" else 1.0
	camera.fov = [36.0, 48.0, 72.0][photo_shot]
	camera_arm.spring_length = [2.0, 4.0, 9.0][photo_shot] * (1.0 if photo_shot == 2 else factor)
	photo_target_height = [1.4, .95, 1.8][photo_shot] * factor
	if photo_shot != 2: camera_rig.rotation.y = visual.rotation.y + PI + .3
	camera_pitch.rotation.x = -.08 if photo_shot == 0 else -.12 if photo_shot == 1 else -.22

func _capture_photo() -> void:
	if not photo or capture_busy: return
	if DisplayServer.get_name() == "headless":
		photo_status.text = "PNG-Aufnahme benötigt einen aktiven Grafiktreiber."
		return
	capture_busy = true
	var was_visible := ui.visible
	ui.visible = false
	await RenderingServer.frame_post_draw
	var captured := get_viewport().get_texture().get_image()
	var folder := "user://Screenshots"
	var error := DirAccess.make_dir_recursive_absolute(folder)
	var path := folder.path_join("NEXO_%d_%d.png" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec()])
	if error == OK: error = captured.save_png(path)
	ui.visible = was_visible
	photo_status.text = "Gespeichert: " + ProjectSettings.globalize_path(path) if error == OK else "Aufnahme konnte nicht gespeichert werden."
	capture_busy = false

func _avatar_label(id: String) -> String:
	return {"nexus-scout-full-pilot": "Nexus Scout · Full", "nexus-scout-mini-pilot": "Nexus Scout · Mini", "nexo-explorer-01": "Nexo Explorer", "explorer-blocky": "Explorer · Blocky"}.get(id, id)

func _item_label(id: String) -> String:
	return {"item-helmet": "Helm", "item-chestplate": "Brustpanzer", "item-gauntlets": "Handschuhe", "item-boots": "Stiefel", "item-shield": "Schild", "item-potion": "Trank", "item-food": "Nahrung", "item-scroll": "Schriftrolle", "item-crystal": "Kristall", "item-amulet": "Amulett", "item-artifact": "Artefakt", "item-riftblade": "Rissklinge", "item-hellglaive": "Höllengleve"}.get(id, id)

func _refresh_inventory() -> void:
	var signature := JSON.stringify(inventory)
	if inventory_select.get_meta("signature", "") == signature: return
	inventory_select.set_meta("signature", signature)
	var previous := maxi(0, inventory_select.selected)
	inventory_select.clear()
	for item in items: inventory_select.add_item("%s · %d" % [_item_label(str(item.id)), int(inventory.get(item.id, 0))])
	inventory_select.select(mini(previous, items.size() - 1))

func _equip_selected() -> void:
	var id := str(items[inventory_select.selected].id)
	if int(inventory.get(id, 0)) < 1:
		notice = "Dieses Item ist noch nicht in deinem Inventar."
		return
	equipped = id
	_apply_equipment()
	_save_progress()
	notice = _item_label(id) + " wird getragen."

func _use_selected() -> void:
	_use_item(str(items[inventory_select.selected].id))

func _use_item(id: String) -> void:
	var max_health := Rules.max_health(_player_level())
	if id not in ["item-potion", "item-food"] or int(inventory.get(id, 0)) < 1 or health >= max_health:
		notice = "Nahrung und Tränke heilen, wenn dir Leben fehlt."
		return
	inventory[id] = int(inventory[id]) - 1
	health = minf(max_health, health + 40)
	notice = "+40 Leben"
	_save_progress()

func _save_progress() -> void:
	if test_mode or loading: return
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"version": 1, "world": selected_world, "avatar": selected_avatar, "palette": selected_palette, "class_style": selected_class, "progress": progress, "inventory": inventory, "essence": essence, "xp": xp, "hotbar": hotbar, "quality": quality, "reduced_motion": reduced_motion, "equipped": equipped}))

func _load_progress() -> void:
	if not FileAccess.file_exists(save_path): return
	loading = true
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if data is Dictionary and data.get("version", 0) == 1:
		progress.clear()
		inventory.clear()
		essence = 0
		var avatar_ids: Array = []
		for avatar in avatars: avatar_ids.append(avatar.id)
		if data.get("avatar", "") in avatar_ids: selected_avatar = str(data.avatar)
		selected_palette = clampi(int(data.get("palette", -1)), -1, palettes.size() - 1)
		selected_class="Scout"
		for style in class_styles:
			if style.id==str(data.get("class_style","Scout")):selected_class=style.id
		selected_world = clampi(int(data.get("world", 0)), 0, worlds.size() - 1)
		quality = clampi(int(data.get("quality", quality)), 0, 2)
		reduced_motion = bool(data.get("reduced_motion", false))
		var saved_progress: Variant = data.get("progress", {})
		if saved_progress is Dictionary:
			for world in worlds:
				var saved: Variant = saved_progress.get(world.id, {})
				if saved is Dictionary:
					var anchors := int(saved.get("anchors", 0)) & 7
					var claimed := bool(saved.get("claimed", false)) and anchors == 7
					var defeated := (int(saved.get("defeated", 0)) | anchors) & 7
					var boss_defeated: bool = bool(saved.get("boss_defeated", false)) or (world.id == "endworld" and claimed)
					progress[world.id] = {"anchors": anchors, "claimed": claimed, "defeated": defeated, "boss_defeated": boss_defeated}
					if claimed: essence += 50
		var saved_inventory: Variant = data.get("inventory", {})
		if saved_inventory is Dictionary:
			for item in items: inventory[item.id] = clampi(int(saved_inventory.get(item.id, 0)), 0, 999)
		var saved_equipped := str(data.get("equipped", ""))
		if int(inventory.get(saved_equipped, 0)) > 0: equipped = saved_equipped
		if worlds[selected_world].id == "endworld" and not Rules.endworld_unlocked(progress): selected_world = 0
		xp = clampi(int(data.get("xp", 0)), 0, Rules.xp_for_level(Rules.MAX_LEVEL))
		var saved_hotbar: Variant = data.get("hotbar", [])
		if saved_hotbar is Array and saved_hotbar.size() == 2:
			hotbar = [clampi(int(saved_hotbar[0]), 0, skills.size() - 1), clampi(int(saved_hotbar[1]), 0, skills.size() - 1)]
		health = Rules.max_health(_player_level())
	loading = false

func _smoke_test() -> void:
	await get_tree().process_frame
	_check(worlds.size() == 12 and avatars.size() == 4 and palettes.size() == 100 and skills.size() == 9 and items.size() == 13, "catalog counts")
	_check(not _switch_world(11), "Endworld rejects missing campaign requirements")
	var imported_clips := 0
	for model in models:
		var scene: PackedScene = load("res://Assets/Models/" + str(model.id) + ".glb")
		_check(scene != null, "imported GLB exists: " + str(model.id))
		if scene == null: continue
		var instance := scene.instantiate()
		var animation_player := _animation_player(instance)
		for clip in model.clips:
			var found := false
			if animation_player != null:
				for animation_name in animation_player.get_animation_list():
					if animation_name == clip or str(animation_name).ends_with("/" + str(clip)):
						found = animation_player.get_animation(animation_name).length > 0
			_check(found, "nonempty imported clip: %s/%s" % [model.id, clip])
			if found: imported_clips += 1
		instance.free()
	var checked: Array = []
	for index in range(worlds.size()):
		if index == 11:
			for id in ["hyper-dimension", "quantum-realms", "devil-haze-sky"]: progress[id] = {"anchors": 7, "claimed": true, "defeated": 7, "boss_defeated": false}
		_check(_switch_world(index), "world selected: " + str(worlds[index].id))
		for frame in range(24): await get_tree().physics_frame
		_check(player.position.is_finite(), "finite player position")
		_check(player.is_on_floor(), "player stands on actual terrain collision: " + str(worlds[index].id))
		_check(enemies.size() == (4 if index == 11 else 3), "guardian count")
		_check(anchor_nodes.size() == 3, "three native anchors")
		checked.append(worlds[index].id)
	_check(_switch_world(0), "return to Auralis")
	for i in range(3):
		enemies[i].health = 0.0
		var point: Vector2 = ANCHORS[i]
		player.position = Vector3(point.x, _ground(point.x, point.y), point.y)
		_interact()
		var state: Dictionary = progress.auralis
		var item_count_before := inventory.duplicate()
		_interact()
		_check(inventory == item_count_before and (int(state.anchors) & (1 << i)), "anchor item reward is unique")
	player.position = Vector3(PORTAL.x, _ground(PORTAL.x, PORTAL.y), PORTAL.y)
	var before := essence
	_interact()
	_check(essence == before + 50, "first portal reward")
	_interact()
	_check(essence == before + 50, "portal reward does not repeat")
	_check(_cast(0), "ready ability casts")
	_check(not _cast(0), "cooldown rejects repeated cast")
	for avatar in avatars:
		selected_avatar = str(avatar.id)
		_apply_avatar()
		_check(visual.get_child_count() > 0, "avatar instantiated")
		await get_tree().process_frame
	# Exercise real input routing with simultaneous movement, sprint and camera fingers.
	_touch_event(10, true, touch_buttons.forward.get_global_rect().get_center())
	_touch_event(11, true, touch_buttons.sprint.get_global_rect().get_center())
	_touch_event(12, true, Vector2(700, 350))
	_check(_touch_held("forward") and _touch_held("sprint") and look_pointer == 12, "multitouch keeps independent movement/sprint/look pointers")
	_touch_event(10, false, Vector2.ZERO)
	_check(not _touch_held("forward") and _touch_held("sprint"), "releasing movement preserves the other held finger")
	_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(touch_points.is_empty() and look_pointer == -1, "focus loss clears held input")
	for index in range(skills.size()):
		cooldowns.clear()
		_check(_cast(index), "each offered ability casts")
		_check(not _cast(index), "each offered ability has a cooldown")
	for item in items:
		inventory[item.id] = 1
		equipped = str(item.id)
		_apply_equipment()
		_check(is_instance_valid(equipment) and equipment.get_meta("model_id") == item.id, "each item can be carried")
		await get_tree().process_frame
	# Use an isolated, per-process file and exercise the actual disk save/load paths.
	var saved_progress := progress.duplicate(true)
	var saved_inventory := inventory.duplicate(true)
	var saved_avatar := selected_avatar
	var expected_essence := 0
	for state in progress.values():
		if state.claimed: expected_essence += 50
	essence = expected_essence
	save_path = "user://nexo_smoke_%d.json" % OS.get_process_id()
	test_mode = false
	_save_progress()
	test_mode = true
	_check(FileAccess.file_exists(save_path), "isolated save file was written")
	progress.clear()
	inventory.clear()
	essence = 0
	selected_avatar = "nexo-explorer-01"
	_load_progress()
	_check(progress == saved_progress and inventory == saved_inventory and selected_avatar == saved_avatar, "disk reload restores progress, inventory and avatar")
	_check(essence == expected_essence, "reload derives once-only essence from claimed regions")
	_load_progress()
	_check(essence == expected_essence, "repeated reload does not duplicate essence")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	save_path = SAVE_PATH
	var report := {"status": "pass" if test_failures == 0 else "fail", "failures": test_failures, "engine": Engine.get_version_info().string, "scope": "Actual Godot headless scene/asset load and scripted gameplay; no rendered-frame or Android-device acceptance", "worlds": checked, "avatars": 4, "models": models.size(), "importedAnimationClips": imported_clips, "palettes": palettes.size(), "abilities": skills.size(), "items": items.size(), "checks": ["all %d imported models and animation clips" % models.size(), "12 native scene builds with actual terrain floor contact", "Endworld gate", "four imported avatars instantiated", "unique anchors and rewards", "all nine ability cooldowns", "all %d carried items" % items.size(), "multitouch routing and focus reset", "actual isolated disk save/reload without duplicate essence", "headless physics frames"]}
	var path := "user://smoke-report.json"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--smoke-report="): path = arg.trim_prefix("--smoke-report=")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null: file.store_string(JSON.stringify(report, "  "))
	print(("PASS" if test_failures == 0 else "FAIL") + " NEXO Godot runtime: " + JSON.stringify(report))
	get_tree().quit(0 if test_failures == 0 else 1)

func _check(condition: bool, message: String) -> void:
	if not condition:
		test_failures += 1
		push_error("NEXO smoke failed: " + message)

func _touch_event(index: int, pressed: bool, position: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.pressed = pressed
	event.position = position
	_input(event)

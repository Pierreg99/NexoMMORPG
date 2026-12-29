extends Node3D
## Offline, native Godot exploration client using the shared NEXO catalogs.

const Rules = preload("res://scripts/world_rules.gd")
const TerrainShader = preload("res://shaders/terrain.gdshader")
const WaterShader = preload("res://shaders/water.gdshader")
const CoastalShader = preload("res://shaders/coastal_water.gdshader")
const ReflectiveShader = preload("res://shaders/reflective_water.gdshader")
const DAYLIGHT := ["auralis", "verdant", "frostspire", "tideglass", "sunscar", "umbral"]
const MEADOWS := ["auralis", "verdant", "umbral"]
const EnergyShader = preload("res://shaders/energy.gdshader")
const QuantumFieldShader = preload("res://shaders/quantum_field.gdshader")
const Architecture = preload("res://scripts/architecture.gd")
const RealmArt = preload("res://scripts/realm_art.gd")
const RealmSets = preload("res://scripts/realm_sets.gd")
const StarChart = preload("res://scripts/star_chart.gd")
const CampKitchen = preload("res://scripts/camp_kitchen.gd")
const WorldClock = preload("res://scripts/world_clock.gd")
const Soundscape = preload("res://scripts/soundscape.gd")
const StarWatch = preload("res://scripts/star_watch.gd")
const WatchPanel = preload("res://scripts/watch_panel.gd")
const Chronicle = preload("res://scripts/chronicle.gd")
const Warp = preload("res://scripts/warp.gd")
const Safety = preload("res://scripts/safety.gd")
const WorldLinks = preload("res://scripts/world_links.gd")
const CampKits = preload("res://scripts/camp_kits.gd")
const Territories = preload("res://scripts/territories.gd")
const Sigil = preload("res://scripts/sigil.gd")
const ClassArt = preload("res://scripts/class_art.gd")
const Heroes = preload("res://scripts/heroes.gd")
const SkillFX = preload("res://scripts/skill_fx.gd")
const Fairies = preload("res://scripts/fairies.gd")
const BiomeFlora = preload("res://scripts/biome_flora.gd")
const CombatRules = preload("res://scripts/combat_rules.gd")
const CombatPose = preload("res://scripts/combat_pose.gd")
const Combat = preload("res://scripts/combat.gd")
const OW = preload("res://scripts/open_world_rules.gd")
const OpenWorld = preload("res://scripts/open_world.gd")
const Holo = preload("res://scripts/holo_theme.gd")
const PowerFX = preload("res://scripts/power_fx.gd")
const WorldMap = preload("res://scripts/world_map.gd")
const NeoOutpost = preload("res://scripts/neo_outpost.gd")
const NexusEye = preload("res://scripts/nexus_eye.gd")
const Ultimates = preload("res://scripts/ultimates.gd")
const Traversal = preload("res://scripts/traversal.gd")
const HudOverdrive = preload("res://scripts/hud_overdrive.gd")
const Vehicles = preload("res://scripts/vehicles.gd")
const Dragons = preload("res://scripts/dragons.gd")
const Story = preload("res://scripts/story.gd")
const WeaponMesh = preload("res://scripts/weapon_mesh.gd")
const Aircraft = preload("res://scripts/aircraft.gd")
const ActorLook = preload("res://scripts/actor_look.gd")
const Companions = preload("res://scripts/companions.gd")
const Dungeons = preload("res://scripts/dungeons.gd")
const DreadDragon = preload("res://scripts/dread_dragon.gd")
const NexusWarden = preload("res://scripts/nexus_warden.gd")
const Beast = preload("res://scripts/beast.gd")
const TerrainField = preload("res://scripts/terrain_field.gd")
const TerrainStream = preload("res://scripts/terrain_stream.gd")
const WildFlora = preload("res://scripts/wild_flora.gd")
const Weather = preload("res://scripts/weather.gd")
const DragonRiding = preload("res://scripts/dragon_riding.gd")
const EnemyRoles = preload("res://scripts/enemy_roles.gd")
const Mythic = preload("res://scripts/mythic.gd")
const MythicAI = preload("res://scripts/mythic_ai.gd")
const Display = preload("res://scripts/display.gd")
const Controls = preload("res://scripts/controls.gd")
const BossBar = preload("res://scripts/boss_bar.gd")
const HoloWidgets = preload("res://scripts/holo_widgets.gd")
const VignetteShader = preload("res://shaders/holo_vignette.gdshader")
const AtmosphereShader = preload("res://shaders/atmosphere.gdshader")
const SAVE_PATH := "user://nexo_progress_v1.json"
const MAX_STACK := 999
const MAX_GOLD := 9999999
const ANCHORS := [Vector2(6, 5), Vector2(14, -7), Vector2(-9, -10)]
const PORTAL := Vector2(16, 0)
const CAMP := Vector2(-6, 0)

var worlds: Array = []
## The campaign regions come first (worlds.json); realms and planets (realms.json) follow them.
var campaign_count := 12
var realm_items: Dictionary = {}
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
## Hero classes (heroes.gd): stats, passive and class skill of the selected class.
var heroes: RefCounted
var hero_roles: Dictionary = {}
var class_text: Label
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
var dragon: Node3D
var dragon_perch := Vector3.ZERO
var patrol_random := RandomNumberGenerator.new()
var combat: RefCounted
var pose: SkeletonModifier3D
# Skill slots for keys 3 and 4 (Q uses the selected skill, 1 Shade Step, 2 Rime Barrier).
var hotbar := [1, 8]
var combat_text: Label
var stamina_bar: Control
var health_bar: Control
var xp_bar: Control
var hud_title: Label
var hotbar_view: Control
var compass: Control
var vignette: ColorRect
var title_card: VBoxContainer
var title_main: Label
var title_sub: Label
# Region title cards play in normal sessions; tests and captures switch them on explicitly.
var title_cards := true
var title_at := -100.0
# Touch controls appear on touch screens, or once a touch arrives (emulators, tests).
var touch_seen := false
var external_input := false
var hotbar_select: Array = []
var open_world: RefCounted
var kitchen: CampKitchen
var solar: WorldClock
var soundscape: Soundscape
var watch: StarWatch
var watch_panel: WatchPanel
var watch_text: Label
var chronicle: Chronicle
var star_chart: StarChart
var fx: RefCounted
## Class skill set pieces (skill_fx.gd), one per hero class.
var skill_fx: RefCounted
## Fairy ring of the region (fairies.gd).
var fairy_ring: RefCounted
var eye: RefCounted
var ultimates: RefCounted
var traversal: RefCounted
var hud_overdrive: Control
var vehicles: RefCounted
var dragons: RefCounted
var aircraft: RefCounted
var riding: RefCounted
var enemy_roles: RefCounted
var mythic_ai: RefCounted
var realm_sets: RefCounted
var warp: RefCounted
var safety: RefCounted
var world_links: RefCounted
var camp_kits: RefCounted
var territories: RefCounted
var sigil: RefCounted
var gate_buttons: Array = []
var display: RefCounted
var fps_label: Label
var pad_hint: Label
var companions: RefCounted
var dungeons: RefCounted
var controls: RefCounted
var boss_bar: Control
var story: RefCounted
var gold := 0
# Per-region open-world progress: opened chests, cleared camps, read shrines and the bounty state.
var world_state: Dictionary = {}
# Camera sensitivity (mouse/touch, right stick), camera distance, inverted vertical look, sprint toggle.
var settings := {"look": 1.0, "stick": 1.0, "distance": 5.4, "invert_y": false, "sprint_toggle": false, "shake": true, "numbers": true,
	"auto_lock": true, "hud_scale": 1.0, "touch_scale": 1.0, "touch_opacity": .85, "left_handed": false, "bindings": {}, "pad_bindings": {},
	"touch_look": 1.0, "touch_run": true, "touch_deadzone": .12, "touch_fixed": false, "touch_target": true}
var settings_panel := preload("res://scripts/settings_panel.gd").new()
var settings_widgets: Dictionary = {}
var sprint_latched := false
var phase_until := 0.0
# Zeitbruch and other time effects slow the traveler until this moment.
var time_slow_until := 0.0
var time_slow := .5
var edge_notice_at := -100.0
var map_wide := false
var shop_open := false
var shop: PanelContainer
var shop_list: VBoxContainer
var shop_gold: Label
var minimap: Control
var world_map: Control
var outpost_sites := {}
var prompt_text: Label
var menu_tabs: TabContainer
var menu_status: Label
var region_text: Label
var gear_text: Label
var item_text: Label
var ability_text: Label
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
var contact_shade: MeshInstance3D
var env: WorldEnvironment
var sunlight: DirectionalLight3D
var fill_light: DirectionalLight3D
var accent_lights: Array[OmniLight3D] = []
var water_materials: Array[ShaderMaterial] = []
var quantum_fields: Array[ShaderMaterial] = []
var quantum_panels: Array[MeshInstance3D] = []
var quantum_detail: Array[Node3D] = []
var terrain_material: ShaderMaterial
var territory_materials := {}
var terrain_field: TerrainField.Field
var terrain_stream: Node3D
var wild_flora: Node3D
var weather: Node3D
var enemies: Array = []
var animated: Array = []
var decorative: Array = []
var anchor_nodes: Array = []
var active_effects: Array = []
var touch_points: Dictionary = {}
## Touch pad presses handled (tests count them: one per finger, never two).
var touch_fired := 0
## Last button press or touch-pad press; the immersive HUD stays up for a while after it.
var immersion_wake := -100.0
## When the player last turned the camera by hand; vehicle chase cameras wait a moment after it.
var looked_at := -100.0
## What the touch pad is laid out for: "" on foot, "car", "plane" or "dragon".
var pad_mode := ""
var look_pointer := -1
var touch_buttons: Dictionary = {}
var ui: Control
var hud: PanelContainer
var hud_text: Label
var message_text: Label
var objective_text: Label
var timeline_text: Label
var journal_text: Label
var campaign_button: Button
var objective_marker: MeshInstance3D
var objective_caption: Label3D
var journal_signature := ""
var menu: PanelContainer
var menu_button: Button
var map_button: Button
var restore_button: Button
var world_select: OptionButton
var avatar_select: OptionButton
var palette_select: OptionButton
var class_select: OptionButton
var skill_select: OptionButton
var quality_select: OptionButton
var profile_select: OptionButton
var shop_title: Label
var applying_profile := false
var inventory_select: OptionButton
## Item ids in the order of inventory_select: the carried models, then realm items in the pack.
var inventory_ids: Array = []
const TouchLayout = preload("res://scripts/touch_layout.gd")
const TouchOrb = preload("res://scripts/touch_orb.gd")
var touch_layout := TouchLayout.new()
var touch_editor := preload("res://scripts/touch_editor.gd").new()
var touch_play := preload("res://scripts/touch_play.gd").new(self)
var movement_pad: Control
var action_pad: Control
var motion_check: CheckBox

func _ready() -> void:
	var smoke: bool = has_meta("run_smoke") or "--smoke-test" in OS.get_cmdline_user_args()
	test_mode = test_mode or smoke or "--visual-test" in OS.get_cmdline_user_args()
	worlds = _read_catalog("worlds", "worlds")
	models = _read_catalog("models", "models")
	palettes = _read_catalog("skins", "skins")
	campaign_count = worlds.size()
	skills = _read_catalog("abilities", "abilities")
	class_styles = _read_catalog("heroes", "classes")
	var hero_data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://Data/heroes.json"))
	if hero_data is Dictionary: hero_roles = hero_data.get("roles", {})
	var shared: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://Data/worldscale.json"))
	if shared is Dictionary: worldscale = shared
	for model in models:
		if model.category == "avatar": avatars.append(model)
		if model.category == "item": items.append(model)
	if campaign_count != 12 or avatars.size() != 4 or skills.size() != 9 or class_styles.size()!=18 or worldscale.get("kits", {}).size() < 12:
		push_error("NEXO catalog missing: run the asset sync tool before importing/exporting.")
		get_tree().quit(2)
		return
	_load_realms()
	_bind_inputs()
	display = Display.new(self)
	settings.merge(Display.defaults(), false)
	controls = Controls.new(self)
	if DisplayServer.is_touchscreen_available(): controls.device = "touch"
	settings.touch_layout = TouchLayout.initial()
	title_cards = not test_mode
	combat = Combat.new(self)
	heroes = Heroes.new(self)
	heroes.classes = class_styles
	heroes.select(selected_class)
	health = _max_health(_player_level())
	open_world = OpenWorld.new(self)
	fx = PowerFX.new(self)
	skill_fx = SkillFX.new(self, fx)
	fairy_ring = Fairies.new(self)
	traversal = Traversal.new(self)
	eye = NexusEye.new(self)
	ultimates = Ultimates.new(self, traversal, eye)
	eye.add_provider(_eye_markers)
	vehicles = Vehicles.new(self)
	dragons = Dragons.new(self)
	riding = DragonRiding.new(self, dragons.data)
	enemy_roles = EnemyRoles.new(self)
	mythic_ai = MythicAI.new(self, enemy_roles)
	aircraft = Aircraft.new(self)
	realm_sets = RealmSets.new(self)
	safety = Safety.new(self)
	world_links = WorldLinks.new(self)
	camp_kits = CampKits.new(self)
	territories = Territories.new(self)
	sigil = Sigil.new(self)
	# Scripted tests start at the camp itself; players step out of the world's arrival building.
	camp_kits.use_door = not test_mode
	chronicle = Chronicle.new(self)
	solar = WorldClock.new(self)
	soundscape = Soundscape.new(self)
	watch = StarWatch.new(self)
	kitchen = CampKitchen.new(self)
	warp = Warp.new(self)
	companions = Companions.new(self)
	dungeons = Dungeons.new(self)
	story = Story.new(self)
	if not test_mode: _load_progress()
	# First start: the graphics profile follows the device (tests keep the fixed defaults).
	if not test_mode and int(settings.profile) < 0: display.use_profile(Display.detect())
	controls.apply_saved()
	display.apply_deadzone()
	_create_player()
	_build_ui()
	warp.attach(ui)
	territories.attach(ui, hud_title)
	sigil.attach(ui, territories.hud_row)
	_build_world()
	get_viewport().size_changed.connect(_layout_ui)
	_layout_ui()
	display.apply_window()
	if smoke: _smoke_test.call_deferred()

## Realms and planets (realms.json) join the campaign regions as further worlds, with their flora kits,
## skins and items; the star gate in the menu travels there.
func _load_realms() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://Data/realms.json")) if FileAccess.file_exists("res://Data/realms.json") else null
	if not data is Dictionary: return
	for realm in data.get("realms", []):
		var entry: Dictionary = realm
		entry.realm = true
		worlds.append(entry)
		if worldscale.has("kits"): worldscale.kits[str(entry.id)] = entry.get("kit", [])
	for skin in data.get("skins", []): palettes.append(skin)
	realm_items = data.get("items", {})

func is_realm(index: int = -1) -> bool:
	var at := selected_world if index < 0 else index
	return at >= 0 and at < worlds.size() and bool(worlds[at].get("realm", false))

## Scaling index for enemies and rewards: the region number, or a realm's difficulty.
func difficulty() -> int:
	return int(worlds[selected_world].get("difficulty", selected_world))

## Fall acceleration for the traveler (Mond Selene pulls with 38 %).
func gravity() -> float:
	return float(worlds[selected_world].get("gravity", 1.0))

## Wild patrols around the camp: the shared catalog for regions, the realm's own count otherwise.
func _patrol_count(index: int) -> int:
	var counts: Array = worldscale.patrol.countByRegion
	return int(counts[index]) if index < counts.size() else int(worlds[index].get("patrols", 5))

## Extra protection from realm armour carried in the pack.
func realm_armor() -> float:
	var total := 0.0
	for id in realm_items:
		if str(realm_items[id].get("kind", "")) == "armor" and int(inventory.get(id, 0)) > 0: total += float(realm_items[id].get("armor", 0.0))
	return total

func _read_catalog(file: String, key: String) -> Array:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://Data/" + file + ".json"))
	return data.get(key, []) if data is Dictionary else []

func _bind_inputs() -> void:
	var key_map: Dictionary = Controls.DEFAULT_KEYS
	for action in key_map:
		if not InputMap.has_action(action): InputMap.add_action(action, .18)
		for key in key_map[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
	var axes := {"forward": [JOY_AXIS_LEFT_Y, -1.0], "back": [JOY_AXIS_LEFT_Y, 1.0], "left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0]}
	# Some Godot builds ship keyboard-only ui_* bindings. Keep the
	# navigator operable with either the left stick or the D-pad and A.
	axes.merge({"ui_up": axes.forward, "ui_down": axes.back, "ui_left": axes.left, "ui_right": axes.right})
	for action in axes:
		var event := InputEventJoypadMotion.new()
		event.device = -1
		event.axis = axes[action][0]
		event.axis_value = axes[action][1]
		InputMap.action_add_event(action, event)
	# Gameplay buttons and triggers are installed by Controls.apply_saved.
	var buttons := {"menu": JOY_BUTTON_START}
	buttons.merge({"ui_accept": JOY_BUTTON_A, "ui_left": JOY_BUTTON_DPAD_LEFT, "ui_right": JOY_BUTTON_DPAD_RIGHT,
		"ui_up": JOY_BUTTON_DPAD_UP, "ui_down": JOY_BUTTON_DPAD_DOWN})
	if not InputMap.has_action("overdrive"): InputMap.add_action("overdrive", .18)
	for action in buttons:
		var event := InputEventJoypadButton.new()
		event.device = -1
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
	arm.spring_length = float(settings.distance)
	arm.collision_mask = 1
	camera_pitch.add_child(arm)
	camera = Camera3D.new()
	camera.current = true
	camera.fov = base_fov()
	arm.add_child(camera)
	_apply_avatar()

## Render short contact shadows before transparent surfaces. No extra pass
## on phones, the two lower detail levels or when shadows are switched off.
func _contact_quality(enabled: bool) -> void:
	if enabled and contact_shade == null:
		var quad := QuadMesh.new()
		quad.size = Vector2(2, 2)
		var material := ShaderMaterial.new()
		material.shader = load("res://shaders/contact_shade.gdshader")
		material.render_priority = -100
		quad.material = material
		contact_shade = MeshInstance3D.new()
		contact_shade.name = "ContactShade"
		contact_shade.mesh = quad
		contact_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		contact_shade.position.z = -1.0
		camera.add_child(contact_shade)
	if contact_shade != null: contact_shade.visible = enabled

## The field of view on foot (graphics setting); vehicles widen it with speed from here.
func base_fov() -> float:
	return float(settings.get("fov", 62.0))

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

func _terrain_material(world: Dictionary, source: TerrainField.Field = null) -> ShaderMaterial:
	if source == null: source = terrain_field
	var material := ShaderMaterial.new()
	material.shader = TerrainShader
	material.set_meta("meadow", str(world.id) in MEADOWS)
	var base := "res://Assets/Textures/" + str(world.ground)
	material.set_shader_parameter("albedo_map", load(base + "-diff.jpg"))
	material.set_shader_parameter("normal_map", load(base + "-nor_gl.jpg"))
	material.set_shader_parameter("roughness_map", load(base + "-rough.jpg"))
	material.set_shader_parameter("roughness_bias", -.18 if int(world.biome) == 5 else .04)
	material.set_meta("cliff", str(world.id) in DAYLIGHT or world.get("group", "") == "planet")
	# Region ground layers: patch tint, exposed-rock color and the damp shoreline band.
	var layers := {"auralis": ["#7f9a52", .55, "#a49f96"], "verdant": ["#5b8a3a", .75, "#8f9a86"],
		"frostspire": ["#dfe8ec", .2, "#8d97a3"], "tideglass": ["#d8c79a", .25, "#b7aa98"],
		"umbral": ["#4f5d3b", .5, "#77786b"], "sunscar": ["#d0a46a", .35, "#c49a72"],
		"celestial": ["#9086c4", .35, "#a8a3c0"], "emberforge": ["#4a2f26", .3, "#6d625e"],
		"devil-haze-sky": ["#5a2a2c", .35, "#7a6466"]}
	var layer: Array = layers.get(str(world.id), world.get("ground_layer", ["#ffffff", 0.0, "#9a98a6"]))
	material.set_shader_parameter("ground_tint", Color(layer[0]))
	material.set_shader_parameter("tint_amount", layer[1])
	material.set_shader_parameter("rock_tint", Color(layer[2]))
	material.set_shader_parameter("wet_level", -.7 if int(world.biome) in [3, 5] else -100.0)
	# Snowfields are naturally bumpy: rock only shows through on genuinely steep mountain faces.
	material.set_shader_parameter("slope_start", .3 if int(world.biome) == 1 else .18)
	material.set_shader_parameter("slope_end", .5 if int(world.biome) == 1 else .36)
	if source != null:
		# Large-region layers: [far colour, flow tint, sediment tint, shore sand, shore band, snow line].
		var looks := {
			"auralis": ["#6f8a4e", "#4f7040", "#9c8f6a", "#b8a77e", 1.2, 330.0], "verdant": ["#4f7a3a", "#3f6a34", "#8f8466", "#a99a74", 1.0, 360.0],
			"frostspire": ["#aab6c2", "#7f93a6", "#9da3aa", "#8f8a82", .8, 45.0], "emberforge": ["#4a3a34", "#2b201c", "#5a4a42", "#3a2c26", 0.0, 100000.0],
			"tideglass": ["#8f9f6c", "#6f8f62", "#c9b98f", "#e2d2a6", 1.3, 100000.0], "umbral": ["#4b5a40", "#3c4a34", "#6e6a52", "#6b6450", .6, 100000.0],
			"sunscar": ["#d1a56c", "#a07850", "#e3c690", "#e3c690", 0.0, 100000.0], "celestial": ["#8f88b8", "#6f6a98", "#b4aed0", "#b4aed0", 0.0, 240.0],
			"hyper-dimension": ["#3a3456", "#2c2846", "#4a4466", "#4a4466", 0.0, 100000.0], "quantum-realms": ["#2e4b55", "#22404a", "#3e5c66", "#3e5c66", 0.0, 100000.0],
			"devil-haze-sky": ["#5a2c2e", "#3a1c1e", "#6a3a36", "#4a2a28", 0.0, 100000.0], "endworld": ["#2a2436", "#1e1a2a", "#3a3448", "#3a3448", 0.0, 100000.0]}
		var look: Array = looks.get(str(world.id), world.get("look", looks.auralis))
		material.set_shader_parameter("far_tint", Color(look[0]))
		material.set_shader_parameter("flow_tint", Color(look[1]))
		material.set_shader_parameter("sediment_tint", Color(look[2]))
		material.set_shader_parameter("shore_tint", Color(look[3]))
		material.set_shader_parameter("shore_band", float(look[4]) if source.water_kind == "water" else 0.0)
		material.set_shader_parameter("snow_line", float(look[5]))
		material.set_shader_parameter("wet_level", source.water_level if source.water_kind == "water" else -100.0)
		if str(world.id) in DAYLIGHT:
			material.set_shader_parameter("albedo_scale", .64 if int(world.biome) in [3, 4] else .80)
			material.set_shader_parameter("slope_start", .115)
			material.set_shader_parameter("slope_end", .275)
		# Bright snow would blow out under the midday sun; mountain faces show their rock.
		material.set_shader_parameter("snow_tint", Color("#c9d2dc"))
		if int(world.biome) == 1:
			material.set_shader_parameter("ground_tint", Color("#8f9aa6"))
			material.set_shader_parameter("tint_amount", .5)
			material.set_shader_parameter("albedo_scale", .66)
			material.set_shader_parameter("slope_start", .14)
			material.set_shader_parameter("slope_end", .3)
	return material

## The ground of territory `home` on the continent; with `other`, that neighbour's ground as the second
## palette for patches across their border. Cached per pair for the current landscape.
const PALETTE_B := ["ground_tint", "tint_amount", "rock_tint", "slope_start", "slope_end", "wet_level", "flow_tint", "sediment_tint",
	"shore_tint", "shore_band", "snow_line", "far_tint", "albedo_scale"]

func _territory_material(home: String, other: String) -> Material:
	var key := home + "|" + other
	if territory_materials.has(key): return territory_materials[key]
	var here: int = world_links._index_of(home)
	var material: ShaderMaterial = terrain_material
	if here >= 0 and here != selected_world:
		material = _terrain_material(worlds[here], TerrainField.load_region(home))
	if not other.is_empty():
		var there: int = world_links._index_of(other)
		if there >= 0:
			if material == terrain_material: material = _terrain_material(worlds[selected_world])
			var b := _terrain_material(worlds[there], TerrainField.load_region(other))
			material.set_shader_parameter("albedo_map_b", b.get_shader_parameter("albedo_map"))
			for name in PALETTE_B:
				var value: Variant = b.get_shader_parameter(name)
				if value != null: material.set_shader_parameter(name + "_b", value)
	_terrain_quality(material)
	territory_materials[key] = material
	return material

# Newly streamed border pairs and cached patches must use the same detail level.
func _terrain_quality(material: ShaderMaterial) -> void:
	material.set_shader_parameter("detail_enabled", quality > 0)
	var cliff := quality > 0 and bool(material.get_meta("cliff", false))
	var stone := "res://landscape/cliff" if cliff else "res://Assets/Textures/dark_rock_02"
	material.set_shader_parameter("cliff", cliff)
	material.set_shader_parameter("rock_albedo", load(stone + "-diff.jpg"))
	material.set_shader_parameter("rock_normal", load(stone + "-nor_gl.jpg"))
	var meadow := quality > 0 and bool(material.get_meta("meadow", false))
	material.set_shader_parameter("meadow", meadow)
	material.set_shader_parameter("sward_color", load("res://landscape/grass-diff.jpg") if meadow else null)
	material.set_shader_parameter("sward_normal", load("res://landscape/grass-nor_gl.jpg") if meadow else null)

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
	# Every dragon species is the procedural, rigged dread dragon instead of its imported GLB.
	if dragons != null and dragons.has_species(id): return _dread(id, parent, position, clip)
	# Fox, raptor, frog, beetle, stag and both mounts are procedural, rigged animals (beast.gd).
	if Beast.has_species(id): return _beast(id, parent, position, clip)
	# Gargoyle, vampire lord, hydra and chimera are procedural and rigged too (mythic.gd).
	if Mythic.has_kind(id):
		var mythic: Node3D = Mythic.new()
		mythic.setup(id, quality)
		parent.add_child(mythic)
		mythic.position = position
		mythic.set_meta("model_id", id)
		mythic.play_clip(clip)
		return mythic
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

func _beast(id: String, parent: Node3D, position: Vector3, clip: String = "Idle") -> Node3D:
	var beast: Node3D = Beast.new()
	beast.setup(id, quality)
	parent.add_child(beast)
	beast.position = position
	beast.set_meta("model_id", id)
	beast.play_clip(clip)
	return beast

func _warden(parent: Node3D, look: Dictionary) -> Node3D:
	var warden: Node3D = NexusWarden.new()
	warden.setup(look, quality)
	parent.add_child(warden)
	return warden

## A procedural dragon of species `id`; `kind` "elder" is the boss form (Sky Tyrant, Hyperdrache).
func _dread(id: String, parent: Node3D, position: Vector3, clip: String = "Idle", kind: String = "") -> Node3D:
	var dread: Node3D = DreadDragon.new()
	dread.setup(dragons._species(id), quality, kind)
	parent.add_child(dread)
	dread.position = position
	dread.set_meta("model_id", id)
	dread.play_clip(clip)
	return dread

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

## Looping clips (locomotion and ambient); everything else is a one-shot.
const LOOPING_CLIPS := ["Idle", "Walk", "Run", "Fly", "Hop", "Wave", "Loop", "Spin"]
## A model without the requested clip plays the nearest one it has (several creatures have no Run).
const CLIP_FALLBACK := {"Run": "Walk", "Hop": "Walk", "Jump": "Idle", "Fly": "Idle"}

func _clip_name(animator: AnimationPlayer, clip: String) -> String:
	for name in animator.get_animation_list():
		if name == clip or str(name).ends_with("/" + clip): return name
	return ""

## Plays `clip` on an imported model (procedural actors take it through play_clip).
## - Locomotion requested every frame keeps playing.
## - A reaction or attack (Hit, Attack_A) plays out before locomotion takes over again; a second hit or
##   the next attack restarts it.
## - A missing clip falls back (Run -> faster Walk).
func _play_animation(node: Node, clip: String) -> void:
	if node.has_method("play_clip"):
		node.play_clip(clip)
		return
	var animator := _animation_player(node)
	if animator == null: return
	var name := _clip_name(animator, clip)
	var rate := 1.0
	if name.is_empty() and CLIP_FALLBACK.has(clip):
		name = _clip_name(animator, str(CLIP_FALLBACK[clip]))
		rate = 1.6 if clip == "Run" else 1.0
	if name.is_empty(): return
	var looping: bool = clip in LOOPING_CLIPS
	if looping and clock < float(node.get_meta("hold_until", -1.0)): return
	var current := str(node.get_meta("clip", ""))
	if current == clip and (looping or clock - float(node.get_meta("clip_at", -10.0)) < .25): return
	var animation := animator.get_animation(name)
	animation.loop_mode = Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
	animator.play(name, .12 if looping else .06)
	if not looping: animator.seek(0.0, true)
	animator.speed_scale = rate
	node.set_meta("clip", clip)
	node.set_meta("clip_at", clock)
	# Hits and attacks hold off locomotion until they have played; death is final until a new clip.
	node.set_meta("hold_until", clock + minf(animation.length, .55 if clip == "Hit" else 1.0) if clip in ["Hit", "Attack_A"] else -1.0)

func _apply_avatar() -> void:
	if is_instance_valid(visual): visual.queue_free()
	visual = _model(selected_avatar, player, Vector3.ZERO)
	_apply_palette(visual)
	ActorLook.apply(self, visual, "hero")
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

## The right fist's grip on any rig: a node on the hand bone whose +Y points where a blade leaves a
## closed fist (the thumb side, model-forward with the arm at rest) and whose X runs along the forearm.
## It is derived from the rest pose, so all avatars hold weapons alike whatever their bone axes; the
## weapon keeps the avatar's size.
func _weapon_grip() -> Node3D:
	for skeleton: Skeleton3D in visual.find_children("*", "Skeleton3D", true, false):
		var hand := -1
		var fore := -1
		for bone in ["Hand_R", "hand_r"]: hand = skeleton.find_bone(bone) if hand < 0 else hand
		for bone in ["Arm_R", "lowerarm_r"]: fore = skeleton.find_bone(bone) if fore < 0 else fore
		if hand < 0: continue
		if fore < 0: fore = skeleton.get_bone_parent(hand)
		var existing := skeleton.find_child("weapon_grip", true, false) as Node3D
		if existing != null: return existing
		var hand_rest := skeleton.get_bone_global_rest(hand)
		var reach := hand_rest.origin - skeleton.get_bone_global_rest(fore).origin
		var along := reach.normalized()
		var to_skeleton := skeleton.global_basis.orthonormalized().inverse() * visual.global_basis.orthonormalized()
		var forward := (to_skeleton * Vector3.BACK).normalized()
		var thumb := forward - along * forward.dot(along)
		if thumb.length() < .2:
			var up := (to_skeleton * Vector3.UP).normalized()
			thumb = up - along * up.dot(along)
		thumb = thumb.normalized()
		var size := visual.global_basis.get_scale().x / maxf(skeleton.global_basis.get_scale().x, .0001)
		var frame := Basis(along, thumb, along.cross(thumb).normalized()).scaled(Vector3.ONE * size)
		var mount := BoneAttachment3D.new()
		mount.bone_name = skeleton.get_bone_name(hand)
		skeleton.add_child(mount)
		var grip := Node3D.new()
		grip.name = "weapon_grip"
		mount.add_child(grip)
		# The fist closes a third of a forearm beyond the wrist.
		grip.transform = hand_rest.affine_inverse() * Transform3D(frame, hand_rest.origin + reach * .32)
		return grip
	return _weapon_socket()

## Seats an imported weapon in the grip: its longest side becomes the blade axis, pointing away from
## its own grip marker (socket_attach), the second-longest side the edges.
static func _seat_weapon(model: Node3D) -> void:
	var bounds := AABB()
	var first := true
	var inverse := model.global_transform.affine_inverse()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var box: AABB = (inverse * mesh.global_transform) * mesh.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	if first: return
	var marker := model.find_child("socket_attach", true, false) as Node3D
	var hold: Vector3 = inverse * marker.global_position if marker != null else bounds.get_center()
	var axis := bounds.get_longest_axis_index()
	var along := Vector3.ZERO
	along[axis] = 1.0
	if (bounds.get_center() - hold).dot(along) < 0: along = -along
	if marker == null: hold = bounds.get_center() - along * bounds.size[axis] * .42
	var sides := bounds.size
	sides[axis] = -1.0
	var edge := Vector3.ZERO
	edge[sides.max_axis_index()] = 1.0
	var turn := Basis(edge, along, edge.cross(along)).transposed()
	model.transform = Transform3D(turn, -(turn * hold))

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
		var socket := _weapon_grip()
		if socket!=null:
			equipment=_model(equipped,socket,Vector3.ZERO,"")
			_seat_weapon(equipment)
			return
	if CombatRules.is_weapon(equipped):
		# Procedural weapons: grip at the origin, the weapon along +Y; the fist sits a little up the handle.
		var hand := _weapon_grip()
		if hand != null:
			equipment = WeaponMesh.build(equipped)
			hand.add_child(equipment)
			equipment.position = Vector3(0, -.12, 0)
			equipment.set_meta("model_id", equipped)
			return
	equipment = _model(equipped, player, Vector3(.42, 1.0, -.15), "Spin")
	# A carried-item display, not a fitted armor/retargeting system.
	equipment.scale = Vector3.ONE * .75

func _ground(x: float, z: float) -> float:
	return Rules.height(int(worlds[selected_world].biome), x, z)

func _build_world() -> void:
	if riding != null: riding.reset()
	if realm_sets != null: realm_sets.reset()
	if world_links != null: world_links.reset()
	if camp_kits != null: camp_kits.reset()
	if territories != null: territories.reset()
	if enemy_roles != null: enemy_roles.reset()
	if is_instance_valid(world_root):
		remove_child(world_root)
		world_root.queue_free()
	if vehicles != null: vehicles.reset()
	if aircraft != null: aircraft.reset()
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
	if fx != null: fx.reset()
	if eye != null: eye.reset()
	if ultimates != null: ultimates.reset()
	var world := chronicle.environment(worlds[selected_world])
	# The region's shared heightfield, joined with the other territories of its layer into one landscape;
	# every _ground() call below reads it.
	# Planets have separate horizons. Their positions on the orbital map
	# never bring another planet's sea or volcano into this one's heightfield.
	var tiles: Dictionary = {} if world.get("group", "") == "planet" else world_links.layer_regions(str(world.id))
	terrain_field = TerrainField.activate_continent(str(world.id), tiles)
	territory_materials.clear()
	terrain_stream = null
	var accent := Color(world.accent)
	var glow := _energy_material(accent)
	var rock := _texture_material("dark_rock_02")
	terrain_material = _terrain_material(world)
	_create_terrain(world_root, terrain_material)
	_create_lighting(world)
	weather = null
	if terrain_field != null:
		weather = Weather.new()
		world_root.add_child(weather)
		weather.setup(str(world.id), accent, quality, world.get("weather", []))
	var random := RandomNumberGenerator.new()
	random.seed = 8171 + selected_world * 137
	var planet: bool = world.get("group", "") == "planet"
	var reach := OW.explorable_radius(int(world.biome))
	var points: Array = open_world.layout_for(selected_world).duplicate()
	var outpost: Variant = _outpost_site()
	if outpost != null: points.append({"kind": "camp", "at": outpost})
	var rift: Variant = dungeons.site()
	if rift != null: points.append({"kind": "rift", "at": rift})
	if not planet: _create_boulders(random, rock, points, reach)
	if terrain_field is TerrainField.Continent: _create_territory_water(terrain_field)
	elif terrain_field != null:
		if terrain_field.has_water(): _create_water(terrain_field.water_kind == "lava", terrain_field.water_level)
	elif int(world.biome) in [2, 3, 5, 9]: _create_water(int(world.biome) in [2, 9])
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
	objective_caption.font = Holo.body_font
	objective_caption.outline_size = 8
	world_root.add_child(objective_caption)
	dragon = _model(str(world.dragon), world_root, Vector3(6, _ground(6, -6), -6))
	dragon.rotation.y = 2.8
	ActorLook.apply(self, dragon, "dragon", Color(str(dragons._species(str(world.dragon)).breath)))
	dragon_perch = dragon.position
	var mounts := ["mount-tidestrider", "mount-emberhound", "mount-tidestrider-blocky"]
	_model(mounts[selected_world % 3], world_root, Vector3(-11, _ground(-11, 5), 5))
	if selected_world >= 8 and selected_world < campaign_count:
		var visitors := ["terragon", "nyxflame", "pyrax-blocky", "sylvara-blocky"]
		_model(visitors[selected_world - 8], world_root, Vector3(-17, _ground(-17, 6), 6))
	var fauna := "fauna-frog" if int(world.biome) in [3, 5] else "fauna-beetle" if int(world.biome) == 4 else "fauna-fox"
	_model(fauna, world_root, Vector3(-10, _ground(-10, -6.5), -6.5))
	_model("fauna-bird", world_root, Vector3(3, _ground(3, 9.5) + 4.2, 9.5), "Fly")
	var camp := ["prop-crate", "prop-barrel", "prop-signpost", "prop-lantern", "prop-banner", "prop-campfire"]
	var clips := ["", "", "", "", "Wave", "Loop"]
	for i in range(camp.size()):
		var x := WorldClock.FIRE_XZ.x if camp[i] == "prop-campfire" else -4.5 + (i % 3) * 1.5
		var z := WorldClock.FIRE_XZ.y if camp[i] == "prop-campfire" else 2.0 + (i / 3) * 1.5
		_model(camp[i], world_root, Vector3(x, _ground(x, z), z), clips[i])
	# Realms raise their own buildings; the campaign regions keep their landmarks.
	if is_realm(): realm_sets.build(world, points)
	else: _create_landmarks(int(world.biome), glow, rock, random)
	# Gates to the neighbouring worlds (connections.json) and the world's own arrival building.
	world_links.build(points)
	camp_kits.build(points)
	# On planets the time anchor moves each era. Respect the same clear zones
	# as the forest, without changing existing campaign landmark RNG streams.
	if planet: _create_boulders(random, rock, points, reach, realm_sets.zones + world_links.zones + camp_kits.zones)
	# The territory's banners: at its door, at every pass and on the ridge at the tile edge.
	territories.build()
	_solidify(world_root.get_node_or_null("RealmArchitecture"))
	_create_flora(world)
	wild_flora = null
	if terrain_field != null:
		wild_flora = WildFlora.new()
		world_root.add_child(wild_flora)
		wild_flora.setup(self, flora, world, selected_world, terrain_field, quality)
	_spawn_patrols()
	open_world.build()
	if outpost != null: NeoOutpost.build(self, outpost)
	vehicles.build()
	aircraft.build()
	dragons.build()
	dungeons.build()
	companions.build()
	story.enter_region()
	_spawn_wildlife()
	fairy_ring.build()
	# Through a gate the traveler arrives at its counterpart; otherwise at camp on a safe spot.
	if not world_links.arrive():
		if camp_kits.use_door and not camp_kits.door.is_empty():
			# Each world starts at its own door, looking out over its camp.
			safety.place(camp_kits.door.position, Safety.GUARD, float(camp_kits.door.facing), 8.0)
			# The first view comes from the camp side, looking back at the traveler stepping out of the door.
			camera_rig.rotation.y = float(camp_kits.door.facing) + .6
		else:
			camera_rig.rotation.y = -PI / 2
			safety.place(Vector3(CAMP.x, 0, CAMP.y), Safety.GUARD)
			camera_rig.rotation.y = -PI / 2
		if not camp_kits.door.is_empty():
			story.queue.push_front(camp_kits.greeting())
			story.next_at = clock + 3.2
	solar.bind()
	kitchen.build()
	watch.bind()
	soundscape.bind()
	_apply_quality()
	_show_title()
	_refresh_ui()

func _create_terrain(parent: Node3D, material: Material) -> void:
	if terrain_field != null:
		# The kilometre-scale region: a streamed quadtree of patches with collision windows.
		terrain_stream = TerrainStream.new()
		parent.add_child(terrain_stream)
		if terrain_field is TerrainField.Continent: terrain_stream.palette = _territory_material
		terrain_stream.setup(terrain_field, material, quality)
		return
	# Without staged heightfields: the former 160 m mesh, an indexed 128 x 128 grid (1.25 m cells).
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
		0: ["#294f7b", "#bbcfda"], 1: ["#425e7a", "#dae4e5"],
		2: ["#311f32", "#b37562"], 3: ["#285c83", "#b9d9d8"],
		4: ["#496078", "#ddc59b"], 5: ["#263943", "#718986"],
		6: ["#211e4a", "#a29ac3"], 7: ["#0c102d", "#605c86"],
		8: ["#051a32", "#497e8c"], 9: ["#210e2c", "#b06b69"],
		10: ["#100f25", "#756386"]}
	var sky_pair: Array = world.get("sky", sky_colors[biome])
	sky_material.set_shader_parameter("zenith",Color(sky_pair[0]))
	sky_material.set_shader_parameter("horizon",Color(sky_pair[1]))
	sky_material.set_shader_parameter("cloud_tint",Color(str(world.cloud)) if world.has("cloud") else Color("#d9e1ea") if biome<7 else Color(sky_pair[1]).lightened(.25))
	sky_material.set_shader_parameter("cloud_detail", quality > 0)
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
	if terrain_field != null:
		# Kilometre views: thin haze that hides the 5 km horizon, mist pooling in the valleys and
		# distant ground taking on the sky colour.
		environment.fog_density = {5: .0016, 9: .0013, 10: .0009, 7: .0008, 8: .0008, 1: .0006}.get(biome, .00055)
		environment.fog_height = (terrain_field.water_level if terrain_field.has_water() else 0.0) + 16.0
		environment.fog_height_density = .02 if biome in [5, 9] else .008
		environment.fog_aerial_perspective = .45
		environment.fog_sky_affect = .3
		environment.fog_sun_scatter = .025 if str(world.id) == "ferrum" else .25
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	# Bloom lifts energy, lights and effects above 1.0; a light grade per region keeps colours rich.
	environment.glow_enabled = quality > 0
	environment.glow_intensity = .55
	environment.glow_strength = .9
	environment.glow_bloom = .02
	environment.glow_hdr_threshold = 1.05
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.07
	environment.adjustment_saturation = 1.18 if biome in [0, 3, 4, 6] else 1.1
	environment.adjustment_brightness = 1.02
	# Realms bring their own light: a dim underworld, a golden heaven, a black lunar sky.
	if world.has("ambient"):
		environment.ambient_light_color = Color(str(world.ambient))
		environment.ambient_light_energy = float(world.get("ambientEnergy", environment.ambient_light_energy))
	if world.has("fogDensity"): environment.fog_density = float(world.fogDensity)
	if world.has("saturation"): environment.adjustment_saturation = float(world.saturation)
	if str(world.id) in DAYLIGHT:
		# Cool skylight in the valleys. Keep the warm key and the authored realm palettes.
		environment.adjustment_saturation = 1.0
		environment.adjustment_contrast = 1.04
		environment.adjustment_brightness = 1.0
		environment.fog_light_color = Color(str(world.fog)).lerp(Color("#aec5de"), .52)
		environment.fog_aerial_perspective = .65
		environment.fog_sky_affect = .12
		environment.fog_height_density = 0.0
		environment.fog_density *= .83
		environment.ambient_light_energy = .49
		environment.glow_bloom = 0.0
	env.environment = environment
	world_root.add_child(env)
	sunlight = DirectionalLight3D.new()
	sunlight.rotation_degrees = Vector3(-28 if biome >= 6 else -38, -35, 0)
	if chronicle.era != Chronicle.PRESENT:
		sunlight.rotation_degrees = Vector3(-19, -68, 0) if chronicle.era == Chronicle.PAST else Vector3(-33, 54, 0)
	sunlight.light_energy = 1.0 if biome >= 6 else 1.4
	# Snowfields under the full sun read as blank white; the high valleys get a softer light.
	if biome == 1 and terrain_field != null: sunlight.light_energy = 1.05
	sunlight.light_color = Color("#ffad7a") if biome in [2, 9] else Color("#f5e7cf")
	if str(world.id) in DAYLIGHT:
		sunlight.light_color = Color("#ffe4c5")
		sunlight.light_energy = .93 if biome == 1 else 1.22
	if world.has("sun"):
		sunlight.light_color = Color(str(world.sun))
		sunlight.light_energy = float(world.get("sunEnergy", sunlight.light_energy))
	sunlight.directional_shadow_max_distance = 45
	world_root.add_child(sunlight)
	sky_material.set_shader_parameter("sun_direction",sunlight.transform.basis.z)
	if realm_sets != null: realm_sets.sky(sky_material, world)
	fill_light = DirectionalLight3D.new()
	fill_light.rotation_degrees = Vector3(-24, 145, 0)
	fill_light.light_color = Color("#8cb8e8") if biome != 9 else Color("#b5a2ed")
	fill_light.light_energy = .36 if biome >= 6 else .30
	if str(world.id) in DAYLIGHT: fill_light.light_energy = .18
	if world.has("fill"): fill_light.light_color = Color(str(world.fill))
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
	# Merchant, bounty giver, chests, shrines and enemy camps keep their own clearings.
	if open_world != null: zones.append_array(open_world.clearings(selected_world))
	if realm_sets != null: zones.append_array(realm_sets.zones)
	if world_links != null: zones.append_array(world_links.zones)
	if camp_kits != null: zones.append_array(camp_kits.zones)
	var outpost: Variant = _outpost_site()
	if outpost != null: zones.append([outpost, 12.5, 10.0])
	# Parking for hover cars and the hyperplane's landing meadow stay clear of trees and grass.
	if vehicles != null:
		for spot in vehicles._spots(): zones.append([spot[0], 4.0, 2.5])
	if aircraft != null:
		var meadow: Variant = aircraft._spot()
		if meadow != null: zones.append([meadow[0], 7.5, 4.5])
	if dungeons != null:
		var rift: Variant = dungeons.site()
		if rift != null: zones.append([rift, 6.5, 4.0])
	return zones

## The region's Nexus Outpost site (cached per region); null when no flat site fits.
func _outpost_site() -> Variant:
	if open_world == null: return null
	if not outpost_sites.has(selected_world):
		var biome := int(worlds[selected_world].biome)
		var homes: Array = _patrol_homes().slice(0, _patrol_count(selected_world))
		outpost_sites[selected_world] = NeoOutpost.site(biome, selected_world, open_world.layout_for(selected_world), homes, open_world._boxes(biome), OW.explorable_radius(biome))
	return outpost_sites[selected_world]

## Extra markers in the Nexus Eye's [position, color, label] format.
func _eye_markers() -> Array:
	var rows: Array = []
	for mark in _extra_markers(): rows.append([mark[0], mark[1], str(mark[3]) if mark.size() > 3 else ""])
	return rows

## Markers beyond the open-world points: the outpost now, vehicles and waystones once integrated.
func _extra_markers() -> Array:
	var marks: Array = []
	var outpost: Variant = _outpost_site()
	if outpost != null: marks.append([Vector3(outpost.x, 0, outpost.y), Color("#4ff3ff"), 5.0, "Nexus-Außenposten"])
	if vehicles != null: marks.append_array(vehicles.markers())
	if aircraft != null: marks.append_array(aircraft.markers())
	if companions != null: marks.append_array(companions.markers())
	if dragons != null: marks.append_array(dragons.markers())
	if riding != null: marks.append_array(riding.markers())
	if mythic_ai != null: marks.append_array(mythic_ai.markers())
	if dungeons != null: marks.append_array(dungeons.markers())
	if world_links != null: marks.append_array(world_links.markers())
	marks.append_array(chronicle.markers())
	marks.append_array(watch.markers())
	return marks

func _create_boulders(random: RandomNumberGenerator, rock: Material, points: Array, reach: float, zones: Array = []) -> void:
	var rock_shapes: Array[ArrayMesh] = []
	for variant in range(8): rock_shapes.append(_rock_mesh(8171 + variant * 137))
	var rock_body := StaticBody3D.new()
	rock_body.name = "RockColliders"
	world_root.add_child(rock_body)
	for i in range(66):
		var angle := i * 2.399963
		var radius := random.randf_range(34, 76)
		var x := cos(angle) * radius
		var z := sin(angle) * radius
		var size := random.randf_range(2, 6)
		var tilt := Vector3(random.randf_range(-.4, .4), angle, random.randf_range(-.3, .3))
		var inside := radius < reach + 4
		if inside and _near_poi(points, Vector2(x, z), size * .5 + 2.5): continue
		var obstructs := false
		for zone in zones:
			if Vector2(x, z).distance_to(zone[0]) < float(zone[1]) + size * .5:
				obstructs = true
				break
		if obstructs: continue
		var stone := _mesh(world_root, rock_shapes[i % rock_shapes.size()], Vector3(x, _ground(x, z) + size * .12, z), Vector3(size, size * .7, size * .85), rock)
		stone.rotation = tilt
		if not inside:
			decorative.append(stone)
			continue
		# Boulders the traveler can reach are solid and drawn in every profile.
		var shape := CylinderShape3D.new()
		shape.radius = size * .4
		shape.height = size * .7
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position = stone.position
		rock_body.add_child(collider)

func _near_poi(points: Array, at: Vector2, clearance: float) -> bool:
	for poi in points:
		if at.distance_to(poi.at) < clearance + (8.0 if poi.kind == "camp" else 2.0): return true
	return false

## Solid collision for the realm gate's pillars, plinths and portcullis; the arch above stays open.
func _solidify(node: Node3D) -> void:
	if node == null: return
	var body := StaticBody3D.new()
	body.name = "LandmarkColliders"
	world_root.add_child(body)
	for mesh in node.find_children("*", "MeshInstance3D", true, false):
		var t: Transform3D = (mesh as Node3D).global_transform
		var box: AABB = (mesh as MeshInstance3D).get_aabb()
		var size := box.size * t.basis.get_scale()
		var center := t * box.get_center()
		if size.y < .5 or center.y - size.y * .5 > _ground(center.x, center.z) + 2.0: continue
		var shape := BoxShape3D.new()
		shape.size = size
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.transform = Transform3D(t.basis.orthonormalized(), center)
		body.add_child(collider)

func _solid_box(center: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	world_root.add_child(body)
	body.position = center
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)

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
	flora = BiomeFlora.build(self, worldscale, world, selected_world, _flora_zones(), _flora_paths(), boxes, water, OW.explorable_radius(int(world.biome)))

func _patrol_kind() -> Dictionary:
	if worlds[selected_world].has("patrol"): return worlds[selected_world].patrol
	var biome := int(worlds[selected_world].biome)
	for kind in worldscale.patrol.kinds:
		if kind.biomes.is_empty() or float(biome) in kind.biomes: return kind
	return worldscale.patrol.kinds[-1]

func _spawn_patrols() -> void:
	patrol_random.seed = 4049 + selected_world * 61
	var homes := _patrol_homes()
	for i in range(_patrol_count(selected_world)):
		var home2: Vector2 = homes[i]
		_spawn_creature(Vector3(home2.x, _ground(home2.x, home2.y) + .1, home2.y), false, -1, enemy_roles.patrol_role(i))
	if terrain_field == null: return
	# Large regions: eight packs roam the open country. Packs further out are stronger and richer
	# (tier 1 to 3: higher level, more health and damage, more experience).
	var random := RandomNumberGenerator.new()
	random.seed = 6113 + selected_world * 71
	var biome := int(worlds[selected_world].biome)
	var reach := OW.explorable_radius(biome)
	var pois: Array = open_world.layout_for(selected_world)
	var packs := 0
	for attempt in range(400):
		if packs >= 8: break
		var angle := random.randf() * TAU
		var distance := random.randf_range(140.0, reach - 60.0)
		var at := Vector2(cos(angle), sin(angle)) * distance
		if not OW.walkable(biome, at.x, at.y) or OW.in_lava(biome, at.x, at.y) or not OW.dry(biome, at.x, at.y) or not OW.connected(biome, at) or _near_poi(pois, at, 45.0): continue
		var tier := 1 + mini(2, int(distance / 330.0))
		# Mixed packs: roles from the pack table, and one member may carry an affix.
		var members: Array = enemy_roles.pack(tier)
		var marked: String = enemy_roles.roll_affix("pack%d" % tier)
		for k in range(members.size()):
			var spot := at + Vector2(random.randf_range(-4, 4), random.randf_range(-4, 4))
			var patrol := _spawn_creature(Vector3(spot.x, _ground(spot.x, spot.y) + .1, spot.y), false, -1, str(members[k]), marked if k == 0 else "")
			patrol.tier = tier
			patrol.xp_factor = float(enemy_roles.role(str(members[k])).get("xp", 1.0))
			patrol.level = int(patrol.level) + tier * 3
			patrol.max_health = float(patrol.max_health) * (1.0 + .35 * tier)
			patrol.health = patrol.max_health
			patrol.damage = float(patrol.damage) * (1.0 + .2 * tier)
			if str(patrol.get("role", "grunt")) == "grunt": patrol.name = "%s · Wildnis" % patrol.name
		packs += 1
	_spawn_lairs(random, biome, reach, pois)

## Mythic lairs (enemies.json): gargoyles perched in pairs on high ground, vampire lords, chimeras and
## a hydra as the region's world boss near water, further out than the packs.
func _spawn_lairs(random: RandomNumberGenerator, biome: int, reach: float, pois: Array) -> void:
	for lair in worlds[selected_world].get("lairs", enemy_roles.data.get("lairs", [])):
		for n in range(int(lair.count)):
			for attempt in range(300):
				var angle := random.randf() * TAU
				var distance := random.randf_range(float(lair.near), maxf(float(lair.near) + 20.0, minf(float(lair.far), reach - 50.0)))
				var at := Vector2(cos(angle), sin(angle)) * distance
				if not OW.walkable(biome, at.x, at.y) or OW.in_lava(biome, at.x, at.y) or not OW.dry(biome, at.x, at.y) or not OW.connected(biome, at) or _near_poi(pois, at, 45.0): continue
				# The hydra prefers a shore: ground a few metres above the region's water.
				if bool(lair.get("water", false)) and terrain_field != null and terrain_field.water_kind == "water" and attempt < 200:
					var above := _ground(at.x, at.y) - float(terrain_field.water_level)
					if above < .5 or above > 6.0: continue
				if bool(lair.get("perch", false)):
					# The highest walkable point close by.
					var best := at
					for k in range(24):
						var probe := at + Vector2.from_angle(k * TAU / 24) * (4.0 + (k % 3) * 4.0)
						if OW.walkable(biome, probe.x, probe.y) and _ground(probe.x, probe.y) > _ground(best.x, best.y): best = probe
					at = best
				for m in range(int(lair.get("members", 1))):
					var spot := at + Vector2(m * 3.2, m * 1.1)
					var creature := _spawn_creature(Vector3(spot.x, _ground(spot.x, spot.y) + .1, spot.y), false, -1, str(lair.role))
					var tier := int(lair.get("tier", 2))
					creature.tier = tier
					creature.level = int(creature.level) + tier * 3
					creature.max_health = float(creature.max_health) * (1.0 + .35 * tier)
					creature.health = creature.max_health
					creature.damage = float(creature.damage) * (1.0 + .2 * tier)
					creature.xp_factor = float(enemy_roles.role(str(lair.role)).get("xp", 1.0))
				break

## One hostile creature. Wild patrols use the region's kind and respawn; camp guards (camp >= 0) and
## their leader (elite) are humanoid enemies that stay defeated. `role` picks a behaviour and body from
## enemies.json (camp guards choose their own when empty); `affix` adds a modifier such as Gepanzert.
func _spawn_creature(home: Vector3, elite: bool, camp: int, role: String = "", affix: String = "") -> Dictionary:
	var kind := _patrol_kind()
	var rules: Dictionary = worldscale.patrol
	var model_id := str(kind.model)
	var model_scale := float(kind.scale)
	var title := str(kind.name)
	if camp >= 0:
		var infernal: bool = int(worlds[selected_world].biome) in [2, 9, 10]
		model_id = "enemy-infernal-sentinel" if infernal else "enemy-bogwraith" if elite else "enemy-shardling"
		model_scale = (1.2 if elite else .9) if infernal else (1.05 if elite else .9)
		title = "Lagerhauptmann" if elite else "Lagerwache"
	if role.is_empty():
		role = "grunt"
		if camp >= 0 and enemy_roles != null:
			var guards := 0
			for other in patrols:
				if int(other.get("camp", -1)) == camp and not other.elite: guards += 1
			role = enemy_roles.camp_role(elite, guards)
			if elite and affix.is_empty(): affix = enemy_roles.roll_affix("elite")
	var look: Dictionary = enemy_roles.model_for(role) if enemy_roles != null else {}
	if not look.is_empty():
		model_id = str(look.model)
		model_scale = float(look.scale)
	var body := CharacterBody3D.new()
	body.name = "Patrol_%d" % patrols.size()
	body.collision_layer = 4
	body.collision_mask = 1 | 2 | 4 | BiomeFlora.FLORA_LAYER
	body.floor_snap_length = .4
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = .48 if elite else .4
	capsule.height = 1.8 if elite else 1.4
	var shape: Array = look.get("capsule", [])
	if shape.size() == 2:
		capsule.radius = float(shape[0])
		capsule.height = maxf(float(shape[1]), capsule.radius * 2.0 + .1)
	collider.shape = capsule
	collider.position.y = capsule.height * .5
	body.add_child(collider)
	world_root.add_child(body)
	body.position = home
	var model := _model(model_id, body, Vector3.ZERO)
	model.scale = Vector3.ONE * model_scale * (1.1 if elite else 1.0)
	ActorLook.apply(self, model, "elite" if elite else "enemy", Color(str(kind.tint)) if kind.has("tint") and camp < 0 else Color(0, 0, 0, 0))
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 2.5 if elite else 2.0
	label.font_size = 26
	label.pixel_size = .006
	label.modulate = Color("#ff9a7a") if elite else Color("#ffd2b0")
	label.font = Holo.body_font
	label.outline_size = 6
	body.add_child(label)
	var max_health := (float(rules.baseHealth) + float(rules.healthPerRegion) * difficulty()) * (2.4 if elite else 1.0)
	var patrol := {"body": body, "visual": model, "health": max_health, "max_health": max_health, "home": home,
		"attack_at": 0.0, "root_until": 0.0, "label": label, "dead": false, "respawn_at": 0.0, "elite": elite,
		"target": home, "wander_at": 0.0, "name": title, "level": 1 + difficulty() * 2 + (2 if elite else 0),
		"damage": (float(rules.baseDamage) + float(rules.damagePerRegion) * difficulty()) * (1.5 if elite else 1.0)}
	if camp >= 0: patrol.camp = camp
	patrol.knock = Vector3.ZERO
	if enemy_roles != null: enemy_roles.assign(patrol, role, affix)
	patrols.append(patrol)
	return patrol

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
		ActorLook.apply(self, node, "animal")
		wildlife.append({"node": node, "center": center, "phase": random.randf() * TAU, "radius": random.randf_range(3, 6), "speed": random.randf_range(.12, .2), "flying": false, "clip": clip})
	# A small herd of red deer grazes in the green and frozen regions, away from the camp.
	if biome in [0, 1, 4, 6, 7, 8]:
		var meadow := Vector2(-30, -22).rotated(selected_world * .7)
		if _ground(meadow.x, meadow.y) < -.2: meadow = Vector2(-24, 18)
		for i in range(3):
			var node := _model("fauna-stag", world_root, Vector3(meadow.x, _ground(meadow.x, meadow.y), meadow.y), "Walk")
			node.scale = Vector3.ONE * (1.0 if i == 0 else .85)
			wildlife.append({"node": node, "center": meadow, "phase": i * 1.9, "radius": 4.0 + i * 1.5, "speed": .07 + i * .015, "flying": false, "clip": "Walk"})
	for i in range(3):
		var node := _model("fauna-bird", world_root, Vector3.ZERO, "Fly")
		wildlife.append({"node": node, "center": Vector2(random.randf_range(-10, 10), random.randf_range(-10, 10)), "phase": i * 2.1, "radius": 14.0 + i * 6.0, "speed": .22 - i * .04, "flying": true, "height": 9.0 + i * 2.5})
	_place_wildlife(0.0)

func _place_wildlife(seconds: float) -> void:
	for entry in wildlife:
		if not is_instance_valid(entry.node): continue
		var a: float = entry.phase + seconds * float(entry.speed)
		var offset: Vector2 = entry.get("offset", Vector2.ZERO)
		var at: Vector2 = entry.center + Vector2(cos(a), sin(a)) * float(entry.radius) + offset
		var y := _ground(at.x, at.y) + (float(entry.height) if entry.flying else 0.0)
		# Procedural animals step at the rate their actual ground speed needs, so the feet never slide.
		var since := seconds - float(entry.get("placed_at", seconds))
		if since > .001 and not entry.flying and entry.node.has_method("natural_speed"):
			var running: bool = entry.node.clip == "Run"
			var natural: float = entry.node.natural_speed(running) * entry.node.scale.x
			if natural > 0.0:
				var ground_speed := Vector2(entry.node.position.x - at.x, entry.node.position.z - at.y).length() / since
				var want := clampf(ground_speed / natural, .35, 3.0)
				entry.node.set_pace(lerpf(float(entry.node.pace), want, clampf(since * 6.0, 0, 1)))
		entry.placed_at = seconds
		entry.node.position = Vector3(at.x, y, at.y)
		var away: Vector2 = entry.get("away", Vector2.ZERO)
		entry.node.rotation.y = atan2(away.x, away.y) if away != Vector2.ZERO else -a + (0.0 if entry.speed > 0 else PI)

## Ground animals bolt away from a traveler who comes within 7 m and drift back once left alone.
func _wildlife_react(delta: float) -> void:
	for entry in wildlife:
		if entry.flying or not is_instance_valid(entry.node): continue
		var offset: Vector2 = entry.get("offset", Vector2.ZERO)
		var away := Vector2(entry.node.position.x - player.position.x, entry.node.position.z - player.position.z)
		var fleeing := away.length() < 7.0 and health > 0
		# A startled animal bolts as fast as its gallop carries it (at most 9 m/s).
		if fleeing: offset += away.normalized() * delta * float(entry.get("flee", 9.0))
		else: offset = offset.move_toward(Vector2.ZERO, delta * 1.2)
		entry.offset = offset.limit_length(16.0)
		entry.away = away.normalized() if fleeing else Vector2.ZERO
		if entry.node.has_method("set_pace"):
			# Procedural animals break into a gallop (frogs hop faster) and settle back to their walk;
			# _place_wildlife matches the step rate to the ground speed.
			var calm := str(entry.get("clip", "Walk"))
			entry.node.play_clip(calm if calm == "Hop" else ("Run" if fleeing else calm))
			if not entry.has("flee") and entry.node.has_method("natural_speed"):
				entry.flee = minf(9.0, maxf(entry.node.natural_speed(true) * entry.node.scale.x * 3.0, 2.5))
			continue
		var animator := _animation_player(entry.node)
		if animator != null: animator.speed_scale = 2.2 if fleeing else 1.0

## The region's dragon on a 60 s cycle: perched, takeoff, a banking circuit over the region, landing.
func _fly_dragon(seconds: float) -> void:
	if not is_instance_valid(dragon): return
	var cycle := fmod(seconds + selected_world * 7.0, 60.0)
	var center := Vector3(0, _ground(0, 0) + 15.0, 0)
	var radius := clampf(open_world.radius * .55, 18.0, 34.0)
	var circuit := func(s: float) -> Vector3:
		var angle := atan2(dragon_perch.z, dragon_perch.x) + (s - 21.0) * .2
		return center + Vector3(cos(angle), sin((s - 21.0) * .5) * .12, sin(angle)) * radius
	var at: Vector3
	var airborne := true
	if cycle < 18.0 or cycle >= 54.0 or (riding != null and clock < riding.hold_until):
		at = dragon_perch
		airborne = false
	elif cycle < 21.0:
		var k := ease((cycle - 18.0) / 3.0, -2.0)
		at = dragon_perch.lerp(circuit.call(21.0), k)
		at.y += sin(k * PI) * 3.0
	elif cycle < 51.0: at = circuit.call(cycle)
	else:
		var k := ease((cycle - 51.0) / 3.0, -2.0)
		at = circuit.call(51.0).lerp(dragon_perch, k)
	var heading := at - dragon.position
	dragon.position = at
	if airborne and Vector2(heading.x, heading.z).length() > .001:
		dragon.rotation.y = lerp_angle(dragon.rotation.y, atan2(heading.x, heading.z), .2)
	dragon.rotation.z = lerpf(dragon.rotation.z, -.32 if airborne and cycle >= 21.0 and cycle < 51.0 else 0.0, .05)
	_play_animation(dragon, "Fly" if airborne else "Idle")

## Each territory of the landscape keeps its own sea or lava at its own level: one sheet per territory
## with water, as large as its tiles within 4 tiles of the region (past the 8 km horizon) and masked to them.
func _create_territory_water(continent: TerrainField.Continent) -> void:
	const SPAN := 4
	var count := SPAN * 2 + 1
	var sheets := {}
	for cz in range(-SPAN, SPAN + 1):
		for cx in range(-SPAN, SPAN + 1):
			var entry: Array = continent.cell(Vector2i(cx, cz))
			var source: TerrainField.Field = entry[0]
			if not source.has_water(): continue
			var region := str(entry[2])
			if not sheets.has(region): sheets[region] = [Image.create(count, count, false, Image.FORMAT_L8), source, Rect2i(cx, cz, 1, 1)]
			(sheets[region][0] as Image).set_pixel(cx + SPAN, cz + SPAN, Color.WHITE)
			sheets[region][2] = (sheets[region][2] as Rect2i).expand(Vector2i(cx, cz)).expand(Vector2i(cx + 1, cz + 1))
	var tile: float = TerrainField.Continent.TILE
	var rect := Rect2(Vector2(-SPAN - .5, -SPAN - .5) * tile, Vector2(count, count) * tile)
	for region in sheets:
		var source: TerrainField.Field = sheets[region][1]
		var cells: Rect2i = sheets[region][2]
		var index: int = world_links._index_of(str(region))
		var area := Rect2((Vector2(cells.position) - Vector2(.5, .5)) * tile, Vector2(cells.size) * tile)
		_create_water(source.water_kind == "lava", source.water_level, worlds[index] if index >= 0 else worlds[selected_world],
			ImageTexture.create_from_image(sheets[region][0]), rect, area)

func _create_water(lava: bool, level: float = NAN, world: Dictionary = {}, mask: Texture2D = null, area := Rect2(), sheet_area := Rect2()) -> void:
	if world.is_empty(): world = worlds[selected_world]
	var material := ShaderMaterial.new()
	material.shader = WaterShader
	material.set_shader_parameter("tint", Color(1, .23, .025, 1) if lava else Color(.035, .24, .29, .82))
	if mask != null:
		material.set_shader_parameter("masked", true)
		material.set_shader_parameter("territory_mask", mask)
		material.set_shader_parameter("mask_rect", Vector4(area.position.x, area.position.y, area.size.x, area.size.y))
	# Realms tint their seas: a black lake, blood-red lava, an alien lagoon.
	var realm_tint := str(world.get("lava" if lava else "water", ""))
	if not realm_tint.is_empty(): material.set_shader_parameter("tint", Color(realm_tint, 1.0 if lava else .84))
	material.set_shader_parameter("lava", lava)
	if lava:
		material.set_shader_parameter("crust_albedo", load("res://Assets/Textures/dark_rock_02-diff.jpg"))
		material.set_shader_parameter("crust_normal", load("res://Assets/Textures/dark_rock_02-nor_gl.jpg"))
	water_materials.append(material)
	var mesh := PlaneMesh.new()
	if not is_nan(level):
		# Seas, lakes, rivers and lava fields of the large region share one level out to the horizon.
		mesh.size = Vector2(40000, 40000)
		mesh.subdivide_width = 128
		mesh.subdivide_depth = 128
		var middle := Vector3(0, level, 0)
		if sheet_area.has_area():
			# A neighbour's sheet: its own tiles only; the gentle swell needs fewer vertices out there.
			mesh.size = sheet_area.size
			middle = Vector3(sheet_area.get_center().x, level, sheet_area.get_center().y)
			var home := str(world.id) == str(worlds[selected_world].id)
			mesh.subdivide_width = 128 if home else 24
			mesh.subdivide_depth = 128 if home else 24
		var sheet := _mesh(world_root, mesh, middle, Vector3.ONE, material)
		sheet.name = ("Lava" if lava else "Water") + ("" if mask == null or str(world.id) == str(worlds[selected_world].id) else "_" + str(world.id))
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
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
		_solid_box(Vector3(x,floor_y+6,z),Vector3(1.7,12,1.7))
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
	capsule.radius = .7 if boss else .45
	capsule.height = 3.6 if boss else 2.5
	collider.shape = capsule
	collider.position.y = capsule.height * .5
	body.add_child(collider)
	world_root.add_child(body)
	body.position = position
	# Guardians wear their region's armor design (nexus_warden.gd REGION_STYLES); the Nexus-Wächter is the horned knight.
	var look := {"boss": boss, "accent": Color(worlds[selected_world].accent) if not boss else Color("#ff3a4a"),
		"style": NexusWarden.REGION_STYLES[selected_world % NexusWarden.REGION_STYLES.size()]}
	var model := _warden(body, look)
	model.scale = Vector3.ONE * (1.4 if boss else 1.0)
	ActorLook.apply(self, model, "boss" if boss else "guardian")
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 4.3 if boss else 3.0
	label.font_size = 28
	label.pixel_size = .006
	label.font = Holo.body_font
	label.outline_size = 6
	body.add_child(label)
	enemies.append({"body": body, "visual": model, "health": 300.0 if boss else 70.0, "max_health": 300.0 if boss else 70.0, "home": position, "attack_at": 0.0, "root_until": 0.0, "boss": boss, "anchor": anchor, "label": label, "dead": false})

func _physics_process(delta: float) -> void:
	if player == null or worlds.is_empty(): return
	clock += delta
	if not touch_points.is_empty(): touch_play.check_shortcut()
	solar.tick(delta)
	kitchen.tick(delta)
	var direction := Input.get_vector("left", "right", "forward", "back")
	for entry in touch_points.values():
		match entry.action:
			"forward": direction.y -= 1
			"back": direction.y += 1
			"left": direction.x -= 1
			"right": direction.x += 1
	direction += controls.movement()
	direction = touch_play.movement(direction)
	direction = direction.limit_length()
	if menu_open or photo or health <= 0: direction = Vector2.ZERO
	# At the wheel or the stick the vehicle takes over movement and camera; the world keeps running.
	if vehicles.driving() or aircraft.flying() or riding.riding():
		var held := not menu_open and not photo
		var pad: bool = controls.device == "pad"
		var boost := held and (Input.is_action_pressed("sprint") or _touch_held("sprint") or (pad and Input.is_action_pressed("dash")))
		var jump := held and (Input.is_action_pressed("jump") or _touch_held("jump"))
		# Sinking: Z on the keyboard, Block on the touch pad, LT on a gamepad.
		var sink := held and (Input.is_action_pressed("descend") or Input.is_action_pressed("block") or _touch_held("block"))
		if vehicles.driving():
			var drive := Vehicles.drive_input(controls.device, direction, Input.get_action_strength("cast") if pad and held else 0.0, Input.get_action_strength("block") if pad and held else 0.0)
			vehicles.physics(delta, drive, boost, jump, held and combat.is_held("attack"), held and combat.edge("dodge") == 1)
			combat.update_pose(pose, delta)
		elif aircraft.flying(): aircraft.physics(delta, Vehicles.drive_input(controls.device, direction), boost, jump, sink, held and combat.is_held("attack"))
		else:
			var steer := Vehicles.drive_input(controls.device, direction)
			riding.physics(delta, Vector2(steer.x, -steer.y), boost, jump, sink, held and combat.is_held("attack"), held and combat.edge("dodge") == 1)
			combat.update_pose(pose, delta)
		if not photo and not menu_open:
			_update_enemies(delta)
			_update_patrols(delta)
			open_world.update(delta)
			if not dungeons.inside(): dragons.update(delta)
			dungeons.update(delta)
			story.update()
		else: _hold_actors()
		_tick_ui()
		return
	var moving := camera_rig.global_basis * Vector3(direction.x, 0, direction.y)
	moving.y = 0
	moving = moving.normalized()
	var sprint: bool = Input.is_action_pressed("sprint") or _touch_held("sprint") or controls.sprinting()
	if settings.sprint_toggle:
		if combat.edge("sprint") == 1: sprint_latched = not sprint_latched
		if direction.length_squared() < .01: sprint_latched = false
		sprint = sprint_latched
	var biome := int(worlds[selected_world].biome)
	# Shallow water slows the traveler; deep water is not walkable.
	var wade := .6 if _deep(player.position.x, player.position.z, .2) and not dungeons.inside() else 1.0
	combat.update(delta, moving)
	heroes.update(delta)
	if combat.dodging():
		player.velocity.x = combat.dodge_dir.x * CombatRules.DODGE_SPEED
		player.velocity.z = combat.dodge_dir.z * CombatRules.DODGE_SPEED
	elif clock >= dash_until:
		# Accelerate toward the target speed instead of snapping; actions slow the traveler down.
		var speed: float = (7.0 if sprint and not combat.blocking else 4.2) * combat.move_factor() * wade * heroes.speed_factor() * (time_slow if clock < time_slow_until else 1.0)
		var planar_velocity := Vector2(player.velocity.x, player.velocity.z).move_toward(Vector2(moving.x, moving.z) * speed, (30.0 if moving.length_squared() > .01 else 38.0) * delta)
		player.velocity.x = planar_velocity.x
		player.velocity.z = planar_velocity.y
	if not player.is_on_floor(): player.velocity.y -= 18 * gravity() * delta
	# Double jump, air dash, glide and Nexus Wings flight adjust the velocity computed above.
	var jump_edge: int = combat.edge("jump")
	if jump_edge == 1 and player.is_on_floor(): player.velocity.y = 6
	player.velocity = traversal.physics(delta, player.velocity, player.is_on_floor(), {"move": moving, "jump_pressed": jump_edge == 1,
		"jump_held": combat.is_held("jump"), "dodge_pressed": combat.dodge_start == clock,
		"sprint": sprint, "descend": Input.is_action_pressed("descend") or (traversal.flying() and _touch_held("block"))})
	var before_move := player.position
	player.move_and_slide()
	if not dungeons.inside() and _deep(player.position.x, player.position.z, .6) and not _deep(before_move.x, before_move.z, .6):
		player.position.x = before_move.x
		player.position.z = before_move.z
		player.velocity.x = 0
		player.velocity.z = 0
		_edge_notice("Zu tief zum Durchwaten.")
	var planar := Vector2(player.position.x, player.position.z)
	if planar.length() > open_world.radius:
		# Toward a neighbour the land goes on into its territory; elsewhere the region ends here.
		if world_links.cross(planar, "foot"): return
		var allowed: Vector2 = world_links.confine(planar)
		if allowed != planar:
			player.position.x = allowed.x
			player.position.z = allowed.y
			_edge_notice(world_links.edge_text(planar))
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
	traversal.apply_pose()
	ultimates.update(delta)
	if photo:
		_play_animation(visual, photo_clip)
		var animator := _animation_player(visual)
		if animator != null: animator.speed_scale = 0.0 if photo_paused else 1.0
		camera_rig.position = player.position + Vector3(0, photo_target_height, 0)
		if photo_orbit and not reduced_motion: camera_rig.rotation.y += delta * .14
	else:
		# Clip choice and playback rate follow the actual ground speed, so feet do not slide while accelerating.
		# Class tempo and haste scale the walk and run speeds, and with them the switch between the clips.
		# In the air the legs stop running: the airborne tuck of the pose layer carries the jump.
		var tempo := maxf(heroes.speed_factor(), .5)
		var airborne: bool = not player.is_on_floor() and float(pose.air) > .5
		var clip := "Idle" if airborne else ("Run" if planar_speed > 5.3 * tempo else "Walk" if planar_speed > .35 else "Idle")
		# Climbing steps the legs; a slide rides on the heels.
		if traversal.climbing: clip = "Walk"
		elif traversal.sliding: clip = "Idle"
		_play_animation(visual, clip)
		var animator := _animation_player(visual)
		if animator != null: animator.speed_scale = 1.0 if clip == "Idle" else clampf(planar_speed / ((7.0 if clip == "Run" else 4.2) * tempo), .65, 1.3)
		camera_rig.position = player.position + Vector3(0, 1.5, 0)
		if not combat.lock_target.is_empty() and not menu_open:
			var to_lock: Vector3 = combat.lock_target.body.position - player.position
			camera_rig.rotation.y = lerp_angle(camera_rig.rotation.y, atan2(-to_lock.x, -to_lock.z), minf(1, delta * 5))
	if not menu_open:
		var right: Vector2 = controls.right_stick()
		if not Input.is_action_pressed("overdrive") and right.length() > float(settings.get("pad_deadzone", .18)): _look(right * delta * 2.5 * float(settings.stick))
	if not photo and not menu_open:
		_update_enemies(delta)
		_update_patrols(delta)
		open_world.update(delta)
		if not dungeons.inside(): dragons.update(delta)
		dungeons.update(delta)
		story.update()
	else: _hold_actors()
	_tick_ui()

## True where water stands more than `depth` metres deep (the region's water level; never in lava regions).
func _deep(x: float, z: float, depth: float) -> bool:
	var level := -.7
	if terrain_field != null:
		if terrain_field.water_kind != "water": return false
		level = terrain_field.water_level
	elif not int(worlds[selected_world].biome) in [3, 5]: return false
	return _ground(x, z) < level - depth

## While the menu or photo mode holds the world, guardians and patrols stand still: their walk cycles stop
## too, instead of walking in place. Flying and scripted bosses keep their own clips.
func _hold_actors() -> void:
	for target in enemies + patrols:
		if target.health <= 0 or target.get("tyrant", false) or target.get("scripted", false) or target.has("dungeon"): continue
		if is_instance_valid(target.get("visual")): _play_animation(target.visual, "Idle")

func _edge_notice(text: String) -> void:
	if clock - edge_notice_at < 3: return
	edge_notice_at = clock
	notice = text

func _process(delta: float) -> void:
	if warp != null: warp.update()
	if soundscape != null and player != null: soundscape.update(delta)
	if safety != null and player != null: safety.update()
	if world_links != null: world_links.update()
	if camp_kits != null: camp_kits.update()
	if territories != null: territories.update()
	if sigil != null: sigil.update()
	if display != null and hud != null: display.immersion(delta)
	if terrain_stream != null and camera != null and player != null: terrain_stream.update(camera.global_position, player.position, 4.0)
	if wild_flora != null and camera != null: wild_flora.update(camera.global_position, 3.0)
	if weather != null and camera != null: weather.follow(camera.global_position)
	if riding != null and is_instance_valid(world_root): riding.update(delta)
	for material in quantum_fields: material.set_shader_parameter("animation_seconds", clock)
	for material in water_materials: material.set_shader_parameter("animation_seconds", clock)
	BiomeFlora.animate(flora, clock)
	if combat != null and camera != null: combat.animate(delta)
	if fx != null: fx.update(delta)
	if fairy_ring != null: fairy_ring.update(delta)
	# Dragons turn their heads to follow the traveler.
	DreadDragon.watch = player.position + Vector3(0, 1.5, 0) if player != null and health > 0 and not photo else Vector3.INF
	if vehicles != null: vehicles.update(delta)
	if aircraft != null: aircraft.update(delta)
	if companions != null and is_instance_valid(world_root): companions.update(delta)
	if eye != null: eye.update(delta)
	if reduced_motion:
		# Reduced motion parks the animals: they stand instead of walking in place.
		for entry in wildlife:
			if is_instance_valid(entry.node) and not entry.flying and entry.node.has_method("play_clip"): entry.node.play_clip("Idle")
	if not reduced_motion:
		_wildlife_react(delta)
		_place_wildlife(clock)
		_fly_dragon(clock)
		dragons.animate(clock)
		if dungeons != null: dungeons.animate(clock)
	if realm_sets != null: realm_sets.animate(clock, reduced_motion)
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
		var distance := body.position.distance_to(player.position)
		if distance < 34.0: enemy.label.text = ("Nexus-Wächter" if enemy.boss else "Ankerwächter") + " · %d" % int(enemy.health)
		# Far from the traveler a guardian stands at its anchor; it is looked at twice a second.
		if distance > 150.0 and body.position.distance_to(enemy.home) < 2.0:
			if clock < float(enemy.get("rest_until", -1.0)) and clock >= float(enemy.get("rest_from", 0.0)): continue
			enemy.rest_until = clock + .5
			enemy.rest_from = clock
			enemy_roles.drive(enemy, Vector3.ZERO, 0.0, delta, Vector3.ZERO)
			continue
		var slowed := clock < float(enemy.get("slow_until", 0.0))
		var engaged: bool = not safety.guarded()
		var busy := _attack_step(enemy, distance, 24.0 if enemy.boss else 12.0, (1.1 if enemy.boss else 1.6) * (1.5 if slowed else 1.0), engaged)
		var destination: Vector3 = player.position if distance < 7 and health > 0 and engaged else enemy.home
		if body.position.distance_to(enemy.home) > 16: destination = enemy.home
		var move := destination - body.position
		move.y = 0
		var chase := not busy and move.length() > 1.5 and clock >= float(enemy.root_until)
		var speed := 2.2 * (.5 if slowed else 1.0)
		# Guardians turn at a limited rate and stride at their ground speed, like the patrols.
		var facing := Vector3(player.position.x - body.position.x, 0, player.position.z - body.position.z) if distance < 7 and not busy else Vector3.ZERO
		enemy_roles.drive(enemy, move if chase else Vector3.ZERO, speed if chase else 0.0, delta, facing)

## Telegraphed melee for guardians, patrols and camp guards: the attack clip and a warning mark start
## first, the hit lands .45 s later only if the player is still in reach. Returns true while committed.
func _attack_step(entry: Dictionary, distance: float, damage: float, interval: float, engaged: bool) -> bool:
	if clock < float(entry.root_until):
		entry.strike_at = -1.0
		return false
	var strike_at := float(entry.get("strike_at", -1.0))
	if strike_at > 0:
		if clock >= strike_at:
			entry.strike_at = -1.0
			if distance < 2.4 and health > 0: enemy_roles.strike(entry, damage)
		return true
	if engaged and distance < 1.9 and clock >= float(entry.attack_at) and health > 0:
		entry.attack_at = clock + interval
		entry.strike_at = clock + .45
		var to: Vector3 = player.position - entry.body.position
		entry.visual.rotation.y = atan2(to.x, to.z)
		enemy_roles.play_attack(entry, .9)
		combat.damage_number(entry.body.position + Vector3.UP * (3.4 if entry.get("boss", false) else 2.6), "!", Color("#ff5a4a"))
		return true
	return false

func _update_patrols(delta: float) -> void:
	enemy_roles.update(delta)
	for patrol in patrols:
		# The Sky Tyrant joins the patrols as a target but runs its own behavior in dragons.gd.
		# Dungeon bosses (the Hyperdrache and the Hypergods) run their own behavior in dungeons.gd.
		if patrol.get("tyrant", false) or patrol.get("scripted", false): continue
		var body: CharacterBody3D = patrol.body
		if patrol.health <= 0:
			patrol.label.text = ""
			if not patrol.dead:
				patrol.dead = true
				patrol.respawn_at = clock + float(worldscale.patrol.respawnSeconds)
				body.collision_layer = 0
				body.collision_mask = 1
				enemy_roles.pace(patrol.visual, 1.0)
				_play_animation(patrol.visual, "Death")
				enemy_roles.on_death(patrol)
			elif clock >= float(patrol.respawn_at) and not patrol.has("camp") and not patrol.has("dungeon") and safety.may_revive(patrol.home):
				# Wild patrols return after a while; camp guards and campaign guardians never do.
				patrol.dead = false
				patrol.health = patrol.max_health
				body.position = patrol.home
				body.collision_layer = 4
				body.collision_mask = 1 | 2 | 4 | BiomeFlora.FLORA_LAYER
				_play_animation(patrol.visual, "Idle")
				enemy_roles.revive(patrol)
			elif not patrol.has("dungeon"): enemy_roles.corpse(patrol)
			continue
		var distance := body.position.distance_to(player.position)
		# Labels show within 30 m (_refresh_ui); further out their text need not be written.
		if distance < 34.0: patrol.label.text = "%s · Stufe %d · %d" % [patrol.name, patrol.level, int(patrol.health)]
		# Out past the collision window a patrol rests on the ground until the traveler comes near;
		# resting patrols are looked at twice a second.
		if distance > 150.0 and not patrol.has("dungeon"):
			if clock < float(patrol.get("rest_until", -1.0)) and clock >= float(patrol.get("rest_from", 0.0)): continue
			patrol.rest_until = clock + .5
			patrol.rest_from = clock
			body.velocity = Vector3.ZERO
			body.position.y = _ground(body.position.x, body.position.z) + .05
			_play_animation(patrol.visual, "Idle")
			continue
		var home: Vector3 = patrol.home
		# Casters and chargers notice the traveler further out and follow a little further from home.
		var notice_range: float = enemy_roles.aggro_range(patrol, float(worldscale.patrol.aggroMetres))
		var leash := float(worldscale.patrol.leashMetres) * (1.5 if patrol.has("camp") else 1.0) * (1.6 if notice_range > float(worldscale.patrol.aggroMetres) else 1.0)
		var aggro: bool = distance < notice_range and health > 0 and not safety.guarded() and body.position.distance_to(home) < leash
		# Rift guards on the sky arena always fight.
		if patrol.has("dungeon"): aggro = health > 0
		# A camp fights together: one guard that sees or is hit by the player alerts the others.
		if patrol.has("camp"):
			if aggro: open_world.alert(patrol)
			elif open_world.alerted(patrol) and health > 0 and not safety.guarded() and distance < 24 and body.position.distance_to(home) < leash: aggro = true
		# Brutes, skirmishers, casters, chargers and healers fight in their own way (enemy_roles.gd).
		if enemy_roles.step(patrol, delta, distance, aggro): continue
		var slowed := clock < float(patrol.get("slow_until", 0.0))
		var busy := _attack_step(patrol, distance, float(patrol.damage), float(patrol.get("interval", 1.4)) * (1.5 if slowed else 1.0), aggro)
		if not aggro and clock >= float(patrol.wander_at):
			var a := patrol_random.randf() * TAU
			var r := patrol_random.randf_range(0, float(worldscale.patrol.wanderMetres))
			patrol.target = home + Vector3(cos(a) * r, 0, sin(a) * r)
			patrol.wander_at = clock + patrol_random.randf_range(3, 6)
		var destination: Vector3 = player.position if aggro else patrol.target
		var move := destination - body.position
		move.y = 0
		var moving := not busy and move.length() > (1.5 if aggro else .4) and clock >= float(patrol.root_until)
		var speed := (2.6 if aggro else 1.1) * (.5 if slowed else 1.0) * float(patrol.get("speed_factor", 1.0))
		# Turn at a limited rate, face the traveler while engaged, stride at the ground speed.
		var facing := Vector3(player.position.x - body.position.x, 0, player.position.z - body.position.z) if aggro else Vector3.ZERO
		if busy: facing = Vector3.ZERO
		enemy_roles.drive(patrol, move if moving else Vector3.ZERO, speed if moving else 0.0, delta, facing)

func _player_level() -> int:
	return Rules.level_for_xp(xp)

## Maximum health at a level, scaled by the hero class.
func _max_health(level: int) -> float:
	return heroes.max_health(level) if heroes != null else Rules.max_health(level)

func _grant_xp(amount: int) -> void:
	if amount <= 0: return
	if heroes != null: amount = heroes.xp(amount)
	var before := _player_level()
	xp = mini(xp + amount, Rules.xp_for_level(Rules.MAX_LEVEL))
	var after := _player_level()
	if after > before:
		health = _max_health(after)
		notice = "Stufe %d erreicht · mehr Leben und Fähigkeitsschaden" % after
	_save_progress()

func _respawn() -> void:
	combat.echo_until = -1.0
	if health > 0: return
	notice = "Du bist zum Expeditionslager zurückgekehrt. Dein Fortschritt bleibt erhalten."
	health = _max_health(_player_level())
	# Whatever chased the traveler to camp goes home; the arrival is protected for a few seconds.
	var camp_at := Vector3(CAMP.x, 0, CAMP.y)
	safety.clear_camp(camp_at)
	safety.place(camp_at, Safety.RESPAWN_GUARD)
	time_slow_until = 0.0
	if dungeons != null: dungeons.on_respawn()

func _progress_for(id: String) -> Dictionary:
	if not progress.has(id): progress[id] = {"anchors": 0, "claimed": false, "defeated": 0, "boss_defeated": false}
	return progress[id]

func _next_campaign_world() -> int:
	for index in range(campaign_count):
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

func _bearing(position: Vector3) -> String:
	var relative: Vector3 = camera_rig.global_basis.inverse() * (position - player.position)
	if absf(relative.z) >= absf(relative.x): return "↑" if relative.z <= 0 else "↓"
	return "→" if relative.x > 0 else "←"

func _objective_hint(objective: Dictionary) -> String:
	if objective.kind == "complete": return "Kampagne abgeschlossen · alle zwölf Regionen gesichert!"
	if objective.kind == "travel": return "Weiter nach %s · Kampagnenjournal im Menü" % worlds[_next_campaign_world()].name
	var position: Vector3 = objective.position
	var distance := player.position.distance_to(position)
	var direction := _bearing(position)
	var action := ""
	match objective.kind:
		"boss": action = "Nexus-Wächter besiegen"
		"portal": action = "Portal abschließen"
		"anchor": action = "Anker %d aktivieren" % (int(objective.index) + 1)
		"guardian": action = "Wächter %d besiegen" % (int(objective.index) + 1)
	var fight: bool = objective.kind in ["boss", "guardian"]
	if _show_touch(): action += " · Angriff" if fight else " · Aktion"
	else: action += " · " + controls.glyph("cast" if fight else "interact")
	return "%s %s · %.0f m" % [direction, action, distance]

func _refresh_journal() -> void:
	var signature := "%d:%d:%s" % [selected_world, chronicle.era, JSON.stringify(progress)]
	if signature == journal_signature: return
	journal_signature = signature
	star_chart.sync()
	var rows: PackedStringArray = []
	var completed := 0
	for index in range(campaign_count):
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
	var realm_rows: PackedStringArray = []
	for index in range(campaign_count, worlds.size()):
		var realm: Dictionary = worlds[index]
		var realm_state: Dictionary = progress.get(realm.id, {})
		world_select.set_item_text(index, ("✓ " if realm_state.get("claimed", false) else "") + _world_label(realm))
		if index - campaign_count < gate_buttons.size():
			var gate: Button = gate_buttons[index - campaign_count]
			gate.text = "%s%s\n%s · ab Stufe %d" % ["● " if index == selected_world else "", realm.name, "Planet" if str(realm.get("group", "")) == "planet" else "Reich", 1 + int(realm.get("difficulty", 0)) * 2]
			gate.disabled = index == selected_world
		realm_rows.append(("● " if index == selected_world else "") + "%s · %s · %s" % [realm.name, "Planet" if str(realm.get("group", "")) == "planet" else "Reich", "gesichert" if realm_state.get("claimed", false) else "empfohlen ab Stufe %d" % (1 + int(realm.get("difficulty", 0)) * 2)])
	var ways: String = world_links.journal()
	journal_text.text = "KAMPAGNE · %d / %d REGIONEN\n%s\n\n%s\n\nREICHE UND PLANETEN · STERNENTOR\n%s\n\nWEGE AUS %s\n%s\n\nGESCHICHTE\n%s" % [completed, campaign_count, worlds[selected_world].objective, "\n".join(rows), "\n".join(realm_rows), str(worlds[selected_world].name).to_upper(), ways if not ways.is_empty() else "keine", story.journal()]
	if not chronicle.header().is_empty():
		journal_text.text = "ZEITREISE · %s\n%s\n\n" % [Chronicle.TALES[chronicle.id()].title, chronicle.next_action(chronicle.id())] + journal_text.text
	var next := _next_campaign_world()
	campaign_button.text = "Alle Regionen abgeschlossen" if next < 0 else "Nächstes Ziel: " + str(worlds[next].name)
	campaign_button.disabled = next < 0 or next == selected_world

## Region names in the travel list; realms and planets say what they are.
func _world_label(world: Dictionary) -> String:
	if not world.has("group"): return str(world.name)
	return "%s (%s)" % [world.name, "Planet" if str(world.group) == "planet" else "Reich"]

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
	if vehicles.driving():
		vehicles.try_interact()
		return
	if aircraft.flying():
		aircraft.try_interact()
		return
	if riding.riding():
		riding.try_interact()
		return
	if dungeons.interact() or dungeons.inside(): return
	if world_links.try_interact() or chronicle.interact(): return
	var state := _progress_for(str(worlds[selected_world].id))
	for i in range(3):
		var a: Vector2 = ANCHORS[i]
		var at := Vector3(a.x, _ground(a.x, a.y), a.y)
		var distance := player.position.distance_to(at)
		if distance <= 2.5:
			if enemies[i].health > 0:
				notice = "Besiege zuerst den Wächter dieses Ankers."
				return
			if Rules.activate(state, i, distance):
				state.defeated = int(state.get("defeated", 0)) | (1 << i)
				var item: Dictionary = items[(i + selected_world * 3) % items.size()]
				inventory[item.id] = mini(MAX_STACK, int(inventory.get(item.id, 0)) + 1)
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
			story.claim_region()
			notice = "Gebiet abgeschlossen · +50 Nexus-Essenz! Wähle dein nächstes Ziel im Menü."
			_save_progress()
		else: notice = "Aktiviere drei Anker. Gebietsbelohnungen gibt es einmalig."
		return
	if watch.interact(): return
	if riding.try_interact(): return
	if fairy_ring.interact(): return
	if open_world.interact(): return
	if companions.interact(): return
	if vehicles.try_interact(): return
	if aircraft.try_interact(): return
	# In the air, Y fires the grappling hook (gamepad).
	if not player.is_on_floor() and traversal.grapple(): return
	# Nothing else near: a bound dragon answers the call (gamepad and touch reach it this way).
	if not riding.tamed.is_empty() and riding.summon(): return
	notice = "Geh in die Nähe eines Ankers, Portals, einer Truhe oder einer Figur."

## Context prompt for whatever E / Y would do right now.
func _interaction_prompt() -> String:
	if vehicles.driving(): return vehicles.prompt()
	if aircraft.flying(): return aircraft.prompt()
	if riding.riding(): return riding.prompt()
	var rift: String = dungeons.prompt()
	if not rift.is_empty() or dungeons.inside(): return rift
	var gate: String = world_links.prompt()
	if not gate.is_empty(): return gate
	var temporal := chronicle.prompt()
	if not temporal.is_empty(): return temporal
	var state := _progress_for(str(worlds[selected_world].id))
	for i in range(ANCHORS.size()):
		var a: Vector2 = ANCHORS[i]
		if player.position.distance_to(Vector3(a.x, _ground(a.x, a.y), a.y)) > 2.5: continue
		if enemies[i].health > 0: return "Anker %d · erst den Wächter besiegen" % (i + 1)
		return "Anker %d · aktiv" % (i + 1) if int(state.anchors) & (1 << i) else "E / Y · Anker %d aktivieren" % (i + 1)
	if player.position.distance_to(Vector3(PORTAL.x, _ground(PORTAL.x, PORTAL.y), PORTAL.y)) <= 3:
		return "Portal · abgeschlossen" if state.claimed else "E / Y · Portal abschließen"
	var fire := watch.prompt()
	if not fire.is_empty(): return fire
	var bond: String = riding.prompt()
	if not bond.is_empty(): return bond
	var blessing: String = fairy_ring.prompt()
	if not blessing.is_empty(): return blessing
	var place: String = open_world.prompt()
	if not place.is_empty(): return place
	var friend: String = companions.prompt()
	if not friend.is_empty(): return friend
	var car: String = vehicles.prompt()
	return car if not car.is_empty() else aircraft.prompt()

func _cast(index: int) -> bool:
	if menu_open or photo or health <= 0 or index < 0 or index >= skills.size() or vehicles.driving() or aircraft.flying(): return false
	var skill: Dictionary = skills[index]
	if not Rules.can_cast(clock, float(cooldowns.get(skill.id, 0))):
		notice = "Die Fähigkeit lädt noch auf."
		return false
	var mode := int(skill.mode)
	soundscape.cue("spell")
	var tuning := CombatRules.ability(mode)
	var level_scale := Rules.damage_scale(_player_level())
	cooldowns[skill.id] = clock + heroes.ability_cooldown(float(skill.cooldown), _player_level())
	if mode == 2: shield_until = clock + float(skill.duration)
	phase_until = maxf(phase_until, clock + float(tuning.get("phase", 0.0)))
	var arrival := player.position
	if mode in [4, 6]:
		combat._face_target()
		var direction := visual.global_basis.z.normalized()
		player.velocity = direction * 16 + Vector3(0, 1, 0)
		dash_until = clock + .18
		arrival = player.position + direction * 2.9
	var damage: float = float(tuning.damage) * level_scale * heroes.stat("ability")
	var radius: float = heroes.ability_radius(float(tuning.radius))
	var earned := 0
	var struck: Array = []
	# Coral Surge and Devil Nova push, Star Rift pulls, Rootstrider roots, Magma Forge burns;
	# Hyper Fold strikes where it lands and Quantum Echo repeats at half strength 0.6 s later.
	if tuning.get("arrive", false): combat.queue_pulse(arrival, damage, radius, Color(skill.color), .2)
	elif damage > 0:
		for target in patrols + enemies:
			if target.health > 0 and target.body.position.distance_to(player.position) <= radius:
				struck.append(target.body.position)
				earned += combat.hit_enemy(target, damage, float(tuning.get("root", 0.0)), float(tuning.get("push", 0.0)), mode == 8)
				if tuning.has("burn") and target.health > 0: combat.ignite(target, float(tuning.burn) * level_scale)
				heroes.on_ability_hit(target)
	if tuning.has("slow"):
		for target in patrols + enemies:
			if target.health > 0 and target.body.position.distance_to(player.position) <= radius: target.slow_until = clock + float(tuning.slow)
	if tuning.get("echo", false): combat.queue_pulse(player.position, damage * .5, radius, Color(skill.color))
	heroes.on_ability_cast(arrival, damage, radius, Color(skill.color))
	combat.cast_at = clock
	combat.cast_style = "ability_%d" % mode
	fx.spawn(mode, player.position, maxf(radius, 1.5), Color(skill.color), arrival, struck)
	notice = str(skill.name)
	_grant_xp(earned)
	return true

func _switch_world(index: int, era: int = Chronicle.PRESENT) -> bool:
	if not chronicle.supports(index, era): return false
	if worlds[index].id == "endworld" and not Rules.endworld_unlocked(progress):
		notice = "Endworld: Schließe Hyper Dimension, Quantum Realms und Devil Haze Sky ab."
		world_select.select(selected_world)
		return false
	selected_world = index
	chronicle.era = era
	journal_signature = ""
	world_select.select(index)
	_build_world()
	_save_progress()
	return true

func _apply_quality() -> void:
	for material in polished_materials.values():material.rim_enabled=quality>0
	if is_instance_valid(visual):_rim_quality(visual)
	# Frame-rate limit, vsync, anti-aliasing and 3D resolution come from the graphics profile (display.gd).
	if display != null: display.apply_rendering()
	var shadow := Display.shadow_level(settings, quality)
	_contact_quality(quality == 2 and shadow > 0 and not Display.mobile())
	if sunlight != null: sunlight.shadow_enabled = shadow > 0
	if fill_light != null: fill_light.visible = quality > 0
	for index in range(accent_lights.size()): accent_lights[index].visible = index < [0, 2, 4][quality]
	if terrain_material != null: _terrain_quality(terrain_material)
	for material in territory_materials.values(): _terrain_quality(material)
	# The large regions are seen to the horizon: far plane, shadow reach and terrain detail follow the profile.
	var view := Display.view_metres(settings, quality)
	if camera != null: camera.far = view if terrain_field != null else 4000.0
	if sunlight != null:
		# Near shadows stay sharp close by; far shadows reach across the region.
		sunlight.directional_shadow_max_distance = ([50.0, 140.0][clampi(shadow - 1, 0, 1)] if shadow > 0 else 45.0) if terrain_field != null else 45.0
		sunlight.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if shadow == 2 and quality == 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	if terrain_stream != null:
		terrain_stream.set_quality(quality)
		terrain_stream.horizon = view
	if wild_flora != null:
		wild_flora.set_quality(quality)
		wild_flora.set_density_factor(Display.flora_factor(settings))
	if camera != null and vehicles != null and aircraft != null and riding != null and not vehicles.driving() and not aircraft.flying() and not riding.riding() and not photo: camera.fov = base_fov()
	kitchen.quality()
	if weather != null: weather.set_quality(quality, reduced_motion)
	for material in water_materials:
		# Only the detailed water variant requests a depth copy. Lava stays on the basic shader.
		var coastal := quality > 0 and not bool(material.get_shader_parameter("lava"))
		var target := CoastalShader if coastal else WaterShader
		if coastal and quality == 2 and not Display.mobile(): target = ReflectiveShader
		if material.shader != target:
			if not coastal: material.set_shader_parameter("ripple_map", null)
			material.shader = target
			if coastal: material.set_shader_parameter("ripple_map", load("res://landscape/ripples.png"))
		material.set_shader_parameter("motion_enabled", not reduced_motion)
		material.set_shader_parameter("ripple_strength", .35 if quality == 0 else .7 if quality == 1 else 1.0)
	for material in quantum_fields: material.set_shader_parameter("motion_enabled", not reduced_motion)
	Holo.material().set_shader_parameter("motion", 0.0 if reduced_motion else 1.0)
	for panel in quantum_panels: panel.visible = quality > 0
	for detail in quantum_detail: detail.visible = quality > 0
	if env != null and env.environment.sky != null:
		env.environment.sky.radiance_size = Sky.RADIANCE_SIZE_256 if quality == 2 else Sky.RADIANCE_SIZE_128
		env.environment.glow_enabled = quality > 0
		var sky_material := env.environment.sky.sky_material as ShaderMaterial
		if sky_material != null:
			var daylight := quality > 0 and str(worlds[selected_world].id) in DAYLIGHT
			sky_material.set_shader_parameter("cloud_detail", quality > 0)
			sky_material.set_shader_parameter("daylight", daylight)
			sky_material.set_shader_parameter("sky_map", load("res://landscape/daylight.jpg") if daylight else null)
	for i in range(decorative.size()):
		if is_instance_valid(decorative[i]): decorative[i].visible = quality == 2 or (i % 4 != 0 if quality == 1 else i % 3 == 0)
	BiomeFlora.apply_quality(flora, quality, reduced_motion)
	if is_instance_valid(world_root): _set_ambient_animation(world_root)
	_save_progress()

## Reduced motion stills ambient props (banners, fires); characters and creatures keep their walk cycles
## so they never slide.
func _set_ambient_animation(node: Node) -> void:
	if node.has_meta("model_id") and not str(node.get_meta("model_id")).begins_with("prop-"): return
	if node is AnimationPlayer: node.speed_scale = 0.0 if reduced_motion else 1.0
	for child in node.get_children(): _set_ambient_animation(child)

func _look(delta: Vector2) -> void:
	looked_at = clock
	camera_rig.rotation.y -= delta.x
	camera_pitch.rotation.x = clampf(camera_pitch.rotation.x - delta.y * (-1.0 if settings.invert_y else 1.0), -.95, .35)

func _touch_held(action: String) -> bool:
	for point in touch_points.values():
		if point.action == action: return true
	return false

func _input(event: InputEvent) -> void:
	if touch_editor.visible:
		if touch_editor.input(event): get_viewport().set_input_as_handled()
		return
	controls.observe(event)
	# A hybrid device can use the full screen with a physical keyboard or pad.
	# Wait until all fingers are up. The next tap restores the pads immediately.
	if event is InputEventScreenTouch and event.pressed and external_input:
		_reveal_touch()
	elif _show_touch() and touch_points.is_empty() and look_pointer < 0 and controls.stick.index < 0:
		if ((event is InputEventKey or event is InputEventJoypadButton) and event.pressed) or (event is InputEventJoypadMotion and absf(event.axis_value) > .5):
			external_input = true
			_refresh_ui()
			_layout_ui()
	# Typing a name or motto: the keys are letters, not actions; Esc leaves the field.
	if event is InputEventKey and get_viewport().gui_get_focus_owner() is LineEdit:
		if event.is_action_pressed("menu"):
			get_viewport().gui_get_focus_owner().release_focus()
			get_viewport().set_input_as_handled()
		return
	# Any press except walking, looking and jumping brings the immersive HUD back.
	if (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton) and event.is_pressed() and not event.is_echo():
		var quiet := event is InputEventMouseButton and (event as InputEventMouseButton).button_index != MOUSE_BUTTON_LEFT
		for action in ["forward", "back", "left", "right", "sprint", "jump"]: quiet = quiet or event.is_action(action)
		if not quiet: immersion_wake = clock
	if event is InputEventKey and event.pressed and not event.echo and not Display.mobile() and controls.capturing.is_empty():
		var key := event as InputEventKey
		if key.keycode == KEY_F11 or (key.keycode == KEY_ENTER and key.alt_pressed):
			display.toggle_fullscreen()
			if is_instance_valid(settings_widgets.get("window_mode")): (settings_widgets.window_mode as OptionButton).select(int(settings.window_mode))
			get_viewport().set_input_as_handled()
			return
	var send_action: bool = not event is InputEventJoypadMotion or controls.trigger_edge(event)
	if controls.input(event):
		get_viewport().set_input_as_handled()
		return
	if not send_action: return
	if event is InputEventScreenTouch and not touch_seen: _reveal_touch()
	if event is InputEventScreenTouch and event.pressed and not menu_open and not photo:
		# Buttons first: the floating stick's zone must not swallow Sprint and Jump beside it.
		for action in touch_buttons:
			var button: TouchOrb = touch_buttons[action]
			if button.contains(event.position):
				if touch_points.has(event.index) or _touch_held(action):
					get_viewport().set_input_as_handled()
					return
				touch_points[event.index] = {"action": action, "since": clock}
				if action != "switch": _touch_action(action)
				immersion_wake = clock
				get_viewport().set_input_as_handled()
				return
	if not menu_open and not photo and controls.touch(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenDrag and touch_points.has(event.index):
		var action: String = touch_points[event.index].action
		var button: TouchOrb = touch_buttons[action]
		if action == "switch" and not button.contains(event.position):
			touch_points.erase(event.index)
		elif action == "attack" and pad_mode.is_empty() and event.position.distance_to(button.get_global_rect().get_center()) > button.size.x:
			_cancel_touch_attack()
			touch_points.erase(event.index)
			notice = "Angriff abgebrochen"
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		if not touch_seen: _reveal_touch()
		if not event.pressed:
			var action: String = touch_points.get(event.index, {}).get("action", "")
			if event.canceled and action == "attack": _cancel_touch_attack()
			touch_points.erase(event.index)
			if action == "switch" and not event.canceled and touch_buttons.switch.is_visible_in_tree():
				_touch_action("switch")
				get_viewport().set_input_as_handled()
				return
			if look_pointer == event.index:
				touch_play.finish(event)
				look_pointer = -1
			return
		if photo and photo_panel.get_global_rect().has_point(event.position): return
		# Let the UI receive the emulated mouse press before capturing a look drag.
		for button in [menu_button, map_button, restore_button]:
			if button.visible and button.get_global_rect().has_point(event.position): return
		if not menu_open and not territories.covers(event.position) and look_pointer < 0:
			look_pointer = event.index
			touch_play.begin(event.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == look_pointer:
		touch_play.drag(event.position)
		_look(event.relative * .004 * float(settings.touch_look))
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not menu_open:
		_look(event.relative * .004 * float(settings.look))
	if event.is_action_pressed("menu"):
		_toggle_menu()
		return
	if menu.visible: return
	if event.is_action_pressed("map"): _toggle_map()
	if event.is_action_pressed("identity") and not photo:
		if sigil.editor_open(): sigil.close()
		else: territories.toggle()
	if event.is_action_pressed("eye") and not menu_open and not photo: eye.toggle()
	for slot in range(4):
		if event.is_action_pressed("ult%d" % (slot + 1)): ultimates.cast(slot)
	if event.is_action_pressed("photo"): _toggle_photo()
	if event.is_action_pressed("interact"): _interact()
	if event.is_action_pressed("cast"): _cast(selected_skill)
	if event.is_action_pressed("dash"): _cast(4)
	if event.is_action_pressed("shield"): _cast(2)
	if event.is_action_pressed("class_skill"): heroes.cast()
	if event.is_action_pressed("dragon") and not menu_open and not photo: riding.summon()
	if event.is_action_pressed("grapple") and not menu_open and not photo: traversal.grapple()
	if event.is_action_pressed("vehicle") and not menu_open and not photo: vehicles.summon()
	if event.is_action_pressed("aircraft") and not menu_open and not photo: aircraft.summon()

func _unhandled_input(event: InputEvent) -> void:
	# Mouse attacks only count when no interface element took the click; touch screens use the attack button.
	if event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and not menu_open and not photo:
		if event.button_index == MOUSE_BUTTON_LEFT:
			combat.mouse_attack = event.pressed and not menu_open and not photo
			if event.pressed: combat.press("attack")
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and not photo:
			camera_arm.spring_length = clampf(camera_arm.spring_length + (-.5 if event.button_index == MOUSE_BUTTON_WHEEL_UP else .5), 2.5, 9.0)

func _exit_tree() -> void:
	# Active effects hold callbacks to their own controller. Release the callbacks
	# even if the player leaves mid-cast before the next region reset.
	if fx != null: fx.reset()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		touch_play.reset()
		if is_instance_valid(touch_editor): touch_editor.abort_drag()
		if controls != null:
			controls.cancel_capture()
			controls.triggers_down.clear()
		if controls != null and controls.stick != null: controls.stick.release()
		touch_points.clear()
		look_pointer = -1
		if combat != null:
			combat.mouse_attack = false
			combat.attack_held_since = -1
			combat.pressed.clear()
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED] and kitchen != null: _save_progress()

func _panel(accent: Color = Holo.CYAN) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Holo.glass(accent))
	panel.material = Holo.material()
	return panel

func _bar(parent: Node, color: Color, height: float, segments: int) -> Control:
	var bar: Control = HoloWidgets.Bar.new()
	bar.color = color
	bar.segments = segments
	bar.custom_minimum_size = Vector2(0, height)
	parent.add_child(bar)
	return bar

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
	ui.theme = Holo.build()
	canvas.add_child(ui)
	# Hit and low-health feedback sits behind every panel.
	fps_label = Label.new()
	fps_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	fps_label.position.y = 4
	fps_label.add_theme_font_size_override("font_size", 13)
	fps_label.add_theme_color_override("font_color", Color("#9fffcf"))
	fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps_label.visible = false
	ui.add_child(fps_label)
	vignette = ColorRect.new()
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vignette_material := ShaderMaterial.new()
	vignette_material.shader = VignetteShader
	vignette.material = vignette_material
	vignette.visible = false
	ui.add_child(vignette)
	# Status module: region, level line, segmented life / stamina / experience, objective, events.
	hud = _panel()
	ui.add_child(hud)
	# Wrapped text can shrink after the first canvas layout or a change of scale.
	hud.minimum_size_changed.connect(_fit_status_hud)
	var hud_column := VBoxContainer.new()
	hud_column.add_theme_constant_override("separation", 5)
	hud.add_child(hud_column)
	hud_title = Holo.title(_label("", hud_column, 15), 15)
	hud_text = _label("", hud_column, 13)
	hud_text.add_theme_color_override("font_color", Holo.MUTED)
	health_bar = _bar(hud_column, Holo.LIFE, 17, 20)
	stamina_bar = _bar(hud_column, Holo.STAMINA, 7, 20)
	xp_bar = _bar(hud_column, Holo.VIOLET, 5, 30)
	objective_text = _label("", hud_column, 15)
	objective_text.add_theme_color_override("font_color", Holo.GOLD)
	timeline_text = _label("", hud_column, 14)
	timeline_text.visible = false
	watch_text = _label("", hud_column, 14)
	watch_text.modulate = StarWatch.TINT
	watch_text.visible = false
	combat_text = _label("", hud_column, 13)
	combat_text.add_theme_color_override("font_color", Color("#bfe9ff"))
	message_text = _label(notice, hud_column, 13)
	hotbar_view = HoloWidgets.Hotbar.new()
	ui.add_child(hotbar_view)
	compass = HoloWidgets.Compass.new()
	ui.add_child(compass)
	hud_overdrive = HudOverdrive.new()
	hud_overdrive.game = self
	hud_overdrive.ultimates = ultimates
	hud_overdrive.eye = eye
	ui.add_child(hud_overdrive)
	title_card = VBoxContainer.new()
	title_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_card.visible = false
	ui.add_child(title_card)
	title_main = Holo.title(_label("", title_card, 40), 40)
	title_sub = _label("", title_card, 16)
	title_sub.add_theme_color_override("font_color", Holo.GOLD)
	for line in [title_main, title_sub]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.add_theme_color_override("font_outline_color", Color(0, 0, 0, .8))
		line.add_theme_constant_override("outline_size", 8)
	menu_button = _button("Menü · Esc", ui, _toggle_menu)
	map_button = _button("Karte · M", ui, _toggle_map)
	restore_button = _button("HUD zeigen", ui, _toggle_photo)
	photo_panel = _panel()
	ui.add_child(photo_panel)
	var photo_scroll := ScrollContainer.new()
	photo_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	photo_panel.add_child(photo_scroll)
	var photo_column := VBoxContainer.new()
	photo_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	photo_scroll.add_child(photo_column)
	Holo.title(_label("FILMISCHE AUFNAHME", photo_column, 18), 18)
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
	var menu_column := VBoxContainer.new()
	menu_column.add_theme_constant_override("separation", 6)
	menu.add_child(menu_column)
	var header := HBoxContainer.new()
	menu_column.add_child(header)
	var title := Holo.title(_label("DEINE EXPEDITION", header, 18), 18)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button("Schließen", header, _toggle_menu).custom_minimum_size = Vector2(104, 38)
	menu_status = _label("", menu_column, 13)
	menu_status.add_theme_color_override("font_color", Color("#ffe3aa"))
	menu_tabs = TabContainer.new()
	menu_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu_tabs.add_theme_font_size_override("font_size", 14)
	var bar := menu_tabs.get_tab_bar()
	bar.add_theme_font_size_override("font_size", 14)
	for state in ["tab_selected", "tab_unselected", "tab_hovered"]:
		var tab_style := ui.theme.get_stylebox(state, "TabContainer").duplicate() as StyleBoxFlat
		tab_style.content_margin_left = 6
		tab_style.content_margin_right = 6
		tab_style.content_margin_top = 13
		tab_style.content_margin_bottom = 13
		menu_tabs.add_theme_stylebox_override(state, tab_style)
		bar.add_theme_stylebox_override(state, tab_style)
	menu_column.add_child(menu_tabs)
	pad_hint = _label("", menu_column, 12)
	pad_hint.add_theme_color_override("font_color", Color("#9fe8ff"))
	pad_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Reise: region travel, campaign journal and this region's open-world progress.
	var journey := _menu_tab("Reise")
	var names: Array = []
	for w in worlds: names.append(_world_label(w))
	world_select = _selector("Region", names, journey)
	world_select.select(selected_world)
	world_select.item_selected.connect(_switch_world)
	campaign_button = _button("", journey, _travel_to_next_objective)
	star_chart = StarChart.new()
	journey.add_child(star_chart)
	star_chart.setup(self)
	watch_panel = WatchPanel.new()
	journey.add_child(watch_panel)
	_button("Dein Wappen gestalten · I", journey, func() -> void: sigil.open())
	# Sternentor: one jump per realm and planet, with the level it is meant for.
	var gate_title := _label("STERNENTOR · REICHE UND PLANETEN", journey, 14)
	gate_title.add_theme_color_override("font_color", Color("#ffd27a"))
	var gate_grid := GridContainer.new()
	gate_grid.columns = 2
	gate_grid.add_theme_constant_override("h_separation", 8)
	gate_grid.add_theme_constant_override("v_separation", 6)
	journey.add_child(gate_grid)
	gate_buttons.clear()
	for index in range(campaign_count, worlds.size()):
		var gate := _button("", gate_grid, func(): warp.start(index))
		gate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gate.add_theme_font_size_override("font_size", 13)
		gate_buttons.append(gate)
	region_text = _label("", journey, 13)
	region_text.add_theme_color_override("font_color", Color("#bfe9ff"))
	journal_text = _label("", journey, 13)
	_label("Drei Wächter besiegen, Anker mit E aktivieren und das Portal abschließen. Hyper Dimension + Quantum Realms + Devil Haze Sky öffnen Endworld. Truhen, Erinnerungssteine, Feindlager und das Kopfgeld liegen in der weiten Region.", journey, 12)
	_refresh_journal()
	# Inventar: carried items, consumables, gold and armor.
	var gear := _menu_tab("Inventar")
	gear_text = _label("", gear, 13)
	inventory_select = _selector("Gegenstand", [""], gear)
	item_text = _label("", gear, 12)
	_button("Ausgewähltes Item tragen", gear, _equip_selected)
	_button("Benutzen · Trank, Nahrung, Schriftrolle", gear, _use_selected)
	kitchen.setup(gear)
	# Fähigkeiten: slot assignment and the tuned effect of every ability.
	var powers := _menu_tab("Fähigkeiten")
	names = []
	for skill in skills: names.append(skill.name)
	skill_select = _selector("Fähigkeit · Q / RT", names, powers)
	skill_select.select(selected_skill)
	skill_select.item_selected.connect(func(i: int): selected_skill = i)
	hotbar_select.clear()
	for slot in range(2):
		var slot_select := _selector("Fähigkeit · Taste %d / Steuerkreuz %s" % [slot + 3, "links" if slot == 0 else "rechts"], names, powers)
		slot_select.select(hotbar[slot])
		slot_select.item_selected.connect(func(i: int): hotbar[slot] = i; _save_progress())
		hotbar_select.append(slot_select)
	_label("Fest belegt: 1 / RB Shade Step · 2 / LB Rime Barrier", powers, 12)
	ability_text = _label("", powers, 12)
	# Figur: model, hero class (stats, passive, class skill and chest kit) and palette.
	var figure := _menu_tab("Figur")
	names = []
	for avatar in avatars: names.append(_avatar_label(str(avatar.id)))
	avatar_select = _selector("Charaktermodell", names, figure)
	for i in range(avatars.size()):
		if avatars[i].id == selected_avatar: avatar_select.select(i)
	avatar_select.item_selected.connect(func(i: int): selected_avatar = str(avatars[i].id); _apply_avatar(); _save_progress())
	names.clear()
	for style in class_styles:names.append(str(style.name))
	class_select=_selector("Heldenklasse · Werte, Passiv und Klassenfähigkeit (G)",names,figure)
	for index in range(class_styles.size()):
		if class_styles[index].id==selected_class:class_select.select(index)
	class_text = _label("", figure, 13)
	class_text.add_theme_color_override("font_color", Color("#cfe9f2"))
	class_select.item_selected.connect(func(i: int): _select_class(str(class_styles[i].id)))
	_refresh_class_text()
	names = ["Originalfarben"]
	for palette in palettes: names.append(str(palette.name))
	palette_select = _selector("Farbvariante · vorhandene Geometrie", names, figure)
	palette_select.select(selected_palette + 1)
	palette_select.item_selected.connect(func(i: int): selected_palette = i - 1; _apply_avatar(); _save_progress())
	settings_panel.setup(self)
	var control_pages := settings_panel.pages(_menu_tab("Steuerung"), ["Kamera", "Touch", "Gamepad", "Komfort"])
	var steering := control_pages[0]
	watch_panel.setup(self, control_pages[3])
	_setting_slider("look", "Kamera · Maus", .3, 2.5, .05, steering)
	_setting_slider("stick", "Kamera · rechter Stick", .3, 2.5, .05, steering)
	_setting_slider("distance", "Kameraabstand", 2.5, 9.0, .1, steering)
	_setting_check("invert_y", "Vertikale Kamera umkehren", steering)
	_setting_check("sprint_toggle", "Sprint umschalten statt halten", steering)
	steering = control_pages[3]
	_setting_check("auto_lock", "Zielhilfe nach Treffern", steering)
	_setting_check("shake", "Bildschirmwackeln bei Treffern", steering)
	_setting_check("numbers", "Schadenszahlen anzeigen", steering)
	_setting_slider("hud_scale", "HUD-Größe", .75, 1.4, .05, steering)
	_label("Echokonter · Parade oder frühes Ausweichen lädt ein Echo. Innerhalb von 3 s angreifen. Antippen verstärkt den Treffer, Halten setzt Gegner in der Nähe fest.", steering, 14)
	steering = control_pages[1]
	touch_editor.launcher = _button("Touch-Tasten anpassen", steering, touch_editor.open)
	touch_editor.launcher.custom_minimum_size.y = 52
	touch_editor.launcher.add_theme_color_override("font_color", Holo.GOLD)
	_label("Goldene Pfeile antippen zum Wechseln zwischen Reise und Kampf. Zum Anpassen gedrückt halten.", steering, 14)
	_setting_slider("touch_look", "Kamera · Wischtempo", .3, 2.5, .05, steering)
	_setting_slider("touch_deadzone", "Stick · Totzone", .05, .4, .01, steering)
	_setting_check("touch_fixed", "Feste Stickposition", steering)
	_setting_check("touch_run", "Bei vollem Ausschlag sprinten", steering)
	_setting_check("touch_target", "Gegner durch Antippen anvisieren", steering)
	_setting_slider("touch_scale", "Touch-Tasten · Größe", .75, 1.5, .05, steering)
	_setting_slider("touch_opacity", "Touch-Tasten · Deckkraft", .3, 1.0, .05, steering)
	_setting_check("left_handed", "Linkshänder · Stick rechts, Aktionen links", steering)
	for key in ["hud_scale", "touch_scale", "touch_opacity"]: (settings_widgets[key] as HSlider).value_changed.connect(func(_v: float) -> void: _layout_ui())
	(settings_widgets["left_handed"] as CheckBox).toggled.connect(func(_v: bool) -> void: _layout_ui())
	# Controller: dead zone, vibration and button labels.
	steering = control_pages[2]
	settings_panel.device_info = _label("Gamepad", steering, 15)
	settings_panel.device_info.add_theme_color_override("font_color", Holo.GOLD)
	_setting_select("pad_style", "Tastensymbole", Display.PAD_STYLES, steering, func(_i: int) -> void: controls.refresh_rows())
	_setting_slider("pad_deadzone", "Stick-Totzone", .05, .45, .01, steering)
	(settings_widgets["pad_deadzone"] as HSlider).value_changed.connect(func(_v: float) -> void: display.apply_deadzone())
	_setting_check("vibration", "Vibration · Gamepad und Handy", steering)
	_setting_slider("vibration_strength", "Vibrationsstärke", .1, 1.0, .05, steering)
	_button("Gamepad belegen", steering, func() -> void:
		menu_tabs.current_tab = 5
		controls.select_bindings(1)
		controls.focus_menu())
	_label("Start öffnet das Menü. Die Schultertasten wechseln den Reiter. Bild ↑ / ↓ wechselt per Tastatur.", steering, 14)
	Holo.title(_label("XINPUT  /  VORLAGEN", steering, 15), 15)
	_label("Ersetzt die Gamepad-Belegung. Für Controller ohne Touchpad oder Share-Taste.", steering, 14)
	_button("Kampf · Back für Auge, rechts für Klasse", steering, _pad_preset.bind(1))
	_button("Reise · Back für Karte, links / rechts für Drache und Haken", steering, _pad_preset.bind(2)).add_theme_font_size_override("font_size", 14)
	_button("Standardbelegung", steering, _pad_preset.bind(0))
	controls.build_rows(_menu_tab("Tasten"))
	var gfx := settings_panel.pages(_menu_tab("Grafik"), ["Profil", "Welt", "Anzeige"])
	var graphics := gfx[2]
	_setting_select("window_mode", "Anzeige" + ("" if Display.mobile() else " · F11 oder Alt+Enter wechselt"), Display.window_names(), graphics, func(_i: int) -> void: display.apply_window())
	_setting_select("hud_mode", "Oberfläche", Display.HUD_MODES, graphics, func(_i: int) -> void: immersion_wake = clock)
	graphics = gfx[0]
	var profile_names: Array = []
	for profile in Display.PROFILES: profile_names.append(str(profile.name))
	profile_names.append("Benutzerdefiniert")
	profile_select = _selector("Grafikprofil", profile_names, graphics)
	profile_select.select(int(settings.profile) if int(settings.profile) >= 0 else Display.CUSTOM)
	profile_select.item_selected.connect(_select_profile)
	settings_panel.summary = _label("", graphics, 15)
	settings_panel.summary.add_theme_color_override("font_color", Holo.GOLD)
	var suggested := Display.detect()
	_button("Empfohlen · " + str(Display.PROFILES[suggested].name), graphics, _select_profile.bind(suggested))
	var detected := _label(Display.device_text(), graphics, 13)
	detected.add_theme_color_override("font_color", Holo.MUTED)
	graphics = gfx[1]
	quality_select = _selector("Detailstufe", Display.DETAIL_NAMES, graphics)
	quality_select.select(quality)
	quality_select.item_selected.connect(func(i: int): quality = i; _custom_graphics())
	_setting_select("view_distance", "Sichtweite", Display.VIEW_NAMES, graphics, func(_i: int) -> void: _custom_graphics())
	_setting_select("flora_density", "Vegetationsdichte", Display.FLORA_NAMES, graphics, func(_i: int) -> void: _custom_graphics())
	_setting_select("shadows", "Schatten", Display.SHADOW_NAMES, graphics, func(_i: int) -> void: _custom_graphics())
	_setting_slider("fov", "Sichtfeld", Display.FOV_RANGE.x, Display.FOV_RANGE.y, 1.0, graphics)
	(settings_widgets["fov"] as HSlider).value_changed.connect(func(value: float) -> void:
		if not photo and not vehicles.driving() and not aircraft.flying() and not riding.riding(): camera.fov = value)
	graphics = gfx[0]
	_setting_slider("render_scale", "3D-Auflösung", .5, 1.0, .05, graphics)
	(settings_widgets["render_scale"] as HSlider).value_changed.connect(func(_v: float) -> void: _custom_graphics(false))
	_setting_select("fps_limit", "Bildraten-Limit (FPS)", Display.FPS_NAMES, graphics, func(_i: int) -> void: _custom_graphics(false))
	_setting_select("msaa", "Kantenglättung (MSAA)", Display.MSAA_NAMES, graphics, func(_i: int) -> void: _custom_graphics(false))
	graphics = gfx[2]
	_setting_check("vsync", "VSync · gegen Bildreißen", graphics)
	(settings_widgets["vsync"] as CheckBox).toggled.connect(func(_v: bool) -> void: display.apply_rendering())
	_setting_check("show_fps", "Bildrate anzeigen", graphics)
	motion_check = CheckBox.new()
	motion_check.text = "Weniger Umgebungsbewegung"
	motion_check.button_pressed = reduced_motion
	graphics.add_child(motion_check)
	motion_check.toggled.connect(func(value: bool): reduced_motion = value; _apply_quality())
	motion_check.custom_minimum_size.y = 48
	_button("Fotomodus", graphics, _toggle_photo)
	# Merchant window: buy from the stock, sell what the traveler carries.
	shop = _panel()
	ui.add_child(shop)
	var shop_frame := VBoxContainer.new()
	shop_frame.add_theme_constant_override("separation", 6)
	shop.add_child(shop_frame)
	var shop_header := HBoxContainer.new()
	shop_frame.add_child(shop_header)
	shop_title = Holo.title(_label("HÄNDLERIN LYRA", shop_header, 18), 18, Holo.GOLD)
	shop_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button("Schließen", shop_header, _close_shop).custom_minimum_size = Vector2(104, 38)
	shop_gold = _label("", shop_frame, 14)
	shop_gold.add_theme_color_override("font_color", Color("#ffd166"))
	var shop_scroll := ScrollContainer.new()
	shop_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shop_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shop_frame.add_child(shop_scroll)
	shop_list = VBoxContainer.new()
	shop_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_scroll.add_child(shop_list)
	minimap = Control.new()
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(minimap)
	minimap.draw.connect(_draw_minimap)
	world_map = WorldMap.new()
	world_map.close_requested.connect(_toggle_map)
	ui.add_child(world_map)
	world_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	prompt_text = _label("", ui, 17)
	prompt_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_text.add_theme_color_override("font_color", Color("#fff1c9"))
	prompt_text.add_theme_color_override("font_outline_color", Color(0, 0, 0, .85))
	prompt_text.add_theme_constant_override("outline_size", 7)
	# Touch movement: an analog stick (full tilt sprints) with sprint and jump beside it.
	controls.stick = Controls.Stick.new()
	controls.stick.options = settings
	ui.add_child(controls.stick)
	movement_pad = Control.new()
	movement_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(movement_pad)
	boss_bar = BossBar.new()
	ui.add_child(boss_bar)
	action_pad = Control.new()
	action_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(action_pad)
	for key in TouchLayout.NAMES:
		if key == "stick": continue
		var button := TouchOrb.new(key)
		var parent := movement_pad if key in ["sprint", "jump"] else action_pad
		parent.add_child(button)
		touch_buttons[key] = button
	touch_editor.setup(self, touch_layout)
	_refresh_inventory()

## Switches the hero class: stats, passive, class skill and the chest kit change at once.
func _select_class(id: String) -> void:
	selected_class = id
	heroes.select(id)
	if class_select != null:
		for index in range(class_styles.size()):
			if str(class_styles[index].id) == id and class_select.selected != index: class_select.select(index)
	health = minf(health, _max_health(_player_level()))
	_apply_avatar()
	_refresh_class_text()
	notice = "Heldenklasse: %s" % heroes.current.get("name", id)
	_save_progress()

func _refresh_class_text() -> void:
	if class_text != null: class_text.text = Heroes.describe(heroes.current, hero_roles)

func _menu_tab(title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# A focused control scrolls into view, so the gamepad can reach the whole page.
	scroll.follow_focus = true
	menu_tabs.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	scroll.add_child(column)
	return column

func _pad_preset(index: int) -> void:
	controls.pad_preset(index)
	menu_tabs.current_tab = 5
	controls.select_bindings(1)
	controls.filter_rows(1 if index == 1 else 0)
	controls.focus_menu()
	controls.binding_help.text = ["Standardbelegung aktiv", "Kampf · Back halten und mit dem rechten Stick wählen", "Reise · Back öffnet die Karte"][index]

func _setting_slider(key: String, title: String, low: float, high: float, step: float, parent: Node) -> void:
	var caption := _label("", parent, 14)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.value = float(settings[key])
	slider.custom_minimum_size.y = 44
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(slider)
	# Sliders draw no focus frame: the caption lights up while the gamepad is on the slider.
	slider.focus_entered.connect(func() -> void: caption.add_theme_color_override("font_color", Holo.GOLD))
	slider.focus_exited.connect(func() -> void: caption.remove_theme_color_override("font_color"))
	var show := func(value: float) -> void: caption.text = "%s · %s" % [title, ("%.1f m" % value) if key == "distance" else ("%d°" % roundi(value)) if key == "fov" else ("%d %%" % roundi(value * 100))]
	show.call(slider.value)
	slider.value_changed.connect(func(value: float) -> void:
		settings[key] = value
		show.call(value)
		if key == "distance" and not photo: camera_arm.spring_length = value
		if not applying_profile: settings_panel.save_later())
	settings_widgets[key] = slider

## A choice stored as an index in the settings.
func _setting_select(key: String, title: String, values: Array, parent: Node, changed: Callable) -> void:
	var option := _selector(title, values, parent)
	option.select(clampi(int(settings[key]), 0, values.size() - 1))
	option.item_selected.connect(func(index: int) -> void:
		settings[key] = index
		changed.call(index)
		_save_progress())
	settings_widgets[key] = option

## Applies a graphics profile and shows its values in the controls.
func _select_profile(index: int) -> void:
	if index >= Display.PROFILES.size():
		settings.profile = Display.CUSTOM
		_save_progress()
		return
	display.use_profile(index)
	applying_profile = true
	profile_select.select(index)
	quality_select.select(quality)
	(settings_widgets["render_scale"] as HSlider).value = float(settings.render_scale)
	applying_profile = false
	(settings_widgets["fps_limit"] as OptionButton).select(int(settings.fps_limit))
	(settings_widgets["msaa"] as OptionButton).select(int(settings.msaa))
	for key in ["view_distance", "flora_density", "shadows"]: (settings_widgets[key] as OptionButton).select(int(settings[key]))
	_apply_quality()
	notice = "Grafikprofil: " + str(Display.PROFILES[index].name)

## A value changed by hand: the profile becomes custom.
func _custom_graphics(world_detail := true) -> void:
	if applying_profile: return
	settings.profile = Display.CUSTOM
	if profile_select != null: profile_select.select(Display.CUSTOM)
	if world_detail: _apply_quality()
	else: display.apply_rendering()

func _setting_check(key: String, title: String, parent: Node) -> void:
	var box := CheckBox.new()
	box.text = title
	box.custom_minimum_size.y = 46
	box.button_pressed = bool(settings[key])
	parent.add_child(box)
	box.toggled.connect(func(value: bool) -> void:
		settings[key] = value
		sprint_latched = false
		_save_progress())
	settings_widgets[key] = box

# ---------------------------------------------------------------- merchant

func _open_shop() -> void:
	shop_open = true
	menu_open = true
	touch_points.clear()
	look_pointer = -1
	_refresh_shop()
	_refresh_ui()

func _close_shop() -> void:
	shop_open = false
	menu_open = false
	touch_points.clear()
	look_pointer = -1
	_refresh_ui()

## The merchant's stock: the shared wares, plus the realm's own wares at the realm's prices.
func _shop_stock() -> Dictionary:
	var stock: Dictionary = OW.SHOP.duplicate()
	stock.merge(worlds[selected_world].get("shop", {}), true)
	return stock

func _buy_price(id: String) -> int:
	return int(_shop_stock().get(id, 0))

func _sell_price(id: String) -> int:
	if realm_items.has(id):
		var spec: Dictionary = realm_items[id]
		return int(spec.price) if str(spec.get("kind", "")) == "material" else int(round(float(spec.price) * .4))
	return OW.sell_price(id)

func _buy(id: String) -> bool:
	var price := _buy_price(id)
	if price <= 0: return false
	if gold < price:
		notice = "Nicht genug Gold für %s." % _item_label(id)
		return false
	gold -= price
	inventory[id] = mini(MAX_STACK, int(inventory.get(id, 0)) + 1)
	notice = "Gekauft: %s · −%d Gold" % [_item_label(id), price]
	_save_progress()
	_refresh_shop()
	return true

func _sell(id: String) -> bool:
	var price := _sell_price(id)
	var owned := int(inventory.get(id, 0))
	if price <= 0 or owned < 1: return false
	if id == equipped and owned == 1:
		notice = "Getragene Gegenstände kannst du nicht verkaufen."
		return false
	inventory[id] = owned - 1
	gold += price
	notice = "Verkauft: %s · +%d Gold" % [_item_label(id), price]
	_save_progress()
	_refresh_shop()
	return true

func _trade(id: String, buying: bool) -> void:
	if buying: _buy(id)
	else: _sell(id)

func _refresh_shop() -> void:
	if shop_list == null: return
	for child in shop_list.get_children():
		shop_list.remove_child(child)
		child.queue_free()
	shop_gold.text = "Dein Gold: %d · Rüstung −%d %% Schaden" % [gold, roundi((OW.armor_reduction(inventory) + realm_armor()) * 100)]
	if shop_title != null: shop_title.text = str(worlds[selected_world].get("merchant", {}).get("title", "HÄNDLERIN LYRA"))
	_label("KAUFEN", shop_list, 14)
	var stock := _shop_stock()
	var realm_stock: Dictionary = worlds[selected_world].get("shop", {})
	if not realm_stock.is_empty():
		Holo.title(_label("AUS DIESEM REICH", shop_list, 13), 13, Holo.GOLD)
		for id in realm_stock: _shop_row(str(id), true)
		Holo.title(_label("NEXUS-WAREN", shop_list, 13), 13)
	for id in stock:
		if not realm_stock.has(id): _shop_row(str(id), true)
	_label("VERKAUFEN", shop_list, 14)
	var any := false
	var sellable: Array = []
	for item in items: sellable.append(str(item.id))
	sellable.append_array(realm_items.keys())
	for id in sellable:
		if int(inventory.get(id, 0)) > 0 and _sell_price(str(id)) > 0:
			_shop_row(str(id), false)
			any = true
	if not any: _label("Nichts zu verkaufen.", shop_list, 12)

func _shop_row(id: String, buying: bool) -> void:
	var row := HBoxContainer.new()
	shop_list.add_child(row)
	var owned := int(inventory.get(id, 0))
	var price := _buy_price(id) if buying else _sell_price(id)
	var caption := _label("%s · %d Gold%s" % [_item_label(id), price, " · %d im Gepäck" % owned if owned > 0 else ""], row, 13)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.custom_minimum_size.x = 180
	var button := _button("Kaufen" if buying else "Verkaufen", row, func(): _trade(id, buying))
	button.custom_minimum_size = Vector2(108, 40)
	button.disabled = buying and gold < price

# ---------------------------------------------------------------- minimap

func _map_point(at: Vector3, center: Vector2, scale: float) -> Vector2:
	var relative: Vector3 = camera_rig.global_basis.inverse() * (at - player.position)
	return center + Vector2(relative.x, relative.z) * scale

## Camera-aligned minimap: region edge, points of interest, open anchors, portal, living enemies.
func _draw_minimap() -> void:
	if player == null or open_world == null or not is_instance_valid(visual): return
	var center := minimap.size * .5
	var radius := minf(minimap.size.x, minimap.size.y) * .5 - 2.0
	var scale := radius / ((75.0 if map_wide else 32.0) * (3.0 if terrain_field != null else 1.0))
	minimap.draw_circle(center, radius, Color(.02, .05, .07, .8))
	var previous := Vector2.INF
	for k in range(73):
		var a := k * TAU / 72
		var point := _map_point(Vector3(cos(a) * open_world.radius, player.position.y, sin(a) * open_world.radius), center, scale)
		if previous != Vector2.INF and previous.distance_to(center) < radius and point.distance_to(center) < radius:
			minimap.draw_line(previous, point, Color(1, .55, .35, .75), 1.5)
		previous = point
	var marks: Array = open_world.markers() + _extra_markers()
	var state := _progress_for(str(worlds[selected_world].id))
	for i in range(ANCHORS.size()):
		var a: Vector2 = ANCHORS[i]
		if not (int(state.anchors) & (1 << i)): marks.append([Vector3(a.x, 0, a.y), Color(worlds[selected_world].accent), 4.5])
	if not state.claimed: marks.append([Vector3(PORTAL.x, 0, PORTAL.y), Color("#f5d38b"), 5.0])
	for mark in marks:
		var point := _map_point(mark[0], center, scale)
		if point.distance_to(center) > radius - 5: point = center + (point - center).limit_length(radius - 5)
		minimap.draw_circle(point, float(mark[2]), mark[1])
	for target in patrols + enemies:
		if target.health <= 0: continue
		var point := _map_point(target.body.position, center, scale)
		if point.distance_to(center) < radius - 3: minimap.draw_circle(point, 4.0 if target.get("boss", false) or target.get("elite", false) else 2.5, Color("#ff5a4a"))
	# The outlined marker distinguishes a time anchor from a resonance anchor.
	if is_instance_valid(chronicle.beacon):
		var point := _map_point(chronicle.beacon.global_position, center, scale)
		point = center + (point - center).limit_length(radius - 9)
		minimap.draw_arc(point, 7.0, 0, TAU, 20, Color("#09242c"), 3.5, true)
		minimap.draw_arc(point, 7.0, 0, TAU, 20, chronicle.caption.modulate, 1.8, true)
	# The arrow follows the avatar's facing; up is the camera's view direction.
	var facing: Vector3 = camera_rig.global_basis.inverse() * visual.global_basis.z
	var forward := Vector2(facing.x, facing.z).normalized()
	if forward.length_squared() < .5: forward = Vector2.UP
	var side := Vector2(-forward.y, forward.x)
	minimap.draw_colored_polygon(PackedVector2Array([center + forward * 7, center - forward * 4 + side * 4.5, center - forward * 4 - side * 4.5]), Color.WHITE)
	var north := (_map_point(player.position + Vector3(0, 0, -100), center, scale) - center).normalized()
	minimap.draw_string(ThemeDB.fallback_font, center + north * (radius - 10) + Vector2(-4, 5), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#cfe6e8"))
	minimap.draw_arc(center, radius, 0, TAU, 48, Color(.3, .72, .74, .85), 2.0)

# ---------------------------------------------------------------- menu details

func _region_summary() -> String:
	var s: Dictionary = open_world.state()
	var totals := {"chest": 0, "camp": 0, "shrine": 0}
	var done := {"chest": 0, "camp": 0, "shrine": 0}
	for entry in open_world.pois:
		var kind := str(entry.kind)
		if not totals.has(kind): continue
		totals[kind] += 1
		var bits := int(s.chests) if kind == "chest" else int(s.camps) if kind == "camp" else int(s.lore)
		if bits & (1 << int(entry.id)): done[kind] += 1
	var bounty: String = ["Späherin Ilka im Lager ansprechen", "Feindlager befreien", "Lohn bei Ilka abholen", "erledigt"][clampi(int(s.quest), 0, 3)]
	return "%s · ERKUNDUNG\nTruhen %d / %d · Feindlager %d / %d · Erinnerungssteine %d / %d\nKopfgeld: %s · erkundbar bis %d m" % [
		str(worlds[selected_world].name).to_upper(), done.chest, totals.chest, done.camp, totals.camp, done.shrine, totals.shrine, bounty, int(open_world.radius)]

func _ability_summary() -> String:
	var level := _player_level()
	var cooldown := CombatRules.cooldown_scale(level)
	var rows: PackedStringArray = ["Stufe %d · Abklingzeiten −%d %% · Schaden ×%.2f" % [level, roundi((1 - cooldown) * 100), Rules.damage_scale(level)]]
	for skill in skills:
		var tuning := CombatRules.ability(int(skill.mode))
		var damage := float(tuning.damage) * Rules.damage_scale(level)
		rows.append("%s · %.1f s%s\n%s" % [skill.name, float(skill.cooldown) * cooldown, " · %d Schaden" % roundi(damage) if damage > 0 else "", tuning.text])
	return "\n\n".join(rows)

func _item_hint(id: String) -> String:
	var hint := "Wertgegenstand"
	match id:
		"item-potion", "item-food": hint = "Heilt 40 Leben · R / Steuerkreuz unten"
		"item-scroll": hint = "Setzt alle Abklingzeiten zurück"
		"item-shield": hint = "Getragen: Blocken hält 85 % statt 60 % ab"
		"tame-lure", "tame-bridle", "tame-sigil": hint = riding.item_text(id)
		"item-helmet", "item-chestplate", "item-gauntlets", "item-boots": hint = "Rüstungsteil im Gepäck: −4 % erlittener Schaden"
		"item-riftblade", "item-hellglaive", "item-plasmablade", "item-gravhammer", "item-pulsespear", "item-soulscythe", "item-seraphblade", "item-infernoaxe", "item-starlance", "item-prismblade":
			var profile := CombatRules.weapon(id)
			hint = "Waffe · Schaden %d / %d / %d · Reichweite %.1f m · T wechselt" % [profile.damage[0], profile.damage[1], profile.damage[2], profile.reach]
			if profile.has("special"): hint += " · Aufgeladener schwerer Schlag: " + str(CombatRules.SPECIALS[profile.special].text)
	if realm_items.has(id):
		var spec: Dictionary = realm_items[id]
		hint = str(spec.get("text", ""))
		if CombatRules.is_weapon(id):
			var weapon := CombatRules.weapon(id)
			hint += " · Waffe · Schaden %d / %d / %d · Reichweite %.1f m · T wechselt" % [weapon.damage[0], weapon.damage[1], weapon.damage[2], weapon.reach]
			if weapon.has("special"): hint += " · Aufgeladener schwerer Schlag: " + str(CombatRules.SPECIALS[weapon.special].text)
		var home_realm := str(spec.get("realm", ""))
		for world in worlds:
			if str(world.id) == home_realm: hint += " · Herkunft: " + str(world.name)
	if _sell_price(id) > 0: hint += " · Händlerwert %d Gold" % _sell_price(id)
	return hint

func _refresh_menu_details() -> void:
	var level := _player_level()
	menu_status.text = "Stufe %d · Gold %d · Essenz %d · Leben %d / %d" % [level, gold, essence, health, _max_health(level)]
	region_text.text = _region_summary()
	var arsenal: PackedStringArray = []
	for id in combat.owned_weapons(): arsenal.append(str(CombatRules.weapon(id).name))
	gear_text.text = "Gold %d · Rüstung −%d %% Schaden · getragen: %s\nWaffen (T wechselt): %s" % [gold, roundi(OW.armor_reduction(inventory) * 100), _item_label(equipped) if not equipped.is_empty() else "nichts", ", ".join(arsenal)]
	var bound: PackedStringArray = []
	for id in riding.tamed: bound.append(str(dragons._species(str(id)).name))
	gear_text.text += "\nBändigung: Köder %d · Zaumzeug %d · Siegel %d · Drachen (N ruft): %s" % [int(inventory.get("tame-lure", 0)), int(inventory.get("tame-bridle", 0)), int(inventory.get("tame-sigil", 0)), ", ".join(bound) if not bound.is_empty() else "noch keiner"]
	if inventory_select.selected >= 0 and inventory_select.selected < inventory_ids.size(): item_text.text = _item_hint(str(inventory_ids[inventory_select.selected]))
	ability_text.text = _ability_summary()

## In a car, a plane or on a dragon the touch pad shows only what steers it, named for what it does
## there; on foot everything comes back.
const PAD_MODES := {
	"car": {"interact": "Aussteigen", "sprint": "Boost", "jump": "Drift", "attack": "Kanone", "dodge": "Hüpfer"},
	"plane": {"interact": "Aussteigen", "sprint": "Boost", "jump": "Steigen", "block": "Sinken", "attack": "Kanonen"},
	"dragon": {"interact": "Absteigen", "sprint": "Boost", "jump": "Steigen", "block": "Sinken", "attack": "Feueratem", "dodge": "Rolle"}}

func _touch_pad_mode() -> void:
	var mode := "car" if vehicles.driving() else "plane" if aircraft.flying() else "dragon" if riding.riding() else ""
	if mode == pad_mode: return
	touch_points.clear()
	combat.pressed.clear()
	pad_mode = mode
	_layout_ui()

func _layout_touch(safe: Rect2) -> void:
	var model := touch_layout
	model.configure(safe, settings.left_handed, settings.touch_scale)
	var data: Dictionary = settings.touch_layout
	var profile: Dictionary = data.profiles[data.active]
	var moving := not pad_mode.is_empty()
	var names: Dictionary = PAD_MODES.get(pad_mode, TouchLayout.NAMES)
	# Group visibility and opacity belong to the parent. Each disk uses its
	# own geometry for both drawing and input, independent of caption length.
	action_pad.position = Vector2(safe.position.x, safe.end.y - TouchLayout.FIELD.y * model.unit)
	action_pad.size = Vector2(safe.size.x, safe.end.y - action_pad.position.y)
	var bounds := Rect2()
	for key in touch_buttons:
		var button: TouchOrb = touch_buttons[key]
		var at := model.screen(TouchLayout.point(profile.slots[key]))
		var diameter := model.diameter(profile.slots, key)
		button.visible = names.has(key) if moving else key not in profile.hidden
		button.place(at - action_pad.position, diameter, profile.labels or moving or key == "switch")
		if button.get_parent() == movement_pad:
			var rect := Rect2(at - button.size * .5, button.size)
			bounds = bounds.merge(rect) if bounds.has_area() else rect
		if moving or key not in TouchLayout.SPELLS and key != "class_skill":
			button.status(names.get(key, ""), false)
	movement_pad.position = bounds.position
	movement_pad.size = bounds.size
	for key in ["jump", "sprint"]:
		touch_buttons[key].position += action_pad.position - bounds.position
	var swap: TouchOrb = touch_buttons.switch
	swap.visible = not moving
	swap.status(TouchLayout.TITLES[data.active], data.active == 1)
	var stick: Controls.Stick = controls.stick
	stick.scale = Vector2.ONE * model.diameter(profile.slots, "stick") / stick.size.x
	stick.home = model.screen(TouchLayout.point(profile.slots.stick)) - stick.size * stick.scale * .5
	if stick.index < 0: stick.position = stick.home
	var zone := safe.size * Vector2(.4, .64)
	stick.zone = Rect2(Vector2(safe.end.x - zone.x if settings.left_handed else safe.position.x, safe.end.y - zone.y), zone)
	if _show_touch():
		hud_overdrive.scale = Vector2.ONE * model.unit
		hud_overdrive.position = model.meter_rect().position
		var prompt_center := model.screen(TouchLayout.RESERVED[1].get_center())
		prompt_text.size = TouchLayout.RESERVED[1].size * model.unit
		prompt_text.position = prompt_center - prompt_text.size * .5
	else:
		hud_overdrive.scale = Vector2.ONE
		hud_overdrive.position = safe.end - HudOverdrive.SIZE
	touch_editor.reflow()

func _touch_profile() -> Dictionary:
	var data: Dictionary = settings.touch_layout
	return data.profiles[data.active]

## Empty assignments inherit the live hotbar. Stable IDs survive catalog reordering.
func _slot_spell(key: String, profile: Dictionary = {}) -> int:
	if not profile.is_empty() and profile.spells.has(key):
		for i in skills.size():
			if skills[i].id == profile.spells[key]: return i
	match key:
		"cast": return selected_skill
		"dash": return 4
		"shield": return 2
		"skill3": return hotbar[0]
		"skill4": return hotbar[1]
	return -1

func _spell_entry(key: String, profile: Dictionary, level: int) -> Dictionary:
	var spell: Dictionary = skills[_slot_spell(key, profile)]
	var wait := maxf(0, float(cooldowns.get(spell.id, 0)) - clock)
	return {"key": controls.shortcut(key), "name": str(spell.name).get_slice(" ", 0),
		"mode": int(spell.mode), "color": str(spell.color), "wait": snappedf(wait, .1),
		"total": heroes.ability_cooldown(float(spell.cooldown), level)}

func _touch_feedback(entries: Array) -> void:
	if not pad_mode.is_empty(): return
	var verb := prompt_text.text.get_slice(" · ", 1) if prompt_text.visible and prompt_text.text.begins_with("Aktion · ") else ""
	touch_buttons.interact.status(verb if not verb.is_empty() else "Aktion", not verb.is_empty())
	touch_buttons.lock.status("Ziel" if combat.lock_target.is_empty() else "Lösen", not combat.lock_target.is_empty())
	touch_buttons.attack.status("Echo" if combat.echo_ready() else "Angriff", combat.echo_ready())
	var wings: bool = traversal.flying()
	var profile := _touch_profile()
	touch_buttons.block.visible = wings or "block" not in profile.hidden
	touch_buttons.block.caption = wings or profile.labels
	touch_buttons.block.status("Sinken" if wings else "Block", combat.blocking)
	touch_buttons.jump.status("Steigen" if wings else ("Gleiten" if traversal.is_gliding() else "Sprung"), wings or traversal.is_gliding())
	touch_buttons.autorun.status("Stopp" if touch_play.running else "Laufen", touch_play.running)
	touch_buttons.heal.status("Heilen", false, int(inventory.get("item-potion", 0)) + int(inventory.get("item-food", 0)))
	for i in TouchLayout.SPELLS.size(): touch_buttons[TouchLayout.SPELLS[i]].ability(entries[i])
	if entries.size() > TouchLayout.SPELLS.size(): touch_buttons.class_skill.ability(entries.back())

func _cancel_touch_attack() -> void:
	combat.attack_held_since = -1
	combat.pressed.erase("attack")

## Switch fires on release so a long press can open the layout editor.
func _touch_action(action: String) -> void:
	touch_fired += 1
	if action == "autorun":
		touch_play.running = not touch_play.running
		notice = "Dauerlauf · Zum Stoppen den Stick bewegen oder Stopp antippen." if touch_play.running else "Dauerlauf aus"
		_refresh_ui()
		return
	if action not in ["sprint", "jump"]: touch_play.running = false
	if action == "switch":
		settings.touch_layout.active = 1 - int(settings.touch_layout.active)
		notice = "Touch · " + str(TouchLayout.TITLES[settings.touch_layout.active])
		_layout_ui()
		_refresh_ui()
		settings_panel.save_later()
		return
	if action in TouchLayout.SPELLS:
		var spell := _slot_spell(action, _touch_profile())
		if action in ["skill3", "skill4"]: combat.press(action, spell)
		else: _cast(spell)
		return
	if action == "dodge" or (pad_mode.is_empty() and action in ["attack", "jump", "sprint", "lock", "heal", "weapon"]):
		combat.press(action)
	match action:
		"interact": _interact()
		"class_skill": heroes.cast()
		"dragon": riding.summon()
		"grapple": traversal.grapple()
		"vehicle": vehicles.summon()
		"aircraft": aircraft.summon()

func _show_touch() -> bool:
	return not external_input and (touch_seen or DisplayServer.is_touchscreen_available())

## Shows the touch pads and lays them out at once; hidden containers skip their children's layout.
func _reveal_touch() -> void:
	external_input = false
	touch_seen = true
	controls.device = "touch"
	_layout_ui()
	_refresh_ui()

func _fit_status_hud() -> void:
	hud.reset_size()
	var zoom := float(settings.hud_scale)
	if _show_touch() and is_instance_valid(action_pad) and action_pad.position.y > hud.position.y:
		var space := action_pad.position.y - hud.position.y - 6
		zoom = minf(zoom, space / maxf(hud.size.y, 1))
	hud.scale = Vector2.ONE * zoom

func _layout_ui() -> void:
	if ui == null: return
	var size := get_viewport().get_visible_rect().size
	# Notch and rounded corners: everything keeps inside the safe area; the picture fills the screen.
	var inset: Vector4 = display.safe_insets() if display != null else Vector4.ZERO
	var left_edge := 16.0 + inset.x
	var top_edge := 16.0 + inset.y
	var right_edge := size.x - 16.0 - inset.z
	var bottom_edge := size.y - 16.0 - inset.w
	hud.position = Vector2(left_edge, top_edge)
	hud.size.x = minf(372, size.x * .42)
	hud.custom_minimum_size.x = hud.size.x
	hud_text.custom_minimum_size.x = hud.size.x - 28
	objective_text.custom_minimum_size.x = hud.size.x - 28
	message_text.custom_minimum_size.x = hud.size.x - 28
	menu_button.position = Vector2(right_edge - 124, top_edge)
	menu_button.size = Vector2(124, 52 if _show_touch() else 44)
	map_button.position = Vector2(right_edge - 236, top_edge)
	map_button.size = Vector2(104, menu_button.size.y)
	restore_button.position = menu_button.position
	restore_button.size = menu_button.size
	menu.position = Vector2(maxf(left_edge, right_edge - 540), top_edge + 60)
	menu.size = Vector2(minf(540, right_edge - left_edge), maxf(140, bottom_edge - top_edge - 60))
	settings_panel.layout(left_edge, bottom_edge)
	star_chart.layout_preview()
	watch_panel.layout_chart()
	shop.position = menu.position
	shop.size = menu.size
	var map_size := clampf(size.y * .26, 96, 160)
	minimap.position = Vector2(right_edge - map_size, top_edge + menu_button.size.y + 12)
	minimap.size = Vector2(map_size, map_size)
	prompt_text.position = Vector2(size.x * .5 - 230, bottom_edge - 198)
	prompt_text.size = Vector2(460, 30)
	# Hotbar: five 50 px slots with names below; compass between the status module and the menu button.
	hotbar_view.size = Vector2(6 * 50 + 5 * 10, 50)
	hotbar_view.position = Vector2(size.x * .5 - hotbar_view.size.x * .5, bottom_edge - 70)
	var zoom := float(settings.hud_scale)
	var left := hud.position.x + hud.size.x * zoom + 20
	var right := map_button.position.x - 20
	var span := minf(380, right - left)
	compass.size = Vector2(maxf(0, span), 30)
	compass.position = Vector2(left + (right - left - span) * .5, top_edge)
	title_card.size = Vector2(minf(720, size.x - 32), 90)
	title_card.position = Vector2(size.x * .5 - title_card.size.x * .5, size.y * .24)
	_layout_touch(Rect2(left_edge, top_edge, right_edge - left_edge, bottom_edge - top_edge))
	_fit_status_hud()
	# The boss bar spans the gap between the status module and the minimap, below the compass.
	var bar_left := hud.position.x + hud.size.x * zoom + 18
	var bar_right := minimap.position.x - 18
	boss_bar.scale = Vector2.ONE * zoom
	boss_bar.size = Vector2(clampf((bar_right - bar_left) / zoom, 200, 560), 70)
	boss_bar.position = Vector2((bar_left + bar_right - boss_bar.size.x * zoom) * .5, top_edge + 42)
	photo_panel.position = Vector2(maxf(left_edge, right_edge - 354), top_edge + 60)
	photo_panel.size = Vector2(minf(354, right_edge - left_edge), maxf(140, bottom_edge - top_edge - 60))

## The HUD's texts, bars and markers refresh 12 times a second; the compass heading, the hurt vignette
## and the title fade follow every physics tick (they move with the camera and the clock).
const UI_INTERVAL := 1.0 / 12.0
var ui_refreshed_at := -10.0
var ui_max_health := 100.0

func _tick_ui() -> void:
	if clock - ui_refreshed_at >= UI_INTERVAL or clock < ui_refreshed_at: _refresh_ui()
	elif hud_text != null: _refresh_motion()

func _refresh_ui() -> void:
	if hud_text == null or worlds.is_empty(): return
	ui_refreshed_at = clock
	if fps_label != null:
		fps_label.visible = bool(settings.get("show_fps", false)) and not photo
		if fps_label.visible: fps_label.text = "%d FPS · 3D %d %%" % [Engine.get_frames_per_second(), roundi(float(settings.render_scale) * 100.0)]
	if pad_hint != null:
		pad_hint.visible = menu_open and controls.device == "pad"
		if pad_hint.visible: pad_hint.text = display.pad_text("LB / RB · Reiter     A · Wählen     B · Zurück     Start · Menü")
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
	var max_health := _max_health(level)
	hud_title.text = str(world.name).to_upper()
	if not chronicle.header().is_empty(): hud_title.text += " · " + chronicle.header()
	hud_text.text = "%s · %s · Stufe %d · Gold %d · Essenz %d" % [solar.time_text(), status, level, gold, essence]
	health_bar.set_value(health / max_health)
	health_bar.set_text("LEBEN", "%d / %d" % [health, max_health])
	stamina_bar.set_value(combat.stamina / CombatRules.MAX_STAMINA)
	var level_floor := Rules.xp_for_level(level)
	xp_bar.set_value(1.0 if level >= Rules.MAX_LEVEL else float(xp - level_floor) / maxf(1, next_xp - level_floor))
	var objective := _current_objective()
	objective_text.text = _objective_hint(objective)
	if is_instance_valid(chronicle.caption): chronicle.caption.visible = not photo
	watch.update_marker()
	watch_text.text = watch.guidance()
	if kitchen.meal >= 0:
		if not watch_text.text.is_empty(): watch_text.text += "\n"
		watch_text.text += kitchen.timer()
	watch_text.visible = not watch_text.text.is_empty()
	timeline_text.text = chronicle.guidance()
	timeline_text.visible = not timeline_text.text.is_empty()
	if timeline_text.visible: timeline_text.modulate = chronicle.caption.modulate
	if is_instance_valid(objective_marker):
		objective_marker.visible = objective.has("position") and not photo
		objective_caption.visible = objective_marker.visible
		if objective_marker.visible:
			var target: Vector3 = objective.position
			objective_marker.position = Vector3(target.x, _ground(target.x, target.z) + .12, target.z)
			objective_caption.position = target + Vector3.UP * 3.5
			objective_caption.text = "NEXUS-WÄCHTER" if objective.kind == "boss" else "PORTAL" if objective.kind == "portal" else "ANKER" if objective.kind == "anchor" else "WÄCHTER"
	var touch := _show_touch()
	var profile := _touch_profile() if touch else {}
	var entries: Array = []
	for key in TouchLayout.SPELLS: entries.append(_spell_entry(key, profile, level))
	if not heroes.current.is_empty():
		var class_skill: Dictionary = heroes.current.skill
		var caption: String = class_skill.name if touch else str(class_skill.name).get_slice(" ", 0)
		entries.append({"key": controls.shortcut("class_skill"), "name": caption, "mode": int(class_skill.fx), "color": str(heroes.current.color),
			"wait": snappedf(heroes.remaining(), .1), "total": heroes.total()})
	if not touch: hotbar_view.set_slots(entries)
	var weapon_name: String = CombatRules.weapon(combat.weapon_id()).name
	combat_text.text = "%s%s · %s" % [weapon_name, " · Ziel erfasst" if not combat.lock_target.is_empty() else "", xp_text]
	if combat.echo_ready():
		combat_text.text += "\nEcho %.1f s · %s antippen für Konter, halten für Welle" % [combat.echo_until - clock, controls.glyph("attack")]
	message_text.text = notice
	_refresh_instruments(objective, max_health, touch)
	_fit_status_hud()
	for i in range(anchor_nodes.size()): anchor_nodes[i].scale.y = .6 if bits & (1 << i) else 1.7
	hud.visible = not photo and not menu_open
	hud_overdrive.visible = hud.visible
	if (menu_open or photo) and territories.card != null: territories.card.visible = false
	hotbar_view.visible = not photo and not menu_open and not touch
	compass.visible = not photo and not menu_open and compass.size.x >= 160
	menu_button.visible = not photo and not menu_open
	map_button.visible = not photo and not menu_open
	menu_button.text = "Menü" if touch else ("Menü · Start" if controls.device == "pad" else "Menü · Esc")
	map_button.text = "Karte" if touch else "Karte · " + controls.shortcut("map")
	if not touch or menu_open or photo or health <= 0: touch_play.reset()
	restore_button.visible = photo
	restore_button.text = "Zurück zum Spiel"
	photo_panel.visible = photo
	for enemy in enemies: enemy.label.visible = not photo
	for patrol in patrols: patrol.label.visible = not photo and patrol.body.position.distance_squared_to(player.position) < 900
	menu.visible = menu_open and not touch_editor.visible and not shop_open and not world_map.visible and not photo and not territories.panel_open() and not sigil.editor_open()
	shop.visible = shop_open and not photo
	var pads := touch
	movement_pad.visible = pads and not menu_open and not photo
	action_pad.visible = pads and not menu_open and not photo
	if pads: _touch_pad_mode()
	controls.stick.visible = movement_pad.visible
	if not controls.stick.visible and controls.stick.index >= 0: controls.stick.release()
	prompt_text.text = controls.prompt(_interaction_prompt()) if not menu_open and not photo else ""
	prompt_text.visible = not prompt_text.text.is_empty()
	if pads and not menu_open: _touch_feedback(entries)
	boss_bar.show_status(_boss_status() if not photo and not menu_open else {})
	minimap.visible = not menu_open and not photo
	if minimap.visible: minimap.queue_redraw()
	if menu_open and not shop_open and not world_map.visible:
		_refresh_inventory()
		_refresh_journal()
		_refresh_menu_details()
		watch_panel.refresh()
		kitchen.refresh()

## Compass bearings, damage vignette and the region title card.
func _refresh_instruments(objective: Dictionary, max_health: float, touch: bool) -> void:
	ui_max_health = max_health
	var marks: Array = []
	if objective.has("position"):
		var to: Vector3 = objective.position - player.position
		marks.append([atan2(to.x, -to.z), Holo.GOLD])
	for mark in open_world.markers() + _extra_markers():
		var to: Vector3 = mark[0] - player.position
		if Vector2(to.x, to.z).length() < 60 or mark[1] == StarWatch.TINT or (is_instance_valid(chronicle.beacon) and mark[0] == chronicle.beacon.global_position):
			marks.append([atan2(to.x, -to.z), mark[1]])
	compass.marks = marks
	_refresh_motion()

func _refresh_motion() -> void:
	compass.heading = wrapf(-camera_rig.rotation.y, -PI, PI)
	if compass.visible: compass.queue_redraw()
	var hurt := clampf(1.0 - (clock - float(combat.flinch_at)) / .6, 0, 1)
	var danger := clampf(1.0 - health / (ui_max_health * .3), 0, 1) if health > 0 else 0.0
	vignette.visible = (hurt > 0 or danger > 0) and not photo
	if vignette.visible:
		vignette.material.set_shader_parameter("hurt", hurt)
		vignette.material.set_shader_parameter("danger", danger)
		vignette.material.set_shader_parameter("pulse", 0.0 if reduced_motion else 1.0)
	var shown := clock - title_at
	title_card.visible = title_cards and shown < 4.2 and not photo and not menu_open
	if title_card.visible: title_card.modulate.a = clampf(minf(shown / .45, (4.2 - shown) / .9), 0, 1)

func _show_title() -> void:
	var world: Dictionary = worlds[selected_world]
	title_main.text = str(world.name).to_upper()
	var chapter: String = story.chapter_title() if story != null else ""
	title_sub.text = chapter if not chapter.is_empty() else ("%s · %s · %s" % ["PLANET" if str(world.get("group", "")) == "planet" else "REICH", world.get("title", ""), world.objective] if is_realm() else "REGION %d / %d · %s" % [selected_world + 1, campaign_count, world.objective])
	if not chronicle.header().is_empty():
		title_sub.text = "%s · %s · %s" % [chronicle.header(), chronicle.date(world.id, chronicle.era), Chronicle.TALES[world.id].title]
	title_at = clock
	if territories != null: territories.arrive()

## Full-screen region map with every point of interest; pauses the world like the menu.
func _toggle_map() -> void:
	if world_map.visible:
		world_map.visible = false
		menu_open = false
		_refresh_ui()
		return
	if menu_open or photo: return
	var colors := {"merchant": Color("#7fe9a8"), "quest": Color("#9fc8ff"), "chest": Color("#ffd166"), "shrine": Color("#d6a8ff"), "camp": Color("#ff6a5a")}
	var s: Dictionary = open_world.state()
	var marks: Array = []
	for entry in open_world.pois:
		var kind := str(entry.kind)
		var done := false
		if kind == "chest": done = int(s.chests) & (1 << int(entry.id)) != 0
		if kind == "camp": done = open_world.camp_cleared(int(entry.id))
		var color: Color = colors.get(kind, Color.WHITE)
		marks.append([entry.position, color.darkened(.55) if done else color, 4.0, "" if kind == "chest" else str(entry.title)])
	var state := _progress_for(str(worlds[selected_world].id))
	for i in range(ANCHORS.size()):
		var a: Vector2 = ANCHORS[i]
		var active: bool = int(state.anchors) & (1 << i) != 0
		marks.append([Vector3(a.x, 0, a.y), Color(worlds[selected_world].accent).darkened(.5 if active else 0.0), 4.5, "Anker %d" % (i + 1)])
	marks.append([Vector3(PORTAL.x, 0, PORTAL.y), Color("#f5d38b"), 5.5, "Portal"])
	marks.append([Vector3(CAMP.x, 0, CAMP.y), Color("#4ff3ff"), 4.0, "Lager"])
	marks.append_array(_extra_markers())
	var foes: Array = []
	for target in patrols + enemies:
		if target.health > 0: foes.append(target.body.position)
	var legend := [[Color("#4ff3ff"), "Expeditionslager"], [Color(worlds[selected_world].accent), "Resonanzanker"], [Color("#f5d38b"), "Portal"],
		[Color("#7fe9a8"), "Händlerin"], [Color("#9fc8ff"), "Kopfgeld"], [Color("#ffd166"), "Truhe"], [Color("#d6a8ff"), "Erinnerungsstein"],
		[Color("#ff6a5a"), "Feindlager"], [Color("#ff5a4a"), "Gegner"], [Color("#ff8c5a"), "Grenze der Region"]]
	if world_links.seamless(): legend.append([Holo.GOLD, "Grenze des Territoriums"])
	if watch.target() != null: legend.append([StarWatch.TINT, "Sternwacht"])
	if is_instance_valid(chronicle.beacon): legend.append([chronicle.caption.modulate, "Zeitanker"])
	world_map.set_travel(_travel_rows(), _fast_travel)
	world_map.continent = world_links.continent_rows()
	world_map.specs = territories.specs
	world_map.owner_spec = sigil.spec
	world_map.secured = progress.keys().filter(func(id: String) -> bool: return bool(progress[id].get("claimed", false)))
	world_map.on_territory = territories.toggle
	world_map.territory_edge = world_links.tile_size() * .5 if world_links.seamless() else 0.0
	world_map.show_region(worlds[selected_world], open_world.radius, marks, foes, player.position, visual.global_basis.z, legend)
	if controls.device == "pad":
		var first: Button = world_map.first_travel_button()
		if first != null: first.grab_focus.call_deferred()
	menu_open = true
	touch_points.clear()
	look_pointer = -1
	_refresh_ui()

## Fast-travel destinations in this region as [label, position].
func _travel_rows() -> Array:
	var rows: Array = [["Expeditionslager", Vector3(CAMP.x, 0, CAMP.y)]]
	var outpost: Variant = _outpost_site()
	if outpost != null: rows.append(["Nexus-Außenposten", Vector3(outpost.x, 0, outpost.y)])
	for entry in open_world.pois:
		if str(entry.kind) == "merchant": rows.append([str(entry.get("title", "Händlerin Lyra")), entry.position])
	var rift: Variant = dungeons.site()
	if rift != null: rows.append(["Hyper-Riss", Vector3(rift.x, 0, rift.y)])
	rows.append(["Portal", Vector3(PORTAL.x, 0, PORTAL.y)])
	rows.append_array(world_links.travel_rows())
	# Every memory stone the traveler has read becomes a waypoint across the large region.
	var lore := int(open_world.state().get("lore", 0))
	for entry in open_world.pois:
		if str(entry.kind) == "shrine" and lore & (1 << int(entry.id)): rows.append(["Wegstein %d" % (int(entry.id) + 1), entry.position])
	return rows

## Jumps to a destination on foot, out of combat and outside the rift; lands a few metres short.
func _fast_travel(row: Array) -> void:
	if vehicles.driving() or aircraft.flying() or dungeons.inside():
		notice = "Schnellreise geht nur zu Fuß und außerhalb des Hyper-Risses."
		_toggle_map()
		return
	for target in patrols + enemies:
		if target.health > 0 and target.body.position.distance_to(player.position) < 14.0:
			notice = "Schnellreise nicht möglich · Gegner in der Nähe."
			_toggle_map()
			return
	var at: Vector3 = row[1]
	var toward := Vector2(-at.x, -at.z).normalized() * 3.0 if Vector2(at.x, at.z).length() > 4.0 else Vector2(2.5, 0)
	var spot := Vector2(at.x, at.z) + toward
	# Not into water, lava, a rock, a building or a pack of enemies.
	safety.place(Vector3(spot.x, 0, spot.y), Safety.GUARD, NAN, 16.0)
	camera_rig.rotation.y = atan2(-(at.x - player.position.x), -(at.z - player.position.z))
	fx._shockwave(player.position, 3.0, Holo.CYAN, .6, .2)
	notice = "Schnellreise · %s" % row[0]
	_toggle_map()

## The boss the traveler is fighting or facing, for the boss bar; empty when none.
func _boss_status() -> Dictionary:
	if dungeons.inside():
		var god: Dictionary = dungeons.god
		if not god.is_empty() and float(god.health) > 0:
			return {"key": "god", "name": str(god.spec.name).to_upper(), "sub": "%s · Hypergott · Stufe %d" % [god.spec.title, int(god.level)],
				"ratio": float(god.health) / float(god.max_health), "mark": float(dungeons.data.god.phaseTwoBelow), "rage": god.enraged,
				"tag": "HYPERFORM" if god.enraged else "", "color": Color(str(god.spec.halo))}
		var drake: Dictionary = dungeons.drake
		if not drake.is_empty() and float(drake.health) > 0:
			return {"key": "drake", "name": str(drake.name).to_upper(), "sub": "Welle 2 · Stufe %d" % int(drake.level), "ratio": float(drake.health) / float(drake.max_health)}
		return {}
	var tyrant: Dictionary = dragons.tyrant
	if not tyrant.is_empty() and float(tyrant.health) > 0 and (tyrant.body as Node3D).position.distance_to(player.position) < 45.0:
		var rage: bool = dragons._enraged()
		return {"key": "tyrant", "name": str(tyrant.name).to_upper(), "sub": "Himmelsboss · Stufe %d" % int(tyrant.level), "ratio": float(tyrant.health) / float(tyrant.max_health),
			"mark": float(dragons.data.tyrant.enrageBelow), "rage": rage, "tag": "RASEREI" if rage else ""}
	var locked: Dictionary = combat.lock_target
	if not locked.is_empty() and is_instance_valid(locked.body) and locked.health > 0:
		var title: String = "NEXUS-WÄCHTER" if locked.get("boss", false) else "ANKERWÄCHTER %d" % (int(locked.get("anchor", 0)) + 1)
		return {"key": "lock%d" % locked.body.get_instance_id(), "name": str(locked.get("name", title)).to_upper(),
			"sub": "Ziel erfasst  ·  %d / %d" % [ceili(locked.health), ceili(locked.max_health)],
			"ratio": float(locked.health) / float(locked.max_health), "color": Color("#ff997e")}
	var best := {}
	var nearest := INF
	for enemy in enemies:
		if float(enemy.health) <= 0: continue
		var distance: float = enemy.body.position.distance_to(player.position)
		if distance < (24.0 if enemy.boss else 12.0) and distance < nearest:
			nearest = distance
			best = enemy
	if best.is_empty(): return {}
	return {"key": "enemy%d" % int(best.anchor), "name": "NEXUS-WÄCHTER" if best.boss else "ANKERWÄCHTER %d" % (int(best.anchor) + 1),
		"sub": str(worlds[selected_world].name), "ratio": float(best.health) / float(best.max_health), "color": Color(worlds[selected_world].accent)}

func _toggle_menu() -> void:
	if touch_editor.visible:
		touch_editor.close(false)
		return
	if sigil.editor_open():
		sigil.close()
		return
	if territories.panel_open():
		territories.close()
		return
	if world_map.visible:
		_toggle_map()
		return
	if shop_open:
		_close_shop()
		return
	if photo: _toggle_photo()
	menu_open = not menu_open
	controls.cancel_capture()
	combat.mouse_attack = false
	photo = false
	touch_points.clear()
	look_pointer = -1
	_refresh_ui()
	if menu_open and controls.device == "pad": controls.focus_menu.call_deferred()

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
		camera.fov = float(photo_snapshot.get("fov", base_fov()))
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
	return {"item-helmet": "Helm", "item-chestplate": "Brustpanzer", "item-gauntlets": "Handschuhe", "item-boots": "Stiefel", "item-shield": "Schild", "item-potion": "Trank", "item-food": "Nahrung", "item-scroll": "Schriftrolle", "item-crystal": "Kristall", "item-amulet": "Amulett", "item-artifact": "Artefakt", "item-riftblade": "Rissklinge", "item-hellglaive": "Höllengleve", "item-plasmablade": "Plasmaklinge", "item-gravhammer": "Gravhammer", "item-pulsespear": "Pulsspeer",
		"tame-lure": "Drachenköder", "tame-bridle": "Runenzaumzeug", "tame-sigil": "Seelensiegel"}.get(id, str(realm_items.get(id, {}).get("name", id)))

func _refresh_inventory() -> void:
	var signature := JSON.stringify(inventory)
	if inventory_select.get_meta("signature", "") == signature: return
	inventory_select.set_meta("signature", signature)
	var previous := maxi(0, inventory_select.selected)
	inventory_select.clear()
	inventory_ids.clear()
	for item in items: inventory_ids.append(str(item.id))
	for id in realm_items:
		if int(inventory.get(id, 0)) > 0: inventory_ids.append(str(id))
	# Weapons from the merchants that are not catalog items can be chosen and worn here too.
	for id in CombatRules.WEAPONS:
		if id != CombatRules.UNARMED and not inventory_ids.has(id) and int(inventory.get(id, 0)) > 0: inventory_ids.append(str(id))
	for id in inventory_ids: inventory_select.add_item("%s · %d" % [_item_label(str(id)), int(inventory.get(id, 0))])
	inventory_select.select(mini(previous, inventory_ids.size() - 1))

func _equip_selected() -> void:
	var id := str(inventory_ids[inventory_select.selected]) if inventory_select.selected < inventory_ids.size() else ""
	if int(inventory.get(id, 0)) < 1:
		notice = "Dieses Item ist noch nicht in deinem Inventar."
		return
	equipped = id
	_apply_equipment()
	_save_progress()
	notice = _item_label(id) + " wird getragen."

func _use_selected() -> void:
	if inventory_select.selected < inventory_ids.size(): _use_item(str(inventory_ids[inventory_select.selected]))

func _use_item(id: String) -> void:
	if id == "item-scroll" and int(inventory.get(id, 0)) > 0:
		inventory[id] = int(inventory[id]) - 1
		cooldowns.clear()
		notice = "Schriftrolle gelesen · alle Fähigkeiten sind bereit"
		_save_progress()
		return
	var max_health := _max_health(_player_level())
	if id not in ["item-potion", "item-food"] or int(inventory.get(id, 0)) < 1 or health >= max_health:
		notice = "Nahrung und Tränke heilen, wenn dir Leben fehlt; Schriftrollen laden Fähigkeiten auf."
		return
	inventory[id] = int(inventory[id]) - 1
	health = minf(max_health, health + 40)
	notice = "+40 Leben"
	_save_progress()

func _save_progress() -> void:
	if test_mode or loading: return
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"version": 1, "world": selected_world, "avatar": selected_avatar, "palette": selected_palette, "class_style": selected_class, "progress": progress, "inventory": inventory, "essence": essence, "xp": xp, "hotbar": hotbar, "quality": quality, "reduced_motion": reduced_motion, "equipped": equipped,
			"kitchen": kitchen.to_save(), "star_watch": watch.to_save(), "chronicle": chronicle.to_save(), "gold": gold, "world_state": world_state, "settings": settings, "overdrive": ultimates.to_save() if ultimates != null else {},
			"companion": companions.companion_id if companions != null else "", "dragons": riding.to_save() if riding != null else {},
			"sigil": sigil.to_save() if sigil != null else {}}))

func _load_progress() -> void:
	if not FileAccess.file_exists(save_path): return
	loading = true
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if data is Dictionary and data.get("version", 0) == 1:
		progress.clear()
		inventory.clear()
		world_state.clear()
		essence = 0
		var avatar_ids: Array = []
		for avatar in avatars: avatar_ids.append(avatar.id)
		if data.get("avatar", "") in avatar_ids: selected_avatar = str(data.avatar)
		selected_palette = clampi(int(data.get("palette", -1)), -1, palettes.size() - 1)
		selected_class="Scout"
		for style in class_styles:
			if style.id==str(data.get("class_style","Scout")):selected_class=style.id
		if heroes != null: heroes.select(selected_class)
		if sigil != null:
			if data.has("sigil"): sigil.load_save(data.sigil)
			else: sigil.spec = sigil.fallback()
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
			for item in items: inventory[item.id] = clampi(int(saved_inventory.get(item.id, 0)), 0, MAX_STACK)
			for id in realm_items:
				if saved_inventory.has(id): inventory[id] = clampi(int(saved_inventory[id]), 0, MAX_STACK)
			for id in DragonRiding.ITEMS:
				if saved_inventory.has(id): inventory[id] = clampi(int(saved_inventory[id]), 0, 99)
			# Bought weapons outside the item catalog (Plasmaklinge, Gravhammer, Pulsspeer) used to vanish here.
			for id in CombatRules.WEAPONS:
				if id != CombatRules.UNARMED and saved_inventory.has(id): inventory[id] = clampi(int(saved_inventory[id]), 0, MAX_STACK)
		var saved_equipped := str(data.get("equipped", ""))
		if int(inventory.get(saved_equipped, 0)) > 0: equipped = saved_equipped
		if worlds[selected_world].id == "endworld" and not Rules.endworld_unlocked(progress): selected_world = 0
		chronicle.load_save(data.get("chronicle"))
		watch.load_save(data.get("star_watch"))
		kitchen.load_save(data.get("kitchen"))
		xp = clampi(int(data.get("xp", 0)), 0, Rules.xp_for_level(Rules.MAX_LEVEL))
		var saved_hotbar: Variant = data.get("hotbar", [])
		if saved_hotbar is Array and saved_hotbar.size() == 2:
			hotbar = [clampi(int(saved_hotbar[0]), 0, skills.size() - 1), clampi(int(saved_hotbar[1]), 0, skills.size() - 1)]
		gold = clampi(int(data.get("gold", 0)), 0, MAX_GOLD)
		var saved_world: Variant = data.get("world_state", {})
		if saved_world is Dictionary:
			for world in worlds:
				var entry: Variant = saved_world.get(world.id, {})
				if entry is Dictionary and not entry.is_empty():
					# Large regions: up to 10 chests plus 5 camp chests, 5 camps and 6 memory stones.
					world_state[world.id] = {"chests": int(entry.get("chests", 0)) & 0xFFFF, "camps": int(entry.get("camps", 0)) & 63,
						"lore": int(entry.get("lore", 0)) & 63, "quest": clampi(int(entry.get("quest", 0)), 0, 3),
						"tyrant": bool(entry.get("tyrant", false)), "told": bool(entry.get("told", false)), "gifts": int(entry.get("gifts", 0)) & 31}
		if companions != null: companions.companion_id = str(data.get("companion", ""))
		if riding != null: riding.from_save(data.get("dragons", {}))
		var saved_overdrive: Variant = data.get("overdrive", {})
		if saved_overdrive is Dictionary and ultimates != null: ultimates.from_save(saved_overdrive)
		var saved_settings: Variant = data.get("settings", {})
		if saved_settings is Dictionary:
			settings.look = clampf(float(saved_settings.get("look", 1.0)), .3, 2.5)
			settings.stick = clampf(float(saved_settings.get("stick", 1.0)), .3, 2.5)
			settings.distance = clampf(float(saved_settings.get("distance", 5.4)), 2.5, 9.0)
			settings.invert_y = bool(saved_settings.get("invert_y", false))
			settings.sprint_toggle = bool(saved_settings.get("sprint_toggle", false))
			for key in ["shake", "numbers", "auto_lock", "left_handed"]: settings[key] = bool(saved_settings.get(key, settings[key]))
			settings.hud_scale = clampf(float(saved_settings.get("hud_scale", 1.0)), .75, 1.4)
			settings.touch_scale = clampf(float(saved_settings.get("touch_scale", 1.0)), .75, 1.5)
			settings.touch_opacity = clampf(float(saved_settings.get("touch_opacity", .85)), .3, 1.0)
			Display.load_into(settings, saved_settings)
			# Saves from before the profiles keep their detail level as a custom profile.
			if not saved_settings.has("profile"): settings.profile = Display.CUSTOM
			var saved_bindings: Variant = saved_settings.get("bindings", {})
			settings.bindings = saved_bindings if saved_bindings is Dictionary else {}
			var pad: Variant = saved_settings.get("pad_bindings", {})
			settings.pad_bindings = pad if pad is Dictionary else {}
			settings.touch_look = clampf(float(saved_settings.get("touch_look", settings.look)), .3, 2.5)
			settings.touch_layout = TouchLayout.restored(saved_settings.get("touch_layout"), skills)
			settings.touch_fixed = bool(saved_settings.get("touch_fixed", false))
			settings.touch_run = bool(saved_settings.get("touch_run", true))
			settings.touch_target = bool(saved_settings.get("touch_target", true))
			settings.touch_deadzone = clampf(float(saved_settings.get("touch_deadzone", .12)), .05, .4)
		health = _max_health(_player_level())
	loading = false

func _smoke_test() -> void:
	await get_tree().process_frame
	_check(campaign_count == 12 and worlds.size() == 24 and avatars.size() == 4 and palettes.size() == 116 and skills.size() == 9 and items.size() == 13, "catalog counts")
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
		if terrain_field != null:
			# The kilometre region: streamed terrain to the horizon, wilds, roaming packs, spread points of interest.
			_check(open_world.radius >= 900.0 and terrain_stream.patches.size() > 40, "large region streams its terrain: " + str(worlds[index].id))
			var horizon := false
			for key in terrain_stream.patches: horizon = horizon or int(str(key).get_slice(":", 2)) >= 1280
			_check(horizon, "terrain reaches the horizon: " + str(worlds[index].id))
			_check(wild_flora.instances > 0, "the wilds carry vegetation: " + str(worlds[index].id))
			_check(patrols.any(func(p: Dictionary) -> bool: return int(p.get("tier", 0)) >= 1), "roaming packs in the wide region: " + str(worlds[index].id))
			var spread := 0.0
			for poi in open_world.layout_for(index): spread = maxf(spread, (poi.at as Vector2).length())
			_check(spread > 300.0, "points of interest spread across the region: " + str(worlds[index].id))
			# Worlds are joined: every way out has its gate, and every world has its own arrival building.
			var here_id := str(worlds[index].id)
			var gate_links: Array = world_links.links_of(here_id).filter(func(row: Array) -> bool: return not world_links.is_border(here_id, str(row[1])))
			_check(world_links.gates.size() == gate_links.size() and world_links.borders.size() == world_links.neighbours(here_id).size() and world_links.gates.size() + world_links.borders.size() >= 1,
				"every way out has its gate or border stones: " + here_id)
			_check(not camp_kits.door.is_empty() and world_root.get_node_or_null("ArrivalCamp") != null, "the world's own arrival building stands: " + str(worlds[index].id))
		checked.append(worlds[index].id)
	# Realms and planets: buildings, sky, gravity, the merchant and her wares, realm weapons and armor,
	# mythic variants in the lairs, the realm dragon and the star gate.
	var realm_index := -1
	for index in range(campaign_count, worlds.size()):
		if str(worlds[index].id) == "selene": realm_index = index
	_check(realm_index >= 0 and _switch_world(realm_index) and is_realm(), "the star gate reaches Mond Selene")
	_check(realm_sets.built.size() >= 5 and world_root.get_node_or_null("RealmSet") != null and not realm_sets.zones.is_empty(), "the moon base stands: " + str(realm_sets.built))
	_check("Basis Selene" in realm_sets.built and "Landeplatz" in realm_sets.built, "habitat domes and the landing pad are built")
	var realm_sky: ShaderMaterial = env.environment.sky.sky_material
	_check(float(realm_sky.get_shader_parameter("body_a_size")) > .1 and float(realm_sky.get_shader_parameter("stars")) > .5, "the blue planet and the stars hang in the lunar sky")
	_check(absf(gravity() - .38) < .01 and difficulty() == 7, "lunar gravity and the realm's difficulty")
	var realm_merchant := ""
	for entry in open_world.pois:
		if str(entry.kind) == "merchant": realm_merchant = str(entry.title)
	_check(realm_merchant == "Kommandantin Vega" and _shop_stock().has("item-starlance") and _shop_stock().has("armor-moonsuit"), "the realm merchant sells the realm's wares")
	gold += 2000
	_check(_buy("item-starlance") and _buy("armor-moonsuit"), "buying the star lance and the moon suit")
	equipped = "item-starlance"
	_apply_equipment()
	_check(CombatRules.is_weapon("item-starlance") and is_instance_valid(equipment) and str(equipment.get_meta("model_id", "")) == "item-starlance", "the star lance is a procedural weapon in hand")
	_check(realm_armor() > .04 and not _item_hint("armor-moonsuit").is_empty(), "the moon suit lowers damage taken")
	equipped = ""
	_apply_equipment()
	var realm_roles := {}
	for patrol in patrols:
		if mythic_ai.handles(str(patrol.get("role", ""))): realm_roles[str(patrol.role)] = patrol
	_check(realm_roles.has("xeno") and realm_roles.has("hydra-xeno"), "xenomorph and swarm hydra lairs on the moon: " + str(realm_roles.keys()))
	if realm_roles.has("xeno"): _check(str((realm_roles.xeno.visual as Node3D).get_meta("model_id", "")) == "mythic-xeno", "the xenomorph wears its own body")
	_check(dragons.has_species(str(worlds[realm_index].dragon)), "the realm dragon is a dragon species")
	for kind in ["mythic-demon", "mythic-seraph", "mythic-wraith", "mythic-xeno", "mythic-hydra-infernal", "mythic-hydra-abyss", "mythic-hydra-xeno"]:
		var variant: Node3D = _model(kind, world_root, Vector3(0, -60, 0))
		_check(variant.get_node_or_null("Skeleton3D") != null and str(variant.get("base")) != kind, "%s builds on a mythic body" % kind)
		if kind == "mythic-seraph": _check(variant.find_children("*", "BoneAttachment3D", true, false).size() >= 2, "the seraph has wings and a halo")
		variant.queue_free()
	var demon_foe := _spawn_creature(Vector3(CAMP.x + 30, _ground(CAMP.x + 30, CAMP.y) + .1, CAMP.y), false, -1, "demon")
	_check(str(demon_foe.get("state", "")) != "perch" and float(demon_foe.get("taken", 1.0)) >= 1.0, "a demon hunts without a stone skin")
	var heaven := -1
	for index in range(campaign_count, worlds.size()):
		if str(worlds[index].id) == "himmel": heaven = index
	_check(warp.start(heaven) and selected_world == heaven and "Lichttempel" in realm_sets.built, "the star gate warps to Himmel and its temple of light")
	_check(float((env.environment.sky.sky_material as ShaderMaterial).get_shader_parameter("halo")) > 0.0 and weather.get_child_count() >= 2, "Himmel has its halo and its own weather")
	_check(gravity() < 1.0 and str(open_world.pois.filter(func(e: Dictionary) -> bool: return str(e.kind) == "merchant")[0].title) == "Seraphine", "Himmel's merchant and lighter steps")
	# One landscape: the territories of a layer lie side by side on 2.2 km tiles. Walking over the tile edge
	# makes the neighbour the active territory at the very same spot on the ground.
	world_links.borders_in_tests = true
	_check(_switch_world(0), "back in Auralis for the borders")
	_check(terrain_field is TerrainField.Continent and (terrain_field as TerrainField.Continent).tiles.size() == 9, "Auralis lies in one landscape with the eight other surface territories")
	_check(world_links.continent_rows().reduce(func(n: int, row: Array) -> int: return n + (row[1] as Array).size(), 0) == worlds.size(), "the continent holds every region")
	_check(world_links.is_border("auralis", "verdant") and world_links.is_border("devil-haze-sky", "endworld") and not world_links.is_border("umbral", "unterwelt"),
		"neighbours share borders, layers keep their gates")
	var west_stone: Dictionary = {}
	for stone in world_links.borders:
		if str(worlds[int(stone.to)].id) == "verdant": west_stone = stone
	_check(not west_stone.is_empty() and Vector2((west_stone.position as Vector3).x, (west_stone.position as Vector3).z).length() > float(open_world.radius) * .9
		and (west_stone.dir as Vector2).dot(Vector2.LEFT) > cos(deg_to_rad(41.0)), "border stones to Verdant stand at a pass on the west edge")
	_check(world_links.root.get_node_or_null("BorderMark_verdant") != null, "a border mark with both banners stands on the ridge at the tile edge")
	terrain_stream.complete(Vector3(-1060, _ground(-1060, 0) + 40, 0), Vector3(-1000, 0, 0))
	var verdant_ground := false
	for key in terrain_stream.patches:
		verdant_ground = verdant_ground or str((terrain_stream.patches[key] as Node).get_meta("territory", "")) == "verdant"
	_check(verdant_ground, "beyond the west edge the land is Verdant's own ground")
	_check(world_root.get_node_or_null("Water") != null and world_root.get_node_or_null("Water_verdant") != null and wild_flora.territorial, "each territory keeps its own water; the flora keeps to its own territory")
	_check(world_links.confine(Vector2(-1060, 40)) == Vector2(-1060, 40), "the corridor toward a neighbour is open")
	var edge_fog: Color = territories.fog_base
	player.position = Vector3(1090, _ground(1090, 30) + .1, 30)
	territories._atmosphere()
	_check(env.environment.fog_light_color != edge_fog, "at the border the air takes on the neighbour's colour")
	var edge_ground := _ground(-1110, 120)
	player.position = Vector3(-1110, edge_ground + .1, 120)
	_check(world_links.cross(Vector2(-1110, 120), "foot") and str(worlds[selected_world].id) == "verdant", "walking over the west tile edge enters Verdant")
	_check(player.position.distance_to(Vector3(1090, edge_ground + .1, 120)) < .05 and absf(_ground(1090, 120) - edge_ground) < .01 and notice.begins_with("Grenze überschritten"),
		"the traveler stands on the very same ground, now in Verdant: " + str(player.position))
	_check(territories.card.visible and territories.card.title == "Verdant Canopy" and territories.card.entered.contains("AURALIS"), "the arrival card names the territory and where the traveler came from")
	_check(world_links.journal().contains("Grenze im Osten → Auralis") and " · ".join(world_links.ways("verdant")).contains("Waldstraße nach Auralis Basin (Osten)"), "the journal names the border back to Auralis")
	_check(world_links.confine(Vector2(-1060, 0)).length() <= float(open_world.radius) + .01 and world_links.confine(Vector2(1060, 0)) == Vector2(1060, 0),
		"Verdant ends in the west, where no territory lies, and is open toward Auralis")
	# By car: still driving after the border, at the same spot.
	if not vehicles.catalog.is_empty():
		vehicles.carry(str(vehicles.catalog[0].id), Vector3(1088, 0, -60.0), PI * .5, 12.0)
		var drove: bool = not vehicles.current.is_empty() and str(worlds[selected_world].id) == "verdant" and world_links.cross(Vector2(1108, -60.0), "car")
		_check(drove and str(worlds[selected_world].id) == "auralis" and not vehicles.current.is_empty() and absf(player.position.x + 1092.0) < 3.0,
			"a car drives on over the border into Auralis: " + str(player.position))
		if not vehicles.current.is_empty(): vehicles.try_interact()
	# By plane: still flying after the border.
	if not aircraft.catalog.is_empty():
		aircraft.carry(str(aircraft.catalog[0].id), Vector2(0, -1090), 0.0, 80.0, 40.0)
		var flew: bool = not aircraft.current.is_empty() and world_links.cross(Vector2(0, -1110), "plane")
		_check(flew and str(worlds[selected_world].id) == "frostspire" and not aircraft.current.is_empty() and float(aircraft.current.get("speed", 0.0)) > 20.0,
			"a plane flies on over the northern border into Frostspire")
		_check(absf(player.position.z - 1090.0) < 3.0 and float(aircraft._altitude()) > 40.0 if not aircraft.current.is_empty() else false, "the plane goes on high over Frostspire's south")
		if not aircraft.current.is_empty(): aircraft.try_interact()
	_check(world_links.crossings >= 3, "three border crossings counted")
	# Visual identity: emblems, the HUD badge, the identity panel with browsable neighbours, gold banners.
	_check(territories.specs.size() == worlds.size() and territories.badge.spec == territories.spec("frostspire"), "every territory has its identity and the HUD wears Frostspire's emblem")
	_check(territories.banners.size() >= 4, "banners of here and beyond stand at the passes: %d" % territories.banners.size())
	territories.toggle()
	_check(territories.panel_open() and territories.viewing == "frostspire" and menu_open and not menu.visible, "T opens Frostspire's identity")
	territories.view("auralis")
	_check(territories.viewing == "auralis" and territories.panel.row_box.get_child_count() >= 4 and territories.panel.back.visible, "a neighbour's emblem shows that territory's identity")
	territories.close()
	_check(not territories.panel_open() and not menu_open, "closing the identity returns to the game")
	var stash_claim: Dictionary = _progress_for("frostspire").duplicate()
	_progress_for("frostspire").claimed = true
	territories.checked_at = -10.0
	territories.update()
	var golden: Array = territories.banners.filter(func(b: Dictionary) -> bool: return str(b.id) == "frostspire" and float((b.material as ShaderMaterial).get_shader_parameter("glow")) > .5)
	_check(not golden.is_empty() and territories.card.entered.contains("GESICHERT"), "securing a territory turns its banners gold and the card says so")
	_check(world_root.get_node_or_null("PlayerBanner") != null and not territories.rising.is_empty(), "the traveler's own banner is raised over the secured territory")
	_toggle_map()
	_check(world_map.secured.has("frostspire") and world_map.owner_spec == sigil.spec, "the map marks the secured territory with the traveler's sigil")
	_toggle_map()
	progress["frostspire"] = stash_claim
	# The traveler's own identity: I opens it (T stays the weapon), the editor designs the sigil live, and the
	# new design flies on every banner and on the back standard.
	_check(Controls.keys_of("identity") == [KEY_I] and Controls.keys_of("weapon") == [KEY_T], "I is the identity, T stays the weapon")
	sigil.open()
	_check(sigil.editor_open() and menu_open and not menu.visible and sigil.editor.tiles.size() == 5 + 20 + 30, "the sigil editor offers 5 shields, 20 glyphs and 30 colours")
	var first_version: int = sigil.version
	sigil.editor.pick("shape", "kite")
	sigil.editor.pick("glyph", "crown")
	sigil.editor.pick("charge", Sigil.CHARGES[5])
	sigil.editor._text("epithet", "Haus Probe")
	_check(sigil.editor.dirty() and sigil.version == first_version, "choices change the preview, not yet the world")
	sigil.apply(sigil.editor.draft)
	var mine: Array = territories.banners.filter(func(b: Dictionary) -> bool: return str(b.id) == Sigil.PLAYER)
	_check(sigil.version == first_version + 1 and sigil.spec.glyph == "crown" and sigil.house() == "Haus Probe" and not mine.is_empty()
		and (territories.users.has(territories._key(Sigil.PLAYER)) or territories.baked.has(territories._key(Sigil.PLAYER)) or territories.pending.any(func(e: Array) -> bool: return e[1] == territories._key(Sigil.PLAYER))),
		"applying the sigil re-dresses the traveler's banners")
	sigil.editor.roll_design()
	_check(Sigil.sanitize(sigil.editor.draft).size() == 5, "a roll of the dice gives a valid design")
	sigil.close()
	_check(not sigil.editor_open() and not menu_open, "closing the editor returns to the game")
	sigil.update()
	_check(is_instance_valid(sigil.back) and sigil.back.get_parent() == visual, "the traveler carries the standard on their back")
	sigil.set_standard(false)
	_check(not is_instance_valid(sigil.back) or sigil.back.is_queued_for_deletion(), "the back standard can be put away")
	sigil.set_standard(true)
	var saved: Dictionary = sigil.to_save()
	_check(str(saved.spec.glyph) == "crown" and Sigil.sanitize({"shape": "x", "glyph": "y", "colors": ["#000", "#fff", "zz"]}).is_empty(), "the sigil is saved and unknown designs are refused")
	_toggle_map()
	_check(world_map.hits.size() == worlds.size() and world_map.territory_edge > 1000.0, "the map shows every territory's emblem and the territory's square")
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	for hit in world_map.hits:
		if str(hit[1]) == "selene": tap.position = (hit[0] as Rect2).get_center()
	world_map._gui_input(tap)
	_check(territories.panel_open() and territories.viewing == "selene", "tapping an emblem on the map opens its identity")
	territories.close()
	_toggle_map()
	_check(not menu_open and not world_map.visible, "map and identity closed")
	world_links.borders_in_tests = false
	# Gates remain between layers: Umbral's descent leads down to the Unterwelt and arrives at its gate.
	_check(_switch_world(world_links._index_of("umbral")), "to Umbral for the descent")
	var down_gate: Dictionary = {}
	for gate in world_links.gates:
		if str(worlds[int(gate.to)].id) == "unterwelt": down_gate = gate
	_check(not down_gate.is_empty(), "Umbral has a gate down to the Unterwelt")
	if not down_gate.is_empty():
		player.position = (down_gate.position as Vector3) + Vector3(0, .2, 0) + ((down_gate.front as Vector3) - (down_gate.position as Vector3)).normalized() * 2.0
		_check(world_links.prompt().contains("Unterwelt"), "the gate offers the way down")
		var gate_link := int(down_gate.link)
		_check(world_links.try_interact() and str(worlds[selected_world].id) == "unterwelt", "using the gate travels to the Unterwelt")
		var back: Dictionary = {}
		for gate in world_links.gates:
			if int(gate.link) == gate_link: back = gate
		_check(not back.is_empty() and player.position.distance_to(back.front as Vector3) < 16.0 and notice.contains("Ankunft über"), "the traveler arrives at the Unterwelt's gate back up, not at the camp")
		_check(world_links.journal().contains("Umbral"), "the journal lists the ways out")
	var stash_progress := progress.duplicate(true)
	for id in ["hyper-dimension", "quantum-realms", "devil-haze-sky"]: progress[id] = {"anchors": 0, "claimed": false, "defeated": 0, "boss_defeated": false}
	_check(world_links.locked(11), "the gate to Endworld stays sealed until the three dimensions are secured")
	progress = stash_progress
	# Unique starts: players step out of the world's own arrival building and are greeted by its host.
	camp_kits.use_door = true
	var start_index := -1
	for index in range(worlds.size()):
		if str(worlds[index].id) == "frostspire": start_index = index
	_check(_switch_world(start_index) and not camp_kits.door.is_empty() and player.position.distance_to(camp_kits.door.position as Vector3) < 8.0, "Frostspire starts at Bjarne's lodge, not at the shared camp spot")
	_check(str(story.queue[0]).begins_with("Bjarne") and str(story.queue[0]).contains("Nordpass"), "the host greets and names the ways out")
	camp_kits.use_door = false
	# Spawn safety: arrivals keep off enemies, water and lava and are briefly untouchable.
	safety.in_tests = true
	var wild: Dictionary = {}
	for patrol in patrols:
		if not patrol.has("camp") and not patrol.has("dungeon") and not patrol.get("scripted", false) and not patrol.get("tyrant", false): wild = patrol
	if not wild.is_empty():
		wild.health = wild.max_health
		wild.dead = false
		var foe_at: Vector3 = (wild.body as Node3D).position
		var near_foe: Vector3 = safety.find(foe_at)
		_check(Vector2(near_foe.x - foe_at.x, near_foe.z - foe_at.z).length() >= Safety.FOE_CLEAR - .01, "no arrival right beside an enemy")
	var wet := Vector3.INF
	if terrain_field != null and terrain_field.has_water():
		for k in range(400):
			var probe_at := Vector2(cos(k * 2.4), sin(k * 2.4)) * (40.0 + k * 2.0)
			if _deep(probe_at.x, probe_at.y, .5) or OW.in_lava(int(worlds[selected_world].biome), probe_at.x, probe_at.y):
				wet = Vector3(probe_at.x, 0, probe_at.y)
				break
	if wet != Vector3.INF:
		var dry_spot: Vector3 = safety.find(wet, 60.0)
		_check(not _deep(dry_spot.x, dry_spot.z, .1) and not OW.in_lava(int(worlds[selected_world].biome), dry_spot.x, dry_spot.z), "an arrival over water or lava moves to dry ground")
	var guarded_health := health
	safety.place(Vector3(CAMP.x, 0, CAMP.y), Safety.GUARD)
	if not wild.is_empty(): combat.receive_hit(30.0, wild)
	_check(safety.guarded() and health == guarded_health, "arrival protection blocks hits")
	if not wild.is_empty():
		var wild_home: Vector3 = wild.home
		(wild.body as Node3D).position = Vector3(CAMP.x + 3, _ground(CAMP.x + 3, CAMP.y), CAMP.y)
		safety.clear_camp(Vector3(CAMP.x, 0, CAMP.y))
		_check((wild.body as Node3D).position.distance_to(wild_home) < .5 or Vector2(wild_home.x - CAMP.x, wild_home.z - CAMP.y).length() <= 26.0, "a creature that chased the traveler to camp is sent home on respawn")
		player.position = wild_home + Vector3(2, .2, 0)
		_check(not safety.may_revive(wild_home), "a defeated patrol does not come back under the traveler's feet")
	safety.in_tests = false
	safety.guard_until = -100.0
	_check(_switch_world(0), "return to Auralis")
	if terrain_field != null:
		# Far out in Auralis the moving collision window carries the traveler.
		var far := Vector2(520, -260)
		player.position = Vector3(far.x, _ground(far.x, far.y) + 1.0, far.y)
		player.velocity = Vector3.ZERO
		terrain_stream.update(player.position + Vector3(0, 3, 6), player.position, 0.0)
		for frame in range(30): await get_tree().physics_frame
		_check(player.is_on_floor() and absf(player.position.y - _ground(player.position.x, player.position.z)) < .6, "collision follows the traveler 580 m out")
		player.position = Vector3(CAMP.x, _ground(CAMP.x, CAMP.y) + .2, CAMP.y)
		terrain_stream.update(player.position + Vector3(0, 3, 6), player.position, 0.0)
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
	var stick_center: Vector2 = controls.stick.get_global_rect().get_center()
	_touch_event(10, true, stick_center + Vector2(0, -60))
	_touch_event(11, true, touch_buttons.sprint.get_global_rect().get_center())
	_touch_event(12, true, Vector2(700, 350))
	_check(controls.movement().y < -.5 and _touch_held("sprint") and look_pointer == 12, "multitouch keeps independent stick/sprint/look pointers")
	_touch_event(10, false, Vector2.ZERO)
	_check(controls.movement() == Vector2.ZERO and _touch_held("sprint"), "releasing the stick preserves the other held finger")
	_touch_event(11, false, Vector2.ZERO)
	_touch_event(12, false, Vector2.ZERO)
	# Touch pad buttons fire once per finger: they ignore the mouse clicks Android emulates from it.
	var fired_before := touch_fired
	var lock_at: Vector2 = touch_buttons.lock.get_global_rect().get_center()
	var finger := InputEventScreenTouch.new()
	finger.index = 3
	# Real input arrives in window pixels; the stretch maps it onto the interface.
	finger.position = get_viewport().get_final_transform() * lock_at
	finger.pressed = true
	Input.parse_input_event(finger)
	for frame in range(3): await get_tree().process_frame
	var lift := finger.duplicate() as InputEventScreenTouch
	lift.pressed = false
	Input.parse_input_event(lift)
	for frame in range(3): await get_tree().process_frame
	_check(touch_fired == fired_before + 1 and (touch_buttons.vehicle as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE and not _touch_held("lock"), "a touch button fires exactly once per press")
	# The stick floats: a thumb in the movement zone centres it, a drag steers, release sends it home.
	var stick_home: Vector2 = controls.stick.home
	var thumb_at := Vector2(controls.stick.zone.position.x + controls.stick.zone.size.x * .55, controls.stick.zone.end.y - 120)
	_touch_event(20, true, thumb_at)
	_check(controls.stick.index == 20 and controls.stick.get_global_rect().get_center().distance_to(thumb_at) < 2.0, "the floating stick appears under the thumb")
	var drag := InputEventScreenDrag.new()
	drag.index = 20
	drag.position = thumb_at + Vector2(90, 0)
	_input(drag)
	_check(controls.movement().x > .5, "dragging the floating stick steers")
	_touch_event(20, false, Vector2.ZERO)
	_check(controls.stick.position == stick_home and controls.movement() == Vector2.ZERO, "the stick returns home on release")
	# The weapon button cycles weapons on touch.
	inventory["item-plasmablade"] = 1
	inventory["item-starlance"] = 1
	equipped = "item-plasmablade"
	_apply_equipment()
	_touch_action("weapon")
	combat.update(.016, Vector3.ZERO)
	_check(touch_buttons.has("weapon") and equipped != "item-plasmablade", "the touch weapon button switches weapons")
	# Every avatar holds weapons in the same rig-independent grip: across the forearm, out of the fist.
	var keep_avatar := selected_avatar
	for avatar in avatars:
		selected_avatar = str(avatar.id)
		for weapon in ["item-plasmablade", "item-riftblade"]:
			inventory[weapon] = 1
			equipped = weapon
			_apply_avatar()
			await get_tree().process_frame
			var held_ok := is_instance_valid(equipment) and equipment.get_parent() != null and equipment.get_parent().name == "weapon_grip"
			if held_ok:
				var grip_node: Node3D = equipment.get_parent()
				var rig: Skeleton3D = grip_node.get_parent().get_parent()
				var hand_bone := -1
				for bone_name in ["Hand_R", "hand_r"]: hand_bone = rig.find_bone(bone_name) if hand_bone < 0 else hand_bone
				var fore_bone := rig.get_bone_parent(hand_bone)
				var forearm := (rig.global_transform * rig.get_bone_global_pose(hand_bone).origin - rig.global_transform * rig.get_bone_global_pose(fore_bone).origin).normalized()
				var blade := grip_node.global_basis.y.normalized()
				held_ok = absf(blade.dot(forearm)) < .55
			_check(held_ok, "%s holds %s across the fist" % [avatar.id, weapon])
		pose.resolve()
		_check(pose.bones.has("hand_r"), "%s bends its wrist in a thrust" % avatar.id)
	selected_avatar = keep_avatar
	equipped = ""
	_apply_avatar()
	# Immersion: the picture fills the screen, the interface keeps to the safe area and fades in calm.
	_check(str(ProjectSettings.get_setting("display/window/stretch/aspect")) == "expand", "the picture fills any screen shape")
	display.test_insets = Vector4(80, 20, 40, 30)
	_layout_ui()
	var view_size := get_viewport().get_visible_rect().size
	_check(hud.position.x >= 96 and menu_button.get_global_rect().end.x <= view_size.x - 56 and action_pad.position.y + action_pad.get_combined_minimum_size().y * float(settings.touch_scale) <= view_size.y - 46 and controls.stick.zone.position.x >= 80, "the interface keeps out of the notch and the rounded corners")
	display.test_insets = Vector4.ZERO
	_layout_ui()
	var stash_patrols := patrols
	var stash_enemies := enemies
	patrols = []
	enemies = []
	settings.hud_mode = 1
	# Headless has no touchscreen, so the emulated mouse of the test finger started a swing; end it.
	combat.attack = {}
	combat.mouse_attack = false
	immersion_wake = -100.0
	combat.flinch_at = -100.0
	combat.lock_target = {}
	prompt_text.visible = false
	display.busy_checked_at = -1.0
	for step in range(4): display.immersion(.5)
	_check(display.fade < .05 and hud.modulate.a < .05 and action_pad.modulate.a < float(settings.touch_opacity) * .5 and action_pad.modulate.a > 0.0, "in calm the HUD fades and the touch pads dim")
	immersion_wake = clock
	display.immersion(.2)
	_check(display.fade > .9 and hud.modulate.a > .9, "a press brings the HUD straight back")
	settings.hud_mode = 0
	immersion_wake = -100.0
	display.immersion(.5)
	_check(display.fade > .9, "\"Immer sichtbar\" keeps the HUD")
	settings.hud_mode = 1
	patrols = stash_patrols
	enemies = stash_enemies
	display.busy_checked_at = -1.0
	immersion_wake = clock
	display.immersion(1.0)
	# Rebinding moves a key and frees it on the action that held it; prompts follow the device.
	controls._assign("jump", KEY_E)
	_check(Controls.keys_of("jump") == [KEY_E] and not Controls.keys_of("interact").has(KEY_E), "rebinding frees the key elsewhere")
	controls.reset()
	_check(Controls.keys_of("interact") == [KEY_E], "default bindings restore")
	controls.device = "pad"
	_check(controls.prompt("E / Y · Portal") == "Y · Portal", "gamepad prompt glyph")
	controls.device = "kbm"
	_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(touch_points.is_empty() and look_pointer == -1, "focus loss clears held input")
	for index in range(skills.size()):
		cooldowns.clear()
		_check(_cast(index), "each offered ability casts")
		_check(CombatPose.CASTS.has(combat.cast_style), "own cast animation for ability %d" % index)
		_check(not _cast(index), "each offered ability has a cooldown")
	# Hero classes: every class has its stats, kit and a working class skill with a cooldown.
	var hero_ids: Array = []
	for entry in class_styles: hero_ids.append(str(entry.id))
	_check(class_styles.size() == 18 and hero_ids.has("Berserker") and hero_ids.has("DragonKnight") and hero_ids.has("Scout"), "18 hero classes load")
	for entry in class_styles:
		_select_class(str(entry.id))
		await get_tree().process_frame
		var kit := visual.find_child("OverdriveClassKit", true, false) as Node3D
		_check(kit != null and kit.get_child_count() > 0 and kit.get_meta("class_id") == entry.id, "class kit for " + str(entry.id))
		_check(_max_health(1) == roundf(Rules.max_health(1) * float(entry.stats.health)), "class health for " + str(entry.id))
		health = _max_health(_player_level())
		_check(heroes.cast() and not heroes.cast() and heroes.remaining() > 0, "class skill casts once for " + str(entry.id))
		_check(CombatPose.CASTS.has(combat.cast_style) and combat.cast_style == "class_" + str(entry.id), "own cast animation for " + str(entry.id))
	_select_class("Paladin")
	health = 5.0
	shield_until = 0.0
	phase_until = 0.0
	_check(heroes.incoming(50.0) == 4.0 and shield_until > clock, "Gottesschild survives a lethal hit")
	_select_class("Berserker")
	var probe := {"health": 100.0, "max_health": 100.0}
	health = _max_health(_player_level())
	var calm: float = heroes.outgoing(probe, 10.0)
	health = 1.0
	_check(heroes.outgoing(probe, 10.0) > calm * 1.3, "Blutrausch raises damage at low health")
	_select_class("Shadowblade")
	health = _max_health(_player_level())
	var fresh: float = heroes.outgoing(probe, 10.0)
	probe.health = 50.0
	_check(fresh > heroes.outgoing(probe, 10.0) * 1.7, "Hinterhalt strikes unhurt targets harder")
	_select_class("Scout")
	health = _max_health(_player_level())
	# Fairy ring: four fairies dance over it and the blessing heals and hastes once per cooldown.
	_check(fairy_ring.fairies.size() == 4 and is_instance_valid(fairy_ring.root), "fairy ring with four fairies")
	var before_ring := player.position
	player.position = fairy_ring.center
	health = 10.0
	_check(fairy_ring.prompt().begins_with("E / Y") and fairy_ring.interact() and health == _max_health(_player_level()) and heroes.speed_factor() > heroes.stat("speed"), "Feensegen heals and hastens")
	_check(not fairy_ring.prompt().begins_with("E / Y"), "Feensegen has a cooldown")
	player.position = before_ring
	# Wildlife is procedural and rigged: every species builds, and a fleeing animal breaks into a run.
	var procedural_animals := wildlife.filter(func(entry: Dictionary) -> bool: return is_instance_valid(entry.node) and entry.node.has_meta("beast"))
	_check(procedural_animals.size() == wildlife.size() and wildlife.size() >= 8, "wildlife is procedural and rigged")
	for key in Beast.SPECIES:
		var probe_beast := _beast(str(key), world_root, Vector3(0, -50, 0), "Walk")
		_check((probe_beast.get_node("Skeleton3D") as Skeleton3D).get_bone_count() >= 8 and probe_beast.get_node("Skeleton3D").get_child_count() >= 2, "procedural %s builds" % key)
		probe_beast.free()
	var runner: Dictionary = procedural_animals.filter(func(entry: Dictionary) -> bool: return not entry.flying and entry.get("clip") == "Walk")[0] if not procedural_animals.is_empty() else {}
	if not runner.is_empty():
		var before_flee := player.position
		player.position = runner.node.position + Vector3(1, 0, 0)
		_wildlife_react(.1)
		_check(runner.node.clip == "Run", "a startled animal runs")
		# The gallop's step rate follows the actual ground speed (no sliding feet).
		runner.placed_at = clock
		runner.node.set_pace(1.0)
		_wildlife_react(.1)
		_place_wildlife(clock + .1)
		_check(float(runner.node.pace) > 1.0, "a fleeing animal steps faster to match its speed")
		player.position = before_flee
		_wildlife_react(.1)
	# Imported creatures: a missing Run falls back to a faster Walk; a hit plays out before locomotion
	# takes over; a second hit restarts it.
	var glb: Dictionary = {}
	for target in patrols:
		if target.health > 0 and not target.visual.has_method("play_clip") and _animation_player(target.visual) != null: glb = target
	_check(not glb.is_empty(), "an imported creature patrols Auralis")
	if not glb.is_empty():
		var creature: Node3D = glb.visual
		var animator := _animation_player(creature)
		_play_animation(creature, "Run")
		_check(creature.get_meta("clip") == "Run" and str(animator.current_animation).ends_with("Walk") and animator.speed_scale > 1.2, "a creature without Run runs with a faster Walk")
		_play_animation(creature, "Hit")
		var first_hit := float(creature.get_meta("clip_at"))
		_play_animation(creature, "Idle")
		_check(creature.get_meta("clip") == "Hit", "a hit reaction is not cut off by locomotion")
		clock += .3
		_play_animation(creature, "Hit")
		_check(float(creature.get_meta("clip_at")) > first_hit and animator.current_animation_position < .1, "a second hit restarts the reaction")
		clock += 1.0
		_play_animation(creature, "Idle")
		_check(creature.get_meta("clip") == "Idle", "locomotion resumes after the reaction")
	# Dragon taming with the merchant's items, then summoning, mounting, flight, breath and the leap off.
	if terrain_field != null:
		gold = 1000
		_check(_buy("tame-lure") and _buy("tame-bridle") and int(inventory.get("tame-lure", 0)) >= 1, "the merchant sells taming items")
		var own := str(worlds[selected_world].dragon)
		riding.tamed.erase(own)
		dragon.position = dragon_perch
		var beside := dragon_perch + Vector3(3.5, 0, 3.5)
		player.position = Vector3(beside.x, _ground(beside.x, beside.z) + .1, beside.z)
		_check(not riding.candidate().is_empty() and riding.prompt().contains("bändigen"), "a resting dragon can be tamed")
		var lures := int(inventory.get("tame-lure", 0))
		_check(riding.try_interact() and not riding.ritual.is_empty() and int(inventory.get("tame-lure", 0)) == lures - 1, "the lure starts the taming ritual")
		clock += float(riding.ritual.seconds) + .1
		riding.update(.1)
		_check(riding.tamed.has(own) and riding.ritual.is_empty(), "the bridle binds the dragon")
		_check(riding.summon() and not riding.mount.is_empty(), "a bound dragon answers the call")
		clock += 2.0
		riding.update(.1)
		_check(riding.try_interact() and riding.riding(), "the traveler mounts the dragon")
		var start_y: float = riding.mount.node.position.y
		for step in range(40): riding.physics(.1, Vector2(0, -1), false, true, false, false, false)
		_check(riding.mount.node.position.y > start_y + 10.0 and float(riding.mount.speed) > 15.0, "the dragon takes off and flies")
		combat.update_pose(pose, .5)
		_check(float(pose.ride) > .5 and player.position.distance_to(riding.mount.node.position) < 6.0, "the rider sits in the saddle")
		var prey: Dictionary = {}
		for target in patrols:
			if target.health > 0 and not target.get("tyrant", false): prey = target
		if not prey.is_empty():
			var node: Node3D = riding.mount.node
			var forward := Vector3(sin(float(riding.mount.yaw)), 0, cos(float(riding.mount.yaw)))
			var aim := (forward + Vector3.DOWN * .45).normalized()
			(prey.body as Node3D).position = node.mouth_position() + aim * 8.0 - Vector3.UP
			var before_breath := float(prey.health)
			riding.mount.breath_tick = 0.0
			riding.physics(.05, Vector2.ZERO, false, false, false, true, false)
			_check(float(prey.health) < before_breath, "dragon fire burns what it reaches")
		riding.mount.speed = 20.0
		_check(riding.try_interact() and not riding.riding() and player.velocity.length() > 5.0 and bool(riding.mount.landing), "a leap from the saddle; the dragon lands below")
		_check(riding.to_save().tamed.has(own), "bound dragons are saved")
		riding.reset()
		# Enterhaken: aimed down the slope ahead, the rope pulls the traveler toward the hit.
		player.position = Vector3(CAMP.x, _ground(CAMP.x, CAMP.y) + .2, CAMP.y)
		player.velocity = Vector3.ZERO
		camera_rig.position = player.position + Vector3(0, 1.5, 0)
		camera_rig.rotation.y = 0.0
		camera_pitch.rotation.x = -.25
		traversal.grapple_ready = 0.0
		_check(traversal.grapple() and traversal.grappling(), "the grappling hook catches ground in reach")
		var gap := player.position.distance_to(traversal.grapple_at)
		var pulled: Vector3 = traversal.physics(.1, Vector3.ZERO, true, {"move": Vector3.ZERO})
		_check(pulled.length() > 3.0 and pulled.normalized().dot((traversal.grapple_at - player.position).normalized()) > .5 and gap > 3.0, "the rope pulls toward the hook")
		traversal.release_grapple()
		camera_pitch.rotation.x = -.18
		# Rutschen on the steepest walkable slope near the camp.
		var slope := Vector3.INF
		var fall := Vector2.ZERO
		for ring in range(8, 120, 4):
			for k in range(24):
				var at := Vector2.from_angle(k * TAU / 24) * ring
				var g := Vector2(_ground(at.x + .5, at.y) - _ground(at.x - .5, at.y), _ground(at.x, at.y + .5) - _ground(at.x, at.y - .5))
				if g.length() > .35 and g.length() < .9:
					slope = Vector3(at.x, _ground(at.x, at.y), at.y)
					fall = -g.normalized()
					break
			if slope != Vector3.INF: break
		if slope != Vector3.INF:
			player.position = slope + Vector3(0, .1, 0)
			traversal.sliding = false
			var slid: Vector3 = traversal._slide(.1, Vector3(fall.x, 0, fall.y) * 6.0, Vector3(fall.x, 0, fall.y), true, false, false)
			_check(traversal.sliding and Vector2(slid.x, slid.z).dot(fall) > 0.0, "sprinting down a steep slope slides")
			traversal.sliding = false
		# Klettern up a wall in front of the traveler.
		var wall := StaticBody3D.new()
		var wall_shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(6, 8, 1)
		wall_shape.shape = box
		wall.add_child(wall_shape)
		world_root.add_child(wall)
		player.position = Vector3(CAMP.x, _ground(CAMP.x, CAMP.y) + .2, CAMP.y)
		wall.global_position = player.position + Vector3(0, 4, .9)
		await get_tree().physics_frame
		for step in range(12):
			player.velocity = Vector3(0, -1, 4)
			player.move_and_slide()
		combat.stamina = CombatRules.MAX_STAMINA
		var climbed: Vector3 = traversal.physics(.1, Vector3(0, 0, 4), player.is_on_floor(), {"move": Vector3(0, 0, 1)})
		_check(traversal.climbing and climbed.y > 2.0 and combat.stamina < CombatRules.MAX_STAMINA, "pushing into a wall climbs it with stamina")
		traversal.climbing = false
		wall.free()
		player.position = Vector3(CAMP.x, _ground(CAMP.x, CAMP.y) + .2, CAMP.y)
		player.velocity = Vector3.ZERO
	# Enemy roles: a caster's bolt, a brute's slam that a jump clears, a charger left dazed by a miss,
	# a healer, affixes, knockback and corpses that sink away; wilderness packs mix the roles.
	if terrain_field != null:
		var role_kinds := {}
		for patrol in patrols: role_kinds[str(patrol.get("role", "grunt"))] = true
		_check(role_kinds.size() >= 4, "patrols and packs mix enemy roles")
		var arena := Vector2(CAMP.x, CAMP.y)
		var arena_stand := Vector3(arena.x, _ground(arena.x, arena.y) + .1, arena.y)
		shield_until = 0.0
		phase_until = 0.0
		combat.blocking = false
		health = _max_health(_player_level())
		player.position = arena_stand
		var caster := _spawn_creature(Vector3(arena.x + 9, _ground(arena.x + 9, arena.y) + .1, arena.y), false, -1, "ranged")
		var hp_before := health
		for frame in range(90):
			clock += 1.0 / 30.0
			player.position = arena_stand
			enemy_roles.step(caster, 1.0 / 30.0, (caster.body as Node3D).position.distance_to(player.position), true)
			enemy_roles.update(1.0 / 30.0)
		_check(health < hp_before, "a Funkenschütze hits from range with a bolt")
		health = _max_health(_player_level())
		var brute := _spawn_creature(Vector3(arena.x + 2, _ground(arena.x + 2, arena.y) + .1, arena.y), false, -1, "brute")
		hp_before = health
		for frame in range(60):
			clock += 1.0 / 30.0
			player.position = arena_stand
			enemy_roles.step(brute, 1.0 / 30.0, (brute.body as Node3D).position.distance_to(player.position), true)
		_check(health < hp_before and str(brute.name) == "Koloss", "a Koloss slam hits the traveler on the ground")
		brute.ready_at = 0.0
		brute.state = ""
		hp_before = health
		for frame in range(60):
			clock += 1.0 / 30.0
			player.position = arena_stand if str(brute.state) == "" else arena_stand + Vector3(0, 2.5, 0)
			enemy_roles.step(brute, 1.0 / 30.0, (brute.body as Node3D).position.distance_to(arena_stand), true)
		_check(health == hp_before, "jumping clears the Koloss slam")
		var charger := _spawn_creature(Vector3(arena.x + 10, _ground(arena.x + 10, arena.y - 3) + .1, arena.y - 3), false, -1, "charger")
		var was_dazed := false
		for frame in range(120):
			clock += 1.0 / 30.0
			player.position = arena_stand if str(charger.state) in ["", "windup"] else arena_stand + Vector3(0, 0, 8)
			enemy_roles.step(charger, 1.0 / 30.0, (charger.body as Node3D).position.distance_to(player.position), true)
			if str(charger.state) == "dazed":
				was_dazed = true
				break
		_check(was_dazed and float(charger.get("exposed_until", 0.0)) > clock, "a Stürmer that misses its charge is dazed and exposed")
		var healer := _spawn_creature(Vector3(arena.x + 9, _ground(arena.x + 9, arena.y - 5) + .1, arena.y - 5), false, -1, "shaman")
		brute.health = float(brute.max_health) * .4
		var wounded_hp := float(brute.health)
		player.position = arena_stand
		for frame in range(60):
			clock += 1.0 / 30.0
			enemy_roles.step(healer, 1.0 / 30.0, (healer.body as Node3D).position.distance_to(player.position), true)
		_check(float(brute.health) > wounded_hp, "a Rufer heals a wounded_hp ally")
		enemy_roles.add_affix(caster, "armored")
		_check(is_equal_approx(float(caster.get("taken", 1.0)), .6) and str(caster.name).begins_with("Gepanzert"), "an armored affix lowers the damage taken")
		charger.exposed_until = -1.0
		combat.hit_enemy(charger, 1.0, 0.0, 2.5, true)
		var lift_knock: Vector3 = charger.knock
		combat.hit_enemy(brute, 1.0, 0.0, 2.5, true)
		_check(lift_knock.length() > 5.0 and lift_knock.y > 0.0 and (brute.knock as Vector3) == Vector3.ZERO, "strong hits knock light creatures back and lift them; a Koloss stands its ground")
		caster.health = 0.0
		_update_patrols(1.0 / 30.0)
		clock += 7.0
		_update_patrols(1.0 / 30.0)
		_check(caster.dead and not (caster.visual as Node3D).visible, "the fallen sink away hp_before they respawn")
		for creature in [caster, brute, charger, healer]:
			patrols.erase(creature)
			(creature.body as Node).queue_free()
		health = _max_health(_player_level())
		fx.scorch(arena_stand, 2.0, Color("#ff7a3a"))
		_check(not fx.scorches.is_empty(), "blasts leave scorch marks on the ground")
	# Vehicles: a summoned car flies in beside the traveler; the driver sits visibly, the cannons hit
	# what is ahead and the hover hop lifts the car.
	if not vehicles.cars.is_empty() and not dungeons.inside():
		player.position = Vector3(CAMP.x, _ground(CAMP.x, CAMP.y) + .1, CAMP.y)
		visual.rotation.y = 0.0
		vehicles.summon_ready = 0.0
		_check(vehicles.summon(), "a car can be summoned to the traveler")
		var summoned: Dictionary = vehicles.last_car
		clock += 2.0
		vehicles.update(.1)
		_check(not bool(summoned.arriving) and (summoned.body as Node3D).position.distance_to(player.position) < 9.0, "the summoned car lands beside the traveler")
		player.position = (summoned.body as Node3D).position + Vector3(1.5, 0, 0)
		_check(vehicles.try_interact() and vehicles.driving() and visual.visible and visual.scale.x <= 1.0, "the driver sits visibly in the car")
		vehicles.physics(.05, Vector2.ZERO, false, false, false, true)
		_check(float(summoned.lift) > 0.0, "the hover hop lifts the car")
		var ahead_target: Dictionary = patrols[0]
		ahead_target.health = ahead_target.max_health
		ahead_target.dead = false
		var car_forward := Vector3(sin(float(summoned.yaw)), 0, cos(float(summoned.yaw)))
		(ahead_target.body as Node3D).position = (summoned.body as Node3D).position + car_forward * 12.0
		var ahead_hp := float(ahead_target.health)
		vehicles.fire_ready = 0.0
		vehicles.overheated_until = -1.0
		vehicles.physics(.05, Vector2.ZERO, false, false, true, false)
		for tick in range(10): vehicles.update(.05)
		_check(float(ahead_target.health) < ahead_hp, "the pulse cannons hit what is ahead")
		# Stick driving: turning keeps the gas, the hover pads turn from a standstill, triggers are pedals.
		_check(Vehicles.drive_input("kbm", Vector2(1, 0)) == Vector2(1, 0) and Vehicles.drive_input("touch", Vector2(1, 0)).x > .9 and Vehicles.drive_input("touch", Vector2(1, 0)).y > .9 and Vehicles.drive_input("touch", Vector2(0, 1)).y < -.9 and Vehicles.drive_input("pad", Vector2(.3, 0), .8, 0.0) == Vector2(.3, .8), "stick and triggers map to steering and gas")
		summoned.velocity = Vector3.ZERO
		var yaw_before := float(summoned.yaw)
		for tick in range(20): vehicles.physics(.05, Vehicles.drive_input("touch", Vector2(1, 0)), false, false, false, false)
		_check(absf(float(summoned.yaw) - yaw_before) > .3 and (summoned.velocity as Vector3).length() > 2.0, "a stick pushed sideways turns and drives the car")
		# Steering eases in; the hull banks into the turn, its nose leads and the outer thrusters push harder.
		summoned.steer = 0.0
		summoned.velocity = Vector3(sin(float(summoned.yaw)), 0, cos(float(summoned.yaw))) * 25.0
		vehicles.physics(.05, Vector2(1, 1), false, false)
		var first_steer := float(summoned.steer)
		for tick in range(12): vehicles.physics(.05, Vector2(1, 1), false, false)
		_check(first_steer > .1 and first_steer < .5 and float(summoned.steer) > .99, "steering eases in instead of snapping")
		_check(float(summoned.turn) > 0.0 and float(summoned.roll) > .05 and float(summoned.lead) < 0.0, "turning right banks the hull into the turn and leads with the nose")
		vehicles.update(.05)
		var plumes: Array = summoned.built.plumes
		var outer := -1.0
		var inner := -1.0
		for plume in plumes:
			if (plume as Node3D).position.x > .01: outer = (plume as Node3D).scale.y
			elif (plume as Node3D).position.x < -.01: inner = (plume as Node3D).scale.y
		_check(outer < 0.0 or outer > inner, "the outer thrusters flare in a turn")
		_check(Vehicles.drive_input("touch", Vector2(.05, -1)).x == 0.0 and Vehicles.drive_input("touch", Vector2(.5, -1)).x < Vehicles.drive_input("touch", Vector2(1, -1)).x, "the touch stick drives straight near the centre and steers finer around it")
		_touch_pad_mode()
		_check(pad_mode == "car" and touch_buttons.attack.text == "Kanone" and touch_buttons.interact.text == "Aussteigen" and not touch_buttons.cast.visible, "the touch pad shows the car's controls")
		vehicles.try_interact()
		_touch_pad_mode()
		_check(pad_mode.is_empty() and touch_buttons.cast.visible, "on foot the touch pad comes back")
		_check(not vehicles.driving() and visual.scale == Vector3.ONE, "leaving the car restores the traveler")
		player.position = Vector3(CAMP.x, _ground(CAMP.x, CAMP.y) + .2, CAMP.y)
		player.velocity = Vector3.ZERO
	# Mythic creatures: every kind builds its rig; a gargoyle wakes from stone, rises and dives; a
	# vampire lord's blood drain heals it; a hydra's heads strike and grow back unless the stump burns;
	# a chimera pounces. Every large region has lairs of all four.
	if terrain_field != null:
		var lair_kinds := {}
		for patrol in patrols:
			if mythic_ai.handles(str(patrol.get("role", ""))): lair_kinds[str(patrol.role)] = true
		_check(lair_kinds.size() == 4, "every large region has gargoyle, vampire, chimera and hydra lairs")
		var myth_spot := Vector2(CAMP.x, CAMP.y)
		var myth_stand := Vector3(myth_spot.x, _ground(myth_spot.x, myth_spot.y) + .1, myth_spot.y)
		shield_until = 0.0
		phase_until = 0.0
		combat.blocking = false
		for kind in Mythic.KINDS:
			var myth_probe: Node3D = _model(str(kind), world_root, myth_stand + Vector3(0, -40, 0))
			_check(myth_probe.get_node_or_null("Skeleton3D") != null and myth_probe.get_node("Skeleton3D").get_child_count() >= 3, "%s builds a rigged mesh" % kind)
			myth_probe.queue_free()
		health = _max_health(_player_level())
		player.position = myth_stand
		var gargoyle_foe := _spawn_creature(Vector3(myth_spot.x + 6, _ground(myth_spot.x + 6, myth_spot.y) + .1, myth_spot.y), false, -1, "gargoyle")
		_check(str(gargoyle_foe.state) == "perch" and float(gargoyle_foe.taken) < .5, "a gargoyle perches as stone")
		var g_hp := health
		var rose := false
		for frame in range(240):
			clock += 1.0 / 30.0
			player.position = myth_stand
			enemy_roles.step(gargoyle_foe, 1.0 / 30.0, (gargoyle_foe.body as Node3D).position.distance_to(player.position), true)
			enemy_roles.update(1.0 / 30.0)
			if (gargoyle_foe.body as Node3D).position.y > _ground((gargoyle_foe.body as Node3D).position.x, (gargoyle_foe.body as Node3D).position.z) + 3.0: rose = true
			if health < g_hp: break
		_check(rose and health < g_hp, "a gargoyle wakes, rises and dives at the traveler")
		health = _max_health(_player_level())
		var vampire_lord := _spawn_creature(Vector3(myth_spot.x + 6, _ground(myth_spot.x + 6, myth_spot.y - 1) + .1, myth_spot.y - 1), false, -1, "vampire")
		vampire_lord.blink_ready = clock + 99.0
		vampire_lord.drain_ready = 0.0
		vampire_lord.health = float(vampire_lord.max_health) * .5
		var lord_hp := float(vampire_lord.health)
		var v_hp := health
		for frame in range(60):
			clock += 1.0 / 30.0
			player.position = myth_stand
			enemy_roles.step(vampire_lord, 1.0 / 30.0, (vampire_lord.body as Node3D).position.distance_to(player.position), true)
		_check(health < v_hp and float(vampire_lord.health) > lord_hp, "a vampire lord's blood drain hurts and heals him")
		vampire_lord.state = ""
		vampire_lord.blink_ready = 0.0
		vampire_lord.ready_at = 0.0
		var blinked := false
		for frame in range(40):
			clock += 1.0 / 30.0
			player.position = myth_stand
			enemy_roles.step(vampire_lord, 1.0 / 30.0, (vampire_lord.body as Node3D).position.distance_to(player.position), true)
			if str(vampire_lord.state) == "blink": blinked = true
		_check(blinked and (vampire_lord.body as Node3D).position.distance_to(myth_stand) < 3.0, "a vampire lord vanishes in bats and reappears beside the traveler")
		mythic_ai._end_beam(vampire_lord)
		health = _max_health(_player_level())
		var hydra_foe := _spawn_creature(Vector3(myth_spot.x + 7, _ground(myth_spot.x + 7, myth_spot.y + 3) + .1, myth_spot.y + 3), false, -1, "hydra")
		hydra_foe.breath_ready = clock + 99.0
		var h_hp := health
		for frame in range(60):
			clock += 1.0 / 30.0
			player.position = myth_stand
			enemy_roles.step(hydra_foe, 1.0 / 30.0, (hydra_foe.body as Node3D).position.distance_to(player.position), true)
			enemy_roles.update(1.0 / 30.0)
		_check(health < h_hp, "a hydra head strikes the marked spot")
		hydra_foe.health = float(hydra_foe.max_health) * .7
		enemy_roles.step(hydra_foe, 1.0 / 30.0, 5.0, true)
		var cut_heads: Array = (hydra_foe.stumps as Dictionary).keys()
		_check(cut_heads.size() == 1 and not (hydra_foe.visual as Node3D).head_alive(int(cut_heads[0])), "a hydra loses a head at each fifth of its health")
		var before_regrow := float(hydra_foe.health)
		clock += 10.0
		enemy_roles.step(hydra_foe, 1.0 / 30.0, 5.0, true)
		(hydra_foe.visual as Node3D).time += 2.0
		(hydra_foe.visual as Node3D)._evaluate()
		_check((hydra_foe.visual as Node3D).head_alive(int(cut_heads[0])) and float(hydra_foe.health) > before_regrow, "a severed hydra head grows back and heals it")
		hydra_foe.health = float(hydra_foe.max_health) * .5
		combat.ignite(hydra_foe, 1.0)
		enemy_roles.step(hydra_foe, 1.0 / 30.0, 5.0, true)
		var burned_head: Array = (hydra_foe.stumps as Dictionary).keys()
		clock += 10.0
		enemy_roles.step(hydra_foe, 1.0 / 30.0, 5.0, true)
		_check(burned_head.size() == 1 and (hydra_foe.burned as Dictionary).has(burned_head[0]) and not (hydra_foe.visual as Node3D).head_alive(int(burned_head[0])), "fire on the stump stops a hydra head from growing back")
		combat.burns.clear()
		health = _max_health(_player_level())
		var chimera_foe := _spawn_creature(Vector3(myth_spot.x + 6, _ground(myth_spot.x + 6, myth_spot.y) + .1, myth_spot.y), false, -1, "chimera")
		chimera_foe.breath_ready = clock + 99.0
		chimera_foe.ready_at = 0.0
		var c_hp := health
		for frame in range(150):
			clock += 1.0 / 30.0
			player.position = myth_stand
			enemy_roles.step(chimera_foe, 1.0 / 30.0, (chimera_foe.body as Node3D).position.distance_to(player.position), true)
			if health < c_hp: break
		_check(health < c_hp, "a chimera pounces")
		for creature in [gargoyle_foe, vampire_lord, hydra_foe, chimera_foe]:
			patrols.erase(creature)
			(creature.body as Node).queue_free()
		health = _max_health(_player_level())
		player.position = myth_stand
		_check(vehicles.catalog.size() >= 10 and aircraft.catalog.size() >= 6, "ten hover vehicles and six aircraft in the catalog")
		var garage_ok := {}
		for data in vehicles.catalog:
			var car_build: Dictionary = vehicles.CarMesh.build(str(data.id), data, 0, false)
			garage_ok[str(data.id)] = (car_build.root as Node3D).get_child_count() > 2
			(car_build.root as Node).free()
		_check(not garage_ok.values().has(false), "every hover vehicle design builds")
		for data in aircraft.catalog:
			var plane_build: Dictionary = aircraft.HyperplaneMesh.build(str(data.id), data, 0, false)
			_check(float(plane_build.span) > 4.0, "aircraft %s builds with wings" % data.id)
			(plane_build.root as Node).free()
		aircraft.summon_ready = 0.0
		_check(aircraft.summon(), "a plane can be called down to the traveler")
		var called_plane: Dictionary = aircraft.last_plane
		clock += 3.0
		aircraft.update(.1)
		_check(not bool(called_plane.arriving) and (called_plane.root as Node3D).position.distance_to(player.position) < 30.0, "the called plane lands beside the traveler")
		var first_model := str(called_plane.data.id)
		aircraft.summon()
		_check(str(aircraft.last_plane.data.id) != first_model, "calling again brings the next aircraft model")
		clock += 3.0
		aircraft.update(.1)
		# A released stick cruises in the air; sinking works without the keyboard's Z.
		var plane_now: Dictionary = aircraft.last_plane
		player.position = (plane_now.root as Node3D).position + Vector3(1.5, 0, 0)
		if aircraft.try_interact() and aircraft.flying():
			for tick in range(40): aircraft.physics(.1, Vector2(0, 1), false, true, false)
			var cruise_speed := float(aircraft.current.speed)
			var cruise_height := float(aircraft._altitude())
			for tick in range(10): aircraft.physics(.1, Vector2.ZERO, false, false, false)
			var kept_speed := float(aircraft.current.speed)
			for tick in range(10): aircraft.physics(.1, Vector2.ZERO, false, false, true)
			_check(cruise_speed > 10.0 and kept_speed > cruise_speed * .9 and float(aircraft._altitude()) < cruise_height - 1.0, "a released stick cruises and the plane sinks on command")
			# Coordinated turns: the plane rolls in first and turns with its bank.
			for tick in range(20): aircraft.physics(.1, Vector2(0, 1), false, true, false)
			var turn_start := float(aircraft.current.yaw)
			aircraft.physics(.1, Vector2(1, 1), false, false, false)
			var early_turn := absf(float(aircraft.current.yaw) - turn_start)
			for tick in range(10): aircraft.physics(.1, Vector2(1, 1), false, false, false)
			var later_turn := absf(float(aircraft.current.yaw) - turn_start)
			_check(float(aircraft.current.roll) > .4 and early_turn < .05 and later_turn > .5, "the plane banks first, then turns with its bank")
			for tick in range(15): aircraft.physics(.1, Vector2(0, 1), false, false, false)
			_check(absf(float(aircraft.current.roll)) < .05, "letting go rolls the wings level")
			# The interact button lands the plane in the air; once down it steps out.
			aircraft.try_interact()
			_check(bool(aircraft.current.landing) and aircraft.flying(), "in the air the button starts the landing")
			for tick in range(250):
				aircraft.physics(.1, Vector2.ZERO, false, false, false)
				if aircraft.landed(): break
			_check(aircraft.landed() and not bool(aircraft.current.landing), "the plane slows and sinks until it has landed")
			aircraft._leave()
		else: _check(false, "the called plane can be boarded")
		player.position = Vector3(CAMP.x, _ground(CAMP.x, CAMP.y) + .2, CAMP.y)
	# Display and controller settings: graphics profiles set detail, 3D resolution, frame rate and
	# anti-aliasing; a change by hand makes the profile custom; the menu scrolls to the focused control;
	# controller labels follow the chosen style; the stick dead zone reaches the input map.
	# Finer graphics variables: view distance, vegetation, shadows and field of view override the detail level.
	var fine_before := {"view_distance": settings.view_distance, "flora_density": settings.flora_density, "shadows": settings.shadows, "fov": settings.fov}
	settings.view_distance = 1
	settings.flora_density = 1
	settings.shadows = 1
	settings.fov = 74.0
	_apply_quality()
	_check(camera.far == 1500.0 and (terrain_stream == null or terrain_stream.horizon == 1500.0), "the view distance setting sets the horizon")
	_check(not sunlight.shadow_enabled and (wild_flora == null or is_equal_approx(wild_flora.density_factor, .35)), "shadows can be switched off and vegetation thinned")
	_check(is_equal_approx(camera.fov, 74.0) and is_equal_approx(base_fov(), 74.0), "the field of view setting applies on foot")
	for key in fine_before: settings[key] = fine_before[key]
	_apply_quality()
	_check(is_equal_approx(camera.fov, 62.0) and (terrain_field == null or camera.far == Display.view_metres(settings, quality)), "Auto follows the detail level again")
	# Performance: the HUD's texts refresh 12 times a second; far patrols rest between checks.
	_refresh_ui()
	var refreshed := ui_refreshed_at
	_tick_ui()
	_check(ui_refreshed_at == refreshed, "the HUD text is not rebuilt every physics tick")
	var far_patrol: Dictionary = {}
	for patrol in patrols:
		if not patrol.has("dungeon") and not patrol.get("tyrant", false) and not patrol.get("scripted", false) and float(patrol.health) > 0 and (patrol.body as Node3D).position.distance_to(player.position) > 160.0: far_patrol = patrol
	if not far_patrol.is_empty():
		_update_patrols(.016)
		_check(float(far_patrol.get("rest_until", -1.0)) > clock, "a far patrol rests between checks")
	var gfx_before := {"quality": quality, "profile": settings.profile, "render_scale": settings.render_scale, "fps_limit": settings.fps_limit, "msaa": settings.msaa}
	_select_profile(0)
	_check(quality == 0 and is_equal_approx(get_viewport().scaling_3d_scale, .6) and Engine.max_fps == 30 and get_viewport().msaa_3d == Viewport.MSAA_DISABLED, "the battery profile lowers detail, 3D resolution and frame rate")
	_select_profile(4)
	_check(quality == 2 and is_equal_approx(get_viewport().scaling_3d_scale, 1.0) and Engine.max_fps == 0 and get_viewport().msaa_3d == Viewport.MSAA_4X and quality_select.selected == 2, "the ultra profile raises them and the menu shows it")
	(settings_widgets["render_scale"] as HSlider).value = .75
	_check(int(settings.profile) == Display.CUSTOM and profile_select.selected == Display.CUSTOM and is_equal_approx(get_viewport().scaling_3d_scale, .75), "a change by hand makes the profile custom")
	_check(Display.detect() >= 0 and Display.detect() < Display.PROFILES.size() and not Display.device_text().is_empty(), "the device suggests a graphics profile")
	for gfx_key in ["window_mode", "fps_limit", "msaa", "render_scale", "vsync", "show_fps", "pad_deadzone", "vibration", "pad_style"]:
		_check(settings_widgets.has(gfx_key), "the menu offers %s" % gfx_key)
	var gfx_mode := int(settings.window_mode)
	display.toggle_fullscreen()
	_check(int(settings.window_mode) != gfx_mode, "F11 switches between window and fullscreen")
	settings.window_mode = gfx_mode
	settings.show_fps = true
	_refresh_ui()
	_check(fps_label.visible and fps_label.text.contains("FPS"), "the frame-rate display can be shown")
	settings.show_fps = false
	settings.pad_style = 2
	_check(display.pad_text("A springen · B ausweichen · LT blocken") == "Kreuz springen · Kreis ausweichen · L2 blocken" and display.pad_label(JOY_BUTTON_Y) == "Dreieck", "PlayStation labels replace the Xbox names")
	settings.pad_style = 3
	_check(display.pad_label(JOY_BUTTON_A) == "B" and display.pad_label("RT") == "ZR", "Nintendo labels follow the button positions")
	settings.pad_style = 0
	settings.pad_deadzone = .32
	display.apply_deadzone()
	_check(is_equal_approx(InputMap.action_get_deadzone("forward"), .32) and is_equal_approx(InputMap.action_get_deadzone("ui_down"), .32), "the stick dead zone reaches movement and menu navigation")
	settings.pad_deadzone = .2
	display.apply_deadzone()
	var gfx_scrolls := true
	for page in menu_tabs.get_children(): gfx_scrolls = gfx_scrolls and (page as ScrollContainer).follow_focus
	_check(gfx_scrolls, "every menu page scrolls to the focused control")
	menu_open = true
	controls.device = "pad"
	menu_tabs.current_tab = menu_tabs.get_tab_count() - 1
	controls.focus_menu()
	var gfx_focus := get_viewport().gui_get_focus_owner()
	_check(gfx_focus != null and menu_tabs.get_current_tab_control().is_ancestor_of(gfx_focus), "the gamepad focus lands on the open menu page")
	_refresh_ui()
	_check(pad_hint.visible and pad_hint.text.contains("Reiter"), "the menu shows controller hints")
	menu_open = false
	controls.device = "kbm"
	menu_tabs.current_tab = 0
	quality = int(gfx_before.quality)
	for gfx_key in ["profile", "render_scale", "fps_limit", "msaa"]: settings[gfx_key] = gfx_before[gfx_key]
	_apply_quality()
	# The traveler's legs stop running in the air; the airborne tuck carries the jump.
	pose.air = 1.0
	player.position.y += 3.0
	player.velocity = Vector3(6.5, 3.0, 0)
	_physics_process(1.0 / 60.0)
	_check(visual.get_meta("clip", "") == "Idle", "no running legs in mid-air")
	player.position.y = _ground(player.position.x, player.position.z) + .1
	player.velocity = Vector3.ZERO
	pose.air = 0.0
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
	var report := {"status": "pass" if test_failures == 0 else "fail", "failures": test_failures, "engine": Engine.get_version_info().string, "scope": "Actual Godot headless scene/asset load and scripted gameplay; no rendered-frame or Android-device acceptance", "worlds": checked, "avatars": 4, "models": models.size(), "importedAnimationClips": imported_clips, "palettes": palettes.size(), "abilities": skills.size(), "items": items.size(), "checks": ["all %d imported models and animation clips" % models.size(), "%d native scene builds with actual terrain floor contact" % checked.size(), "Endworld gate", "four imported avatars instantiated", "unique anchors and rewards", "all nine ability cooldowns", "all %d carried items" % items.size(), "multitouch routing and focus reset", "actual isolated disk save/reload without duplicate essence", "headless physics frames"]}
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

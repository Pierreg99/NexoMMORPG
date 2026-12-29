extends RefCounted
## Nexus Eye: a timed scan vision. A holo screen filter (scanlines, desaturation, cyan grid, edge glow),
## a sonar wave on activation and highlights drawn through terrain: enemy glow shells with level, life
## and weak point, chests (gold), enemy camps (red), memory stones (violet) and provider markers.
## Energy drains while active and recharges while off. `damage_bonus` is optional for the lead.

const Data = preload("res://scripts/superpower_data.gd")
const Holo = preload("res://scripts/holo_theme.gd")
const ScreenShader = preload("res://shaders/nexus_eye.gdshader")
const FxShader = preload("res://shaders/power_fx.gdshader")

const CHEST := Color("#ffd166")
const CAMP := Color("#ff5a5a")
const STONE := Color("#c08cff")
const HOSTILE := Color("#ff5a6e")
const ELITE := Color("#ffa04a")
const BOSS := Color("#ff4fd8")
const WEAK := Color("#fff3a0")

var game: Node3D
var tuning: Dictionary
var energy_value := 100.0
var on := false
var on_since := -100.0
var cooldown_until := 0.0
var strength := 0.0
var providers: Array[Callable] = []
var overlay: ColorRect
var overlay_material: ShaderMaterial
var world: Node3D
var root: Node3D
var tracked: Dictionary = {}
var markers: Array = []
var sonar: Array = []

func _init(owner: Node3D) -> void:
	game = owner
	tuning = Data.load_data().eye
	energy_value = max_energy()

# ---------------------------------------------------------------- public API

## Switches the scan on or off; returns true while the eye is active afterwards.
func toggle() -> bool:
	if on:
		_stop("Nexus-Auge aus")
		return false
	return _start()

func active() -> bool:
	return on

## Raw energy (0 .. maxEnergy); see `energy_ratio` for 0..1.
func energy() -> float:
	return energy_value

func energy_ratio() -> float:
	return energy_value / max_energy()

func max_energy() -> float:
	return float(tuning.get("maxEnergy", 100.0))

func cooldown_left() -> float:
	return maxf(0.0, cooldown_until - float(game.clock))

func time_left() -> float:
	return maxf(0.0, float(tuning.duration) - (float(game.clock) - on_since)) if on else 0.0

## Extra markers: the callable returns [[Vector3, Color, String], ...].
func add_provider(provider: Callable) -> void:
	providers.append(provider)

## Damage factor for a scanned enemy's weak point (1.0 when the eye is off).
func damage_bonus(target: Dictionary) -> float:
	if not on or not is_instance_valid(target.get("body")): return 1.0
	return float(tuning.weakPointBonus) if tracked.has((target.body as Node).get_instance_id()) else 1.0

func reset() -> void:
	_clear_world()
	world = null

# ---------------------------------------------------------------- state

func _start() -> bool:
	if game.menu_open or game.photo or float(game.health) <= 0: return false
	var now: float = game.clock
	if now < cooldown_until:
		game.notice = "Nexus-Auge kalibriert · %d s" % ceili(cooldown_until - now)
		return false
	if energy_value < float(tuning.minEnergy):
		game.notice = "Nexus-Auge: zu wenig Energie"
		return false
	on = true
	on_since = now
	_ensure_overlay()
	_ensure_root()
	_launch_sonar()
	game.notice = "Nexus-Auge aktiv · Schwachpunkte markiert"
	return true

func _stop(reason: String) -> void:
	on = false
	cooldown_until = float(game.clock) + float(tuning.cooldown)
	if not reason.is_empty(): game.notice = reason

func update(delta: float) -> void:
	if game.world_root != world:
		_clear_world()
		world = game.world_root
	var now: float = game.clock
	var hidden: bool = game.photo or game.menu_open
	if on:
		if not hidden: energy_value = maxf(0.0, energy_value - float(tuning.energyPerSecond) * delta)
		if energy_value <= 0.0: _stop("Nexus-Auge erschöpft · lädt auf")
		elif now - on_since >= float(tuning.duration): _stop("Nexus-Scan beendet")
		elif float(game.health) <= 0: _stop("")
	else:
		energy_value = minf(max_energy(), energy_value + float(tuning.rechargePerSecond) * delta)
	var target := 1.0 if on and not hidden else 0.0
	strength = move_toward(strength, target, delta * (4.0 if target > strength else 3.0))
	_update_overlay(now)
	if strength > 0.0 and is_instance_valid(world):
		_ensure_root()
		root.visible = not hidden
		_update_sonar(now)
		_update_enemies(now)
		_update_markers(now)
	elif root != null:
		_clear_world()

# ---------------------------------------------------------------- screen filter

func _ensure_overlay() -> void:
	if is_instance_valid(overlay) or game.ui == null: return
	overlay = ColorRect.new()
	overlay.name = "NexusEyeFilter"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_material = ShaderMaterial.new()
	overlay_material.shader = ScreenShader
	overlay.material = overlay_material
	overlay.visible = false
	game.ui.add_child(overlay)
	# Behind every HUD panel, so only the 3D view is filtered.
	game.ui.move_child(overlay, 0)

func _update_overlay(now: float) -> void:
	if not is_instance_valid(overlay): return
	overlay.visible = strength > .01
	if not overlay.visible: return
	var view: Vector2 = overlay.get_viewport_rect().size
	overlay_material.set_shader_parameter("strength", strength * (.75 if int(game.quality) == 0 else 1.0))
	overlay_material.set_shader_parameter("aspect", view.x / maxf(1.0, view.y))
	overlay_material.set_shader_parameter("motion", 0.0 if game.reduced_motion else 1.0)
	overlay_material.set_shader_parameter("warn", 1.0 if on and time_left() < 2.0 and not game.reduced_motion else 0.0)
	var age := now - on_since
	overlay_material.set_shader_parameter("pulse", age * 1.4 if on and age < 1.0 else -1.0)

# ---------------------------------------------------------------- world highlights

func _ensure_root() -> void:
	if is_instance_valid(root) or not is_instance_valid(game.world_root): return
	world = game.world_root
	root = Node3D.new()
	root.name = "NexusEye"
	world.add_child(root)

func _clear_world() -> void:
	for id in tracked.keys(): _untrack(id)
	tracked.clear()
	markers.clear()
	sonar.clear()
	if is_instance_valid(root): root.queue_free()
	root = null

func _glow(color: Color, alpha: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test = true
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	material.cull_mode = BaseMaterial3D.CULL_BACK
	material.albedo_color = Color(color, alpha)
	material.render_priority = 2
	return material

func _label(color: Color, size: int) -> Label3D:
	var label: Label3D = game._new_world_caption()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = true
	label.pixel_size = .0008
	label.font_size = size
	label.outline_size = 8
	label.outline_modulate = Color(0, 0, 0, .85)
	label.modulate = color
	label.font = Holo.body_font
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	label.render_priority = 3
	label.outline_render_priority = 2
	root.add_child(label)
	return label

func _reveal(now: float, distance: float) -> float:
	# The sonar wave uncovers things as it passes them.
	return clampf((now - on_since - distance / float(tuning.pulseSpeed)) / .25, 0, 1) * strength

func _launch_sonar() -> void:
	var at: Vector3 = game.player.position
	var ring := TorusMesh.new()
	ring.inner_radius = .96
	ring.outer_radius = 1.0
	ring.rings = 64
	ring.ring_segments = 4
	var wall := CylinderMesh.new()
	wall.top_radius = 1.0
	wall.bottom_radius = 1.0
	wall.height = 1.0
	wall.radial_segments = 48
	wall.rings = 1
	wall.cap_top = false
	wall.cap_bottom = false
	for mesh in [ring, wall]:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.material_override = _glow(Holo.CYAN, .8 if mesh == ring else .22)
		root.add_child(node)
		node.position = at + Vector3.UP * .2
		sonar.append(node)

func _update_sonar(now: float) -> void:
	if sonar.is_empty(): return
	var reach := float(tuning.range)
	var t := (now - on_since) * float(tuning.pulseSpeed) / reach
	if t >= 1.0 or not on:
		for node in sonar:
			if is_instance_valid(node): node.queue_free()
		sonar.clear()
		return
	var r := maxf(.5, reach * ease(t, .7))
	for i in range(sonar.size()):
		var node: MeshInstance3D = sonar[i]
		if not is_instance_valid(node): continue
		node.scale = Vector3(r, 3.0 if i == 0 else 2.2, r)
		if i == 1: node.position.y = float(game.player.position.y) + 1.1
		var material: StandardMaterial3D = node.material_override
		material.albedo_color.a = (1.0 - t) * (.8 if i == 0 else .22)

func _enemy_color(target: Dictionary) -> Color:
	if target.get("boss", false): return BOSS
	if target.get("elite", false): return ELITE
	return HOSTILE

func _weak_point(target: Dictionary) -> String:
	if target.get("boss", false): return "Kristallkern"
	if target.get("elite", false): return "Rückenplatte"
	if target.has("camp"): return "Brustkern"
	if target.has("respawn_at"): return "Nacken"
	return "Ankerkern"

func _track(target: Dictionary) -> Dictionary:
	var color := _enemy_color(target)
	var material := _glow(color, .0)
	var meshes: Array = []
	if is_instance_valid(target.get("visual")):
		for node in (target.visual as Node).find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			meshes.append([mesh, mesh.material_overlay])
			mesh.material_overlay = material
	var weak := _label(WEAK, 46)
	weak.text = "◆"
	weak.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return {"material": material, "meshes": meshes, "label": _label(color, 26), "weak": weak, "text": "", "color": color}

func _untrack(id: int) -> void:
	var entry: Dictionary = tracked.get(id, {})
	tracked.erase(id)
	for pair in entry.get("meshes", []):
		if is_instance_valid(pair[0]): (pair[0] as MeshInstance3D).material_overlay = pair[1]
	for key in ["label", "weak"]:
		if is_instance_valid(entry.get(key)): (entry[key] as Node).queue_free()

func _update_enemies(now: float) -> void:
	var center: Vector3 = game.player.position
	var reach := float(tuning.range)
	var seen := {}
	for target in game.patrols + game.enemies:
		if not is_instance_valid(target.get("body")): continue
		var body: Node3D = target.body
		var id := body.get_instance_id()
		var distance := body.position.distance_to(center)
		if float(target.health) <= 0 or distance > reach: continue
		seen[id] = true
		if not tracked.has(id): tracked[id] = _track(target)
		var entry: Dictionary = tracked[id]
		var alpha := _reveal(now, distance)
		var pulse := .5 + .5 * sin(now * 5.0) if not game.reduced_motion else .7
		var shell: StandardMaterial3D = entry.material
		shell.albedo_color.a = alpha * (.32 + .12 * pulse)
		var boss: bool = target.get("boss", false)
		var height := 3.4 if boss else 2.55 if target.get("elite", false) else 2.2
		var level := int(target.get("level", 1 + int(game.selected_world) * 2 + (4 if boss else 1)))
		var title := str(target.get("name", "Nexus-Wächter" if boss else "Ankerwächter")).to_upper()
		var text := "%s · ST %d\n%d / %d LP · %d m\nSchwachpunkt: %s" % [title, level, int(target.health), int(target.max_health), int(distance), _weak_point(target)]
		var label: Label3D = entry.label
		if text != entry.text:
			entry.text = text
			label.text = text
		label.position = body.position + Vector3.UP * height
		label.modulate.a = alpha
		label.outline_modulate.a = alpha * .85
		var weak: Label3D = entry.weak
		var facing: Vector3 = (target.visual as Node3D).global_basis.z if is_instance_valid(target.get("visual")) else Vector3.FORWARD
		var spot := _weak_point(target)
		var back: bool = spot == "Rückenplatte" or spot == "Nacken"
		weak.position = body.position + Vector3.UP * (1.9 if boss else 1.15) + facing.normalized() * (-.35 if back else .3)
		weak.modulate = Color(WEAK, alpha * (.6 + .4 * pulse))
		weak.outline_modulate.a = alpha * .6
		weak.font_size = 40 + int(pulse * 10)
	for id in tracked.keys():
		if not seen.has(id): _untrack(id)

func _collect_markers() -> Array:
	var list: Array = []
	var ow: RefCounted = game.open_world
	if ow != null:
		var s: Dictionary = ow.state()
		for poi in ow.pois:
			var bit := 1 << int(poi.get("id", 0))
			match str(poi.kind):
				"chest":
					if not (int(s.chests) & bit): list.append([poi.position, CHEST, str(poi.get("title", "Truhe"))])
				"camp":
					if not (int(s.camps) & bit): list.append([poi.position, CAMP, "Feindlager"])
				"shrine":
					var read := (int(s.lore) & bit) != 0
					list.append([poi.position, STONE.darkened(.4) if read else STONE, "Erinnerungsstein" + (" · gelesen" if read else "")])
	for provider in providers:
		if not provider.is_valid(): continue
		var extra: Variant = provider.call()
		if not extra is Array: continue
		for mark in extra:
			if mark is Array and mark.size() >= 3 and mark[0] is Vector3: list.append([mark[0], Color(mark[1]), str(mark[2])])
	return list

func _marker(color: Color) -> Dictionary:
	var beam := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = .03
	mesh.bottom_radius = .16
	mesh.height = 14.0
	mesh.radial_segments = 8
	mesh.rings = 1
	beam.mesh = mesh
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.material_override = _glow(color, .5)
	root.add_child(beam)
	var icon := _label(color, 52)
	icon.text = "◆"
	icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var caption := _label(color, 26)
	caption.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	caption.offset = Vector2(0, -34)
	return {"beam": beam, "icon": icon, "caption": caption, "text": ""}

func _update_markers(now: float) -> void:
	var center: Vector3 = game.player.position
	var reach := float(tuning.range)
	var list := _collect_markers()
	var shown := 0
	for mark in list:
		var at: Vector3 = mark[0]
		var distance := at.distance_to(center)
		if distance > reach: continue
		if shown >= markers.size(): markers.append(_marker(mark[1]))
		var entry: Dictionary = markers[shown]
		shown += 1
		var color: Color = mark[1]
		var alpha := _reveal(now, distance)
		var ground: float = game._ground(at.x, at.z)
		var beam: MeshInstance3D = entry.beam
		beam.visible = true
		beam.position = Vector3(at.x, ground + 7.0, at.z)
		var glow: StandardMaterial3D = beam.material_override
		glow.albedo_color = Color(color, alpha * .45)
		var icon: Label3D = entry.icon
		icon.visible = true
		icon.position = Vector3(at.x, maxf(at.y, ground) + 2.2 + (0.0 if game.reduced_motion else sin(now * 2.0 + shown) * .12), at.z)
		icon.modulate = Color(color, alpha)
		icon.outline_modulate.a = alpha * .7
		var caption: Label3D = entry.caption
		caption.visible = true
		caption.position = icon.position
		var text := "%s · %d m" % [str(mark[2]).to_upper(), int(distance)]
		if text != entry.text:
			entry.text = text
			caption.text = text
		caption.modulate = Color(color.lightened(.25), alpha)
		caption.outline_modulate.a = alpha * .85
	for i in range(shown, markers.size()):
		for key in ["beam", "icon", "caption"]: (markers[i][key] as Node3D).visible = false

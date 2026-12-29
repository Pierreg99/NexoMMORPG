extends RefCounted
## The territories of the continent and their visual identity (connections.json "territories"):
## - each territory's emblem (territory_emblem.gd), colours, motto and epithet,
## - banners in the world: the territory's own beside the arrival building; at every pass the banners of
##   here and beyond, facing the traveler; and on the ridge at the tile edge a border mark that shows,
##   from either side, the emblem of the land ahead,
## - an arrival card whenever a territory is entered (name, epithet, motto, standing, how it was entered),
## - an emblem badge in the HUD and an identity panel (T): emblem, colours, motto, standing, ways, and the
##   neighbouring territories, whose identities can be browsed; the map's continent opens it too,
## - securing a territory turns its banners gold and shows the card again,
## - near a border the air takes on the neighbour's colour; at the tile edge both are even.

const Emblem = preload("res://scripts/territory_emblem.gd")
const Holo = preload("res://scripts/holo_theme.gd")
const BannerShader = preload("res://shaders/banner.gdshader")
const CARD_TIME := 5.5
const GOLD := Color("#ffd27a")
const ART := Vector2i(256, 384)

var game: Node3D
var specs: Dictionary = {}
## Baked banner art per "id" or "id|gold"; SubViewports still rendering wait in `pending`.
var baked := {}
var pending: Array = []
var users := {}
var holder: Node
## Banner cloths of the current world: {material, id}.
var banners: Array = []
var card: Card
var badge: Badge
var panel: IdentityPanel
var viewing := ""
var claimed_seen := {}
var checked_at := -10.0
var fog_base := Color.BLACK
var shown := 0

func _init(owner: Node3D) -> void:
	game = owner
	specs = game.world_links.data.get("territories", {})
	holder = Node.new()
	holder.name = "TerritoryArt"
	game.add_child(holder)

func reset() -> void:
	banners.clear()
	rising.clear()

# ---------------------------------------------------------------- identity

func here() -> String:
	return str(game.worlds[game.selected_world].id)

## The traveler's own sigil (sigil.gd) shows on banners as this id.
const PLAYER := "@player"
## Banners of the traveler being raised: [node, start, height].
var rising: Array = []
var hud_row: HBoxContainer

func spec(id: String) -> Dictionary:
	if id == PLAYER and game.sigil != null: return game.sigil.spec
	if specs.has(id): return specs[id]
	var index: int = game.world_links._index_of(id)
	var accent := Color(str(game.worlds[index].accent)) if index >= 0 else Holo.CYAN
	return {"shape": "heater", "glyph": "star", "colors": [accent.darkened(.75).to_html(false), accent.to_html(false), "#e9d9a6"], "motto": "", "epithet": ""}

func name_of(id: String) -> String:
	if id == PLAYER and game.sigil != null: return game.sigil.house()
	var index: int = game.world_links._index_of(id)
	return str(game.worlds[index].name) if index >= 0 else id

func claimed(id: String) -> bool:
	return bool(game.progress.get(id, {}).get("claimed", false))

func sealed(id: String) -> bool:
	var index: int = game.world_links._index_of(id)
	return index >= 0 and game.world_links.locked(index)

static func _bits(value: int) -> int:
	var count := 0
	for k in range(4): count += (value >> k) & 1
	return count

## The territory's standing in a few words.
func standing(id: String) -> String:
	if claimed(id): return "Territorium gesichert"
	if sealed(id): return "Versiegelt · erst die drei Dimensionen sichern"
	var state: Dictionary = game.progress.get(id, {})
	return "Anker %d / 3 · Wächter %d / 3" % [_bits(int(state.get("anchors", 0))), _bits(int(state.get("defeated", 0)))]

## "Oberwelt · Feld (0, 0)" for the territory's place on the continent.
func place(id: String) -> String:
	var tile: Array = game.world_links.tile_of(id)
	if tile.is_empty(): return "Außerhalb des Kontinents"
	for layer in game.world_links.data.continent.layers:
		if str(layer.id) == str(tile[0]): return "%s · Feld (%d, %d)" % [layer.name, tile[1].x, tile[1].y]
	return ""

# ---------------------------------------------------------------- banners

func _key(id: String) -> String:
	if id == PLAYER and game.sigil != null: return "%s#%d" % [id, game.sigil.version]
	return id + ("|gold" if claimed(id) else "")

## The banner art of `id` (cloth, emblem, name), baked into a mipmapped texture once it has rendered.
func art(id: String) -> Texture2D:
	var key := _key(id)
	if baked.has(key): return baked[key]
	for entry in pending:
		if entry[1] == key: return (entry[0] as SubViewport).get_texture()
	var viewport := SubViewport.new()
	viewport.size = ART
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cloth := BannerArt.new()
	cloth.spec = spec(id)
	cloth.title = name_of(id)
	cloth.claimed = claimed(id)
	cloth.size = Vector2(ART)
	viewport.add_child(cloth)
	holder.add_child(viewport)
	pending.append([viewport, key, 0])
	return viewport.get_texture()

func _bake() -> void:
	for entry in pending.duplicate():
		entry[2] = int(entry[2]) + 1
		if int(entry[2]) < 3: continue
		pending.erase(entry)
		var viewport: SubViewport = entry[0]
		var image: Image = null if DisplayServer.get_name() == "headless" else viewport.get_texture().get_image()
		if image == null or image.is_empty():
			# No renderer (headless): the viewport keeps serving its texture.
			baked[entry[1]] = viewport.get_texture()
			continue
		image.convert(Image.FORMAT_RGBA8)
		image.generate_mipmaps()
		var texture := ImageTexture.create_from_image(image)
		baked[entry[1]] = texture
		for material in users.get(entry[1], []): (material as ShaderMaterial).set_shader_parameter("emblem", texture)
		users.erase(entry[1])
		viewport.queue_free()

func _cloth(id: String, flip: float, phase: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = BannerShader
	material.set_shader_parameter("emblem", art(id))
	material.set_shader_parameter("flip", flip)
	material.set_shader_parameter("phase", phase)
	material.set_shader_parameter("motion", 0.0 if game.reduced_motion else 1.0)
	material.set_shader_parameter("glow", 1.0 if claimed(id) else 0.0)
	if not baked.has(_key(id)):
		if not users.has(_key(id)): users[_key(id)] = []
		users[_key(id)].append(material)
	banners.append({"material": material, "id": id})
	return material

## A banner on a pole at `at`, its cloth facing along `facing` (radians, as rotation.y): `front` shows
## toward that way, `back` (default the same) from behind.
func banner(parent: Node3D, at: Vector3, facing: float, front: String, back: String = "", height := 7.0) -> Node3D:
	if back.is_empty(): back = front
	var node := Node3D.new()
	node.name = "Banner_" + front
	parent.add_child(node)
	node.position = at
	node.rotation.y = facing
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color("#2a2c33")
	metal.metallic = .6
	metal.roughness = .45
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(str(spec(front).colors[2]))
	trim.metallic = .7
	trim.roughness = .35
	var pole := MeshInstance3D.new()
	var shaft := CylinderMesh.new()
	shaft.top_radius = .07
	shaft.bottom_radius = .1
	shaft.height = height + .6
	shaft.radial_segments = 8
	pole.mesh = shaft
	pole.material_override = metal
	pole.position = Vector3(-1.05, (height + .6) * .5, 0)
	node.add_child(pole)
	var bar := MeshInstance3D.new()
	var rod := BoxMesh.new()
	rod.size = Vector3(2.4, .08, .08)
	bar.mesh = rod
	bar.material_override = trim
	bar.position = Vector3(0, height, 0)
	node.add_child(bar)
	var tip := MeshInstance3D.new()
	var knob := SphereMesh.new()
	knob.radius = .14
	knob.height = .28
	tip.mesh = knob
	tip.material_override = trim
	tip.position = Vector3(-1.05, height + .7, 0)
	node.add_child(tip)
	var phase := fmod(absf(at.x * .37 + at.z * .23), TAU)
	for side in [1.0, -1.0]:
		var quad := QuadMesh.new()
		quad.size = Vector2(2.0, 3.0)
		quad.subdivide_width = 4
		quad.subdivide_depth = 8
		var cloth := MeshInstance3D.new()
		cloth.mesh = quad
		cloth.material_override = _cloth(front if side > 0 else back, side, phase)
		cloth.position = Vector3(0, height - 1.55, .03 * side)
		cloth.rotation.y = 0.0 if side > 0 else PI
		cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(cloth)
	return node

## Banners of the current world: beside the arrival building, at every pass and on the ridge at the
## tile edge (one landscape only).
func build() -> void:
	banners.clear()
	var id := here()
	var root: Node3D = game.world_links.root if is_instance_valid(game.world_links.root) else game.world_root
	if not game.camp_kits.door.is_empty():
		var door: Vector3 = game.camp_kits.door.position
		var facing := float(game.camp_kits.door.facing)
		var out := Vector3(sin(facing), 0, cos(facing))
		var side := Vector3(out.z, 0, -out.x)
		for s in [-1.0, 1.0]:
			var at: Vector3 = door + side * 4.2 * s + out * 2.5
			at.y = game._ground(at.x, at.z) - .05
			banner(game.world_root, at, facing, id)
	if claimed(id): _raise(false)
	for stone in game.world_links.borders:
		var dir: Vector2 = stone.dir
		var to := str(game.worlds[int(stone.to)].id)
		var center: Vector3 = stone.position
		var inward := atan2(-dir.x, -dir.y)
		var across := Vector2(-dir.y, dir.x)
		for s in [-1.0, 1.0]:
			var p: Vector2 = Vector2(center.x, center.z) - dir * 3.0 + across * 8.0 * s
			banner(root, Vector3(p.x, game._ground(p.x, p.y) - .05, p.y), inward, id if s < 0 else to)
		if game.world_links.seamless():
			# The border itself, on the ridge: from here it shows the land ahead, from there this one.
			var axis: Vector2 = game.world_links.axis(dir)
			var edge: Vector2 = dir * (game.world_links.tile_size() * .5 / maxf(dir.dot(axis), .5))
			var mark := Node3D.new()
			mark.name = "BorderMark_" + to
			root.add_child(mark)
			mark.position = Vector3(edge.x, game._ground(edge.x, edge.y) - .1, edge.y)
			var stone_material := StandardMaterial3D.new()
			stone_material.albedo_color = Color("#6d6a66")
			stone_material.roughness = .9
			var obelisk := MeshInstance3D.new()
			var column := CylinderMesh.new()
			column.top_radius = .35
			column.bottom_radius = .8
			column.height = 6.0
			column.radial_segments = 4
			obelisk.mesh = column
			obelisk.material_override = stone_material
			obelisk.position = Vector3(0, 3.0, 0)
			mark.add_child(obelisk)
			banner(mark, Vector3(2.0, 0, 0), inward, to, id, 8.5)
			var words: Label3D = game._new_world_caption()
			words.text = "%s  ⇄  %s" % [name_of(id).to_upper(), name_of(to).to_upper()]
			words.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			words.font = Holo.body_font
			words.font_size = 44
			words.pixel_size = .014
			words.outline_size = 12
			words.modulate = Color(str(spec(to).colors[1])).lightened(.3)
			words.position = Vector3(0, 10.5, 0)
			words.visibility_range_end = 420.0
			mark.add_child(words)
			game.world_links.zones.append([edge, 12.0, 6.0])

## The traveler's banner over a territory they secured: in front of its arrival building (else the camp),
## raised from the ground when it has just been secured.
func _raise(animated: bool) -> Node3D:
	var at := Vector3(game.CAMP.x, 0, game.CAMP.y)
	var facing := 0.0
	if not game.camp_kits.door.is_empty():
		facing = float(game.camp_kits.door.facing)
		at = (game.camp_kits.door.position as Vector3) + Vector3(sin(facing), 0, cos(facing)) * 6.0
	at.y = game._ground(at.x, at.z) - .05
	var node := banner(game.world_root, at, facing, PLAYER, "", 8.0)
	node.name = "PlayerBanner"
	if animated:
		node.position.y -= 8.5
		rising.append([node, float(game.clock), at.y])
	return node

## After `id` changed (secured, or the traveler's new sigil): its banners take the new art.
func refresh(id: String) -> void:
	for entry in banners:
		if str(entry.id) != id: continue
		var material: ShaderMaterial = entry.material
		material.set_shader_parameter("emblem", art(id))
		material.set_shader_parameter("glow", 1.0 if claimed(id) else 0.0)
		if not baked.has(_key(id)):
			if not users.has(_key(id)): users[_key(id)] = []
			users[_key(id)].append(material)

# ---------------------------------------------------------------- interface

func attach(ui: Control, title: Label) -> void:
	# The HUD's region line gets the emblem in front of it.
	var column := title.get_parent()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	column.move_child(row, title.get_index())
	title.reparent(row)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge = Badge.new()
	badge.custom_minimum_size = Vector2(40, 44)
	badge.tooltip_text = "Territorium · I"
	badge.pressed = func() -> void: toggle()
	row.add_child(badge)
	row.move_child(badge, 0)
	hud_row = row
	card = Card.new()
	card.visible = false
	card.set_anchors_preset(Control.PRESET_CENTER_TOP)
	card.offset_left = -310
	card.offset_right = 310
	card.offset_top = 62
	card.offset_bottom = 206
	card.pressed = func() -> void: toggle()
	ui.add_child(card)
	panel = IdentityPanel.new()
	panel.visible = false
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -450
	panel.offset_right = 450
	panel.offset_top = -280
	panel.offset_bottom = 280
	panel.owner_module = self
	ui.add_child(panel)
	panel.setup()

## Whether `point` (screen) lies on the territory interface, so a touch there is not a camera drag.
func covers(point: Vector2) -> bool:
	for control in [badge, card, panel, game.sigil.badge, game.sigil.editor]:
		if control != null and (control as Control).is_visible_in_tree() and (control as Control).get_global_rect().has_point(point): return true
	return false

func panel_open() -> bool:
	return panel != null and panel.visible

## Opens the identity panel on `id` (default: here); again on the same territory, closes it.
func toggle(id: String = "") -> void:
	if panel == null: return
	if id.is_empty(): id = here()
	if panel.visible and id == viewing:
		close()
		return
	view(id)
	panel.visible = true
	game.menu_open = true
	game.touch_points.clear()
	game.look_pointer = -1
	game._refresh_ui()

func close() -> void:
	if panel == null or not panel.visible: return
	panel.visible = false
	game.menu_open = game.world_map.visible or game.menu.visible or game.shop_open
	game._refresh_ui()

## Shows `id`'s identity in the panel; its neighbours become buttons that show theirs.
func view(id: String) -> void:
	viewing = id
	panel.id = id
	panel.spec = spec(id)
	panel.title = name_of(id)
	panel.here = id == here()
	panel.home_name = name_of(here())
	panel.lines = [place(id), standing(id)]
	panel.ways = game.world_links.ways(id)
	panel.claimed = claimed(id)
	panel.sealed = sealed(id)
	var rows: Array = []
	for row in game.world_links.neighbours(id):
		var other := str(row[1])
		rows.append({"id": other, "spec": spec(other), "name": name_of(other), "dir": game.world_links.direction_name(row[0]), "sealed": sealed(other),
			"claimed": claimed(other), "here": other == here()})
	panel.set_neighbours(rows, func(other: String) -> void: view(other))
	panel.queue_redraw()

## The arrival card for the territory just entered.
func arrive() -> void:
	var id := here()
	if game.env != null: fog_base = game.env.environment.fog_light_color
	claimed_seen[id] = claimed(id)
	if card == null: return
	var entered := ""
	if str(game.notice).begins_with("Grenze überschritten") and not str(game.world_links.last_from).is_empty():
		entered = "Über die Grenze aus %s" % name_of(str(game.world_links.last_from))
	elif str(game.notice).begins_with("Ankunft über"):
		entered = str(game.notice)
	game.world_links.last_from = ""
	_show(id, entered)
	if badge != null:
		badge.spec = spec(id)
		badge.claimed = claimed(id)
		badge.queue_redraw()
	if panel_open(): view(id)

func _show(id: String, entered: String) -> void:
	card.spec = spec(id)
	card.title = name_of(id)
	card.place = place(id).get_slice(" · ", 0).to_upper()
	card.status = standing(id)
	card.entered = entered.to_upper()
	card.claimed = claimed(id)
	card.shown_at = float(game.clock)
	card.visible = true
	shown += 1

func update() -> void:
	_bake()
	var now := float(game.clock)
	if card != null and card.visible:
		card.now = now
		if now - card.shown_at > CARD_TIME or game.photo or game.menu_open: card.visible = false
		card.queue_redraw()
	if badge != null:
		badge.glow = .5 + .5 * sin(now * 2.2)
		if badge.claimed: badge.queue_redraw()
	if panel_open():
		panel.glow = .5 + .5 * sin(now * 2.2)
		panel.queue_redraw()
	if now - checked_at > .5:
		checked_at = now
		var id := here()
		var secured := claimed(id)
		if claimed_seen.has(id) and not bool(claimed_seen[id]) and secured:
			# Secured just now: the banners turn gold, the traveler's banner rises and the card says so.
			refresh(id)
			_raise(true)
			if card != null: _show(id, "Territorium gesichert · dein Banner weht")
			if badge != null:
				badge.claimed = true
				badge.queue_redraw()
		claimed_seen[id] = secured
	for entry in rising.duplicate():
		if not is_instance_valid(entry[0]):
			rising.erase(entry)
			continue
		var node: Node3D = entry[0]
		var t := clampf((now - float(entry[1])) / 2.4, 0.0, 1.0)
		node.position.y = float(entry[2]) - 8.5 * (1.0 - ease(t, .35))
		if t >= 1.0: rising.erase(entry)
	_atmosphere()

## Toward a border the air takes on the neighbour's colour, half and half at the tile edge itself.
func _atmosphere() -> void:
	if game.env == null or not game.world_links.seamless() or not is_instance_valid(game.player): return
	# A rift keeps its own storm mood.
	if game.dungeons != null and not (game.dungeons.mood_saved as Dictionary).is_empty(): return
	var planar := Vector2(game.player.position.x, game.player.position.z)
	var dir: Vector2 = game.world_links.axis(planar)
	var row: Array = game.world_links._toward(here(), dir)
	var color := fog_base
	if not row.is_empty():
		var to: int = game.world_links._index_of(str(row[1]))
		var edge: float = game.world_links.tile_size() * .5
		var share := smoothstep(edge - 360.0, edge, planar.dot(dir)) * .5
		if to >= 0 and share > 0.0: color = fog_base.lerp(Color(str(game.worlds[to].fog)), share)
	game.env.environment.fog_light_color = game.solar.fog(color)

# ---------------------------------------------------------------- controls

## Banner art: a swallow-tailed cloth in the territory's colours, its emblem and its name.
class BannerArt extends Control:
	var spec: Dictionary = {}
	var title := ""
	var claimed := false

	func _draw() -> void:
		var colors: Array = spec.get("colors", ["#20303a", "#9fe8ff", "#e9d9a6"])
		var field := Color(str(colors[0]))
		var charge := Color(str(colors[1]))
		var rim := GOLD if claimed else Color(str(colors[2]))
		var w := size.x
		var h := size.y
		draw_colored_polygon(PackedVector2Array([Vector2(6, 0), Vector2(w - 6, 0), Vector2(w - 6, h - 2), Vector2(w * .5, h * .83), Vector2(6, h - 2)]), field.lerp(charge, .08))
		draw_polyline(PackedVector2Array([Vector2(20, 30), Vector2(w - 20, 30), Vector2(w - 20, h - 26), Vector2(w * .5, h * .83 - 16), Vector2(20, h - 26), Vector2(20, 30)]), rim, 5.0, true)
		draw_rect(Rect2(6, 0, w - 12, 20), charge if not claimed else GOLD)
		Emblem.draw(self, Vector2(w * .5, h * .36), w * .64, spec, claimed, false, 1.0)
		var font: Font = Holo.title_font if Holo.title_font != null else ThemeDB.fallback_font
		draw_string(font, Vector2(0, h * .66), title.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, w, 20, rim)

## The emblem in the HUD; tapping it opens the identity panel.
class Badge extends Control:
	var spec: Dictionary = {}
	var claimed := false
	var glow := 0.0
	var pressed := Callable()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _draw() -> void:
		if spec.is_empty(): return
		Emblem.draw(self, size * .5, minf(size.x, size.y) * .94, spec, claimed, false, glow)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			if pressed.is_valid(): pressed.call()

## The arrival card: emblem, name, epithet, motto, standing and how the territory was entered.
class Card extends Control:
	var spec: Dictionary = {}
	var title := ""
	var place := ""
	var status := ""
	var entered := ""
	var claimed := false
	var shown_at := -100.0
	var now := 0.0
	var pressed := Callable()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			if pressed.is_valid(): pressed.call()

	func _draw() -> void:
		var age := now - shown_at
		var fade := clampf(age / .35, 0.0, 1.0) * (1.0 - clampf((age - (CARD_TIME - .7)) / .7, 0.0, 1.0))
		modulate.a = fade
		var grow := 1.0 - ease(clampf(age / .5, 0.0, 1.0), .35)
		var colors: Array = spec.get("colors", ["#20303a", "#9fe8ff", "#e9d9a6"])
		var charge := Color(str(colors[1]))
		var font: Font = Holo.body_font if Holo.body_font != null else ThemeDB.fallback_font
		var heading: Font = Holo.title_font if Holo.title_font != null else font
		var w := size.x
		var h := size.y
		var cut := 16.0
		draw_colored_polygon(PackedVector2Array([Vector2(cut, 0), Vector2(w, 0), Vector2(w, h - cut), Vector2(w - cut, h), Vector2(0, h), Vector2(0, cut)]), Color(.008, .03, .05, .88))
		draw_polyline(PackedVector2Array([Vector2(cut, 0), Vector2(w, 0), Vector2(w, h - cut), Vector2(w - cut, h), Vector2(0, h), Vector2(0, cut), Vector2(cut, 0)]), Color(charge, .55), 1.5, true)
		draw_rect(Rect2(0, h - 3, w * clampf(age / .8, 0, 1), 3), charge)
		Emblem.draw(self, Vector2(72, h * .5), 112.0 * (1.0 + grow * .25), spec, claimed, false, .5 + .5 * sin(now * 2.2))
		var x := 140.0
		draw_string(font, Vector2(x, 24), place + ("  ·  " + entered if not entered.is_empty() else ""), HORIZONTAL_ALIGNMENT_LEFT, w - x - 14, 12, Holo.MUTED)
		draw_string(heading, Vector2(x, 56), title.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, w - x - 14, 30, Color.WHITE)
		draw_string(font, Vector2(x, 80), str(spec.get("epithet", "")), HORIZONTAL_ALIGNMENT_LEFT, w - x - 14, 16, charge)
		draw_string(font, Vector2(x, 104), "„%s“" % spec.get("motto", ""), HORIZONTAL_ALIGNMENT_LEFT, w - x - 14, 15, Holo.TEXT)
		draw_string(font, Vector2(x, 128), ("✦ " if claimed else "") + status, HORIZONTAL_ALIGNMENT_LEFT, w - x - 14, 13, GOLD if claimed else Holo.MUTED)

## One neighbour in the identity panel: its emblem and name; tapping shows its identity.
class Neighbour extends Control:
	var row: Dictionary = {}
	var pressed := Callable()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		custom_minimum_size = Vector2(104, 118)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			if pressed.is_valid(): pressed.call(str(row.id))

	func _draw() -> void:
		var font: Font = Holo.body_font if Holo.body_font != null else ThemeDB.fallback_font
		Emblem.draw(self, Vector2(size.x * .5, 40), 70.0, row.spec, bool(row.claimed), bool(row.sealed), .6)
		draw_string(font, Vector2(0, 92), str(row.name), HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color.WHITE)
		draw_string(font, Vector2(0, 108), ("hier · " if bool(row.here) else "") + str(row.dir), HORIZONTAL_ALIGNMENT_CENTER, size.x, 11, Holo.MUTED)

## The identity panel: the territory's emblem, colours, motto, standing, ways and neighbours.
class IdentityPanel extends Control:
	var owner_module: RefCounted
	var id := ""
	var spec: Dictionary = {}
	var title := ""
	var here := true
	var home_name := ""
	var lines: Array = []
	var ways: PackedStringArray = []
	var claimed := false
	var sealed := false
	var glow := 0.0
	var row_box: HBoxContainer
	var back: Button

	func setup() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		row_box = HBoxContainer.new()
		row_box.add_theme_constant_override("separation", 6)
		row_box.position = Vector2(330, 392)
		add_child(row_box)
		var close := Button.new()
		close.text = "Schließen · I"
		close.custom_minimum_size = Vector2(150, 40)
		close.position = Vector2(size.x - 170 if size.x > 0 else 730, 18)
		close.pressed.connect(func() -> void: owner_module.close())
		close.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		close.offset_left = -170
		close.offset_right = -20
		close.offset_top = 18
		close.offset_bottom = 58
		add_child(close)
		back = Button.new()
		back.custom_minimum_size = Vector2(150, 40)
		back.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		back.offset_left = -340
		back.offset_right = -180
		back.offset_top = 18
		back.offset_bottom = 58
		back.pressed.connect(func() -> void: owner_module.view(owner_module.here()))
		add_child(back)
		var mine := Button.new()
		mine.text = "Dein Wappen"
		mine.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		mine.offset_left = -190
		mine.offset_right = -24
		mine.offset_top = -58
		mine.offset_bottom = -18
		mine.pressed.connect(func() -> void: owner_module.game.sigil.open())
		add_child(mine)

	func set_neighbours(rows: Array, chosen: Callable) -> void:
		for child in row_box.get_children(): child.queue_free()
		for row in rows:
			var item := Neighbour.new()
			item.row = row
			item.pressed = chosen
			row_box.add_child(item)
		back.visible = not here
		back.text = "Zurück · " + home_name.get_slice(" ", 0)

	func _draw() -> void:
		var colors: Array = spec.get("colors", ["#20303a", "#9fe8ff", "#e9d9a6"])
		var charge := Color(str(colors[1]))
		var font: Font = Holo.body_font if Holo.body_font != null else ThemeDB.fallback_font
		var heading: Font = Holo.title_font if Holo.title_font != null else font
		var w := size.x
		var h := size.y
		var cut := 22.0
		var frame := PackedVector2Array([Vector2(cut, 0), Vector2(w, 0), Vector2(w, h - cut), Vector2(w - cut, h), Vector2(0, h), Vector2(0, cut)])
		draw_colored_polygon(frame, Color(.006, .022, .04, .95))
		draw_circle(Vector2(170, 210), 230, Color(charge, .05))
		frame.append(frame[0])
		draw_polyline(frame, Color(charge, .7), 2.0, true)
		draw_string(font, Vector2(30, 40), "TERRITORIUM" + ("" if here else " · ANSICHT"), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Holo.MUTED)
		Emblem.draw(self, Vector2(170, 205), 250.0, spec, claimed, sealed, glow)
		var labels := ["FELD", "ZEICHEN", "RAND"]
		for k in range(3):
			var at := Vector2(30 + k * 96, 372)
			draw_rect(Rect2(at, Vector2(84, 40)), Color(str(colors[k])))
			draw_rect(Rect2(at, Vector2(84, 40)), Color(1, 1, 1, .25), false, 1.0)
			draw_string(font, at + Vector2(0, 58), labels[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Holo.MUTED)
			draw_string(font, at + Vector2(0, 74), str(colors[k]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Holo.TEXT)
		draw_string(font, Vector2(30, 486), "%s · %s" % [str(spec.get("shape", "")).capitalize(), str(spec.get("glyph", "")).capitalize()], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Holo.MUTED)
		var x := 330.0
		draw_string(heading, Vector2(x, 110), title.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, w - x - 30, 34, Color.WHITE)
		draw_string(font, Vector2(x, 140), str(spec.get("epithet", "")), HORIZONTAL_ALIGNMENT_LEFT, w - x - 30, 18, charge)
		draw_string(font, Vector2(x, 172), "„%s“" % spec.get("motto", ""), HORIZONTAL_ALIGNMENT_LEFT, w - x - 30, 17, Holo.TEXT)
		draw_line(Vector2(x, 190), Vector2(w - 30, 190), Color(charge, .35), 1.0)
		var y := 216.0
		for k in range(lines.size()):
			draw_string(font, Vector2(x, y), ["LAGE", "STAND"][k] if k < 2 else "", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Holo.MUTED)
			draw_string(font, Vector2(x + 70, y), str(lines[k]), HORIZONTAL_ALIGNMENT_LEFT, w - x - 100, 14, GOLD if k == 1 and claimed else Holo.TEXT)
			y += 24.0
		draw_string(font, Vector2(x, y), "WEGE", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Holo.MUTED)
		for k in range(mini(ways.size(), 4)):
			draw_string(font, Vector2(x + 70, y), ways[k], HORIZONTAL_ALIGNMENT_LEFT, w - x - 100, 13, Holo.TEXT)
			y += 21.0
		draw_string(font, Vector2(x, 380), "GRENZEN · tippe ein Wappen", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Holo.MUTED)
		draw_string(font, Vector2(30, h - 18), "I oder Schließen beendet die Ansicht", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Holo.MUTED)
		if claimed:
			# Secured: the traveler's sigil beside the standing.
			var mine: Dictionary = owner_module.spec(PLAYER)
			Emblem.draw(self, Vector2(w - 58, 232), 40.0, mine)
			draw_string(font, Vector2(w - 260, 244), "von " + str(mine.get("epithet", "")), HORIZONTAL_ALIGNMENT_RIGHT, 176, 12, GOLD)

extends RefCounted
## Star-gate travel to the realms and planets (the Reise tab lists them with a recommended level):
## the menu closes, star streaks in the destination's colour rush past, the destination is built behind
## a white flash and the tunnel fades out on arrival. Tests and reduced motion switch at once.

const Chronicle = preload("res://scripts/chronicle.gd")
const WarpShader = preload("res://shaders/warp.gdshader")
const RISE := .8
const FADE := 1.0

var game: Node3D
var overlay: ColorRect
var material: ShaderMaterial
var target := -1
var target_era := Chronicle.PRESENT
var phase_start := 0.0
var arrived := false
## Border crossings use a short veil in the air colour instead of the star tunnel.
var veil: ColorRect
var veiled := false
const VEIL_IN := .22
const VEIL_OUT := .55

func _init(owner: Node3D) -> void:
	game = owner

func attach(ui: Control) -> void:
	overlay = ColorRect.new()
	overlay.name = "Warp"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	material = ShaderMaterial.new()
	material.shader = WarpShader
	overlay.material = material
	overlay.visible = false
	ui.add_child(overlay)
	veil = ColorRect.new()
	veil.name = "BorderVeil"
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.color = Color(.75, .82, .9, 0.0)
	veil.visible = false
	ui.add_child(veil)

func active() -> bool:
	return target >= 0

static func now() -> float:
	return Time.get_ticks_msec() / 1000.0

## Starts the jump; false when there is nowhere to go.
func start(index: int, era: int = Chronicle.PRESENT) -> bool:
	if active() or not game.chronicle.supports(index, era) or game.world_links.locked(index): return false
	if index == game.selected_world and era == game.chronicle.era: return false
	if game.menu_open: game._toggle_menu()
	if game.test_mode or game.reduced_motion or overlay == null: return game._switch_world(index, era)
	target = index
	target_era = era
	arrived = false
	phase_start = now()
	var origin: int = game.chronicle.era if index == game.selected_world else Chronicle.PRESENT
	var direction := signf(float(era - origin))
	material.set_shader_parameter("direction", direction)
	var tint := Color(str(game.worlds[index].accent)) if direction == 0.0 else Color(Chronicle.LIGHT[era])
	material.set_shader_parameter("tint", tint)
	material.set_shader_parameter("progress", 0.0)
	overlay.visible = true
	return true

## Crosses a border into the neighbour. On the continent the ground runs on and the territory changes in
## place; between separate regions the air thickens for a moment and the region changes behind it.
func cross(index: int, seamless: bool = false) -> bool:
	if active() or index < 0 or index >= game.worlds.size(): return false
	if seamless or game.test_mode or game.reduced_motion or veil == null: return game._switch_world(index)
	target = index
	arrived = false
	veiled = true
	phase_start = now()
	veil.color = Color(game.worlds[index].get("fog", "#c8d4e0")).lerp(Color.WHITE, .3)
	veil.color.a = 0.0
	veil.visible = true
	return true

func _update_veil() -> void:
	var t := now() - phase_start
	if not arrived:
		veil.color.a = clampf(t / VEIL_IN, 0.0, 1.0)
		if t < VEIL_IN: return
		arrived = true
		game._switch_world(target)
		phase_start = now()
		return
	veil.color.a = 1.0 - clampf(t / VEIL_OUT, 0.0, 1.0)
	if t >= VEIL_OUT:
		target = -1
		veiled = false
		veil.visible = false

func update() -> void:
	if target < 0: return
	if veiled:
		_update_veil()
		return
	var t := now() - phase_start
	if not arrived:
		material.set_shader_parameter("progress", clampf(t / RISE, 0.0, 1.0))
		if t < RISE: return
		var index := target
		arrived = true
		if not game._switch_world(index, target_era):
			_finish()
			return
		# The build takes its time; the fade starts once the destination stands.
		phase_start = now()
		var gate_line: String = game.world_links.last_arrival
		game.notice = gate_line if not gate_line.is_empty() else "Ankunft · %s" % str(game.worlds[index].name)
		if not game.chronicle.header().is_empty(): game.notice += " · " + game.chronicle.header()
		game.world_links.last_arrival = ""
		return
	material.set_shader_parameter("progress", 1.0 - clampf(t / FADE, 0.0, 1.0))
	if t >= FADE: _finish()

func _finish() -> void:
	target = -1
	overlay.visible = false

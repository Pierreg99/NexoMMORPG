extends RefCounted
## Star-gate travel to the realms and planets (the Reise tab lists them with a recommended level):
## the menu closes, star streaks in the destination's colour rush past, the destination is built behind
## a white flash and the tunnel fades out on arrival. Tests and reduced motion switch at once.

const WarpShader = preload("res://shaders/warp.gdshader")
const RISE := .8
const FADE := 1.0

var game: Node3D
var overlay: ColorRect
var material: ShaderMaterial
var target := -1
var phase_start := 0.0
var arrived := false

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

func active() -> bool:
	return target >= 0

static func now() -> float:
	return Time.get_ticks_msec() / 1000.0

## Starts the jump; false when there is nowhere to go.
func start(index: int) -> bool:
	if active() or index < 0 or index >= game.worlds.size() or index == game.selected_world: return false
	if game.test_mode or game.reduced_motion or overlay == null: return game._switch_world(index)
	target = index
	arrived = false
	phase_start = now()
	material.set_shader_parameter("tint", Color(str(game.worlds[index].accent)))
	material.set_shader_parameter("progress", 0.0)
	if game.menu_open: game._toggle_menu()
	overlay.visible = true
	return true

func update() -> void:
	if target < 0: return
	var t := now() - phase_start
	if not arrived:
		material.set_shader_parameter("progress", clampf(t / RISE, 0.0, 1.0))
		if t < RISE: return
		var index := target
		arrived = true
		if not game._switch_world(index):
			_finish()
			return
		# The build takes its time; the fade starts once the destination stands.
		phase_start = now()
		var gate_line: String = game.world_links.last_arrival
		game.notice = gate_line if not gate_line.is_empty() else "Ankunft · %s" % str(game.worlds[index].name)
		game.world_links.last_arrival = ""
		return
	material.set_shader_parameter("progress", 1.0 - clampf(t / FADE, 0.0, 1.0))
	if t >= FADE: _finish()

func _finish() -> void:
	target = -1
	overlay.visible = false

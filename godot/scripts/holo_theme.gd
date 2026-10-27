extends RefCounted
## NEXO holo interface theme: translucent glass panels with chamfered corners and neon edges,
## Exo 2 for text and numbers, Orbitron for titles. Built once and set on the UI root, so every
## control inherits it; symbols missing from both fonts fall back to the engine font.

const CYAN := Color("#4ff3ff")
const VIOLET := Color("#9b7bff")
const GOLD := Color("#ffd166")
const DANGER := Color("#ff5a6e")
const LIFE := Color("#ff5a6e")
const STAMINA := Color("#7fe9a8")
const TEXT := Color("#e2f7fb")
const MUTED := Color("#8fb4bf")
const GLASS := Color(.012, .04, .066, .84)
const PanelShader = preload("res://shaders/holo_panel.gdshader")

static var body_font: Font
static var title_font: Font
static var panel_material: ShaderMaterial

static func _font(path: String, weight: int) -> Font:
	if not ResourceLoader.exists(path): return ThemeDB.fallback_font
	var file: FontFile = load(path)
	file.fallbacks = [ThemeDB.fallback_font]
	var variation := FontVariation.new()
	variation.base_font = file
	variation.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return variation

static func fonts() -> void:
	if body_font != null: return
	body_font = _font("res://Assets/Fonts/Exo2-Variable.ttf", 520)
	title_font = _font("res://Assets/Fonts/Orbitron-Variable.ttf", 700)

## Chamfered glass: straight cuts on two corners read as hardware rather than soft cards.
static func glass(accent: Color = CYAN, fill: Color = GLASS, cut: int = 16, margin: float = 14.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = Color(accent, .5)
	style.set_border_width_all(1)
	style.border_width_top = 2
	style.corner_radius_top_right = cut
	style.corner_radius_bottom_left = cut
	style.corner_detail = 1
	style.set_content_margin_all(margin)
	style.shadow_color = Color(accent, .16)
	style.shadow_size = 10
	return style

static func _button(fill: Color, border: Color, width: int = 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.corner_radius_top_left = 8
	style.corner_radius_bottom_right = 8
	style.corner_detail = 1
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style

static func _line(color: Color, height: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.content_margin_top = height
	style.content_margin_bottom = height
	return style

static func build() -> Theme:
	fonts()
	var theme := Theme.new()
	theme.default_font = body_font
	theme.default_font_size = 16
	theme.set_color("font_color", "Label", TEXT)
	theme.set_stylebox("panel", "PanelContainer", glass())
	for type in ["Button", "OptionButton"]:
		theme.set_stylebox("normal", type, _button(Color(.025, .08, .12, .88), Color(CYAN, .38)))
		theme.set_stylebox("hover", type, _button(Color(CYAN, .14), Color(CYAN, .9)))
		theme.set_stylebox("pressed", type, _button(Color(CYAN, .3), CYAN))
		theme.set_stylebox("hover_pressed", type, _button(Color(CYAN, .34), CYAN))
		theme.set_stylebox("disabled", type, _button(Color(.04, .06, .08, .6), Color(MUTED, .22)))
		var focus := _button(Color(0, 0, 0, 0), CYAN, 2)
		focus.draw_center = false
		theme.set_stylebox("focus", type, focus)
		theme.set_color("font_color", type, TEXT)
		theme.set_color("font_hover_color", type, Color.WHITE)
		theme.set_color("font_pressed_color", type, Color("#031216"))
		theme.set_color("font_disabled_color", type, Color(MUTED, .6))
	var empty := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]: theme.set_stylebox(state, "CheckBox", empty)
	# Gamepad focus stays visible on every control: a cyan frame on boxes, sliders and tabs.
	var ring := _button(Color(CYAN, .06), CYAN, 2)
	for type in ["CheckBox", "HSlider", "LineEdit"]: theme.set_stylebox("focus", type, ring)
	theme.set_color("font_color", "CheckBox", TEXT)
	theme.set_color("font_hover_color", "CheckBox", Color.WHITE)
	theme.set_color("font_pressed_color", "CheckBox", CYAN)
	theme.set_color("checkbox_checked_color", "CheckBox", CYAN)
	theme.set_color("checkbox_unchecked_color", "CheckBox", MUTED)
	# Tabs: an underlined active tab, dim inactive tabs and a quieter inner panel.
	var selected := _button(Color(CYAN, .16), CYAN)
	selected.content_margin_left = 8
	selected.content_margin_right = 8
	selected.border_width_left = 0
	selected.border_width_right = 0
	selected.border_width_top = 0
	selected.border_width_bottom = 2
	var unselected := selected.duplicate()
	unselected.bg_color = Color(0, 0, 0, 0)
	unselected.border_color = Color(MUTED, .3)
	unselected.border_width_bottom = 1
	var hovered := selected.duplicate()
	hovered.bg_color = Color(CYAN, .08)
	hovered.border_color = Color(CYAN, .6)
	theme.set_stylebox("tab_selected", "TabContainer", selected)
	theme.set_stylebox("tab_unselected", "TabContainer", unselected)
	theme.set_stylebox("tab_hovered", "TabContainer", hovered)
	theme.set_stylebox("tab_focus", "TabContainer", ring)
	theme.set_stylebox("panel", "TabContainer", glass(CYAN, Color(.01, .03, .05, .55), 10, 10))
	theme.set_color("font_selected_color", "TabContainer", Color.WHITE)
	theme.set_color("font_unselected_color", "TabContainer", MUTED)
	theme.set_color("font_hovered_color", "TabContainer", TEXT)
	theme.set_font_size("font_size", "TabContainer", 14)
	# Dropdown lists.
	theme.set_stylebox("panel", "PopupMenu", glass(CYAN, Color(.012, .045, .07, .97), 10, 6))
	theme.set_stylebox("hover", "PopupMenu", _button(Color(CYAN, .2), Color(CYAN, .7)))
	theme.set_color("font_color", "PopupMenu", TEXT)
	theme.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	theme.set_color("font_disabled_color", "PopupMenu", Color(MUTED, .5))
	# Sliders and scroll bars as thin neon rails.
	theme.set_stylebox("slider", "HSlider", _line(Color(CYAN, .18), 2))
	theme.set_stylebox("grabber_area", "HSlider", _line(Color(CYAN, .85), 2))
	theme.set_stylebox("grabber_area_highlight", "HSlider", _line(GOLD, 3))
	var rail := StyleBoxFlat.new()
	rail.bg_color = Color(CYAN, .05)
	rail.content_margin_left = 3
	rail.content_margin_right = 3
	theme.set_stylebox("scroll", "VScrollBar", rail)
	for state in [["grabber", .35], ["grabber_highlight", .6], ["grabber_pressed", .85]]:
		var grip := StyleBoxFlat.new()
		grip.bg_color = Color(CYAN, state[1])
		grip.set_corner_radius_all(2)
		theme.set_stylebox(state[0], "VScrollBar", grip)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(.01, .04, .06, .8)
	track.border_color = Color(CYAN, .3)
	track.set_border_width_all(1)
	theme.set_stylebox("background", "ProgressBar", track)
	theme.set_stylebox("fill", "ProgressBar", _line(CYAN, 0))
	return theme

## The shared holo material for panel backgrounds; `motion` follows the reduced-motion setting.
static func material() -> ShaderMaterial:
	if panel_material == null:
		panel_material = ShaderMaterial.new()
		panel_material.shader = PanelShader
	return panel_material

static func title(label: Label, size: int, color: Color = Color.WHITE) -> Label:
	fonts()
	label.add_theme_font_override("font", title_font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

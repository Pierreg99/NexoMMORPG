extends PanelContainer
## Large targets for touch, with native focus and activation for D-pad/keyboard.
const Holo = preload("res://scripts/holo_theme.gd")
const Widgets = preload("res://scripts/holo_widgets.gd")
const CombatRules = preload("res://scripts/combat_rules.gd")
const Layout = preload("res://scripts/touch_layout.gd")

signal chosen(index: int)

class Card extends Button:
	var mode := 0
	var tint: Color
	var title: String
	var stats: String
	var effect: String
	var equipped := false

	func fill(game: Node3D, skill: Dictionary, selected: bool) -> void:
		mode = int(skill.mode)
		tint = Color(skill.color).lerp(Color.WHITE, .29)
		title = skill.name
		equipped = selected
		var tuning := CombatRules.ability(mode)
		var wait: float = game.heroes.ability_cooldown(float(skill.cooldown), game._player_level())
		var radius: float = game.heroes.ability_radius(float(tuning.radius))
		stats = "%.1f s" % wait
		if radius > 0: stats += "   ·   %.1f m Radius" % radius
		stats = stats.replace(".", ",")
		effect = str(tuning.text).replace("; ", " · ").replace(": ", " · ")
		accessibility_name = "%s. %s. %s" % [title, stats, effect]
		add_theme_stylebox_override("normal", Holo.glass(Holo.GOLD if selected else tint, Color("#24332e") if selected else Color("#0c2231"), 12, 4))
		queue_redraw()

	func _draw() -> void:
		var at := Vector2(45, 43)
		draw_circle(at, 29, Color(tint,.14))
		draw_arc(at, 29, 0, TAU, 48, tint, 2, true)
		Widgets.Hotbar.glyph(self, mode, at, 17, tint)
		draw_string(Holo.body_font, Vector2(90, 37), title, HORIZONTAL_ALIGNMENT_LEFT, size.x - 100, 20, Holo.TEXT)
		draw_string(Holo.body_font, Vector2(90, 61), stats, HORIZONTAL_ALIGNMENT_LEFT, size.x - 100, 16, tint)
		draw_multiline_string(Holo.body_font, Vector2(16, 94), effect, HORIZONTAL_ALIGNMENT_LEFT, size.x - 32, 15, 3)
		if equipped:
			var corner := Vector2(size.x - 21, 21)
			draw_polyline(PackedVector2Array([corner - Vector2(7, 0), corner + Vector2(-2,5), corner + Vector2(7,-6)]), Holo.GOLD, 3, true)

var cards: Array[Card] = []
var title: Label
var standard: Button

func setup(game: Node3D) -> void:
	hide()
	add_theme_stylebox_override("panel", Holo.glass(Holo.CYAN, Color("#071925fc")))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	add_child(stack)
	var row := HBoxContainer.new()
	stack.add_child(row)
	title = Holo.title(game._label("", row, 19), 19)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	standard = game._button("", row, chosen.emit.bind(0))
	standard.custom_minimum_size = Vector2(300, 52)
	game._button("Zurück", row, chosen.emit.bind(-1)).custom_minimum_size = Vector2(130, 52)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	stack.add_child(grid)
	for i in game.skills.size():
		var card := Card.new()
		card.custom_minimum_size = Vector2(240, 144)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.pressed.connect(chosen.emit.bind(i + 1))
		cards.append(card)
		grid.add_child(card)
	var note: Label = game._label("Die Fähigkeit gilt nur für diese Touch-Belegung. Ihre Abklingzeit bleibt beim Layoutwechsel erhalten.", stack, 16)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_OFF
	note.modulate = Holo.MUTED

func present(game: Node3D, key: String, data: Dictionary) -> void:
	var profile: Dictionary = data.profiles[data.active]
	var active: int = game._slot_spell(key, profile)
	title.text = "%s  /  %s" % [Layout.TITLES[data.active].to_upper(), str(Layout.NAMES[key]).to_upper()]
	standard.text = "Standard · " + str(game.skills[game._slot_spell(key)].name)
	for i in cards.size():
		cards[i].fill(game, game.skills[i], i == active)
	show()
	reflow(game.touch_layout.safe)
	cards[active].grab_focus()

func reflow(area: Rect2) -> void:
	size = Vector2(minf(area.size.x, 1100), 0)
	position = area.get_center() - size * .5

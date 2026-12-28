extends RefCounted
## Input comfort layer:
## - rebindable keyboard controls, saved with the settings
## - button prompts that match the device in use (keyboard and mouse, gamepad or touch)
## - the analog touch joystick, auto-sprint at full tilt, and touch layout options (size, opacity,
##   left-handed mirror); the stick floats: a thumb anywhere in the lower movement side of the
##   screen centres it under the finger, and it returns home on release
## - gamepad navigation in the menu: focus on open, LB/RB switch tabs, B closes

const Holo = preload("res://scripts/holo_theme.gd")
const DEFAULT_KEYS := {
	"forward": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
	"jump": [KEY_SPACE], "sprint": [KEY_SHIFT], "interact": [KEY_E], "cast": [KEY_Q], "dash": [KEY_1], "shield": [KEY_2],
	"menu": [KEY_ESCAPE], "photo": [KEY_H], "attack": [KEY_F], "dodge": [KEY_C, KEY_ALT], "block": [KEY_CTRL, KEY_V],
	"lock": [KEY_TAB], "heal": [KEY_R], "weapon": [KEY_T], "skill3": [KEY_3], "skill4": [KEY_4], "map": [KEY_M],
	"eye": [KEY_X], "descend": [KEY_Z], "ult1": [KEY_5], "ult2": [KEY_6], "ult3": [KEY_7], "ult4": [KEY_8], "class_skill": [KEY_G],
	"dragon": [KEY_N], "grapple": [KEY_B], "vehicle": [KEY_J], "aircraft": [KEY_K], "identity": [KEY_I]}
## Rebindable actions in menu order; Esc stays fixed so the menu can always be reached.
const NAMES := {
	"forward": "Vorwärts", "back": "Rückwärts", "left": "Links", "right": "Rechts", "jump": "Springen · Doppelsprung · Gleiten",
	"sprint": "Sprinten", "attack": "Angriff (auch linke Maustaste)", "dodge": "Ausweichen · Luftsprint", "block": "Blocken · Parade",
	"interact": "Interagieren · Einsteigen", "cast": "Gewählte Fähigkeit", "dash": "Shade Step", "shield": "Rime Barrier",
	"class_skill": "Klassenfähigkeit", "skill3": "Fähigkeit Slot 3", "skill4": "Fähigkeit Slot 4", "heal": "Heilen", "weapon": "Waffe wechseln", "lock": "Ziel erfassen",
	"eye": "Nexus-Auge", "descend": "Sinken im Flug", "ult1": "Overdrive 1", "ult2": "Overdrive 2", "ult3": "Overdrive 3",
	"ult4": "Overdrive 4", "map": "Weltkarte", "photo": "Fotomodus", "dragon": "Drachen rufen", "grapple": "Enterhaken", "vehicle": "Fahrzeug rufen", "aircraft": "Flugzeug rufen", "identity": "Identität · Territorium und Wappen"}
const PAD := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB",
	JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_START: "Start",
	JOY_BUTTON_BACK: "Back", JOY_BUTTON_DPAD_UP: "Steuerkreuz ↑", JOY_BUTTON_DPAD_DOWN: "Steuerkreuz ↓",
	JOY_BUTTON_DPAD_LEFT: "Steuerkreuz ←", JOY_BUTTON_DPAD_RIGHT: "Steuerkreuz →", JOY_BUTTON_TOUCHPAD: "Touchpad", JOY_BUTTON_MISC1: "Share"}
const TOUCH := {"interact": "Aktion", "attack": "Angriff", "dodge": "Ausweichen", "jump": "Sprung", "cast": "Wirken", "lock": "Ziel", "class_skill": "Klasse", "dragon": "Drache", "grapple": "Haken", "vehicle": "Gleiter", "aircraft": "Flieger", "weapon": "Waffe"}

## Analog stick for touch movement: the knob follows the finger inside a ring.
class Stick extends Control:
	var index := -1
	var value := Vector2.ZERO
	var radius := 70.0
	## Where the stick rests, and the screen area in which a thumb picks it up.
	var home := Vector2.ZERO
	var zone := Rect2()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(radius, radius) * 2.0
		size = custom_minimum_size

	func begin(finger: int, at: Vector2) -> bool:
		if index >= 0 or not is_visible_in_tree(): return false
		var on_ring := get_global_rect().grow(28).has_point(at)
		if not on_ring and not zone.has_point(at): return false
		index = finger
		# Picked up away from its ring, the stick centres itself under the thumb.
		if not on_ring: position = at - size * scale * .5
		follow(at)
		return true

	func follow(at: Vector2) -> void:
		var rect := get_global_rect()
		var raw := (at - rect.get_center()) / (rect.size.x * .5)
		value = raw.limit_length(1.0)
		if value.length() < .12: value = Vector2.ZERO
		queue_redraw()

	func release() -> void:
		index = -1
		value = Vector2.ZERO
		position = home
		queue_redraw()

	func _draw() -> void:
		var center := size * .5
		draw_circle(center, radius, Color(.01, .04, .07, .45))
		draw_arc(center, radius, 0, TAU, 64, Color(Holo.CYAN, .7), 2.0)
		draw_arc(center, radius * .55, 0, TAU, 48, Color(Holo.CYAN, .18), 1.0)
		var knob := center + value * radius * .7
		draw_circle(knob, radius * .36, Color(Holo.CYAN, .28 if index < 0 else .5))
		draw_arc(knob, radius * .36, 0, TAU, 40, Holo.CYAN, 2.0)
		if value.length() > .92: draw_arc(center, radius + 5, 0, TAU, 64, Color(Holo.GOLD, .85), 2.0)

var game: Node3D
var device := "kbm"
var capturing := ""
var rows := {}
var stick: Stick

func _init(owner: Node3D) -> void:
	game = owner

# ---------------------------------------------------------------- bindings

## Replaces the keyboard events of `action`, keeping its gamepad events.
static func set_keys(action: String, keys: Array) -> void:
	if not InputMap.has_action(action): InputMap.add_action(action, .18)
	for event in InputMap.action_get_events(action):
		if event is InputEventKey: InputMap.action_erase_event(action, event)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = int(key)
		InputMap.action_add_event(action, event)

## Applies saved rebinds on top of the defaults.
func apply_saved() -> void:
	var saved: Variant = game.settings.get("bindings", {})
	if not saved is Dictionary: return
	for action in saved:
		if NAMES.has(action) and saved[action] is Array and not (saved[action] as Array).is_empty(): set_keys(action, saved[action])

func reset() -> void:
	for action in NAMES: set_keys(action, DEFAULT_KEYS[action])
	game.settings.bindings = {}
	game._save_progress()
	refresh_rows()
	game.notice = "Tastenbelegung zurückgesetzt."

static func key_name(physical: int) -> String:
	var logical := KEY_NONE if DisplayServer.get_name() == "headless" else DisplayServer.keyboard_get_keycode_from_physical(physical)
	var text := OS.get_keycode_string(logical if logical != KEY_NONE else physical)
	return {"Space": "Leertaste", "Shift": "Shift", "Ctrl": "Strg", "Escape": "Esc", "Tab": "Tab", "Up": "↑", "Down": "↓", "Left": "←", "Right": "→"}.get(text, text)

static func keys_of(action: String) -> Array:
	var keys: Array = []
	for event in InputMap.action_get_events(action):
		if event is InputEventKey: keys.append(int((event as InputEventKey).physical_keycode))
	return keys

func _assign(action: String, physical: int) -> void:
	var freed: PackedStringArray = []
	for other in NAMES:
		if other != action and keys_of(other).has(physical):
			var rest := keys_of(other)
			rest.erase(physical)
			set_keys(other, rest)
			game.settings.bindings[other] = rest
			freed.append(str(NAMES[other]))
	set_keys(action, [physical])
	game.settings.bindings[action] = [physical]
	game._save_progress()
	refresh_rows()
	game.notice = "%s liegt jetzt auf %s.%s" % [NAMES[action], key_name(physical), (" Frei geworden: " + ", ".join(freed)) if not freed.is_empty() else ""]

## The "Tasten" menu tab: one row per action with its key; click, then press the new key.
func build_rows(parent: VBoxContainer) -> void:
	game._label("Klicke auf eine Taste und drücke die neue. Esc bricht ab. Doppelt belegte Tasten werden beim alten Befehl frei.", parent, 12)
	for action in NAMES:
		var row := HBoxContainer.new()
		parent.add_child(row)
		var caption: Label = game._label(str(NAMES[action]), row, 13)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var button: Button = game._button("", row, func() -> void: _begin_capture(action))
		button.custom_minimum_size = Vector2(150, 38)
		rows[action] = button
	game._button("Standardbelegung wiederherstellen", parent, reset)
	refresh_rows()

func refresh_rows() -> void:
	for action in rows:
		var names: PackedStringArray = []
		for key in keys_of(action): names.append(key_name(key))
		(rows[action] as Button).text = "Taste drücken …" if action == capturing else (" / ".join(names) if not names.is_empty() else "— frei —")

func _begin_capture(action: String) -> void:
	capturing = action
	refresh_rows()

# ---------------------------------------------------------------- devices and prompts

## Tracks the device in use; emulated mouse events from touch screens do not count as a mouse.
func observe(event: InputEvent) -> void:
	var before := device
	if event is InputEventKey or ((event is InputEventMouseButton or event is InputEventMouseMotion) and event.device != InputEvent.DEVICE_ID_EMULATION):
		device = "kbm"
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > .5):
		device = "pad"
	elif event is InputEventScreenTouch:
		device = "touch"
	if device != before and game.menu_open and device == "pad": focus_menu.call_deferred()

## The button for `action` on the current device.
func glyph(action: String) -> String:
	if device == "touch": return str(TOUCH.get(action, "Aktion"))
	if device == "pad":
		for event in InputMap.action_get_events(action):
			if event is InputEventJoypadButton: return game.display.pad_label((event as InputEventJoypadButton).button_index)
		return game.display.pad_label({"block": "LT", "cast": "RT"}.get(action, "?"))
	var keys := keys_of(action)
	return key_name(keys[0]) if not keys.is_empty() else "?"

## Prompts are written as "E / Y · …"; show the actual key or button instead.
func prompt(text: String) -> String:
	if text.begins_with("E / Y"): return glyph("interact") + text.substr(5)
	return text

# ---------------------------------------------------------------- input routing

## Handles rebinding capture and gamepad menu navigation; true when the event was consumed.
func input(event: InputEvent) -> bool:
	if not capturing.is_empty():
		if event is InputEventKey and event.pressed and not event.echo:
			var key := (event as InputEventKey).physical_keycode
			if key == KEY_ESCAPE: capturing = ""
			else:
				var action := capturing
				capturing = ""
				_assign(action, key)
			refresh_rows()
			return true
		if event is InputEventMouseButton or event is InputEventJoypadButton: return false
		return event is InputEventKey
	if game.menu_open and not game.shop_open and not game.world_map.visible and event is InputEventJoypadButton and event.pressed:
		var tabs: TabContainer = game.menu_tabs
		match (event as InputEventJoypadButton).button_index:
			JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER:
				var step := -1 if (event as InputEventJoypadButton).button_index == JOY_BUTTON_LEFT_SHOULDER else 1
				tabs.current_tab = wrapi(tabs.current_tab + step, 0, tabs.get_tab_count())
				focus_menu.call_deferred()
				return true
			JOY_BUTTON_B:
				game._toggle_menu()
				return true
	return false

## Focuses the first control of the open menu tab so the gamepad can navigate it.
func focus_menu() -> void:
	if not game.menu_open or game.menu_tabs == null: return
	var page: Control = game.menu_tabs.get_current_tab_control()
	var first := _first_focusable(page)
	if first != null: first.grab_focus()

static func _first_focusable(node: Node) -> Control:
	for child in node.get_children():
		if child is Control and (child as Control).visible and (child as Control).focus_mode == Control.FOCUS_ALL and not child is ScrollContainer: return child
		var deeper := _first_focusable(child)
		if deeper != null: return deeper
	return null

## Touch routing for the stick; true when the stick took the event.
func touch(event: InputEvent) -> bool:
	if stick == null: return false
	if event is InputEventScreenTouch:
		if event.pressed: return stick.begin(event.index, event.position)
		if event.index == stick.index:
			stick.release()
			return true
	elif event is InputEventScreenDrag and event.index == stick.index:
		stick.follow(event.position)
		return true
	return false

func movement() -> Vector2:
	return stick.value if stick != null else Vector2.ZERO

func sprinting() -> bool:
	return stick != null and stick.value.length() > .92

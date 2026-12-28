extends RefCounted
## Input comfort layer:
## - independent keyboard and gamepad bindings, including trigger axes and XInput layouts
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
	var options := {}

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(radius, radius) * 2.0
		size = custom_minimum_size

	func begin(finger: int, at: Vector2) -> bool:
		if index >= 0 or not is_visible_in_tree(): return false
		var on_ring := get_global_rect().grow(28).has_point(at)
		if not on_ring and (options.get("touch_fixed", false) or not zone.has_point(at)): return false
		index = finger
		# Picked up away from its ring, the stick centres itself under the thumb.
		if not on_ring: position = at - size * scale * .5
		follow(at)
		return true

	func follow(at: Vector2) -> void:
		var rect := get_global_rect()
		var raw := (at - rect.get_center()) / (rect.size.x * .5)
		value = raw.limit_length(1.0)
		if value.length() < float(options.get("touch_deadzone", .12)): value = Vector2.ZERO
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
		if options.get("touch_run", true) and value.length() > .92: draw_arc(center, radius + 5, 0, TAU, 64, Color(Holo.GOLD, .85), 2.0)

var game: Node3D
var device := "kbm"
var capturing := ""
# Serialize stable button IDs. LT and RT represent the two positive trigger axes.
const PAD_DEFAULT := {
	"jump": JOY_BUTTON_A, "interact": JOY_BUTTON_Y, "attack": JOY_BUTTON_X, "dodge": JOY_BUTTON_B,
	"sprint": JOY_BUTTON_LEFT_STICK, "photo": JOY_BUTTON_BACK, "dash": JOY_BUTTON_RIGHT_SHOULDER,
	"shield": JOY_BUTTON_LEFT_SHOULDER, "lock": JOY_BUTTON_RIGHT_STICK, "heal": JOY_BUTTON_DPAD_DOWN,
	"weapon": JOY_BUTTON_DPAD_UP, "skill3": JOY_BUTTON_DPAD_LEFT, "skill4": JOY_BUTTON_DPAD_RIGHT,
	"overdrive": JOY_BUTTON_TOUCHPAD, "class_skill": JOY_BUTTON_MISC1, "block": "LT", "cast": "RT"}
const GROUPS := [
	["forward","back","left","right","jump","sprint","interact","map","photo","identity"],
	["attack","dodge","block","heal","lock","weapon","cast","class_skill","dash","shield","skill3","skill4"],
	["dragon","grapple","vehicle","aircraft","descend","eye","overdrive","ult1","ult2","ult3","ult4"]]
var rows := {}
var pad_mode := false
var last_pad := -1
var triggers_down := {}

## Axis motion repeats while held. Only send a single press to event-driven
## actions such as the map. Continuous actions still use InputMap strength.
func trigger_edge(event: InputEventJoypadMotion) -> bool:
	if event.axis not in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]: return true
	var id := Vector2i(event.device, event.axis)
	if event.axis_value < .25: triggers_down.erase(id)
	if event.axis_value < .55 or triggers_down.has(id): return false
	triggers_down[id] = true
	return true

var group := -1
var binding_help: Label
var bindings_reset: Button
var device_buttons: Array[Button] = []
var filter_buttons: Array[Button] = []
var bindings := {}

func active_pad() -> int:
	var pads := Input.get_connected_joypads()
	return last_pad if pads.has(last_pad) else (-1 if pads.is_empty() else pads[0])

func right_stick() -> Vector2:
	var id := active_pad()
	if id < 0: return Vector2.ZERO
	return Vector2(Input.get_joy_axis(id, JOY_AXIS_RIGHT_X), Input.get_joy_axis(id, JOY_AXIS_RIGHT_Y))

func _pad_label(code: Variant) -> String:
	if code == null: return "— frei —"
	var label: String = game.display.pad_label(code)
	return str(PAD.get(code, "?")) if label == "?" else label

func pad_preset(index: int) -> void:
	# Common XInput devices have neither a touchpad nor a separate Share
	# button. Allocate their own 13 digital inputs plus both triggers.
	var layout := PAD_DEFAULT.duplicate()
	if index > 0:
		for key in ["photo", "skill4", "class_skill", "overdrive"]: layout.erase(key)
		if index == 1:
			layout.overdrive = JOY_BUTTON_BACK
			layout.class_skill = JOY_BUTTON_DPAD_RIGHT
		else:
			layout.erase("skill3")
			layout.map = JOY_BUTTON_BACK
			layout.dragon = JOY_BUTTON_DPAD_LEFT
			layout.grapple = JOY_BUTTON_DPAD_RIGHT
	_install_pad(layout)
	game.settings.pad_bindings = bindings.duplicate() if index > 0 else {}
	game._save_progress()
	refresh_rows()

func _install_pad(source: Dictionary) -> void:
	bindings.clear()
	for action in NAMES.keys() + ["overdrive"]:
		if action in ["forward", "back", "left", "right"]: continue
		for event in InputMap.action_get_events(action):
			if event is InputEventJoypadButton or event is InputEventJoypadMotion:
				InputMap.action_erase_event(action, event)
		var code: Variant = source.get(action)
		if code is float and code == int(code): code = int(code)
		if bindings.values().has(code): continue
		if code is int and PAD.has(code) and code != JOY_BUTTON_START:
			var button := InputEventJoypadButton.new()
			button.device = -1
			button.button_index = code
			InputMap.action_add_event(action, button)
		elif code in ["LT", "RT"]:
			var trigger := InputEventJoypadMotion.new()
			trigger.device = -1
			trigger.axis = JOY_AXIS_TRIGGER_LEFT if code == "LT" else JOY_AXIS_TRIGGER_RIGHT
			trigger.axis_value = 1.0
			InputMap.action_add_event(action, trigger)
		else: continue
		bindings[action] = code

func assign_pad(action: String, code: Variant) -> void:
	var layout := bindings.duplicate()
	var other: Variant = layout.find_key(code)
	if other != null:
		if layout.has(action): layout[other] = layout[action]
		else: layout.erase(other)
	layout[action] = code
	_install_pad(layout)
	game.settings.pad_bindings = bindings.duplicate()
	game._save_progress()
	refresh_rows()
	if other != null and other != action:
		binding_help.text = "%s · %s    /    %s · %s" % [_name(action), _pad_label(code), _name(other), _pad_label(bindings.get(other))]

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
	for action in NAMES:
		var keys: Array = DEFAULT_KEYS[action]
		if saved is Dictionary and saved.get(action) is Array:
			keys = []
			for key in saved[action]:
				if (key is float or key is int) and key > 0 and key != KEY_ESCAPE and key != KEY_F11: keys.append(int(key))
		set_keys(action, keys)
	var pad: Dictionary = game.settings.pad_bindings
	_install_pad(PAD_DEFAULT if pad.is_empty() else pad)
	if bindings.is_empty(): _install_pad(PAD_DEFAULT)

func reset() -> void:
	capturing = ""
	if pad_mode:
		game.settings.pad_bindings = {}
		_install_pad(PAD_DEFAULT)
	else:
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

func _name(action: String) -> String:
	if action == "overdrive": return "Auge / Overdrive-Rad"
	if action == "attack" and pad_mode: return "Angriff · halten zum Aufladen"
	return str(NAMES[action])

func build_rows(parent: VBoxContainer) -> void:
	device_buttons = game.settings_panel.switches(parent, ["Tastatur", "Gamepad"], select_bindings)
	filter_buttons = game.settings_panel.switches(parent, ["Reise", "Kampf", "Spezial"], filter_rows)
	binding_help = game._label("", parent, 14)
	binding_help.add_theme_color_override("font_color", Holo.GOLD)
	for list in GROUPS:
		for action in list:
			var row := HBoxContainer.new()
			parent.add_child(row)
			var caption: Label = game._label(_name(action), row, 14)
			caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var button: Button = game._button("", row, _begin_capture.bind(action))
			button.custom_minimum_size = Vector2(158, 48)
			button.add_theme_font_size_override("font_size", 14)
			rows[action] = button
	bindings_reset = game._button("", parent, reset)
	select_bindings(0)

func select_bindings(index: int) -> void:
	capturing = ""
	pad_mode = index == 1
	game.settings_panel.mark(device_buttons, index)
	filter_rows(0 if group < 0 else group)

func filter_rows(index: int) -> void:
	capturing = ""
	group = index
	game.settings_panel.mark(filter_buttons, index)
	for action in rows:
		var row: Control = rows[action].get_parent()
		row.visible = action in GROUPS[index] and (action not in ["forward","back","left","right"] if pad_mode else action != "overdrive")
		(row.get_child(0) as Label).text = _name(action)
	refresh_rows()

func refresh_rows() -> void:
	if binding_help == null: return
	game.settings_panel.queue_redraw()
	var name := "Gamepad" if pad_mode else "Tastatur"
	bindings_reset.text = "%s zurücksetzen" % name
	binding_help.text = "Taste wählen und drücken · Esc bricht ab"
	if pad_mode: binding_help.text = "Belegte Tasten tauschen die Aktion · Start bricht ab"
	for action in rows:
		var names: PackedStringArray = []
		if pad_mode: names.append(_pad_label(bindings.get(action)))
		elif action != "overdrive":
			for key in keys_of(action): names.append(key_name(key))
		(rows[action] as Button).text = "Drücken …" if action == capturing else (" / ".join(names) if not names.is_empty() else "— frei —")

func _begin_capture(action: String) -> void:
	capturing = "" if action == capturing else action
	refresh_rows()

func cancel_capture() -> void:
	if capturing.is_empty(): return
	capturing = ""
	refresh_rows()

# ---------------------------------------------------------------- devices and prompts

## Tracks the device in use; emulated mouse events from touch screens do not count as a mouse.
func observe(event: InputEvent) -> void:
	var before := device
	if event is InputEventKey or ((event is InputEventMouseButton or event is InputEventMouseMotion) and event.device != InputEvent.DEVICE_ID_EMULATION):
		device = "kbm"
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > .5):
		last_pad = event.device
		device = "pad"
	elif event is InputEventScreenTouch:
		device = "touch"
	if device != before and game.menu_open and device == "pad" and capturing.is_empty():
		focus_menu.call_deferred()

## The button for `action` on the current device.
func glyph(action: String) -> String:
	if device == "touch": return str(TOUCH.get(action, "Aktion"))
	if device == "pad": return _pad_label(bindings.get(action))
	var keys := keys_of(action)
	return key_name(keys[0]) if not keys.is_empty() else "?"

func shortcut(action: String) -> String:
	if device == "pad":
		var label := glyph(action)
		return label.trim_prefix("Steuerkreuz ").left(4) if bindings.has(action) else "–"
	if device == "touch": return {"cast":"Q","dash":"1","shield":"2","skill3":"3","skill4":"4","class_skill":"G"}.get(action,"")
	return glyph(action).left(4)

## Prompts are written as "E / Y · …"; show the actual key or button instead.
func prompt(text: String) -> String:
	if text.begins_with("E / Y"): return glyph("interact") + text.substr(5)
	return text

# ---------------------------------------------------------------- input routing

## Handles rebinding capture and gamepad menu navigation; true when the event was consumed.
func input(event: InputEvent) -> bool:
	if not capturing.is_empty():
		var action := capturing
		if event is InputEventKey:
			if event.pressed and not event.echo:
				var key := (event as InputEventKey).physical_keycode
				if key == KEY_ESCAPE: cancel_capture()
				elif not pad_mode and key != KEY_NONE and key != KEY_F11:
					capturing = ""
					_assign(action, key)
			return true
		if event is InputEventJoypadButton:
			if event.pressed:
				if event.button_index == JOY_BUTTON_START: cancel_capture()
				elif pad_mode and PAD.has(event.button_index):
					capturing = ""
					assign_pad(action, event.button_index)
				elif not pad_mode: cancel_capture()
			return true
		if event is InputEventJoypadMotion:
			if pad_mode and event.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT] and event.axis_value >= .65:
				capturing = ""
				assign_pad(action, "LT" if event.axis == JOY_AXIS_TRIGGER_LEFT else "RT")
			return true
	if game.menu.visible and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_PAGEUP, KEY_PAGEDOWN]:
		var step := 1 if event.keycode == KEY_PAGEDOWN else -1
		game.menu_tabs.current_tab = wrapi(game.menu_tabs.current_tab + step, 0, game.menu_tabs.get_tab_count())
		focus_menu.call_deferred()
		return true
	if game.menu.visible and event is InputEventJoypadButton and event.pressed:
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
		if child is Control and not child.visible: continue
		if child is BaseButton and child.disabled: continue
		if child is Control and child.focus_mode == Control.FOCUS_ALL and not child is ScrollContainer: return child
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
	return game.settings.touch_run and stick != null and stick.value.length() > .92

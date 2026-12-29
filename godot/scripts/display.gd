extends RefCounted
## Display and controller settings.
## - Window mode: window, borderless fullscreen or exclusive fullscreen on PC (F11 / Alt+Enter
##   toggles); on Android immersive fullscreen with or without the system bars.
## - Graphics profiles from battery saving on Android to Ultra on PC: detail level (game.quality),
##   3D render resolution, frame-rate limit and anti-aliasing; any change by hand makes it "Custom".
## - Finer graphics variables on top of the detail level: view distance (terrain horizon and far
##   plane), vegetation density, shadows (off, near, far) and the field of view. "Auto" follows the
##   detail level; a profile sets them back to Auto.
##   On the first start the profile follows the device (CPU cores and memory).
## - Controller: stick dead zone, vibration (the phone vibrates on touch) and button labels in
##   Xbox, PlayStation or Nintendo style, chosen automatically from the controller's name.
## - Immersion: the picture fills any screen shape (stretch aspect "expand", edge to edge under the
##   notch on Android) while the interface keeps out of cutouts and rounded corners (safe area). In
##   the immersive HUD modes the instruments fade away while all is calm and return at once in a
##   fight, near enemies, on a button press, at low health or near something to interact with.

const PROFILES := [
	{"name": "Akku · Android", "quality": 0, "render_scale": .6, "fps_limit": 0, "msaa": 0},
	{"name": "Mobil · Android", "quality": 0, "render_scale": .8, "fps_limit": 2, "msaa": 0},
	{"name": "Ausgewogen · PC und Mobil", "quality": 1, "render_scale": .9, "fps_limit": 2, "msaa": 1},
	{"name": "Hoch · PC", "quality": 2, "render_scale": 1.0, "fps_limit": 2, "msaa": 1},
	{"name": "Ultra · PC", "quality": 2, "render_scale": 1.0, "fps_limit": 5, "msaa": 2},
]
const CUSTOM := 5
const FPS := [30, 45, 60, 90, 120, 0]
const FPS_NAMES := ["30", "45", "60", "90", "120", "Unbegrenzt"]
const MSAA_NAMES := ["Aus", "2×", "4×"]
const DETAIL_NAMES := ["Niedrig", "Mittel", "Hoch"]
## Index 0 of each list is Auto: the value the detail level brings.
const VIEW := [1500.0, 2600.0, 5000.0, 8000.0]
const VIEW_NAMES := ["Auto · nach Detailstufe", "1,5 km", "2,6 km", "5 km", "8 km"]
const FLORA := [.35, .65, 1.0, 1.3]
const FLORA_NAMES := ["Auto · nach Detailstufe", "Spärlich", "Licht", "Normal", "Dicht"]
const SHADOW_NAMES := ["Auto · nach Detailstufe", "Aus", "Nah", "Weit"]
const FOV_RANGE := Vector2(55.0, 80.0)
const PAD_STYLES := ["Automatisch", "Xbox", "PlayStation", "Nintendo"]
## Button names per label style; the Exo 2 font has no PlayStation symbols, so they are words.
const PAD_LABELS := {
	"Xbox": {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
		JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_START: "Start", JOY_BUTTON_BACK: "Back", "LT": "LT", "RT": "RT"},
	"PlayStation": {JOY_BUTTON_A: "Kreuz", JOY_BUTTON_B: "Kreis", JOY_BUTTON_X: "Quadrat", JOY_BUTTON_Y: "Dreieck", JOY_BUTTON_LEFT_SHOULDER: "L1",
		JOY_BUTTON_RIGHT_SHOULDER: "R1", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_START: "Options", JOY_BUTTON_BACK: "Share", "LT": "L2", "RT": "R2"},
	"Nintendo": {JOY_BUTTON_A: "B", JOY_BUTTON_B: "A", JOY_BUTTON_X: "Y", JOY_BUTTON_Y: "X", JOY_BUTTON_LEFT_SHOULDER: "L", JOY_BUTTON_RIGHT_SHOULDER: "R",
		JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_START: "+", JOY_BUTTON_BACK: "−", "LT": "ZL", "RT": "ZR"},
}
const STICK_ACTIONS := ["forward", "back", "left", "right", "ui_up", "ui_down", "ui_left", "ui_right"]
const HUD_MODES := ["Immer sichtbar", "Immersiv · blendet in Ruhe aus", "Kino · nur im Kampf"]
## Seconds of calm before the interface fades, and how long a button press keeps it up.
const CALM := 4.0

var game: Node3D
## Interface visibility (1 shown, 0 faded) for the instruments and the touch pads.
var fade := 1.0
var pad_fade := 1.0
var busy_checked_at := -1.0
var busy_cached := true
## Tests set safe-area insets here (left, top, right, bottom) to lay out as on a notched phone.
var test_insets := Vector4.ZERO

func _init(owner: Node3D) -> void:
	game = owner

static func mobile() -> bool:
	return OS.has_feature("android") or OS.has_feature("ios")

static func window_names() -> Array:
	return ["Mit Systemleisten", "Vollbild (immersiv)"] if mobile() else ["Fenster", "Vollbild (randlos)", "Exklusives Vollbild"]

## Default settings this module owns.
static func defaults() -> Dictionary:
	return {"profile": -1, "window_mode": 1 if mobile() else 0, "render_scale": 1.0, "fps_limit": 0 if mobile() else 2, "vsync": true, "msaa": 0 if mobile() else 1,
		"show_fps": false, "pad_deadzone": .2, "vibration": true, "vibration_strength": .7, "pad_style": 0, "hud_mode": 1,
		"view_distance": 0, "flora_density": 0, "shadows": 0, "fov": 62.0}

## Reads saved values, clamped.
static func load_into(settings: Dictionary, saved: Dictionary) -> void:
	settings.profile = clampi(int(saved.get("profile", settings.profile)), -1, CUSTOM)
	settings.window_mode = clampi(int(saved.get("window_mode", settings.window_mode)), 0, window_names().size() - 1)
	settings.render_scale = clampf(float(saved.get("render_scale", settings.render_scale)), .5, 1.0)
	settings.fps_limit = clampi(int(saved.get("fps_limit", settings.fps_limit)), 0, FPS.size() - 1)
	settings.vsync = bool(saved.get("vsync", settings.vsync))
	settings.msaa = clampi(int(saved.get("msaa", settings.msaa)), 0, 2)
	settings.show_fps = bool(saved.get("show_fps", settings.show_fps))
	settings.pad_deadzone = clampf(float(saved.get("pad_deadzone", settings.pad_deadzone)), .05, .45)
	settings.vibration = bool(saved.get("vibration", settings.vibration))
	settings.vibration_strength = clampf(float(saved.get("vibration_strength", settings.vibration_strength)), .1, 1.0)
	settings.pad_style = clampi(int(saved.get("pad_style", settings.pad_style)), 0, PAD_STYLES.size() - 1)
	settings.hud_mode = clampi(int(saved.get("hud_mode", settings.hud_mode)), 0, HUD_MODES.size() - 1)
	settings.view_distance = clampi(int(saved.get("view_distance", settings.view_distance)), 0, VIEW_NAMES.size() - 1)
	settings.flora_density = clampi(int(saved.get("flora_density", settings.flora_density)), 0, FLORA_NAMES.size() - 1)
	settings.shadows = clampi(int(saved.get("shadows", settings.shadows)), 0, SHADOW_NAMES.size() - 1)
	settings.fov = clampf(float(saved.get("fov", settings.fov)), FOV_RANGE.x, FOV_RANGE.y)

## Terrain horizon and far plane in metres: the setting, else what the detail level brings.
static func view_metres(settings: Dictionary, quality: int) -> float:
	var pick := int(settings.get("view_distance", 0))
	return float(VIEW[pick - 1]) if pick > 0 else [2600.0, 5000.0, 8000.0][clampi(quality, 0, 2)]

## Vegetation per square metre relative to the detail level's own density.
static func flora_factor(settings: Dictionary) -> float:
	var pick := int(settings.get("flora_density", 0))
	return float(FLORA[pick - 1]) if pick > 0 else 1.0

## Shadows: 0 off, 1 near (sharp, close by), 2 far.
static func shadow_level(settings: Dictionary, quality: int) -> int:
	var pick := int(settings.get("shadows", 0))
	return pick - 1 if pick > 0 else clampi(quality, 0, 2)

## The device's memory in GiB (0 when unknown).
static func memory_gib() -> float:
	var info: Dictionary = OS.get_memory_info()
	return float(info.get("physical", 0)) / 1073741824.0

## The profile this device should start with.
static func detect() -> int:
	var cores := OS.get_processor_count()
	var memory := memory_gib()
	if mobile():
		if cores >= 8 and memory >= 7.0: return 2
		if memory >= 4.5 or (memory <= 0.0 and cores >= 8): return 1
		return 0
	return 3 if cores >= 8 else 2

static func device_text() -> String:
	var memory := memory_gib()
	var gpu := RenderingServer.get_video_adapter_name()
	return "%s · %d Kerne%s%s" % ["Android" if OS.has_feature("android") else OS.get_name(), OS.get_processor_count(),
		(" · %.0f GB RAM" % memory) if memory > 0.0 else "", (" · " + gpu) if not gpu.is_empty() else ""]

## Writes a profile's values into the settings and the detail level.
func use_profile(index: int) -> void:
	if index < 0 or index >= PROFILES.size():
		game.settings.profile = CUSTOM
		return
	var profile: Dictionary = PROFILES[index]
	game.settings.profile = index
	game.quality = int(profile.quality)
	game.settings.render_scale = float(profile.render_scale)
	game.settings.fps_limit = int(profile.fps_limit)
	game.settings.msaa = int(profile.msaa)
	game.settings.view_distance = 0
	game.settings.flora_density = 0
	game.settings.shadows = 0

## Frame-rate limit, vsync, anti-aliasing and 3D resolution; called from game._apply_quality.
func apply_rendering() -> void:
	var settings: Dictionary = game.settings
	Engine.max_fps = int(FPS[int(settings.fps_limit)])
	var viewport: Viewport = game.get_viewport()
	viewport.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][int(settings.msaa)]
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = float(settings.render_scale)
	if not game.test_mode and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(settings.vsync) else DisplayServer.VSYNC_DISABLED)

func apply_window() -> void:
	if game.test_mode or DisplayServer.get_name() == "headless": return
	var mode := int(game.settings.window_mode)
	var target := DisplayServer.WINDOW_MODE_WINDOWED
	if mobile(): target = DisplayServer.WINDOW_MODE_FULLSCREEN if mode >= 1 else DisplayServer.WINDOW_MODE_WINDOWED
	else: target = [DisplayServer.WINDOW_MODE_WINDOWED, DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN][clampi(mode, 0, 2)]
	if DisplayServer.window_get_mode() != target: DisplayServer.window_set_mode(target)

## F11 / Alt+Enter: window ⇄ fullscreen.
func toggle_fullscreen() -> void:
	game.settings.window_mode = 0 if int(game.settings.window_mode) > 0 else 1
	apply_window()
	game._save_progress()
	game.notice = "Vollbild" if int(game.settings.window_mode) > 0 else "Fenstermodus"

## Stick dead zone for movement and menu navigation.
func apply_deadzone() -> void:
	for action in STICK_ACTIONS:
		if InputMap.has_action(action): InputMap.action_set_deadzone(action, float(game.settings.pad_deadzone))

## Label style in use: the saved choice, or guessed from the first controller's name.
func pad_style() -> String:
	var chosen := int(game.settings.pad_style)
	if chosen > 0: return str(PAD_STYLES[chosen])
	var pads := Input.get_connected_joypads()
	if pads.is_empty(): return "Xbox"
	var name := Input.get_joy_name(game.controls.active_pad()).to_lower()
	for hint in ["playstation", "dualshock", "dualsense", "ps4", "ps5", "sony"]:
		if name.contains(hint): return "PlayStation"
	for hint in ["nintendo", "switch", "pro controller", "joy-con"]:
		if name.contains(hint): return "Nintendo"
	return "Xbox"

func pad_label(button: Variant) -> String:
	return str((PAD_LABELS[pad_style()] as Dictionary).get(button, "?"))

## Rewrites Xbox button names in a help text into the active label style.
func pad_text(text: String) -> String:
	var style := pad_style()
	if style == "Xbox": return text
	var names: Dictionary = PAD_LABELS.Xbox
	var labels: Dictionary = PAD_LABELS[style]
	var pattern := RegEx.new()
	pattern.compile("(?<![\\wÄÖÜäöüß])(A|B|X|Y|LB|RB|LT|RT|L3|R3|Start|Back)(?![\\wÄÖÜäöüß])")
	var out := ""
	var at := 0
	for found in pattern.search_all(text):
		out += text.substr(at, found.get_start() - at)
		var token := found.get_string()
		var replaced := token
		for key in names:
			if str(names[key]) == token:
				replaced = str(labels.get(key, token))
				break
		out += replaced
		at = found.get_end()
	return out + text.substr(at)

## Rumble on the controller, or a short vibration of the phone when playing by touch.
func rumble(weak: float, strong: float, seconds: float) -> void:
	if not bool(game.settings.vibration) or game.test_mode: return
	var strength := float(game.settings.vibration_strength)
	if game.controls.device == "pad":
		var pad: int = game.controls.active_pad()
		if pad >= 0: Input.start_joy_vibration(pad, clampf(weak * strength, 0, 1), clampf(strong * strength, 0, 1), seconds)
	elif game.controls.device == "touch" and OS.has_feature("android"):
		Input.vibrate_handheld(int(seconds * 1000.0), clampf(maxf(weak, strong) * strength, .1, 1.0))

# ---------------------------------------------------------------- immersion

## Cutout and rounded-corner insets (left, top, right, bottom) in interface units; zero off mobile.
func safe_insets() -> Vector4:
	if test_insets != Vector4.ZERO: return test_insets
	if not mobile() or DisplayServer.get_name() == "headless": return Vector4.ZERO
	var window := Vector2(DisplayServer.window_get_size())
	var safe := DisplayServer.get_display_safe_area()
	if window.x <= 0 or window.y <= 0 or safe.size.x <= 0 or safe.size.y <= 0: return Vector4.ZERO
	var k: Vector2 = game.get_viewport().get_visible_rect().size / window
	return Vector4(maxf(0, safe.position.x * k.x), maxf(0, safe.position.y * k.y),
		maxf(0, (window.x - safe.end.x) * k.x), maxf(0, (window.y - safe.end.y) * k.y))

## Whether the interface must be up: a fight, enemies close, a recent press, low health, the menu,
## something to interact with or a boss.
func busy() -> bool:
	if int(game.settings.hud_mode) == 0 or game.menu_open or game.shop_open or game.photo: return true
	var now: float = game.clock
	if now - float(game.immersion_wake) < CALM or now - float(game.combat.flinch_at) < CALM * 1.5: return true
	if game.combat.attacking() or game.combat.blocking or not game.combat.lock_target.is_empty(): return true
	if game.health < game._max_health(game._player_level()) * .5 or game.prompt_text.visible: return true
	if now - busy_checked_at < .25: return busy_cached
	busy_checked_at = now
	busy_cached = false
	var here: Vector3 = game.player.position
	for foe in game.patrols + game.enemies:
		if float(foe.health) > 0 and (foe.body as Node3D).position.distance_squared_to(here) < 324.0:
			busy_cached = true
			break
	return busy_cached

## Fades the instruments and touch pads toward their calm or busy visibility; run every frame.
func immersion(delta: float) -> void:
	var mode := int(game.settings.hud_mode)
	var up := busy()
	var target := 1.0 if up else 0.0
	var pad_target := 1.0 if up else (.15 if mode == 2 else .4)
	# Fade out over about a second, come back almost at once.
	fade = move_toward(fade, target, delta * (7.0 if target > fade else 1.1))
	pad_fade = move_toward(pad_fade, pad_target, delta * (7.0 if pad_target > pad_fade else 1.1))
	var calm := 1.0 - fade
	var looks := {game.hud: 0.0, game.minimap: 0.0, game.hotbar_view: 0.0, game.boss_bar: 0.0, game.hud_overdrive: .3 if mode == 1 else 0.0,
		game.compass: .4 if mode == 1 else 0.0, game.map_button: .45 if mode == 1 else 0.0, game.menu_button: .45 if mode == 1 else .25}
	for node: CanvasItem in looks:
		if is_instance_valid(node): node.modulate.a = lerpf(1.0, float(looks[node]), calm)
	var pads: float = float(game.settings.touch_opacity) * pad_fade
	for pad: CanvasItem in [game.action_pad, game.movement_pad, game.controls.stick]:
		if is_instance_valid(pad): pad.modulate.a = pads
	# Held touch buttons show pressed.
	if not game.action_pad.visible: return
	for action in game.touch_buttons:
		var down: bool = game._touch_held(action)
		var charge := 0.0
		if action == "attack" and down and game.combat.attack_held_since >= 0:
			charge = clampf((game.clock - game.combat.attack_held_since) / game.CombatRules.MAX_CHARGE, 0, 1)
		elif action == "switch" and down:
			charge = game.touch_play.layout_charge()
		game.touch_buttons[action].hold(down, charge)

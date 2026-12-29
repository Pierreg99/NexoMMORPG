extends RefCounted
## Each planet has one history shared by all three eras. Time travel changes
## the scene, never the player's inventory, campaign flags or harvested chests.
const PAST := 0
const PRESENT := 1
const FUTURE := 2
const ERAS := ["Vergangenheit", "Gegenwart", "Zukunft"]
const LIGHT := ["#ffba70", "#6ce9ff", "#c5a1ff"]
const REWARD_GOLD := 90
const REWARD_XP := 120
const REACH := 5.5
# Each intervention leaves something the next generation can use.
const TALES := {
	"selene": {
		"title": "Die letzte Übertragung", "years": [-86, 0, 144],
		"sites": ["Landekapsel", "Funkmast", "Mondarchiv"],
		"actions": ["Flugschreiber bergen", "Signal zum Mondarchiv senden", "Antwort der Pioniere abholen"],
		"end": "Die Namen der ersten Besatzung stehen wieder im Mondarchiv."},
	"xeno-prime": {
		"title": "Der schlafende Schwarm", "years": [-310, 0, 65],
		"sites": ["Sporennest", "Wurzelknoten", "Blütenkelch"],
		"actions": ["Die letzte Spore einsetzen", "Wurzeln mit dem Schwarm verbinden", "Leuchtpollen ernten"],
		"end": "Die Sporen leuchten. Der Schwarm findet wieder nach Hause."},
	"borealis": {
		"title": "Stimmen im Eis", "years": [-420, 0, 150],
		"sites": ["Bohrplatz", "Eisarchiv", "Nordantenne"],
		"actions": ["Eiskern versiegeln", "Aufzeichnung im Eis entschlüsseln", "Ruf der Expedition empfangen"],
		"end": "Runa kennt endlich den Rückweg der vermissten Expedition."},
	"ferrum": {
		"title": "Die kalte Esse", "years": [-59, 0, 280],
		"sites": ["Kühlventil", "Gussform", "Schlackentresor"],
		"actions": ["Wasser in den Kühlkanal leiten", "Den ersten Rohling gießen", "Die erkaltete Form öffnen"],
		"end": "Der Krater ist ruhig. Oruns Dorf hat den Ausbruch überstanden."},
	"thalassa": {
		"title": "Vor der großen Flut", "years": [-137, 0, 76],
		"sites": ["Muschelbank", "Linsenfassung", "Hafenfeuer"],
		"actions": ["Die Linse aus der Muschel lösen", "Linse ins Leuchtfeuer setzen", "Das erste Schiff heimführen"],
		"end": "Das Licht ist bis zum äußeren Riff sichtbar. Die Flotte kehrt zurück."},
	"vespera": {
		"title": "Neunzig Nächte", "years": [-720, 0, 90],
		"sites": ["Sonnenstein", "Meridian", "Sternenkammer"],
		"actions": ["Schattenzeiger einsetzen", "Die Sonnenuhr ausrichten", "Sternenkarte ablesen"],
		"end": "Die Karawanen haben jetzt einen Weg durch die lange Nacht."},
}

var game: Node3D
var era := PRESENT
var stages := {}
var beacon: Node3D
var caption: Label3D
var signal_light: StandardMaterial3D
var lens: ShaderMaterial

func _init(owner: Node3D) -> void:
	game = owner

func id() -> String:
	return str(game.worlds[game.selected_world].id)

func supports(index: int, target: int) -> bool:
	if index < 0 or index >= game.worlds.size() or target < PAST or target > FUTURE: return false
	return target == PRESENT or TALES.has(str(game.worlds[index].id))

func stage(planet: String) -> int:
	return int(stages.get(planet, 0))

func to_save() -> Dictionary:
	return {"world": id(), "era": era, "stages": stages.duplicate()}

# Godot decodes JSON numbers as floats. Array membership tests also compare
# the Variant type, so validate the range and integrality before conversion.
static func _valid_number(value: Variant, first: int, last: int) -> bool:
	return (value is int or value is float) and value >= first and value <= last and value == int(value)

func load_save(data: Variant) -> void:
	era = PRESENT
	stages.clear()
	if not data is Dictionary: return
	var saved: Variant = data.get("era")
	if data.get("world") == id() and _valid_number(saved, PAST, FUTURE) and supports(game.selected_world, int(saved)):
		era = int(saved)
	var entries: Variant = data.get("stages")
	if not entries is Dictionary: return
	for planet in TALES:
		var step: Variant = entries.get(planet)
		if _valid_number(step, 1, ERAS.size()): stages[planet] = int(step)

func date(planet: String, when: int) -> String:
	var year := int(TALES[planet].years[when])
	return "Heute" if year == 0 else ("vor %d Jahren" % -year if year < 0 else "in %d Jahren" % year)

func next_action(planet: String) -> String:
	var step := stage(planet)
	var tale: Dictionary = TALES[planet]
	if step >= ERAS.size(): return str(tale.end)
	return "%s · %s — %s" % [ERAS[step], tale.sites[step], tale.actions[step]]

func header() -> String:
	return ERAS[era] if TALES.has(id()) else ""

## Never modify the shared catalog. A failed jump, a return trip and a reload
## all derive the same lighting and weather from the planet's base data.
func environment(base: Dictionary) -> Dictionary:
	beacon = null
	caption = null
	signal_light = null
	lens = null
	if not TALES.has(str(base.id)) or era == PRESENT: return base
	var world := base.duplicate()
	var dawn := era == PAST
	var tint := Color(LIGHT[era])
	world.sky = [Color(base.sky[0]).lerp(Color("#362035" if dawn else "#080c26"), .63).to_html(false),
		Color(base.sky[1]).lerp(tint, .48).to_html(false)]
	world.sun = "#ffbc76" if dawn else "#b1d6ff"
	world.sunEnergy = float(base.sunEnergy) * (.93 if dawn else .65)
	world.fog = Color(base.fog).lerp(tint, .29).to_html(false)
	world.fogDensity = float(base.fogDensity) * (1.22 if dawn else .68)
	world.weather = base.weather.slice(0, 1) if dawn else ["motes", "sparkles"]
	world.ground_layer = base.ground_layer.duplicate()
	world.ground_layer[0] = Color(base.ground_layer[0]).lerp(tint, .34).to_html(false)
	world.ground_layer[1] = .72
	return world

func bind(site: Node3D, lamp: StandardMaterial3D) -> void:
	beacon = site
	signal_light = lamp
	caption = game._new_world_caption()
	caption.name = "Zeitanker"
	caption.position = Vector3.UP * 5.55
	caption.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	caption.font = game.Holo.body_font
	caption.font_size = 38
	caption.pixel_size = .011
	caption.outline_size = 9
	caption.visibility_range_end = 68
	beacon.add_child(caption)
	_update_beacon()

func _update_beacon() -> void:
	var planet := id()
	var complete := stage(planet) > era
	var tint := Color("#63f2a4") if complete else Color(LIGHT[era])
	caption.text = "%s · %s\n%s" % ["✓" if complete else "ZEITANKER", ERAS[era], TALES[planet].sites[era]]
	caption.modulate = tint.lightened(.3)
	signal_light.emission = tint
	signal_light.albedo_color = tint.darkened(.4)
	if lens != null:
		lens.set_shader_parameter("tint", tint)
		lens.set_shader_parameter("stage", float(stage(planet)))

func markers() -> Array:
	if not is_instance_valid(beacon): return []
	return [[beacon.global_position, caption.modulate, 6.0, "Zeitanker · " + str(TALES[id()].sites[era])]]

func can_guide() -> bool:
	return is_instance_valid(beacon) and not game.warp.active() and not game.dungeons.inside() \
		and not game.vehicles.driving() and not game.aircraft.flying() and not game.riding.riding()

## Campaign guidance stays in the gold row. This second bearing is useful
## until the context prompt takes over, or the traveler is back home.
func guidance() -> String:
	if not can_guide() or _near(): return ""
	var step := stage(id())
	if step == ERAS.size() and era == PRESENT: return ""
	var at := beacon.global_position
	var goal: String = str(TALES[id()].sites[era]) if step == era else "Sprung zur " + ERAS[step if step < ERAS.size() else PRESENT]
	return "%s Zeitanker · %s · %.0f m" % [game._bearing(at), goal, game.player.position.distance_to(at)]

func look_at_anchor() -> void:
	if not can_guide(): return
	var aim: Vector3 = beacon.global_position - game.player.position
	var distance := Vector2(aim.x, aim.z).length()
	if distance > .1:
		game.camera_rig.rotation.y = atan2(-aim.x, -aim.z)
		# Sight the dial above the 1.5 m camera pivot, even after a steep climb.
		game.camera_pitch.rotation.x = clampf(atan2(aim.y + .68, distance), -.95, .35)
		game.looked_at = game.clock
	game.notice = "Zeitanker · " + str(TALES[id()].sites[era])
	game.immersion_wake = game.clock
	if game.menu_open: game._toggle_menu()

func _near() -> bool:
	return is_instance_valid(beacon) and not game.warp.active() and game.player.position.distance_to(beacon.global_position) <= REACH

# Wait for the player to make room instead of losing a one-time reward on reload.
func _capacity_hint() -> String:
	var relic := str(game.worlds[game.selected_world].material)
	if int(game.inventory.get(relic, 0)) >= game.MAX_STACK:
		return "Stapel voll · Verkaufe 1× " + str(game.realm_items[relic].name)
	if game.gold > game.MAX_GOLD - REWARD_GOLD:
		return "Goldlimit · Gib vor der Abholung etwas Gold aus"
	return ""

func prompt() -> String:
	if not _near(): return ""
	var step := stage(id())
	if step == ERAS.size():
		return "Zeitlinie gesichert" if era == PRESENT else "E / Y · Zur Gegenwart"
	if step == FUTURE and era == FUTURE:
		var hint := _capacity_hint()
		if not hint.is_empty(): return hint
	return "E / Y · " + (str(TALES[id()].actions[era]) if step == era else "Sprung · " + ERAS[step])

func interact() -> bool:
	if not _near(): return false
	var planet := id()
	var step := stage(planet)
	if step != era:
		# A second interaction follows the thread. After collecting the reward
		# the same gate always offers a way back to the present.
		var target := step if step < ERAS.size() else PRESENT
		if target != era: game.warp.start(game.selected_world, target)
		else: game.notice = TALES[planet].end
		return true
	if era == FUTURE:
		var hint := _capacity_hint()
		if not hint.is_empty():
			game.notice = hint
			return true
	stages[planet] = step + 1
	_update_beacon()
	if era == FUTURE:
		var relic := str(game.worlds[game.selected_world].material)
		game.inventory[relic] = int(game.inventory.get(relic, 0)) + 1
		game.gold += REWARD_GOLD
		game._grant_xp(REWARD_XP)
		game.notice = "Zeitlinie gesichert · %s · +%d Gold" % [str(game.realm_items[relic].name), REWARD_GOLD]
	else:
		game.notice = "Zeitanker aktiv · Weiter zur %s" % ERAS[step + 1]
	game.journal_signature = ""
	game._save_progress()
	game._refresh_ui()
	return true

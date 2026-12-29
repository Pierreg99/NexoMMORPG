extends RefCounted
## Two crossfading outdoor beds, a positional campfire and bounded one-shots.
const CLIPS := {
	"forest": preload("res://audio/forest.ogg"), "insects": preload("res://audio/insects.ogg"),
	"wind": preload("res://audio/wind.ogg"), "surf": preload("res://audio/surf.ogg"),
	"void": preload("res://audio/void.ogg"), "magma": preload("res://audio/magma.ogg"),
	"embers": preload("res://audio/embers.ogg"), "step": preload("res://audio/step.ogg"),
	"step2": preload("res://audio/step2.ogg"), "frost": preload("res://audio/frost.ogg"),
	"gravel": preload("res://audio/gravel.ogg"), "slash": preload("res://audio/slash.ogg"),
	"spell": preload("res://audio/spell.ogg"), "glass": preload("res://audio/glass.ogg")
}
## One positional voice, shared across species. Range, gain and pitch
## compensate for the different scale and brightness of the recordings.
const CALLS := {
	"fauna-stag": [preload("res://audio/wild-stag.ogg"), 23.0, .79, .93],
	"fauna-fox": [preload("res://audio/wild-fox.ogg"), 18.0, .54, .87],
	"fauna-frog": [preload("res://audio/wild-frog.ogg"), 14.0, .45, .90],
	"fauna-bird": [preload("res://audio/wild-falcon.ogg"), 32.0, .32, .94],
}
var wildlife_voice: AudioStreamPlayer3D
var wildlife_delay := .0
var wildlife_gain := .0
var game: Node3D
var ambience := .55
var effects := .65
var beds: Array[AudioStreamPlayer] = []
var voices: Array[AudioStreamPlayer] = []
var fire: AudioStreamPlayer3D
var current := ""
var active := 0
var slot := 0
var stride := 0.0
var foot := 0
var last := Vector3.ZERO

func _init(owner: Node3D) -> void:
	game = owner
	wildlife_voice = AudioStreamPlayer3D.new()
	wildlife_voice.unit_size = 6.0
	game.add_child(wildlife_voice)
	if DisplayServer.get_name() == "headless": return
	for i in 7:
		var player := AudioStreamPlayer.new()
		game.add_child(player)
		if i < 2: beds.append(player)
		else: voices.append(player)
	fire = AudioStreamPlayer3D.new()
	fire.stream = CLIPS.embers
	fire.max_distance = 21
	fire.unit_size = 5
	game.add_child(fire)

func bind() -> void:
	last = game.player.position
	stride = 0
	wildlife_voice.stop()
	wildlife_delay = 0.0
	if fire == null: return
	fire.position = game.solar.hearth()
	for voice in voices: voice.stop()

func bed() -> String:
	var world: Dictionary = game.worlds[game.selected_world]
	if game.dungeons.inside(): return "void"
	match str(world.id):
		"tideglass", "thalassa": return "surf"
		"borealis", "frostspire", "sunscar", "vespera", "himmel": return "wind"
		"emberforge", "ferrum", "hoelle", "daemonenwelt", "devil-haze-sky": return "magma"
		"auralis", "verdant", "umbral", "ueberwelt", "fantasia", "xeno-prime":
			return "insects" if game.solar.is_night() else "forest"
	return "void"

func cue(clip: String, gain := .48, pitch := 1.0) -> void:
	if voices.is_empty() or effects <= 0.0: return
	var player := voices[slot]
	slot = (slot + 1) % voices.size()
	player.stream = CLIPS[clip]
	player.volume_db = linear_to_db(effects * gain)
	player.pitch_scale = pitch
	player.play()

func _wildlife_muted() -> bool:
	return ambience <= 0.0 or game.menu_open or game.photo or game.warp.active() or game.dungeons.inside()

func animal_call(id: String, at: Vector3) -> bool:
	if wildlife_delay > 0.0 or _wildlife_muted() or not CALLS.has(id): return false
	var call: Array = CALLS[id]
	if at.distance_to(game.player.position) >= float(call[1]): return false
	wildlife_voice.position = at
	wildlife_voice.stream = call[0]
	wildlife_voice.max_distance = call[1]
	wildlife_gain = call[2]
	wildlife_voice.volume_db = linear_to_db(ambience * wildlife_gain)
	wildlife_voice.pitch_scale = float(call[3]) + .04 * sin(game.clock)
	wildlife_voice.play()
	wildlife_delay = 5.0
	return true

func update(delta: float) -> void:
	wildlife_delay = maxf(.0, wildlife_delay - delta)
	if wildlife_voice.playing:
		if _wildlife_muted(): wildlife_voice.stop()
		else: wildlife_voice.volume_db = linear_to_db(ambience * wildlife_gain)
	if fire == null: return
	var choice := bed()
	if current != choice:
		current = choice
		active = 1 - active
		beds[active].stream = CLIPS[choice]
		beds[active].volume_db = -80
	var volume := ambience * (.43 if game.menu_open else 1.0)
	for i in 2:
		var player := beds[i]
		var target := volume * .37 if active == i else 0.0
		var level := move_toward(db_to_linear(player.volume_db), target, delta * .17)
		player.volume_db = linear_to_db(maxf(.0001, level))
		if target > 0 and not player.playing: player.play()
		if target == 0 and level < .0002 and player.playing: player.stop()
	var here: Vector3 = game.player.position
	var distance := last.distance_to(here)
	last = here
	var near := here.distance_squared_to(fire.position) < 400 and volume > 0.0
	fire.volume_db = linear_to_db(maxf(.0001, volume * .72))
	if near and not fire.playing: fire.play()
	elif not near and fire.playing: fire.stop()
	if game.menu_open or game.photo or game.warp.active() or game.vehicles.driving() or game.aircraft.flying() or game.riding.riding(): return
	if not game.player.is_on_floor() or distance > 2.0: return
	stride += distance
	if stride < 1.68: return
	stride -= 1.68
	foot = (foot + 1) % 4
	var sound := "step" if foot % 2 == 0 else "step2"
	if current == "wind": sound = "frost"
	elif current in ["magma", "void", "surf"]: sound = "gravel"
	cue(sound, .25, [.94, 1.02, 1.0, 1.08][foot])

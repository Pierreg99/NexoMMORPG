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

func update(delta: float) -> void:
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

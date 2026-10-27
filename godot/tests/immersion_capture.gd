extends SceneTree
## Actual X11/OpenGL frames in a 20:9 phone window: the former letterboxed picture, the full-screen
## picture with the touch HUD, the same view after the immersive HUD has faded, and a weapon swing.
## godot --path godot --resolution 1920x864 --script res://tests/immersion_capture.gd -- --immersion-dir=<dir>

var output := ""
var game: Node3D

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/immersion")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--immersion-dir="): output = arg.trim_prefix("--immersion-dir=")
	_run.call_deferred()

func _shot(name: String) -> void:
	for frame in range(6): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.save_png(output.path_join(name + ".png"))
	print("frame ", name, " ", image.get_size())

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	game._switch_world(0)
	for frame in range(20): await physics_frame
	game.quality = 2
	game._apply_quality()
	game.set_physics_process(false)
	game._reveal_touch()
	game.inventory["item-infernoaxe"] = 1
	game.equipped = "item-infernoaxe"
	game._apply_equipment()
	game.player.position = Vector3(game.CAMP.x + 30, game._ground(game.CAMP.x + 30, game.CAMP.y + 18), game.CAMP.y + 18)
	game.visual.rotation.y = 2.4
	game.camera_rig.position = game.player.position + Vector3(0, 1.4, 0)
	game.camera_rig.rotation = Vector3(0, 2.4 + PI, 0)
	game.camera_pitch.rotation.x = -.12
	game.camera_arm.spring_length = 4.6
	game.terrain_stream.complete(game.camera_rig.position, game.player.position)
	# Before: the 16:10 picture kept its shape with bars on a 20:9 phone.
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	game._layout_ui()
	game.immersion_wake = game.clock
	game.display.immersion(1.0)
	await _shot("01-before-bars")
	# After: the picture fills the screen; touch HUD up.
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	await process_frame
	game._layout_ui()
	game.display.immersion(1.0)
	await _shot("02-fullscreen-hud")
	# Calm: the instruments fade, the pads dim.
	var stash: Array = game.patrols
	var guards: Array = game.enemies
	game.patrols = []
	game.enemies = []
	game.immersion_wake = -100.0
	game.combat.flinch_at = -100.0
	game.prompt_text.visible = false
	game.display.busy_checked_at = -1.0
	for step in range(6): game.display.immersion(.5)
	await _shot("03-immersive-calm")
	game.patrols = stash
	game.enemies = guards
	# A phone with a cutout on the left: the interface moves into the safe area.
	game.display.test_insets = Vector4(64, 0, 24, 0)
	game.immersion_wake = game.clock
	game.display.busy_checked_at = -1.0
	game._layout_ui()
	game.display.immersion(1.0)
	await _shot("04-notch-safe-area")
	print("PASS immersion capture -> ", output)
	quit(0)

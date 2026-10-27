extends SceneTree
## Actual X11/OpenGL frames of the settings menu: the graphics page with profiles, display mode,
## 3D resolution, frame-rate limit and anti-aliasing, and the controller section with gamepad
## focus, in a phone-sized landscape window.
## godot --path godot --resolution 1280x720 --script res://tests/menu_capture.gd -- --menu-dir=<dir>

var output := ""
var game: Node3D
var rows: Array = []

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/menu")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--menu-dir="): output = arg.trim_prefix("--menu-dir=")
	_run.call_deferred()

func _shot(name: String) -> void:
	for frame in range(6): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	if not image.is_empty():
		image.save_png(output.path_join(name + ".png"))
		rows.append(name)
		print("frame ", name)

func _page(title: String) -> int:
	for index in range(game.menu_tabs.get_tab_count()):
		if game.menu_tabs.get_tab_title(index) == title: return index
	return 0

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	await process_frame
	for frame in range(4): await physics_frame
	game.set_physics_process(false)
	game._toggle_menu()
	game.menu_tabs.current_tab = _page("Grafik")
	game._select_profile(2)
	game.controls.device = "pad"
	await process_frame
	(game.settings_widgets["render_scale"] as HSlider).grab_focus()
	game._refresh_ui()
	await _shot("01-graphics")
	# Controller section, focus on the button-label choice, PlayStation labels.
	game.menu_tabs.current_tab = _page("Steuerung")
	await process_frame
	game.settings.pad_style = 2
	(game.settings_widgets["pad_style"] as OptionButton).select(2)
	(game.settings_widgets["pad_style"] as OptionButton).item_selected.emit(2)
	(game.settings_widgets["pad_style"] as OptionButton).grab_focus()
	game._refresh_ui()
	await _shot("02-controller")
	print("PASS menu capture: %d frames -> %s" % [rows.size(), output])
	quit(0)

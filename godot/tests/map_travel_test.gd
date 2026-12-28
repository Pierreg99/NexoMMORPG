extends SceneTree
## Open the live map on Selene with every local waystone discovered. Exercise
## focus scrolling, viewport changes and the close button without a game save.
const WorldMap = preload("res://scripts/world_map.gd")
var failed := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(passed: bool, message: String) -> void:
	if not passed:
		push_error(message)
		failed += 1

func _check_layout(map: WorldMap, viewport: Vector2) -> void:
	map.size = viewport
	await process_frame
	await process_frame
	var frame := Rect2(Vector2.ZERO, viewport)
	var scroll := map.travel_scroll.get_rect()
	_check(frame.encloses(scroll) and frame.encloses(map.close_button.get_rect()), "Travel list and exit fit")
	_check(scroll.end.y < map.close_button.position.y, "Exit stays below scrolling destinations")
	_check(map.hits.size() == 24, "All five layers and all 24 destinations")
	for hit in map.hits:
		_check(frame.encloses(hit[0]) and not scroll.intersects(hit[0]), "Reachable territory " + str(hit[1]))
	var labels := map._marker_labels(WorldMap.Holo.body_font, map._map_rect())
	_check(labels.any(func(row: Array) -> bool: return row[1].begins_with("Zeitanker")), "Time anchor label visible")
	for i in range(labels.size()):
		_check(map._map_rect().encloses(labels[i][0]), "Label stays inside relief")
		for j in range(i):
			_check(not labels[i][0].intersects(labels[j][0]), "No overlapping labels")
	_check(map.travel_scroll.get_v_scroll_bar().visible, "Overflow scrolls")

func _run() -> void:
	var game := load("res://main.tscn").instantiate() as Node3D
	game.test_mode = true
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.display.use_profile(0)
	_check(game._switch_world(game.world_links._index_of("selene")), "Selene")
	game.open_world.state().lore = 63
	game.controls.device = "pad"
	game._toggle_map()
	var map: WorldMap = game.world_map
	map.set_anchors_preset(Control.PRESET_TOP_LEFT)
	await _check_layout(map, Vector2(960, 600))
	await _check_layout(map, Vector2(1778, 800))
	await _check_layout(map, Vector2(1280, 800))
	_check(not map.inset, "Orbital layers fit alongside the relief at native resolution")
	var rows: Array = game._travel_rows()
	_check(rows.size() >= 12 and map.travel.get_child_count() == rows.size(), "All gates and waystones listed")
	for i in range(rows.size()):
		var button := map.travel.get_child(i) as Button
		_check(button.has_focus() and button.text == rows[i][0], "Controller row %d" % i)
		_check(map.travel_scroll.get_global_rect().encloses(button.get_global_rect()), "Visible row %d" % i)
		for pressed in [true, false]:
			var down := InputEventJoypadButton.new()
			down.button_index = JOY_BUTTON_DPAD_DOWN
			down.pressed = pressed
			root.push_input(down)
		await process_frame
	_check(map.close_button.has_focus(), "D-pad reaches exit after the final row")
	map.close_button.pressed.emit()
	_check(not game.menu_open and not map.visible, "Close without traveling")
	game._toggle_map()
	await process_frame
	await process_frame
	_check(map.travel_scroll.scroll_vertical == 0 and map.first_travel_button().has_focus(), "Reset on reopen")
	game.queue_free()
	await process_frame
	print("Map travel: %d rows, %d failures" % [rows.size(), failed])
	quit(1 if failed else 0)

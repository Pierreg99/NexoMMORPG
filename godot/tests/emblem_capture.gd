extends SceneTree
## The identity sheet: every territory's emblem (connections.json "territories") with its name, epithet,
## motto and colours, drawn by territory_emblem.gd, as an actual X11/OpenGL frame.
## godot --path godot --script res://tests/emblem_capture.gd -- --emblem-dir=<dir>

const Emblem = preload("res://scripts/territory_emblem.gd")
const Holo = preload("res://scripts/holo_theme.gd")

var output := ""

class Sheet extends Control:
	var rows: Array = []
	var claimed := {}
	func _draw() -> void:
		var font: Font = Holo.body_font if Holo.body_font != null else ThemeDB.fallback_font
		var title: Font = Holo.title_font if Holo.title_font != null else font
		draw_rect(Rect2(Vector2.ZERO, size), Color("#060b12"))
		draw_string(title, Vector2(40, 52), "NEXO · TERRITORIEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE)
		draw_string(font, Vector2(42, 78), "Visuelle Identität der 20 Territorien · Schild, Zeichen, Farben, Leitspruch", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#9fb4c8"))
		var cell := Vector2(size.x / 5.0, (size.y - 112) / 4.0)
		for k in range(rows.size()):
			var row: Array = rows[k]
			var origin := Vector2((k % 5) * cell.x, 100 + (k / 5) * cell.y)
			var spec: Dictionary = row[1]
			var colors: Array = spec.colors
			Emblem.draw(self, origin + Vector2(cell.x * .5, cell.y * .36), cell.y * .5, spec, claimed.has(row[0]), false, .6)
			draw_string(title, origin + Vector2(0, cell.y * .72), str(row[2]).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, cell.x, 15, Color.WHITE)
			draw_string(font, origin + Vector2(0, cell.y * .72 + 18), str(spec.epithet), HORIZONTAL_ALIGNMENT_CENTER, cell.x, 12, Color(str(colors[1])))
			draw_string(font, origin + Vector2(0, cell.y * .72 + 35), "„%s“" % spec.motto, HORIZONTAL_ALIGNMENT_CENTER, cell.x, 11, Color("#9fb4c8"))
			for i in range(3):
				draw_rect(Rect2(origin + Vector2(cell.x * .5 - 33 + i * 23, cell.y * .72 + 44), Vector2(19, 9)), Color(str(colors[i])))

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/emblems")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--emblem-dir="): output = arg.trim_prefix("--emblem-dir=")
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	Holo.build()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://Data/connections.json"))
	var names := {}
	for file in ["res://Data/worlds.json", "res://Data/realms.json"]:
		var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
		for world in catalog.get("worlds", []) + catalog.get("realms", []): names[str(world.id)] = str(world.name)
	var sheet := Sheet.new()
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for id in data.territories: sheet.rows.append([id, data.territories[id], names.get(id, id)])
	sheet.claimed = {"auralis": true, "frostspire": true, "verdant": true}
	root.add_child(sheet)
	for frame in range(4): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output.path_join("territory-emblems.png"))
	print("PASS emblem capture: %d emblems -> %s" % [sheet.rows.size(), output])
	quit(0)

extends SceneTree
## Actual X11/OpenGL frames of the traveler's own identity (sigil.gd): the editor with a design, eight
## rolled designs, the standard on the traveler's back, their banner raised over a secured territory beside
## its golden banners, the HUD with both emblems, the identity of a secured territory and the map's marks.
## godot --path godot --script res://tests/sigil_capture.gd -- --sigil-dir=<dir>

const Emblem = preload("res://scripts/territory_emblem.gd")
const Holo = preload("res://scripts/holo_theme.gd")

var output := ""
var game: Node3D

class Gallery extends Control:
	var designs: Array = []
	func _draw() -> void:
		var font: Font = Holo.body_font if Holo.body_font != null else ThemeDB.fallback_font
		var title: Font = Holo.title_font if Holo.title_font != null else font
		draw_rect(Rect2(Vector2.ZERO, size), Color("#060b12"))
		draw_string(title, Vector2(40, 52), "DEIN WAPPEN · VARIATIONEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color.WHITE)
		draw_string(font, Vector2(42, 78), "Würfeln: Zeichen und Rand auf einem Feld aus derselben Farbfamilie", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#9fb4c8"))
		var cell := Vector2(size.x / 4.0, (size.y - 110) / 2.0)
		for k in range(designs.size()):
			var design: Dictionary = designs[k]
			var origin := Vector2((k % 4) * cell.x, 104 + (k / 4) * cell.y)
			Emblem.draw(self, origin + Vector2(cell.x * .5, cell.y * .4), cell.y * .55, design, k == 0, false, .7)
			draw_string(title, origin + Vector2(0, cell.y * .8), str(design.epithet).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, cell.x, 15, Color.WHITE)
			draw_string(font, origin + Vector2(0, cell.y * .8 + 20), "„%s“" % design.motto, HORIZONTAL_ALIGNMENT_CENTER, cell.x, 12, Color(str(design.colors[1])))

func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../build/sigil")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--sigil-dir="): output = arg.trim_prefix("--sigil-dir=")
	_run.call_deferred()

func _shot(name: String) -> void:
	for frame in range(8): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output.path_join(name + ".png"))
	print("frame ", name)

func _look(eye: Vector3, target: Vector3, fov := 60.0) -> void:
	var to := target - eye
	game.camera_rig.position = eye
	game.camera_rig.rotation = Vector3(0, atan2(-to.x, -to.z), 0)
	game.camera_pitch.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	game.camera_arm.spring_length = 0.0
	game.camera.fov = fov
	game.terrain_stream.complete(eye, game.player.position)
	if game.wild_flora != null: game.wild_flora.complete(eye)

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	game = load("res://main.tscn").instantiate()
	game.test_mode = true
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	game.camp_kits.use_door = true
	game.world_links.borders_in_tests = true
	game.quality = 2
	game._apply_quality()
	var number := 1
	# The editor with a design of the traveler's.
	var design := {"shape": "hex", "glyph": "wing", "colors": ["#0c3038", "#79eaff", "#ffd27a"], "motto": "Kein Kamm zu hoch, kein Weg zu weit.", "epithet": "Haus Wolkenkamm"}
	game.sigil.apply(design)
	game.sigil.open()
	game.sigil.editor.pick("glyph", "wing")
	await _shot("%02d-editor" % number)
	number += 1
	game.sigil.close()
	# Eight rolled designs.
	var gallery := Gallery.new()
	gallery.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var random := RandomNumberGenerator.new()
	random.seed = 4207
	gallery.designs.append(game.sigil.spec)
	for k in range(7): gallery.designs.append(game.sigil.roll(random))
	var layer := CanvasLayer.new()
	layer.layer = 50
	root.add_child(layer)
	layer.add_child(gallery)
	await _shot("%02d-variations" % number)
	number += 1
	layer.queue_free()
	# Auralis, secured: its golden banners and the traveler's raised in front of the arrival building.
	game.progress["auralis"] = {"anchors": 7, "claimed": true, "defeated": 7, "boss_defeated": false}
	game._switch_world(0)
	game.quality = 2
	game._apply_quality()
	for frame in range(3): await physics_frame
	for foe in game.patrols: (foe.body as Node3D).position += Vector3(0, -80, 0)
	game.ui.visible = false
	var door: Vector3 = game.camp_kits.door.position
	var facing := float(game.camp_kits.door.facing)
	var out := Vector3(sin(facing), 0, cos(facing))
	var side := Vector3(out.z, 0, -out.x)
	_look(door + out * 17.0 + side * 6.0 + Vector3(0, 5.5, 0), door + out * 4.0 + Vector3(0, 4.5, 0), 62.0)
	await _shot("%02d-secured-auralis" % number)
	number += 1
	# The standard on the traveler's back, out in the open in front of the camp.
	var p: Vector3 = door + out * 15.0 + side * 9.0
	p.y = game._ground(p.x, p.z) + .05
	game.player.position = p
	game.visual.rotation.y = facing + .5
	game.sigil.update()
	var face := float(game.visual.rotation.y)
	var ahead := Vector3(sin(face), 0, cos(face))
	_look(p - ahead * 3.6 + Vector3(ahead.z, 0, -ahead.x) * 1.8 + Vector3(0, 2.0, 0), p + ahead * 2.0 + Vector3(0, 1.7, 0), 55.0)
	await _shot("%02d-back-standard" % number)
	number += 1
	# The HUD with the territory's emblem and the traveler's sigil.
	game.ui.visible = true
	game._refresh_ui()
	game.territories.card.visible = false
	game.camera_arm.spring_length = 6.5
	game.camera_rig.position = p + Vector3(0, 1.4, 0)
	game.camera_rig.rotation = Vector3(0, face + PI, 0)
	game.camera_pitch.rotation.x = -.16
	game.camera.fov = 62.0
	await _shot("%02d-hud" % number)
	number += 1
	# The identity of the secured territory, then the map with its mark.
	game.territories.toggle()
	await _shot("%02d-identity-secured" % number)
	number += 1
	game.territories.close()
	game.set_physics_process(true)
	game._toggle_map()
	await _shot("%02d-map-secured" % number)
	number += 1
	print("PASS sigil capture: %d frames -> %s" % [number - 1, output])
	quit(0)

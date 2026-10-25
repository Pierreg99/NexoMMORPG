extends RefCounted
## Campaign story from story.json: a chapter per region with its title on the region card, intro
## lines told once on the first visit and outro lines when the region's portal is sealed. Lines play
## one after another through the HUD message line.

const STAGED := "res://Data/story.json"
const SOURCE := "res://../unreal/Content/Data/story.json"
const LINE_SECONDS := 5.5

var game: Node3D
var chapters := {}
var queue: Array = []
var next_at := 0.0

func _init(owner: Node3D) -> void:
	game = owner
	for path in [STAGED, ProjectSettings.globalize_path(SOURCE)]:
		if not FileAccess.file_exists(path): continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary and parsed.get("chapters", []) is Array:
			for chapter in parsed.chapters: chapters[str(chapter.world)] = chapter
			break

func _chapter() -> Dictionary:
	return chapters.get(str(game.worlds[game.selected_world].id), {})

func chapter_title() -> String:
	var chapter := _chapter()
	if chapter.is_empty(): return ""
	return "KAPITEL %d · %s" % [int(chapter.chapter), str(chapter.title).to_upper()]

## Intro on the first visit to a region; remembered in the region's open-world state.
func enter_region() -> void:
	queue.clear()
	var chapter := _chapter()
	var state: Dictionary = game.open_world.state()
	if chapter.is_empty() or bool(state.get("told", false)): return
	state.told = true
	queue = (chapter.intro as Array).duplicate()
	next_at = float(game.clock) + 4.4

func claim_region() -> void:
	var chapter := _chapter()
	if not chapter.is_empty():
		queue = (chapter.outro as Array).duplicate()
		next_at = float(game.clock) + 3.0

func update() -> void:
	if queue.is_empty() or float(game.clock) < next_at: return
	game.notice = "„%s“" % str(queue.pop_front())
	next_at = float(game.clock) + LINE_SECONDS

## Chapter list for the journal.
func journal() -> String:
	var rows: PackedStringArray = []
	for world in game.worlds:
		var chapter: Dictionary = chapters.get(str(world.id), {})
		if chapter.is_empty(): continue
		var claimed: bool = game.progress.get(str(world.id), {}).get("claimed", false)
		rows.append("%s Kapitel %d · %s" % ["✓" if claimed else "·", int(chapter.chapter), chapter.title])
	return "\n".join(rows)

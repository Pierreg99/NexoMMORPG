extends Control
## Boss health bar at the top of the screen for the Hypergods, the Hyperdrache, the Sky Tyrant, the
## Nexus-Wächter and engaged anchor guardians: name, subtitle, a segmented bar with a trailing
## damage ghost, the phase mark (Hyperform or rage threshold) and a tag once that phase is reached.

const Holo = preload("res://scripts/holo_theme.gd")

var title := ""
var subtitle := ""
var ratio := 1.0
var ghost := 1.0
var mark := -1.0
var tag := ""
var raging := false
var accent := Color("#ff5a6e")
var key := ""

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

## `status`: {key, name, sub, ratio, mark, tag, rage, color}; empty hides the bar.
func show_status(status: Dictionary) -> void:
	if status.is_empty():
		visible = false
		key = ""
		return
	if str(status.key) != key:
		key = str(status.key)
		ghost = float(status.ratio)
	title = str(status.name)
	subtitle = str(status.sub)
	ratio = clampf(float(status.ratio), 0.0, 1.0)
	if ratio > ghost: ghost = ratio
	mark = float(status.get("mark", -1.0))
	tag = str(status.get("tag", ""))
	raging = bool(status.get("rage", false))
	accent = status.get("color", Color("#ff5a6e"))
	visible = true
	queue_redraw()

func _process(delta: float) -> void:
	if visible and ghost > ratio:
		ghost = move_toward(ghost, ratio, delta * .35)
		queue_redraw()

func _draw() -> void:
	var font := Holo.body_font if Holo.body_font != null else ThemeDB.fallback_font
	var title_font := Holo.title_font if Holo.title_font != null else font
	var w := size.x
	var bar := Rect2(Vector2(0, 30), Vector2(w, 14))
	draw_string_outline(title_font, Vector2(0, 20), title, HORIZONTAL_ALIGNMENT_CENTER, w, 20, 6, Color(0, 0, 0, .85))
	draw_string(title_font, Vector2(0, 20), title, HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color.WHITE)
	draw_rect(bar.grow(3), Color(.01, .03, .05, .8))
	var segments := 40
	var gap := 2.0
	var width := (w - gap * (segments - 1)) / segments
	var fill := Color("#ff3048") if raging else accent
	for i in range(segments):
		var x := i * (width + gap)
		var start := float(i) / segments
		var filled := clampf((ratio - start) * segments, 0, 1)
		var trailing := clampf((ghost - start) * segments, 0, 1)
		if trailing > filled: draw_rect(Rect2(x + width * filled, bar.position.y, width * (trailing - filled), bar.size.y), Color(1, .92, .75, .55))
		if filled > 0:
			draw_rect(Rect2(x, bar.position.y, width * filled, bar.size.y), fill)
			draw_rect(Rect2(x, bar.position.y, width * filled, 4), fill.lightened(.45))
	draw_rect(bar, Color(fill, .7), false, 1.0)
	if mark > 0.0:
		var x := w * mark
		draw_line(Vector2(x, bar.position.y - 5), Vector2(x, bar.end.y + 5), Holo.GOLD, 2.0)
	var line := subtitle + ("  ·  " + tag if not tag.is_empty() else "")
	draw_string_outline(font, Vector2(0, bar.end.y + 18), line, HORIZONTAL_ALIGNMENT_CENTER, w, 13, 4, Color(0, 0, 0, .85))
	draw_string(font, Vector2(0, bar.end.y + 18), line, HORIZONTAL_ALIGNMENT_CENTER, w, 13, Color("#ff9aa6") if not tag.is_empty() else Holo.MUTED)

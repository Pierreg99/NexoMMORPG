extends Control
## North-up tactical diagram; no extra 3D viewport or terrain-map claim.
var snapshot: Dictionary = {}
var background: StyleBoxFlat

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func update_state(state: Dictionary) -> void:
	if state==snapshot:return
	snapshot=state
	queue_redraw()

func map_point(point: Vector2) -> Vector2:
	var radius := size.x*.40
	return Vector2(size.x*.5,size.x*.56)+point.limit_length(24)*radius/24.0

func _draw() -> void:
	if snapshot.is_empty():return
	var font := ThemeDB.fallback_font
	var small := size.x<160
	var text_size := 10 if small else 12
	draw_style_box(panel(),Rect2(Vector2.ZERO,size))
	var center := map_point(Vector2.ZERO)
	var radius := size.x*.40
	draw_circle(center,radius,Color("#172d3b"))
	draw_arc(center,radius,0,TAU,64,Color("#7a9aa8"),1.0,true)
	draw_arc(center,radius*.5,0,TAU,48,Color("#38505c"),1.0,true)
	draw_line(center-Vector2(radius,0),center+Vector2(radius,0),Color("#38505c"))
	draw_line(center-Vector2(0,radius),center+Vector2(0,radius),Color("#38505c"))
	var title := str(snapshot.region)
	while font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,text_size).x>size.x-20 and title.length()>3:title=title.left(title.length()-2)+"…"
	draw_string(font,Vector2(10,17),title,HORIZONTAL_ALIGNMENT_LEFT,size.x-20,text_size)
	draw_string(font,Vector2(center.x-4,center.y-radius+13),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("#c2d7df"))
	var start := map_point(snapshot.start)
	draw_rect(Rect2(start-Vector2(4,4),Vector2(8,8)),Color("#8ee9de"),false,1.5)
	for index in range(snapshot.anchors.size()):
		var point := map_point(snapshot.anchors[index])
		var active: bool = (int(snapshot.bits)&(1<<index))!=0
		draw_circle(point,3.5,Color("#80d7a1") if active else Color("#f2ca75"))
	var portal := map_point(snapshot.portal)
	draw_arc(portal,5,0,TAU,20,Color("#b6a3f3"),1.5,true)
	for enemy in snapshot.enemies:draw_circle(map_point(enemy),2.5,Color("#ef8b86"))
	if snapshot.has("objective"):
		draw_arc(map_point(snapshot.objective),7,0,TAU,24,Color("#fce5a6"),1.0,true)
	var at := map_point(snapshot.player)
	var forward: Vector2 = snapshot.forward
	var right := Vector2(-forward.y,forward.x)
	draw_colored_polygon(PackedVector2Array([at+forward*7,at-forward*4+right*4,at-forward*4-right*4]),Color("#ffffff"))
	draw_string(font,Vector2(9,size.y-29),"□ Start ● Anker ○ Tor" if small else "□ Start  ● Anker  ◯ Portal",HORIZONTAL_ALIGNMENT_LEFT,size.x-18,text_size,Color("#c1d8df"))
	draw_string(font,Vector2(9,size.y-12),"%s · %.1f m/s"%[snapshot.motion,snapshot.speed],HORIZONTAL_ALIGNMENT_LEFT,size.x-18,text_size,Color("#91c5d1"))

func panel() -> StyleBoxFlat:
	if background!=null:return background
	var style := StyleBoxFlat.new()
	style.bg_color=Color(.025,.05,.075,.94)
	style.border_color=Color("#557784")
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	background=style
	return style

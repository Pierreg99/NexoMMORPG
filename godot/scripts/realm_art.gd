extends RefCounted
## Closed masonry, articulated gate leaves and realm-specific ruins.
const Architecture = preload("res://scripts/architecture.gd")

static func wedge(inner: float, outer: float, start: float, end: float, depth: float) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var front: Array = []
	for pair in [Vector2(inner,start),Vector2(outer,start),Vector2(outer,end),Vector2(inner,end)]:
		front.append(Vector3(cos(pair.y)*pair.x,sin(pair.y)*pair.x,depth*.5))
	var back: Array = []
	var center := Vector3.ZERO
	for point in front:
		back.append(point-Vector3(0,0,depth))
		center+=point*2-Vector3(0,0,depth)
	center/=8
	Architecture.face(surface,front.duplicate(),center)
	Architecture.face(surface,back.duplicate(),center)
	for i in range(4):
		var j := (i+1)%4
		Architecture.face(surface,[front[i],front[j],back[j],back[i]],center)
	surface.generate_tangents()
	return surface.commit()

static func build(game: Node3D, biome: int, rock: Material, glow: Material) -> void:
	if biome not in [2,6,7,9,10]:return
	var rack := Node3D.new()
	rack.name="RealmArmory"
	game.world_root.add_child(rack)
	rack.position=Vector3(-3,game._ground(-3,-4),-4)
	rack.rotation.y=PI/2
	var rack_metal: StandardMaterial3D = game._material(Color("#39373c"))
	rack_metal.metallic=.7
	for sign in [-1,1]:
		game._mesh(rack,Architecture.beveled_box(Vector3(.12,1.9,.18),.025),Vector3(sign*.65,.95,0),Vector3.ONE,rack_metal)
	for height in [.35,1.15]:
		game._mesh(rack,Architecture.beveled_box(Vector3(1.5,.12,.18),.025),Vector3(0,height,.05),Vector3.ONE,rack_metal)
	game._model("item-riftblade",rack,Vector3(-.35,.32,-.12),"")
	game._model("item-hellglaive",rack,Vector3(.35,.32,-.12),"")
	var root := Node3D.new()
	root.name="RealmArchitecture"
	game.world_root.add_child(root)
	root.position=Vector3(34,game._ground(34,0),0)
	root.rotation.y=PI/2
	var stone: StandardMaterial3D = rock.duplicate()
	stone.albedo_color=Color("#9494a9") if biome in [6,7] else Color("#827875")
	var iron: StandardMaterial3D = game._material(Color("#25232b"))
	iron.metallic=.75
	iron.roughness=.46
	iron.normal_enabled=true
	iron.normal_texture=load("res://Assets/Textures/alloy-normal.png")
	iron.normal_scale=.2
	var block := Architecture.beveled_box(Vector3(1.45,1.34,1.9),.06)
	var plinth := Architecture.beveled_box(Vector3(2.3,.5,2.6),.09)
	var infernal := biome in [2,9]
	var radius := 4.8 if infernal else 5.6
	var rise := 5.7 if infernal else 7.1
	for sign in [-1,1]:
		game._mesh(root,plinth,Vector3(sign*(radius+.6),.25,0),Vector3.ONE,stone)
		for row in range(4 if infernal else 5):
			game._mesh(root,block,Vector3(sign*(radius+.6),1.15+row*1.35,0),Vector3.ONE,stone)
			# Recessed rectangular face with a narrow vertical carved channel.
			game._mesh(root,Architecture.beveled_box(Vector3(.85,1.0,.09),.02),Vector3(sign*(radius+.6),1.15+row*1.35,-.97),Vector3.ONE,iron)
			game._box(root,Vector3(sign*(radius+.6),1.15+row*1.35,-1.025),Vector3(.045,.65,.035),glow)
	for i in range(15):
		# Visible joints separate each load-bearing voussoir around the opening.
		var a := i*PI/15+.008
		var b := (i+1)*PI/15-.008
		if biome==10 and i in [2,3,11]:continue
		game._mesh(root,wedge(radius,radius+1.2,a,b,1.9),Vector3(0,rise,0),Vector3.ONE,stone)
		if i%3==1:
			game._mesh(root,wedge(radius+.22,radius+.95,a+.03,b-.03,.07),Vector3(0,rise,-1.0),Vector3.ONE,iron)
	if infernal:
		# A real portcullis with rails, cross braces and tapered teeth.
		for i in range(13):
			var x := (i-6)*.62
			var length := rise+sqrt(maxf(0,radius*radius-x*x))-.65
			game._mesh(root,Architecture.beveled_box(Vector3(.11,length,.15),.02),Vector3(x,.65+length*.5,-.15),Vector3.ONE,iron)
			var tooth := CylinderMesh.new()
			tooth.top_radius=.08
			tooth.bottom_radius=.005
			tooth.height=.45
			tooth.radial_segments=8
			game._mesh(root,tooth,Vector3(x,.43,-.15),Vector3.ONE,iron)
		for height in [2.0,4.2,6.4]:
			game._mesh(root,Architecture.beveled_box(Vector3(8.2,.16,.22),.025),Vector3(0,height,-.15),Vector3.ONE,iron)
		for sign in [-1,1]:
			for row in range(3):
				var buttress: MeshInstance3D = game._mesh(root,block,Vector3(sign*(radius+2.1),1.0+row*.95,.5+row*.32),Vector3(1,1.2,1.4),stone)
				buttress.rotation.z=sign*-.25
	else:
		# Repeated ribbed colonnades create depth behind the main celestial arch.
		for index in range(1,4):
			for sign in [-1,1]:
				var base := Vector3(sign*(radius+.6),0,index*5.0)
				game._mesh(root,plinth,base+Vector3.UP*.25,Vector3.ONE,stone)
				game._mesh(root,Architecture.beveled_box(Vector3(.95,rise,1.0),.09),base+Vector3.UP*(rise*.5+.5),Vector3.ONE,stone)
				for rib in range(4):
					game._box(root,base+Vector3(-.32+rib*.21,rise*.5+.5,-.53),Vector3(.075,rise-.35,.08),iron)
				game._mesh(root,plinth,base+Vector3.UP*(rise+.65),Vector3(.8,.7,.8),stone)
	# Stone landings with real joints. Decorative, all beyond the walking district.
	var slab := Architecture.beveled_box(Vector3(2.1,.18,2.1),.035)
	for row in range(4):
		for col in range(5):
			game._mesh(root,slab,Vector3((col-2)*2.15,.1,-3.5+row*2.15),Vector3.ONE,stone)

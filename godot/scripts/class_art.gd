extends RefCounted
## Ten cosmetic role kits, fitted in avatar rest space and driven by existing bones.
const Architecture = preload("res://scripts/architecture.gd")

static func build(game: Node3D, avatar: Node3D, style: Dictionary) -> void:
	var skeletons := avatar.find_children("*","Skeleton3D",true,false)
	if skeletons.is_empty():return
	var skeleton: Skeleton3D = skeletons[0]
	var chest := skeleton.find_bone("Chest")
	if chest<0:chest=skeleton.find_bone("chest")
	var head := skeleton.find_bone("Head")
	if head<0:head=skeleton.find_bone("head")
	if chest<0 or head<0:return
	var rest_to_avatar := avatar.global_transform.affine_inverse()*skeleton.global_transform
	var height: float = (rest_to_avatar*skeleton.get_bone_global_rest(head)).origin.y
	var factor := clampf(height/1.67,.5,1.1)
	var attachment := BoneAttachment3D.new()
	attachment.name="OverdriveClassAttachment"
	attachment.bone_name=skeleton.get_bone_name(chest)
	skeleton.add_child(attachment)
	var kit := Node3D.new()
	kit.name="OverdriveClassKit"
	kit.set_meta("class_id",style.id)
	kit.set_meta("cosmetic_only",true)
	attachment.add_child(kit)
	# Cancel the rest bone frame before expressing fittings in the avatar's metres.
	kit.transform=(skeleton.global_transform*skeleton.get_bone_global_rest(chest)).affine_inverse()*avatar.global_transform*Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*factor),Vector3.ZERO)
	var metal: StandardMaterial3D = game._material(Color("#7a919c"))
	metal.metallic=.8
	metal.roughness=1
	metal.normal_enabled=true
	metal.normal_texture=load("res://Assets/Textures/alloy-normal.png")
	metal.normal_scale=.25
	metal.roughness_texture=load("res://Assets/Textures/alloy-roughness.png")
	var cloth: StandardMaterial3D = game._texture_material("brown_leather")
	var trim: StandardMaterial3D = game._material(Color("#a9c9d0"))
	trim.metallic=.6
	var glow: Material = game._energy_material(Color("#83d0dd"))
	var blocky: bool = game.selected_avatar=="explorer-blocky"
	match str(style.motif):
		"pauldrons":
			for sign in [-1,1]:
				for layer in range(3):plate(game,kit,Vector3(sign*.25,1.45+layer*.035,0),Vector3(.23-layer*.025,.045,.23),metal,blocky)
		"focus":
			plate(game,kit,Vector3(0,1.33,.19),Vector3(.15,.22,.10),metal,blocky)
			focus(game,kit,Vector3(0,1.52,.23),.17,trim,blocky)
			plate(game,kit,Vector3(0,1.52,.23),Vector3(.045,.09,.045),glow,blocky)
		"relay":
			plate(game,kit,Vector3(0,1.30,.20),Vector3(.23,.26,.13),metal,blocky)
			for sign in [-1,1]:
				plate(game,kit,Vector3(sign*.08,1.58,.22),Vector3(.025,.29,.025),trim,blocky)
				plate(game,kit,Vector3(sign*.08,1.74,.22),Vector3(.05,.035,.05),glow,blocky)
		"tools":
			for sign in [-1,1]:
				plate(game,kit,Vector3(sign*.18,1.18,.02),Vector3(.12,.22,.12),cloth,blocky)
				plate(game,kit,Vector3(sign*.18,1.27,-.055),Vector3(.07,.03,.025),metal,blocky)
			plate(game,kit,Vector3(.23,1.34,.06),Vector3(.035,.25,.035),metal,blocky)
			plate(game,kit,Vector3(.23,1.47,.06),Vector3(.13,.055,.055),trim,blocky)
		"blades":
			for sign in [-1,1]:
				var blade := plate(game,kit,Vector3(sign*.09,1.32,.20),Vector3(.035,.42,.045),metal,blocky)
				blade.rotation.z=sign*.4
				var hilt := plate(game,kit,Vector3(sign*.17,1.53,.20),Vector3(.13,.025,.05),trim,blocky)
				hilt.rotation.z=sign*.4
		"vials":
			plate(game,kit,Vector3(0,1.29,.20),Vector3(.23,.22,.10),cloth,blocky)
			for index in range(3):
				plate(game,kit,Vector3((index-1)*.075,1.30,.27),Vector3(.045,.13,.045),trim,blocky)
				plate(game,kit,Vector3((index-1)*.075,1.38,.27),Vector3(.055,.025,.055),metal,blocky)
		"optics":
			plate(game,kit,Vector3(.20,1.40,-.025),Vector3(.16,.09,.12),metal,blocky)
			focus(game,kit,Vector3(.20,1.40,-.095),.04,trim,blocky)
			plate(game,kit,Vector3(-.15,1.30,.20),Vector3(.10,.32,.12),cloth,blocky)
		"sigil":
			for sign in [-1,1]:
				var rib := plate(game,kit,Vector3(sign*.12,1.45,.22),Vector3(.035,.30,.045),metal,blocky)
				rib.rotation.z=sign*.5
			focus(game,kit,Vector3(0,1.50,.23),.11,trim,blocky)
			plate(game,kit,Vector3(0,1.50,.23),Vector3(.045,.08,.045),glow,blocky)
		"pouches":
			for index in range(3):
				plate(game,kit,Vector3((index-1)*.14,1.20,.18),Vector3(.12,.17,.12),cloth,blocky)
				plate(game,kit,Vector3((index-1)*.14,1.22,.25),Vector3(.045,.035,.02),trim,blocky)
		"scanner":
			plate(game,kit,Vector3(-.20,1.41,0),Vector3(.13,.09,.14),metal,blocky)
			plate(game,kit,Vector3(-.20,1.41,-.075),Vector3(.08,.045,.025),glow,blocky)
			plate(game,kit,Vector3(.14,1.25,.18),Vector3(.10,.16,.10),cloth,blocky)

static func plate(game: Node3D, parent: Node3D, position: Vector3, size: Vector3, material: Material, blocky: bool) -> MeshInstance3D:
	if blocky:
		position=position.snapped(Vector3.ONE*.1)
		size=size.snapped(Vector3.ONE*.1).max(Vector3.ONE*.1)
		return game._box(parent,position,size,material)
	return game._mesh(parent,Architecture.beveled_box(size,.015),position,Vector3.ONE,material)

static func focus(game: Node3D, parent: Node3D, position: Vector3, radius: float, material: Material, blocky: bool) -> void:
	if blocky:
		for sign in [-1,1]:
			plate(game,parent,position+Vector3(sign*radius,0,0),Vector3(.04,radius*2,.04),material,true)
			plate(game,parent,position+Vector3(0,sign*radius,0),Vector3(radius*2,.04,.04),material,true)
		return
	var torus := TorusMesh.new()
	torus.inner_radius=radius-.009
	torus.outer_radius=radius+.009
	torus.rings=24
	torus.ring_segments=6
	var ring: MeshInstance3D = game._mesh(parent,torus,position,Vector3.ONE,material)
	ring.rotation.x=PI/2

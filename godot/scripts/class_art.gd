extends RefCounted
## Chest kits of the eighteen hero classes (heroes.json motifs), fitted in avatar rest space and driven by
## existing bones. The glow takes the class colour.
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
	kit.set_meta("hero_class",true)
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
	var glow: Material = game._energy_material(Color(str(style.get("color", "#83d0dd"))))
	var dark: StandardMaterial3D = game._material(Color("#1d1824"))
	dark.roughness = .85
	var bone: StandardMaterial3D = game._material(Color("#d8cfb8"))
	bone.roughness = .6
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
		"axes":
			# Two great axes crossed on the back, edges glowing.
			for sign in [-1,1]:
				var haft := plate(game,kit,Vector3(sign*.02,1.36,-.21),Vector3(.035,.78,.04),cloth,blocky)
				haft.rotation.z=sign*.62
				var axe := plate(game,kit,Vector3(sign*.26,1.66,-.22),Vector3(.2,.16,.03),metal,blocky)
				axe.rotation.z=sign*.62
				var edge := plate(game,kit,Vector3(sign*.33,1.71,-.22),Vector3(.035,.18,.03),glow,blocky)
				edge.rotation.z=sign*.62
			plate(game,kit,Vector3(0,1.22,.17),Vector3(.3,.05,.06),metal,blocky)
		"aegis":
			# A tower shield on the back with a gilded cross, and a halo over the shoulders.
			plate(game,kit,Vector3(0,1.3,-.25),Vector3(.44,.64,.05),metal,blocky)
			plate(game,kit,Vector3(0,1.32,-.28),Vector3(.06,.5,.02),trim,blocky)
			plate(game,kit,Vector3(0,1.42,-.28),Vector3(.3,.06,.02),trim,blocky)
			plate(game,kit,Vector3(0,1.42,-.29),Vector3(.07,.07,.02),glow,blocky)
			halo(game,kit,Vector3(0,1.96,-.06),.2,glow,blocky)
			for sign in [-1,1]:plate(game,kit,Vector3(sign*.26,1.47,0),Vector3(.2,.05,.22),trim,blocky)
		"skulls":
			# Skull totems on the shoulders with green eye-light, and a bone collar.
			for sign in [-1,1]:
				skull(game,kit,Vector3(sign*.25,1.53,0),.075,bone,glow,blocky)
				plate(game,kit,Vector3(sign*.25,1.45,0),Vector3(.2,.04,.20),dark,blocky)
			for index in range(5):
				var rib := plate(game,kit,Vector3((index-2)*.07,1.52-absf(index-2)*.02,.16),Vector3(.03,.1,.03),bone,blocky)
				rib.rotation.z=(index-2)*.25
			plate(game,kit,Vector3(0,1.3,.19),Vector3(.2,.3,.06),dark,blocky)
		"orbs":
			# Three elemental orbs hover behind the shoulders around a chest focus.
			for index in range(3):
				var angle := -PI*.5+(index-1)*.9
				orb(game,kit,Vector3(cos(angle)*.34,1.62+absf(index-1)*-.06,-.12+sin(angle)*.1),.065,glow,blocky)
			focus(game,kit,Vector3(0,1.36,.20),.09,trim,blocky)
			orb(game,kit,Vector3(0,1.36,.21),.04,glow,blocky)
		"hood":
			# A shadow cowl and scarf, with two daggers crossed at the small of the back.
			var cowl := plate(game,kit,Vector3(0,1.6,-.15),Vector3(.22,.17,.03),dark,blocky)
			cowl.rotation.x=.55
			for sign in [-1,1]:
				var drape := plate(game,kit,Vector3(sign*.12,1.6,-.08),Vector3(.04,.16,.18),dark,blocky)
				drape.rotation.z=sign*.15
			plate(game,kit,Vector3(0,1.53,.04),Vector3(.3,.07,.24),dark,blocky)
			plate(game,kit,Vector3(.1,1.3,.15),Vector3(.08,.32,.03),dark,blocky)
			for sign in [-1,1]:
				var dagger := plate(game,kit,Vector3(sign*.1,1.05,-.17),Vector3(.03,.3,.03),metal,blocky)
				dagger.rotation.z=sign*1.0
				var guard := plate(game,kit,Vector3(sign*.19,1.11,-.17),Vector3(.09,.02,.03),glow,blocky)
				guard.rotation.z=sign*1.0
		"quiver":
			# A quiver of fletched arrows across the back and a recurve bow slung over it.
			var quiver := plate(game,kit,Vector3(.08,1.36,-.20),Vector3(.11,.48,.11),cloth,blocky)
			quiver.rotation.z=-.35
			for index in range(4):
				var arrow := plate(game,kit,Vector3(.16+index*.025,1.66+index*.01,-.20),Vector3(.012,.2,.01),trim,blocky)
				arrow.rotation.z=-.35
				var fletch := plate(game,kit,Vector3(.2+index*.025,1.76+index*.01,-.20),Vector3(.035,.06,.01),glow,blocky)
				fletch.rotation.z=-.35
			for sign in [-1,1]:
				var limb := plate(game,kit,Vector3(-.12+sign*.12,1.35+sign*.22,-.25),Vector3(.025,.36,.03),metal,blocky)
				limb.rotation.z=.35+sign*.45
			plate(game,kit,Vector3(-.12,1.35,-.26),Vector3(.006,.62,.01),trim,blocky)
		"clock":
			# A gear halo of time behind the shoulders with glowing hands, and an hourglass at the chest.
			focus(game,kit,Vector3(0,1.58,-.22),.26,trim,blocky)
			for index in range(10):
				var angle := TAU*index/10.0
				var tooth := plate(game,kit,Vector3(cos(angle)*.29,1.58+sin(angle)*.29,-.22),Vector3(.05,.035,.03),metal,blocky)
				tooth.rotation.z=angle
			var hand := plate(game,kit,Vector3(.06,1.64,-.23),Vector3(.02,.18,.02),glow,blocky)
			hand.rotation.z=-.7
			plate(game,kit,Vector3(0,1.53,-.23),Vector3(.02,.13,.02),glow,blocky)
			plate(game,kit,Vector3(0,1.38,.20),Vector3(.09,.04,.05),trim,blocky)
			plate(game,kit,Vector3(0,1.3,.20),Vector3(.05,.12,.04),glow,blocky)
			plate(game,kit,Vector3(0,1.22,.20),Vector3(.09,.04,.05),trim,blocky)
		"wings":
			# Folded dragon wings on the back and horned pauldrons in dragon-scale plate.
			for sign in [-1,1]:
				var arm := plate(game,kit,Vector3(sign*.2,1.6,-.20),Vector3(.04,.4,.04),dark,blocky)
				arm.rotation.z=-sign*.9
				for finger in range(3):
					var vane := plate(game,kit,Vector3(sign*(.3-finger*.05),1.36-finger*.05,-.22),Vector3(.13,.46-finger*.08,.01),glow if finger==0 else dark,blocky)
					vane.rotation.z=sign*(.18+finger*.16)
				plate(game,kit,Vector3(sign*.26,1.46,0),Vector3(.22,.06,.22),metal,blocky)
				var horn := plate(game,kit,Vector3(sign*.33,1.56,-.02),Vector3(.035,.16,.04),bone,blocky)
				horn.rotation.z=-sign*.6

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

static func halo(game: Node3D, parent: Node3D, position: Vector3, radius: float, material: Material, blocky: bool) -> void:
	if blocky:
		for sign in [-1,1]:
			plate(game,parent,position+Vector3(sign*radius,0,0),Vector3(.04,.04,radius*2),material,true)
			plate(game,parent,position+Vector3(0,0,sign*radius),Vector3(radius*2,.04,.04),material,true)
		return
	var torus := TorusMesh.new()
	torus.inner_radius=radius-.012
	torus.outer_radius=radius+.012
	torus.rings=32
	torus.ring_segments=6
	game._mesh(parent,torus,position,Vector3.ONE,material)

static func orb(game: Node3D, parent: Node3D, position: Vector3, radius: float, material: Material, blocky: bool) -> void:
	if blocky:
		plate(game,parent,position,Vector3.ONE*radius*2,material,true)
		return
	var sphere := SphereMesh.new()
	sphere.radius=radius
	sphere.height=radius*2
	sphere.radial_segments=16
	sphere.rings=8
	game._mesh(parent,sphere,position,Vector3.ONE,material)

static func skull(game: Node3D, parent: Node3D, position: Vector3, size: float, bone: Material, eyes: Material, blocky: bool) -> void:
	if blocky: plate(game,parent,position,Vector3(size*1.6,size*1.6,size*1.6),bone,true)
	else:
		var head := SphereMesh.new()
		head.radius=size
		head.height=size*2.1
		head.radial_segments=14
		head.rings=8
		game._mesh(parent,head,position,Vector3.ONE,bone)
		plate(game,parent,position+Vector3(0,-size*.85,size*.25),Vector3(size*1.1,size*.5,size*1.1),bone,false)
	for sign in [-1,1]:plate(game,parent,position+Vector3(sign*size*.38,size*.05,size*.85),Vector3(size*.32,size*.28,size*.12),eyes,blocky)

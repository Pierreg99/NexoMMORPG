extends SceneTree
## Actual realm/profile frames plus imported demon/weapon and hand-socket checks.
var output := ProjectSettings.globalize_path("res://../build/infernal")
var frames: Array = []

func _initialize() -> void:
	_run.call_deferred()

func require(condition: bool, message: String) -> bool:
	if not condition:
		push_error(message)
		quit(1)
	return condition

func capture(label: String) -> void:
	for frame in range(4):await process_frame
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	var path := output.path_join(label+".png")
	if not require(not picture.is_empty() and picture.save_png(path)==OK,"Real viewport saved: "+label):return
	frames.append({"view":label,"path":path,"width":picture.get_width(),"height":picture.get_height()})

func _run() -> void:
	if not require(DisplayServer.get_name()!="headless","A real display is required."):return
	DirAccess.make_dir_recursive_absolute(output)
	var report_path := output.path_join("visual.json")
	if FileAccess.file_exists(report_path):DirAccess.remove_absolute(report_path)
	var game: Node3D = load("res://main.tscn").instantiate()
	if not require(game.get_script()!=null,"Game script loads."):return
	game.test_mode=true
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	for id in ["hyper-dimension","quantum-realms","devil-haze-sky"]:
		game.progress[id]={"anchors":7,"claimed":true,"defeated":7,"boss_defeated":false}
	game.ui.visible=false
	for index in [2,7,8,10,11]:
		if not require(game._switch_world(index),"Realm loads."):return
		for frame in range(3):await process_frame
		for enemy in game.enemies:enemy.label.visible=false
		if not require(game.world_root.find_child("RealmArchitecture",true,false)!=null,"Realm masonry exists."):return
		if index in [2,10,11]:
			if not require(game.enemies[0].visual.get_meta("model_id")=="enemy-infernal-sentinel","Infernal region uses the new sentinel."):return
		if index==11:
			if not require(game.enemies[3].visual.get_meta("model_id")=="enemy-abyssal-archon","Endworld uses the archon model."):return
		game.camera_rig.position=game.player.position+Vector3(0,4,0)
		game.camera_rig.rotation.y=-PI/2
		game.camera_pitch.rotation.x=-.02
		game.camera.fov=68
		game.camera_arm.spring_length=8
		for profile in range(3):
			game.quality=profile
			game.reduced_motion=true
			game._apply_quality()
			game.clock=4
			game._process(0)
			await capture(str(game.worlds[index].id)+"-"+str(profile))
	# Imported models, isolated on a neutral stage under the actual game renderer.
	game.world_root.visible=false
	game.player.visible=false
	var stage := Node3D.new()
	game.add_child(stage)
	game._box(stage,Vector3(0,-.05,0),Vector3(12,.1,10),game._material(Color("#5b5d65")))
	for position in [Vector3(1,3,-3),Vector3(-3,1,-2)]:
		var light := OmniLight3D.new()
		stage.add_child(light)
		light.position=position
		light.omni_range=10
		light.light_energy=3.5 if position.y>2 else 1.2
	game._model("enemy-infernal-sentinel",stage,Vector3(-.85,0,0),"Idle")
	game._model("enemy-abyssal-archon",stage,Vector3(.85,0,0),"Idle")
	game.camera_rig.position=Vector3(0,1.2,0)
	game.camera_rig.rotation.y=PI
	game.camera_pitch.rotation.x=-.04
	game.camera.fov=45
	game.camera_arm.spring_length=5.3
	await capture("demons-closeup")
	for node in stage.get_children():
		if node.get_meta("model_id","")!="":node.queue_free()
	await process_frame
	game._model("item-riftblade",stage,Vector3(-.35,.05,0),"")
	game._model("item-hellglaive",stage,Vector3(.35,.05,0),"")
	game.camera_rig.position=Vector3(0,1,0)
	game.camera_arm.spring_length=3.7
	await capture("weapons-closeup")
	stage.queue_free()
	game.world_root.visible=true
	game.player.visible=true
	var equipped_checks := 0
	for avatar in game.avatars:
		game.selected_avatar=avatar.id
		game._apply_avatar()
		for weapon in ["item-riftblade","item-hellglaive"]:
			game.equipped=weapon
			game._apply_equipment()
			if not require(game.equipment.get_parent().name=="socket_hand_r","Weapon attaches to the animated hand on "+str(avatar.id)):return
			var grip := game.equipment.find_child("socket_attach",true,false) as Node3D
			if not require(grip!=null and grip.global_position.distance_to(game.equipment.get_parent().global_position)<.001,"Grip aligns with the hand socket."):return
			game._play_animation(game.visual,"Run")
			var animator: AnimationPlayer = game._animation_player(game.visual)
			animator.advance(0)
			for frame in range(2):await process_frame
			var before: Vector3 = game.equipment.get_parent().global_position
			animator.advance(.17)
			for frame in range(2):await process_frame
			if not require(before.distance_to(game.equipment.get_parent().global_position)>.001,"The hand attachment follows the imported Run clip."):return
			if not require(grip.global_position.distance_to(game.equipment.get_parent().global_position)<.001,"The moving grip remains aligned."):return
			equipped_checks+=1
	game.selected_avatar="nexus-scout-full-pilot"
	game.equipped="item-riftblade"
	game._apply_avatar()
	game.camera_rig.position=game.player.position+Vector3.UP
	game.camera_rig.rotation.y=PI
	game.camera_arm.spring_length=4
	await capture("equipped-riftblade")
	var report := {"status":"pass","engine":Engine.get_version_info().string,"renderer":RenderingServer.get_video_adapter_name(),"images":frames,"handGripChecks":equipped_checks,
		"scope":"Real X11/OpenGL frames in five realms and three profiles, imported demons and weapons, eight hand/grip attachment checks. Existing combat clips and spell rules; weapons are carried visuals, not a new melee system. Software renderer, no physical Android or Unreal acceptance."}
	var file := FileAccess.open(report_path,FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "))
	print("PASS Infernal: realms, models and animated hand sockets")
	game.queue_free()
	await process_frame
	quit(0)

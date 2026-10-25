extends SceneTree
## Actual species frames, forty class/rig combinations and isolated style persistence.
var output := ProjectSettings.globalize_path("res://../build/overdrive-all")
var frames: Array = []

func _initialize() -> void:
	_run.call_deferred()

func require(condition: bool, message: String) -> bool:
	if not condition:
		push_error(message)
		quit(1)
	return condition

func bounds(node: Node3D) -> AABB:
	var combined := AABB()
	var first := true
	for mesh in node.find_children("*","MeshInstance3D",true,false):
		var box: AABB = mesh.global_transform*mesh.get_aabb()
		combined=box if first else combined.merge(box)
		first=false
	return combined

func capture(game: Node3D, node: Node3D, label: String, back: bool=false) -> void:
	for frame in range(3):await process_frame
	var box := bounds(node)
	var center := box.get_center()
	var radius := maxf(.25,box.size.length()*.5)
	game.camera.global_position=center+Vector3(1.4,.5,2.4 if back else -2.4)*radius
	game.camera.look_at(center)
	game.camera.fov=45
	for frame in range(3):await process_frame
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	var path := output.path_join(label+".png")
	if not require(not picture.is_empty() and picture.save_png(path)==OK,"Rendered frame saved: "+label):return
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
	game.ui.visible=false
	game.world_root.visible=false
	game.player.visible=false
	game.camera.reparent(game,true)
	game.quality=1
	game._apply_quality()
	var stage := Node3D.new()
	game.add_child(stage)
	game._box(stage,Vector3(0,-.06,0),Vector3(40,.1,40),game._material(Color("#606770")))
	for position in [Vector3(2,4,-3),Vector3(-3,2,3)]:
		var light := OmniLight3D.new()
		stage.add_child(light)
		light.position=position
		light.omni_range=16
		light.light_energy=2.5
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://Data/overdrive.json"))
	var expected: Array = []
	for model in game.models:
		if model.category in ["avatar","creature","mount","fauna"]:expected.append(str(model.id))
	var covered: Array = []
	for profile in manifest.models:
		var id := str(profile.id)
		if not require(id in expected and id not in covered,"Every species profile maps to a unique shipped model."):return
		var model: Node3D = game._model(id,stage,Vector3.ZERO,"Idle")
		var animator: AnimationPlayer = game._animation_player(model)
		if animator!=null:
			animator.advance(0)
			animator.speed_scale=0
		if not require(model.find_child("species_overdrive",true,false)!=null,"Precision geometry imported: "+id):return
		await capture(game,model,"species-"+id)
		covered.append(id)
		model.queue_free()
		await process_frame
	if not require(covered.size()==expected.size(),"Every character, creature, mount and fauna source is covered."):return
	game.player.visible=true
	game.player.position=Vector3.ZERO
	var combinations := 0
	for avatar in game.avatars:
		game.selected_avatar=avatar.id
		for style in game.class_styles:
			var selected: int = game.class_styles.find(style)
			game.class_select.select(selected)
			game.class_select.item_selected.emit(selected)
			for frame in range(2):await process_frame
			var kit := game.visual.find_child("OverdriveClassKit",true,false) as Node3D
			if not require(kit!=null and kit.get_meta("class_id")==style.id and kit.get_child_count()>0,"Class kit exists on "+str(avatar.id)+"/"+str(style.id)):return
			if not require(kit.get_meta("cosmetic_only",false),"Styles are explicitly cosmetic."):return
			game._play_animation(game.visual,"Run")
			var animator: AnimationPlayer = game._animation_player(game.visual)
			animator.advance(0)
			for frame in range(2):await process_frame
			var before: Transform3D = kit.global_transform
			animator.advance(.17)
			for frame in range(2):await process_frame
			if not require(not before.is_equal_approx(kit.global_transform),"Class kit follows the animated chest."):return
			animator.speed_scale=0
			if avatar.id=="nexus-scout-full-pilot":await capture(game,game.visual,"class-"+str(style.id),true)
			combinations+=1
	if not require(combinations==40,"All ten styles work on all four avatars."):return
	game.selected_avatar="nexus-scout-full-pilot"
	game.selected_class="Mage"
	game._apply_avatar()
	for quality in range(3):
		game.quality=quality
		game._apply_quality()
		await capture(game,game.visual,"profile-"+str(quality),true)
	var isolated := "user://overdrive_class_test_%d.json"%Time.get_ticks_usec()
	game.save_path=isolated
	game.test_mode=false
	game.selected_class="Mage"
	game._save_progress()
	var resumed: Node3D = load("res://main.tscn").instantiate()
	resumed.save_path=isolated
	root.add_child(resumed)
	if not require(resumed.selected_class=="Mage" and resumed.class_select.selected==1,"A fresh scene restores the selected class and menu."):return
	resumed.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(isolated))
	var report := {"status":"pass","engine":Engine.get_version_info().string,"renderer":RenderingServer.get_video_adapter_name(),"speciesModels":covered,"classStyles":game.class_styles.size(),"animatedClassRigCombinations":combinations,"classMenuSignalChecks":combinations,"renderedProfiles":3,"freshSceneClassResume":true,"images":frames,
		"scope":"Actual imported GLB geometry for all species, real X11/OpenGL frames on an isolated lit inspection stage, 40 cosmetic class/rig animation checks and isolated fresh-scene class persistence. Not new combat classes, individual skin outfits, physical Android/FPS or Unreal acceptance."}
	var file := FileAccess.open(report_path,FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "))
	print("PASS Overdrive: all species, forty class combinations and fresh-scene resume")
	game.queue_free()
	await process_frame
	quit(0)

extends SceneTree
## Isolated physics/input integration; no hardware or manual-play acceptance.
var game: Node3D
var checks: Array = []
var spawn_worlds: Array = []

func _initialize() -> void:
	_run.call_deferred()

func require(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
		quit(1)
		return false
	checks.append(message)
	return true

func frames(count: int) -> void:
	for frame in range(count):
		await physics_frame
		await process_frame

func key(code: int, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode=code
	event.pressed=pressed
	Input.parse_input_event(event)

func speed() -> float:
	return Vector2(game.player.velocity.x,game.player.velocity.z).length()

func reset() -> void:
	key(KEY_W,false)
	key(KEY_D,false)
	key(KEY_SHIFT,false)
	key(KEY_SPACE,false)
	game._place_at_start()
	await frames(24)

func _run() -> void:
	var path := ProjectSettings.globalize_path("res://../build/navigation/navigation.json")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if FileAccess.file_exists(path):DirAccess.remove_absolute(path)
	game=load("res://main.tscn").instantiate()
	if not require(game.get_script()!=null,"Production game compiles"):return
	game.test_mode=true
	root.add_child(game)
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	for id in ["hyper-dimension","quantum-realms","devil-haze-sky"]:game.progress[id]={"anchors":7,"claimed":true}
	for world in range(game.worlds.size()):
		if not require(game._switch_world(world),"Region start loads: "+str(game.worlds[world].id)):return
		await frames(24)
		if not require(game.player.is_on_floor() and game.health==100,"Safe grounded start: "+str(game.worlds[world].id)):return
		if not require(game.minimap.snapshot.region==game.worlds[world].name,"Minimap changes region: "+str(game.worlds[world].id)):return
		spawn_worlds.append(game.worlds[world].id)
	game._switch_world(0)
	for enemy in game.enemies:enemy.health=0
	await reset()
	key(KEY_W,true)
	await frames(3)
	var early := speed()
	if not require(early>0 and early<4,"Keyboard acceleration ramps up"):return
	await frames(28)
	if not require(speed()>4 and speed()<4.5,"Walking reaches bounded speed"):return
	if not require((-game.visual.global_basis.z).dot(game.player.velocity.normalized())>.9,"Avatar faces its actual movement direction"):return
	key(KEY_SHIFT,true)
	await frames(25)
	if not require(speed()>6.5 and speed()<7.2,"Sprint reaches bounded speed"):return
	key(KEY_SHIFT,false)
	key(KEY_D,true)
	await frames(30)
	if not require(speed()<4.5,"Diagonal input does not increase top speed"):return
	key(KEY_W,false)
	key(KEY_D,false)
	await frames(18)
	if not require(speed()<.01,"Ground braking stops movement"):return
	await reset()
	var axis := InputEventJoypadMotion.new()
	axis.axis=JOY_AXIS_LEFT_Y
	axis.axis_value=-.55
	Input.parse_input_event(axis)
	await frames(30)
	if not require(speed()>.4 and speed()<3.4,"Gamepad partial stick retains analog magnitude"):return
	axis.axis_value=0
	Input.parse_input_event(axis)
	await reset()
	var button: Control = game.touch_buttons.forward
	game._touch_event(7,true,button.get_global_rect().get_center())
	await frames(20)
	if not require(speed()>3,"Touch direction drives actual physics"):return
	game._touch_event(7,false,Vector2.ZERO)
	await reset()
	var jump: Control = game.touch_buttons.jump
	game._touch_event(8,true,jump.get_global_rect().get_center())
	await frames(5)
	if not require(game.player.velocity.y>0 and not game.player.is_on_floor(),"Touch jump leaves the actual ground"):return
	await frames(90)
	if not require(game.player.is_on_floor(),"Holding jump does not repeatedly jump on landing"):return
	game._touch_event(8,false,Vector2.ZERO)
	await reset()
	# A real temporary ledge exercises the coyote window after walking off collision.
	var ledge := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size=Vector3(2,.3,2)
	shape.shape=box
	ledge.add_child(shape)
	game.add_child(ledge)
	var floor_y: float = game._ground(-6,0)
	ledge.position=Vector3(-6,floor_y+1,0)
	game.player.position=Vector3(-6,floor_y+1.3,0)
	await frames(24)
	if not require(game.player.is_on_floor(),"Temporary coyote-test ledge has real collision"):return
	key(KEY_W,true)
	var left_ledge := false
	for frame in range(60):
		await frames(1)
		if not game.player.is_on_floor():
			left_ledge=true
			break
	if not require(left_ledge,"Player actually walks off the ledge"):return
	key(KEY_SPACE,true)
	await frames(2)
	if not require(game.player.velocity.y>0,"Coyote jump works just after leaving collision"):return
	ledge.queue_free()
	await reset()
	game.player.position.y+=1.2
	game.player.velocity.y=-1
	await frames(10)
	var ground: float = game._ground(game.player.position.x,game.player.position.z)
	while game.player.position.y-ground>.18:await frames(1)
	key(KEY_SPACE,true)
	await frames(4)
	if not require(game.player.velocity.y>0,"Buffered jump fires on landing"):return
	await reset()
	game.cooldowns.clear()
	var x: float = game.player.position.x
	if not require(game._cast(4),"Phase-step ability casts"):return
	await frames(6)
	if not require(game.player.position.x>x,"Phase step travels toward the facing direction"):return
	game._toggle_menu()
	await frames(2)
	if not require(speed()==0 and not game.minimap.visible,"Menu cancels dash movement and hides minimap"):return
	game._toggle_menu()
	await reset()
	key(KEY_W,true)
	await frames(8)
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await frames(5)
	if not require(speed()==0 and game.touch_points.is_empty(),"Focus loss stops movement and held touch input"):return
	key(KEY_W,false)
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await reset()
	var state: Dictionary = game._progress_for("auralis")
	game.player.position=Vector3(6,game._ground(6,5),5)
	game._interact()
	await frames(1)
	if not require((int(game.minimap.snapshot.bits)&1)!=0,"Minimap reflects production anchor activation"):return
	if not require(game.minimap.snapshot.player.distance_to(Vector2(game.player.position.x,game.player.position.z))<.01,"Minimap tracks actual player position"):return
	game.health=61
	game.enemies[0].health=70
	game.enemies[0].body.position=game.player.position+Vector3.RIGHT
	if not require(not game._return_to_start(),"Start return rejects nearby living enemies"):return
	game.enemies[0].health=0
	var progress_before: Dictionary = game.progress.duplicate(true)
	var inventory_before: Dictionary = game.inventory.duplicate(true)
	if not require(game._return_to_start(),"Safe start return succeeds"):return
	await frames(24)
	if not require(game.health==61 and game.progress==progress_before and game.inventory==inventory_before,"Start return preserves health, inventory and progress"):return
	game.health=0
	game._respawn()
	await frames(24)
	if not require(game.health==100 and game.player.is_on_floor(),"Death respawns grounded at the marked start"):return
	game._toggle_photo()
	if not require(not game.minimap.visible and not game.start_label.visible,"Photo mode hides minimap and start label"):return
	var report := {"status":"pass","engine":Engine.get_version_info().string,"checks":checks,"startWorlds":spawn_worlds,"scope":"Actual isolated Godot physics/input and tactical state tests, including a temporary ledge collision for coyote time. Keyboard and gamepad events are injected; touch uses production routing. No physical-device, FPS, network or Unreal acceptance."}
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "))
	print("PASS navigation: ",checks.size()," checks")
	game.queue_free()
	await process_frame
	quit(0)

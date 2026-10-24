extends SceneTree
## Actual scene integration smoke; explicit failure exit code is produced by the game.

func _initialize() -> void:
	var scene: PackedScene = load("res://main.tscn")
	if scene == null:
		push_error("NEXO main scene cannot be loaded")
		quit(1)
		return
	var game := scene.instantiate()
	if game.get_script() == null:
		push_error("NEXO main game script cannot be loaded")
		game.free()
		quit(1)
		return
	game.set_meta("run_smoke", true)
	root.add_child.call_deferred(game)

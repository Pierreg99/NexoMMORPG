extends SceneTree
## Headless joint-update microbenchmark, not a frame-rate or device test.
## Run in a fresh Godot process. Print geometry counts separately from timing.
const Beast = preload("res://scripts/beast.gd")
const WARMUP := 120
const TICKS := 600

func _initialize() -> void:
	var actors := []
	for level in [0, 2]:
		for id in Beast.SPECIES:
			var node := Beast.new()
			node.setup(id, level)
			root.add_child(node)
			var triangles := 0
			for part in node.skeleton.get_children():
				triangles += part.mesh.surface_get_array_index_len(0) / 3
			print("tier %d %s: %d triangles, %d surfaces, %d joints" % [
				level, id, triangles, node.skeleton.get_child_count(), node.skeleton.get_bone_count()])
			node.play_clip("Fly" if id == "fauna-bird" else "Walk")
			actors.append(node)
	var times: Array[int] = []
	for i in WARMUP + TICKS:
		var start := Time.get_ticks_usec()
		for node in actors: node._process(1.0 / 60.0)
		if i >= WARMUP: times.append(Time.get_ticks_usec() - start)
	times.sort()
	print("%d actors, %d ticks, median %d us, p95 %d us" % [
		actors.size(), TICKS, times[TICKS / 2], times[int(TICKS * .95)]])
	for node in actors: node.free()
	quit()

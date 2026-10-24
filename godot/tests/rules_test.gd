extends SceneTree

const Rules = preload("res://scripts/world_rules.gd")
var failures := 0

func _initialize() -> void:
	var count := 0
	for biome in range(11):
		for x in range(-24, 25, 3):
			for z in range(-24, 25, 3):
				if Vector2(x, z).length() > Rules.WALK_RADIUS:
					continue
				var h: float = Rules.height(biome, x, z)
				_check(is_finite(h))
				var dx: float = (Rules.height(biome, x + .05, z) - h) / .05
				var dz: float = (Rules.height(biome, x, z + .05) - h) / .05
				_check(Vector2(dx, dz).length() < .85)
				count += 1
	var p := {"anchors": 0, "claimed": false}
	_check(not Rules.claim(p, 0))
	_check(not Rules.activate(p, -1, 0))
	_check(not Rules.activate(p, 0, 2.51))
	_check(not Rules.activate(p, 0, NAN))
	for i in range(3):
		_check(Rules.activate(p, i, 2.5))
		_check(not Rules.activate(p, i, 0))
	_check(not Rules.claim(p, 3.01))
	_check(Rules.claim(p, 3))
	_check(not Rules.claim(p, 0))
	_check(not Rules.endworld_unlocked({}))
	_check(Rules.endworld_unlocked({"hyper-dimension": p, "quantum-realms": p, "devil-haze-sky": p}))
	_check(not Rules.can_cast(1, 2))
	_check(Rules.can_cast(2, 2))
	_check(not Rules.can_cast(INF, 0))
	print(("PASS" if failures == 0 else "FAIL") + " Godot rules: %d terrain points, unique anchors/rewards, distances, cooldowns and Endworld gate" % count)
	quit(0 if failures == 0 else 1)

func _check(condition: bool) -> void:
	if not condition:
		failures += 1
		push_error("Godot terrain/progression rule failed")

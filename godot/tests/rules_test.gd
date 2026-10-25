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
	_check(Rules.level_for_xp(0) == 1 and Rules.xp_for_level(1) == 0)
	_check(Rules.xp_for_level(2) == 80 and Rules.level_for_xp(79) == 1 and Rules.level_for_xp(80) == 2)
	_check(Rules.xp_for_level(3) == 200 and Rules.level_for_xp(200) == 3)
	for level in range(1, Rules.MAX_LEVEL):
		_check(Rules.xp_for_level(level + 1) > Rules.xp_for_level(level))
		_check(Rules.level_for_xp(Rules.xp_for_level(level + 1) - 1) == level)
	_check(Rules.level_for_xp(1 << 30) == Rules.MAX_LEVEL)
	_check(Rules.max_health(1) == 100.0 and Rules.damage_scale(1) == 1.0)
	_check(Rules.max_health(99) == Rules.max_health(Rules.MAX_LEVEL) and Rules.damage_scale(-5) == 1.0)
	_check(Rules.patrol_reward(0) == 20 and Rules.patrol_reward(11) == 86)
	print(("PASS" if failures == 0 else "FAIL") + " Godot rules: %d terrain points, unique anchors/rewards, distances, cooldowns, Endworld gate and %d-level experience curve" % [count, Rules.MAX_LEVEL])
	quit(0 if failures == 0 else 1)

func _check(condition: bool) -> void:
	if not condition:
		failures += 1
		push_error("Godot terrain/progression rule failed")

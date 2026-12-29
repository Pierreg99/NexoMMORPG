extends RefCounted
## Planar leg IK in the animal's YZ plane. Each foot travels backwards at
## constant speed relative to its body during stance. The lower leg swivels
## with the stride, then the knee or elbow bends to reach the ankle.
const WALK := [.0, .23, .5, .73]
const RUN := [.0, .46, .10, .56]
const STANCE := [.61, .38]
const REACH := [.456, .672]

class Leg:
	var names: Array[String]
	var upper: Vector2
	var lower: Vector2
	var paw: Vector2
	var rest: Vector2
	var a: float
	var b: float
	var bend: float

	func _init(pos: Dictionary, side: String, front: bool) -> void:
		bend = 1.0 if front else -1.0
		for prefix in (["shoulder_", "elbow_", "wrist_", "ffoot_"] if front else ["hip_", "knee_", "hock_", "hfoot_"]):
			names.append(prefix + side)
		upper = _yz(pos[names[1]] - pos[names[0]])
		lower = _yz(pos[names[2]] - pos[names[1]])
		paw = _yz(pos[names[3]] - pos[names[2]])
		rest = upper + lower + paw
		a = upper.length()
		b = lower.length()

	func _yz(p: Vector3) -> Vector2:
		return Vector2(p.y, p.z)

	func solve(pose: Dictionary, offset: Vector2, lift: float) -> void:
		var target := rest + offset
		var swivel := rest.angle_to(target) + lift * bend * .28
		var ankle := target - paw.rotated(swivel)
		var d := maxf(.001, ankle.length())
		var angle := acos(clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)) * bend
		var hip := upper.angle_to(ankle) + angle
		var knee := lower.angle_to(ankle - upper.rotated(hip))
		pose[names[0]] = Quaternion(Vector3.RIGHT, hip)
		pose[names[1]] = Quaternion(Vector3.RIGHT, knee - hip)
		pose[names[2]] = Quaternion(Vector3.RIGHT, swivel - knee)
		pose[names[3]] = Quaternion(Vector3.RIGHT, .24 * lift - swivel)

static func legs(pos: Dictionary) -> Array[Leg]:
	return [Leg.new(pos,"l", false), Leg.new(pos,"l", true), Leg.new(pos,"r", false), Leg.new(pos,"r", true)]

static func period(spec: Dictionary, run: bool) -> float:
	return (.46 if run else .82) * sqrt(float(spec.withers) / .6)

static func speed(spec: Dictionary, run: bool) -> float:
	var index := int(run)
	return float(spec.hips) * REACH[index] / (STANCE[index] * period(spec, run))

static func stride(chains: Array[Leg], spec: Dictionary, pose: Dictionary, cycles: float, run: bool) -> float:
	var height: float = spec.withers
	var offsets := RUN if run else WALK
	var stance: float = STANCE[int(run)]
	var sweep: float = REACH[int(run)] * float(spec.hips)
	var drop := height * ((.108 if run and spec.foot == "paw" else .096 if run else .049) + (.025 if run else .009) * sin(cycles * TAU * 2.0))
	for i in 4:
		var phase := fposmod(cycles + float(offsets[i]), 1.0)
		var z := .5 - phase / stance
		var lift := 0.0
		if phase > stance:
			var u := (phase - stance) / (1.0 - stance)
			lift = sin(PI * u)
			z = smoothstep(0.0, 1.0, u) - .5
		chains[i].solve(pose, Vector2(drop + height * lift * (.24 if run else .112), z * sweep), lift)
	return -drop

static func crouch(chains: Array[Leg], pose: Dictionary, drop: float) -> void:
	for i in 4:
		# Stagger the forefeet slightly for balance.
		var step := (1.0 if i == 1 else -.56) if i % 2 == 1 else 0.0
		chains[i].solve(pose, Vector2(drop, step * drop * .84), 0.0)

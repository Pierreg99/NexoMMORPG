extends SkeletonModifier3D
## Procedural action layer applied after the imported Idle/Walk/Run clips: weapon swings and punches
## (wind-up, strike, recovery), heavy charge, guard, casting, dodge crouch, hit flinch and airborne tuck.
## Rotations are authored in the avatar's model space (+Z forward, +Y up, -X to its right) and work
## on both rig naming schemes (Scout pilots and Explorer models).

const BONES := {
	"hips": ["Hips", "pelvis"], "spine": ["Spine", "spine"], "chest": ["Chest", "chest"], "head": ["Head", "head"],
	"arm_r": ["Shoulder_R", "upperarm_r"], "fore_r": ["Arm_R", "lowerarm_r"], "arm_l": ["Shoulder_L", "upperarm_l"], "fore_l": ["Arm_L", "lowerarm_l"],
	"thigh_l": ["Leg_L", "thigh_l"], "thigh_r": ["Leg_R", "thigh_r"], "shin_l": ["Shin_L", "calf_l"], "shin_r": ["Shin_R", "calf_r"]}
const ORDER := ["hips", "spine", "chest", "head", "arm_r", "fore_r", "arm_l", "fore_l", "thigh_l", "thigh_r", "shin_l", "shin_r"]
# Wind-up and strike key poses: bone -> model-space euler (x: pitch forward, y: yaw toward the left, z: roll toward the left).
const ATTACKS := {
	"punch_r": [{"chest": Vector3(0, -.35, 0), "arm_r": Vector3(-.35, 0, -.15), "fore_r": Vector3(-1.6, 0, 0)},
		{"chest": Vector3(.08, .35, 0), "arm_r": Vector3(-1.5, .1, 0), "fore_r": Vector3(-.1, 0, 0)}],
	"punch_l": [{"chest": Vector3(0, .35, 0), "arm_l": Vector3(-.35, 0, .15), "fore_l": Vector3(-1.6, 0, 0)},
		{"chest": Vector3(.08, -.35, 0), "arm_l": Vector3(-1.5, -.1, 0), "fore_l": Vector3(-.1, 0, 0)}],
	"uppercut": [{"spine": Vector3(.25, 0, 0), "chest": Vector3(.15, -.3, 0), "arm_r": Vector3(-.2, 0, -.2), "fore_r": Vector3(-1.9, 0, 0)},
		{"spine": Vector3(-.15, 0, 0), "chest": Vector3(-.2, .25, 0), "arm_r": Vector3(-2.5, 0, 0), "fore_r": Vector3(-.6, 0, 0)}],
	"slash_r": [{"chest": Vector3(0, -.65, 0), "arm_r": Vector3(-.5, 0, -1.3), "fore_r": Vector3(-.8, 0, 0)},
		{"chest": Vector3(.1, .55, 0), "arm_r": Vector3(-1.4, .2, .35), "fore_r": Vector3(-.2, 0, 0)}],
	"slash_l": [{"chest": Vector3(0, .6, 0), "arm_r": Vector3(-1.1, 0, .7), "fore_r": Vector3(-1.2, 0, 0)},
		{"chest": Vector3(.1, -.55, 0), "arm_r": Vector3(-1.2, 0, -1.2), "fore_r": Vector3(-.2, 0, 0)}],
	"overhead": [{"spine": Vector3(-.15, 0, 0), "chest": Vector3(-.2, -.2, 0), "arm_r": Vector3(-2.7, 0, 0), "fore_r": Vector3(-.5, 0, 0), "arm_l": Vector3(-2.2, 0, 0)},
		{"spine": Vector3(.25, 0, 0), "chest": Vector3(.35, 0, 0), "arm_r": Vector3(-.7, 0, 0), "fore_r": Vector3(-.1, 0, 0), "arm_l": Vector3(-.6, 0, 0)}],
	"sweep": [{"chest": Vector3(0, -.8, 0), "spine": Vector3(.1, -.25, 0), "arm_r": Vector3(-.7, 0, -1.2), "arm_l": Vector3(-.9, 0, -.3), "fore_l": Vector3(-1.0, 0, 0)},
		{"chest": Vector3(.1, .75, 0), "spine": Vector3(.1, .25, 0), "arm_r": Vector3(-1.3, 0, .6), "arm_l": Vector3(-1.2, 0, .9), "fore_l": Vector3(-.4, 0, 0)}],
	"thrust": [{"chest": Vector3(-.1, -.4, 0), "arm_r": Vector3(-.6, 0, -.3), "fore_r": Vector3(-1.5, 0, 0), "arm_l": Vector3(-.9, 0, 0), "fore_l": Vector3(-1.2, 0, 0)},
		{"spine": Vector3(.2, 0, 0), "chest": Vector3(.2, .2, 0), "arm_r": Vector3(-1.55, 0, 0), "fore_r": Vector3(0, 0, 0), "arm_l": Vector3(-1.4, 0, 0), "fore_l": Vector3(-.2, 0, 0)}],
	"heavy": [{"spine": Vector3(-.1, -.3, 0), "chest": Vector3(-.25, -.7, 0), "arm_r": Vector3(-2.4, 0, -.5), "fore_r": Vector3(-.6, 0, 0), "arm_l": Vector3(-1.9, 0, -.3)},
		{"spine": Vector3(.3, .3, 0), "chest": Vector3(.4, .6, 0), "arm_r": Vector3(-.8, 0, .4), "fore_r": Vector3(-.1, 0, 0), "arm_l": Vector3(-.7, 0, .3)}],
}
const GUARD := {"chest": Vector3(.1, -.15, 0), "arm_l": Vector3(-1.35, 0, .25), "fore_l": Vector3(-1.3, 0, 0), "arm_r": Vector3(-.9, 0, -.2), "fore_r": Vector3(-1.2, 0, 0)}
const CAST := {"chest": Vector3(-.15, 0, 0), "head": Vector3(-.2, 0, 0), "arm_r": Vector3(-1.7, 0, .2), "fore_r": Vector3(-.3, 0, 0), "arm_l": Vector3(-1.7, 0, -.2), "fore_l": Vector3(-.3, 0, 0)}
const DODGE := {"spine": Vector3(.5, 0, 0), "chest": Vector3(.3, 0, 0), "arm_r": Vector3(-.6, 0, -.3), "arm_l": Vector3(-.6, 0, .3),
	"thigh_l": Vector3(-1.0, 0, 0), "thigh_r": Vector3(-.7, 0, 0), "shin_l": Vector3(1.4, 0, 0), "shin_r": Vector3(1.2, 0, 0)}
const FLINCH := {"spine": Vector3(-.35, 0, 0), "chest": Vector3(-.25, 0, 0), "head": Vector3(-.3, 0, 0), "arm_r": Vector3(0, 0, -.5), "arm_l": Vector3(0, 0, .5)}
const AIR := {"thigh_l": Vector3(-.75, 0, 0), "thigh_r": Vector3(-.35, 0, 0), "shin_l": Vector3(1.1, 0, 0), "shin_r": Vector3(.8, 0, 0), "arm_r": Vector3(0, 0, -.45), "arm_l": Vector3(0, 0, .45)}

## Set by the game every frame.
var model_root: Node3D
var attack := ""
var phase := 0.0
var windup := .3
var strike := .55
var charge := 0.0
var guard := 0.0
var cast := 0.0
var dodge := 0.0
var flinch := 0.0
var air := 0.0
var bones := {}

func _ready() -> void:
	resolve()

func resolve() -> void:
	var skeleton := get_skeleton()
	bones.clear()
	if skeleton == null: return
	for key in BONES:
		for name in BONES[key]:
			var index := skeleton.find_bone(name)
			if index >= 0:
				bones[key] = index
				break

## Pose weights for the current frame: wind-up, strike and recovery blend from rest through the key poses.
func current_pose() -> Dictionary:
	var pose := {}
	if not attack.is_empty() and ATTACKS.has(attack):
		var keys: Array = ATTACKS[attack]
		var held: Dictionary = keys[0]
		var hit: Dictionary = keys[1]
		if attack == "heavy" and phase <= 0.0:
			_add(pose, held, .35 + charge * .65)
		elif phase < windup:
			_add(pose, held, ease(phase / windup, .6))
		elif phase < strike:
			var t := ease((phase - windup) / (strike - windup), .4)
			_add(pose, held, 1 - t)
			_add(pose, hit, t)
		else:
			_add(pose, hit, 1 - ease((phase - strike) / maxf(.001, 1 - strike), 1.6))
	_add(pose, GUARD, guard)
	_add(pose, CAST, cast)
	_add(pose, DODGE, dodge)
	_add(pose, FLINCH, flinch)
	_add(pose, AIR, air * (1 - dodge))
	return pose

static func _add(pose: Dictionary, source: Dictionary, weight: float) -> void:
	if weight <= .001: return
	for key in source: pose[key] = pose.get(key, Vector3.ZERO) + source[key] * weight

func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null or not is_instance_valid(model_root): return
	if bones.is_empty(): resolve()
	var pose := current_pose()
	if pose.is_empty(): return
	# Change of basis from the avatar's model space into skeleton space (glTF rigs may be rotated).
	var to_skeleton: Basis = (skeleton.global_basis.orthonormalized().inverse() * model_root.global_basis.orthonormalized())
	var from_skeleton := to_skeleton.inverse()
	for key in ORDER:
		if not pose.has(key) or not bones.has(key): continue
		var angles: Vector3 = pose[key]
		if angles.length_squared() < 1e-6: continue
		var bone: int = bones[key]
		var global := skeleton.get_bone_global_pose(bone)
		var turn := to_skeleton * Basis.from_euler(angles, EULER_ORDER_YXZ) * from_skeleton
		var target := turn * global.basis.orthonormalized()
		var parent := skeleton.get_bone_parent(bone)
		var local := target if parent < 0 else skeleton.get_bone_global_pose(parent).basis.orthonormalized().inverse() * target
		skeleton.set_bone_pose_rotation(bone, local.get_rotation_quaternion())

## Largest bone offset this frame (radians); used by tests to confirm the layer reaches the rig.
func strength() -> float:
	var largest := 0.0
	for value in current_pose().values(): largest = maxf(largest, (value as Vector3).length())
	return largest

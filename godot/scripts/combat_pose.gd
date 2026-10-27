extends SkeletonModifier3D
## Procedural action layer applied after the imported Idle/Walk/Run clips: weapon swings and punches
## (wind-up, strike, recovery), heavy charge, guard, casting, dodge crouch, hit flinch and airborne tuck.
## Rotations are authored in the avatar's model space (+Z forward, +Y up, -X to its right) and work
## on both rig naming schemes (Scout pilots and Explorer models).

const BONES := {
	"hips": ["Hips", "pelvis"], "spine": ["Spine", "spine"], "chest": ["Chest", "chest"], "head": ["Head", "head"],
	"arm_r": ["Shoulder_R", "upperarm_r"], "fore_r": ["Arm_R", "lowerarm_r"], "arm_l": ["Shoulder_L", "upperarm_l"], "fore_l": ["Arm_L", "lowerarm_l"],
	"thigh_l": ["Leg_L", "thigh_l"], "thigh_r": ["Leg_R", "thigh_r"], "shin_l": ["Shin_L", "calf_l"], "shin_r": ["Shin_R", "calf_r"],
	"hand_r": ["Hand_R", "hand_r"]}
const ORDER := ["hips", "spine", "chest", "head", "arm_r", "fore_r", "hand_r", "arm_l", "fore_l", "thigh_l", "thigh_r", "shin_l", "shin_r"]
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
	"thrust": [{"chest": Vector3(-.1, -.4, 0), "arm_r": Vector3(-.6, 0, -.3), "fore_r": Vector3(-1.5, 0, 0), "hand_r": Vector3(1.35, 0, 0), "arm_l": Vector3(-.9, 0, 0), "fore_l": Vector3(-1.2, 0, 0)},
		{"spine": Vector3(.2, 0, 0), "chest": Vector3(.2, .2, 0), "arm_r": Vector3(-1.55, 0, 0), "fore_r": Vector3(0, 0, 0), "hand_r": Vector3(1.4, 0, 0), "arm_l": Vector3(-1.4, 0, 0), "fore_l": Vector3(-.2, 0, 0)}],
	"heavy": [{"spine": Vector3(-.1, -.3, 0), "chest": Vector3(-.25, -.7, 0), "arm_r": Vector3(-2.4, 0, -.5), "fore_r": Vector3(-.6, 0, 0), "arm_l": Vector3(-1.9, 0, -.3)},
		{"spine": Vector3(.3, .3, 0), "chest": Vector3(.4, .6, 0), "arm_r": Vector3(-.8, 0, .4), "fore_r": Vector3(-.1, 0, 0), "arm_l": Vector3(-.7, 0, .3)}],
}
# Cast animations, one per ability, class skill and Overdrive: wind-up and release key poses, timings
# (wind-up end, release, end in seconds), how far the body drops (negative rises) and whole-body spins.
const CASTS := {
	# The nine abilities.
	"ability_0": {"t": [.25, .45, 1.0], "drop": [0.0, .35], "keys": [{"spine": Vector3(-.15, 0, 0), "chest": Vector3(-.2, 0, 0), "arm_r": Vector3(-2.8, 0, -.2), "fore_r": Vector3(-.6, 0, 0), "arm_l": Vector3(-2.8, 0, .2), "fore_l": Vector3(-.6, 0, 0)},
		{"spine": Vector3(.5, 0, 0), "chest": Vector3(.35, 0, 0), "head": Vector3(.2, 0, 0), "arm_r": Vector3(-.9, 0, .1), "fore_r": Vector3(-.2, 0, 0), "arm_l": Vector3(-.9, 0, -.1), "fore_l": Vector3(-.2, 0, 0), "thigh_l": Vector3(-1.2, 0, 0), "shin_l": Vector3(1.3, 0, 0), "thigh_r": Vector3(.2, 0, 0), "shin_r": Vector3(1.5, 0, 0)}]},
	"ability_1": {"t": [.3, .45, .95], "drop": [.05, .1], "keys": [{"chest": Vector3(0, .7, 0), "spine": Vector3(0, .3, 0), "arm_r": Vector3(-.8, 0, .9), "fore_r": Vector3(-.4, 0, 0), "arm_l": Vector3(-.6, 0, 1.1), "fore_l": Vector3(-.3, 0, 0)},
		{"chest": Vector3(.1, -.3, 0), "arm_r": Vector3(-1.55, 0, .15), "arm_l": Vector3(-1.55, 0, -.15), "thigh_l": Vector3(-.5, 0, 0), "shin_l": Vector3(.5, 0, 0)}]},
	"ability_2": {"t": [.3, .5, 1.1], "drop": [.05, 0.0], "keys": [{"chest": Vector3(.2, 0, 0), "head": Vector3(.25, 0, 0), "arm_r": Vector3(-1.4, 0, .6), "fore_r": Vector3(-1.2, 0, 0), "arm_l": Vector3(-1.4, 0, -.6), "fore_l": Vector3(-1.2, 0, 0)},
		{"chest": Vector3(-.25, 0, 0), "head": Vector3(-.2, 0, 0), "arm_r": Vector3(-.3, 0, -1.4), "arm_l": Vector3(-.3, 0, 1.4)}]},
	"ability_3": {"t": [.3, .5, 1.1], "drop": [0.0, .45], "keys": [{"chest": Vector3(-.2, 0, 0), "arm_r": Vector3(-2.6, 0, -.1), "fore_r": Vector3(-.2, 0, 0)},
		{"spine": Vector3(.6, 0, 0), "chest": Vector3(.4, 0, 0), "arm_r": Vector3(-.6, 0, 0), "arm_l": Vector3(-.2, 0, .4), "thigh_r": Vector3(-1.4, 0, 0), "shin_r": Vector3(1.5, 0, 0), "thigh_l": Vector3(.4, 0, 0), "shin_l": Vector3(1.9, 0, 0)}]},
	"ability_4": {"t": [.06, .16, .45], "drop": [.15, .2], "keys": [{"spine": Vector3(.6, 0, 0), "chest": Vector3(.3, 0, 0), "arm_r": Vector3(.6, 0, -.2), "arm_l": Vector3(.6, 0, .2), "thigh_l": Vector3(-.8, 0, 0), "shin_l": Vector3(.9, 0, 0)},
		{"spine": Vector3(.7, 0, 0), "chest": Vector3(.2, 0, 0), "arm_r": Vector3(.9, 0, -.3), "arm_l": Vector3(.9, 0, .3), "thigh_l": Vector3(-1.2, 0, 0), "shin_l": Vector3(.6, 0, 0), "thigh_r": Vector3(.6, 0, 0)}]},
	"ability_5": {"t": [.3, .55, 1.1], "drop": [0.0, .05], "keys": [{"chest": Vector3(.1, 0, 0), "arm_r": Vector3(-1.6, 0, -.3), "arm_l": Vector3(-1.6, 0, .3)},
		{"chest": Vector3(-.3, 0, 0), "spine": Vector3(-.2, 0, 0), "arm_r": Vector3(-.5, 0, -.2), "fore_r": Vector3(-2.0, 0, 0), "arm_l": Vector3(-.5, 0, .2), "fore_l": Vector3(-2.0, 0, 0)}]},
	"ability_6": {"t": [.12, .3, .7], "drop": [.25, -.3], "keys": [{"spine": Vector3(.4, 0, 0), "arm_r": Vector3(.7, 0, 0), "arm_l": Vector3(.7, 0, 0), "thigh_l": Vector3(-.6, 0, 0), "thigh_r": Vector3(-.6, 0, 0), "shin_l": Vector3(1.0, 0, 0), "shin_r": Vector3(1.0, 0, 0)},
		{"spine": Vector3(.3, 0, 0), "arm_r": Vector3(-1.2, 0, 0), "fore_r": Vector3(-1.0, 0, 0), "arm_l": Vector3(-1.2, 0, 0), "fore_l": Vector3(-1.0, 0, 0), "thigh_l": Vector3(-1.4, 0, 0), "thigh_r": Vector3(-1.4, 0, 0), "shin_l": Vector3(1.8, 0, 0), "shin_r": Vector3(1.8, 0, 0)}]},
	"ability_7": {"t": [.2, .3, .8], "drop": [0.0, 0.0], "keys": [{"head": Vector3(-.2, 0, 0), "arm_r": Vector3(-2.9, 0, -.1), "fore_r": Vector3(-.3, 0, 0)},
		{"chest": Vector3(.15, -.2, 0), "arm_r": Vector3(-1.2, 0, -.2), "fore_r": Vector3(-.2, 0, 0)}]},
	"ability_8": {"t": [.35, .45, 1.1], "drop": [.3, -.05], "keys": [{"spine": Vector3(.5, 0, 0), "chest": Vector3(.4, 0, 0), "arm_r": Vector3(-1.0, 0, .9), "fore_r": Vector3(-1.6, 0, 0), "arm_l": Vector3(-1.0, 0, -.9), "fore_l": Vector3(-1.6, 0, 0), "thigh_l": Vector3(-.7, 0, 0), "thigh_r": Vector3(-.7, 0, 0), "shin_l": Vector3(1.3, 0, 0), "shin_r": Vector3(1.3, 0, 0)},
		{"spine": Vector3(-.3, 0, 0), "chest": Vector3(-.35, 0, 0), "head": Vector3(-.3, 0, 0), "arm_r": Vector3(-.6, 0, -1.6), "arm_l": Vector3(-.6, 0, 1.6), "thigh_l": Vector3(0, 0, .35), "thigh_r": Vector3(0, 0, -.35)}]},
	# The eighteen class skills.
	"class_Guardian": {"t": [.25, .4, .9], "drop": [.05, .15], "keys": [{"chest": Vector3(0, -.4, 0), "arm_l": Vector3(-1.35, 0, .25), "fore_l": Vector3(-1.3, 0, 0), "thigh_r": Vector3(.3, 0, 0)},
		{"spine": Vector3(.25, 0, 0), "chest": Vector3(.2, .3, 0), "arm_l": Vector3(-1.6, 0, -.1), "fore_l": Vector3(-.5, 0, 0), "thigh_l": Vector3(-.9, 0, 0), "shin_l": Vector3(.6, 0, 0)}]},
	"class_Mage": {"t": [.45, .6, 1.2], "drop": [0.0, .2], "keys": [{"chest": Vector3(-.25, 0, 0), "head": Vector3(-.4, 0, 0), "arm_r": Vector3(-2.9, 0, .35), "fore_r": Vector3(-.9, 0, 0), "arm_l": Vector3(-2.9, 0, -.35), "fore_l": Vector3(-.9, 0, 0)},
		{"spine": Vector3(.35, 0, 0), "chest": Vector3(.3, 0, 0), "arm_r": Vector3(-.7, 0, .2), "arm_l": Vector3(-.7, 0, -.2)}]},
	"class_Support": {"t": [.3, .45, 1.0], "drop": [0.0, 0.0], "keys": [{"head": Vector3(-.3, 0, 0), "arm_r": Vector3(-2.4, 0, -.5), "arm_l": Vector3(-.3, 0, 1.2)},
		{"chest": Vector3(-.3, 0, 0), "arm_r": Vector3(-2.6, 0, -.9), "arm_l": Vector3(-2.6, 0, .9)}]},
	"class_Artisan": {"t": [.25, .35, .9], "drop": [0.0, 0.0], "keys": [{"arm_r": Vector3(-2.0, 0, -.9), "fore_r": Vector3(-2.2, 0, 0), "chest": Vector3(0, -.2, 0)},
		{"chest": Vector3(0, .25, 0), "arm_r": Vector3(-1.6, 0, 0), "arm_l": Vector3(-.3, 0, .6), "fore_l": Vector3(-1.8, 0, 0)}]},
	"class_Duelist": {"t": [.15, .4, .75], "drop": [.15, .2], "spin": 1.0, "keys": [{"chest": Vector3(0, -.8, 0), "arm_r": Vector3(-.4, 0, -1.4), "thigh_l": Vector3(-.7, 0, 0), "shin_l": Vector3(.8, 0, 0)},
		{"chest": Vector3(.1, .5, 0), "arm_r": Vector3(-1.5, 0, .4), "thigh_l": Vector3(-1.1, 0, 0), "thigh_r": Vector3(.5, 0, 0)}]},
	"class_Healer": {"t": [.4, .6, 1.2], "drop": [0.0, -.05], "keys": [{"chest": Vector3(.1, 0, 0), "head": Vector3(.3, 0, 0), "arm_r": Vector3(-1.2, 0, .7), "fore_r": Vector3(-1.7, 0, 0), "arm_l": Vector3(-1.2, 0, -.7), "fore_l": Vector3(-1.7, 0, 0)},
		{"chest": Vector3(-.3, 0, 0), "head": Vector3(-.35, 0, 0), "arm_r": Vector3(-2.6, 0, -.6), "fore_r": Vector3(-.1, 0, 0), "arm_l": Vector3(-2.6, 0, .6), "fore_l": Vector3(-.1, 0, 0)}]},
	"class_Tracker": {"t": [.3, .42, .9], "drop": [0.0, .08], "keys": [{"spine": Vector3(-.1, 0, 0), "chest": Vector3(0, -.7, 0), "arm_r": Vector3(-2.3, 0, -1.1), "fore_r": Vector3(-1.2, 0, 0), "arm_l": Vector3(-1.3, 0, .3)},
		{"spine": Vector3(.25, 0, 0), "chest": Vector3(.2, .5, 0), "arm_r": Vector3(-1.1, 0, .6), "fore_r": Vector3(-.1, 0, 0), "thigh_l": Vector3(-.6, 0, 0)}]},
	"class_Summoner": {"t": [.35, .6, 1.3], "drop": [0.0, -.05], "keys": [{"arm_r": Vector3(-.5, 0, -.9), "fore_r": Vector3(-.8, 0, 0), "arm_l": Vector3(-.5, 0, .9), "fore_l": Vector3(-.8, 0, 0)},
		{"chest": Vector3(-.2, 0, 0), "head": Vector3(-.25, 0, 0), "arm_r": Vector3(-2.2, 0, -.3), "fore_r": Vector3(-.6, 0, 0), "arm_l": Vector3(-1.9, 0, .5)}]},
	"class_Collector": {"t": [.3, .5, 1.0], "drop": [0.0, .05], "keys": [{"arm_r": Vector3(-1.5, 0, -.6), "arm_l": Vector3(-1.5, 0, .6)},
		{"chest": Vector3(-.2, 0, 0), "spine": Vector3(-.15, 0, 0), "arm_r": Vector3(-1.0, 0, .3), "fore_r": Vector3(-1.6, 0, 0), "arm_l": Vector3(-1.0, 0, -.3), "fore_l": Vector3(-1.6, 0, 0), "thigh_r": Vector3(.3, 0, 0)}]},
	"class_Scout": {"t": [.15, .25, .6], "drop": [.35, .1], "keys": [{"spine": Vector3(.7, 0, 0), "chest": Vector3(.3, 0, 0), "arm_r": Vector3(.5, 0, 0), "arm_l": Vector3(-.8, 0, 0), "thigh_l": Vector3(-1.0, 0, 0), "shin_l": Vector3(1.2, 0, 0), "thigh_r": Vector3(.3, 0, 0), "shin_r": Vector3(1.0, 0, 0)},
		{"spine": Vector3(.5, 0, 0), "arm_r": Vector3(-1.2, 0, 0), "arm_l": Vector3(.8, 0, 0), "thigh_l": Vector3(.5, 0, 0), "thigh_r": Vector3(-1.1, 0, 0), "shin_r": Vector3(.6, 0, 0)}]},
	"class_Berserker": {"t": [.2, .3, 1.3], "drop": [.1, .05], "spin": 3.0, "keys": [{"chest": Vector3(0, .9, 0), "arm_r": Vector3(-.8, 0, -1.5), "arm_l": Vector3(-.8, 0, 1.5)},
		{"spine": Vector3(.15, 0, 0), "arm_r": Vector3(-.2, 0, -1.5), "arm_l": Vector3(-.2, 0, 1.5)}]},
	"class_Paladin": {"t": [.45, .6, 1.3], "drop": [.45, .5], "keys": [{"head": Vector3(-.4, 0, 0), "arm_r": Vector3(-3.0, 0, -.1), "fore_r": Vector3(-.1, 0, 0), "arm_l": Vector3(-1.2, 0, -.6), "fore_l": Vector3(-1.6, 0, 0), "thigh_r": Vector3(-1.5, 0, 0), "shin_r": Vector3(1.6, 0, 0), "thigh_l": Vector3(.3, 0, 0), "shin_l": Vector3(1.9, 0, 0)},
		{"spine": Vector3(.5, 0, 0), "chest": Vector3(.4, 0, 0), "head": Vector3(.2, 0, 0), "arm_r": Vector3(-.8, 0, .1), "arm_l": Vector3(-1.2, 0, -.6), "fore_l": Vector3(-1.6, 0, 0), "thigh_r": Vector3(-1.5, 0, 0), "shin_r": Vector3(1.6, 0, 0), "thigh_l": Vector3(.3, 0, 0), "shin_l": Vector3(1.9, 0, 0)}]},
	"class_Necromancer": {"t": [.3, .45, 1.0], "drop": [0.0, -.05], "keys": [{"chest": Vector3(.15, 0, 0), "head": Vector3(.1, 0, 0), "arm_r": Vector3(-1.6, 0, -.1), "fore_r": Vector3(-.4, 0, 0), "arm_l": Vector3(-1.2, 0, .4)},
		{"spine": Vector3(-.25, 0, 0), "chest": Vector3(-.35, 0, 0), "head": Vector3(-.3, 0, 0), "arm_r": Vector3(-2.4, 0, -.6), "fore_r": Vector3(-1.4, 0, 0)}]},
	"class_Elementarist": {"t": [.35, .6, 1.2], "drop": [0.0, 0.0], "spin": .25, "keys": [{"chest": Vector3(0, -.4, 0), "arm_r": Vector3(-2.8, 0, -.5), "arm_l": Vector3(-.4, 0, 1.0)},
		{"spine": Vector3(.1, 0, 0), "chest": Vector3(0, .4, 0), "arm_r": Vector3(-.4, 0, -1.0), "arm_l": Vector3(-2.8, 0, .5)}]},
	"class_Shadowblade": {"t": [.2, .3, .7], "drop": [.35, .15], "keys": [{"spine": Vector3(.6, 0, 0), "chest": Vector3(.4, 0, 0), "arm_r": Vector3(-1.4, 0, .8), "fore_r": Vector3(-1.3, 0, 0), "arm_l": Vector3(-1.4, 0, -.8), "fore_l": Vector3(-1.3, 0, 0), "thigh_l": Vector3(-.9, 0, 0), "thigh_r": Vector3(-.9, 0, 0), "shin_l": Vector3(1.4, 0, 0), "shin_r": Vector3(1.4, 0, 0)},
		{"spine": Vector3(.2, 0, 0), "arm_r": Vector3(-.6, 0, -1.2), "arm_l": Vector3(-.6, 0, 1.2), "thigh_l": Vector3(-1.2, 0, 0), "thigh_r": Vector3(.5, 0, 0)}]},
	"class_Ranger": {"t": [.5, .6, 1.1], "drop": [0.0, 0.0], "keys": [{"chest": Vector3(-.35, -.6, 0), "head": Vector3(-.5, 0, 0), "arm_l": Vector3(-2.6, 0, .2), "arm_r": Vector3(-2.2, 0, -.6), "fore_r": Vector3(-2.2, 0, 0)},
		{"chest": Vector3(-.35, -.6, 0), "head": Vector3(-.5, 0, 0), "arm_l": Vector3(-2.6, 0, .2), "arm_r": Vector3(-2.0, 0, -1.2), "fore_r": Vector3(-.6, 0, 0)}]},
	"class_Chronomancer": {"t": [.3, .6, 1.2], "drop": [0.0, 0.0], "keys": [{"head": Vector3(.1, 0, 0), "arm_r": Vector3(-1.6, 0, 0), "fore_r": Vector3(-.3, 0, 0), "arm_l": Vector3(-.5, 0, .4)},
		{"chest": Vector3(0, .9, 0), "arm_r": Vector3(-1.6, 0, -1.0), "arm_l": Vector3(-2.3, 0, .8), "fore_l": Vector3(-.8, 0, 0)}]},
	"class_DragonKnight": {"t": [.35, .5, 1.4], "drop": [0.0, .1], "keys": [{"spine": Vector3(-.3, 0, 0), "chest": Vector3(-.45, 0, 0), "head": Vector3(-.5, 0, 0), "arm_r": Vector3(-.4, 0, -1.2), "arm_l": Vector3(-.4, 0, 1.2), "thigh_r": Vector3(.3, 0, 0)},
		{"spine": Vector3(.3, 0, 0), "chest": Vector3(.35, 0, 0), "head": Vector3(.25, 0, 0), "arm_r": Vector3(-1.7, 0, -.4), "arm_l": Vector3(-1.7, 0, .4), "thigh_l": Vector3(-.8, 0, 0), "shin_l": Vector3(.6, 0, 0)}]},
	# The four Overdrives.
	"ult_gravityWell": {"t": [.45, .6, 1.3], "drop": [-.1, .3], "keys": [{"head": Vector3(-.4, 0, 0), "arm_r": Vector3(-3.0, 0, .3), "fore_r": Vector3(-.6, 0, 0), "arm_l": Vector3(-3.0, 0, -.3), "fore_l": Vector3(-.6, 0, 0)},
		{"spine": Vector3(.5, 0, 0), "chest": Vector3(.3, 0, 0), "arm_r": Vector3(-.5, 0, .1), "fore_r": Vector3(-.3, 0, 0), "arm_l": Vector3(-.5, 0, -.1), "fore_l": Vector3(-.3, 0, 0), "thigh_l": Vector3(-.8, 0, 0), "shin_l": Vector3(1.0, 0, 0), "thigh_r": Vector3(-.3, 0, 0), "shin_r": Vector3(1.3, 0, 0)}]},
	"ult_chronoStasis": {"t": [.4, .6, 1.3], "drop": [0.0, .05], "keys": [{"chest": Vector3(-.2, 0, 0), "arm_r": Vector3(-1.5, 0, -1.4), "arm_l": Vector3(-1.5, 0, 1.4)},
		{"chest": Vector3(.15, 0, 0), "head": Vector3(.2, 0, 0), "arm_r": Vector3(-1.3, 0, .8), "fore_r": Vector3(-1.6, 0, 0), "arm_l": Vector3(-1.3, 0, -.8), "fore_l": Vector3(-1.6, 0, 0)}]},
	"ult_orbitalLance": {"t": [.5, .65, 1.3], "drop": [0.0, 0.0], "keys": [{"head": Vector3(-.6, 0, 0), "chest": Vector3(-.3, 0, 0), "arm_r": Vector3(-3.0, 0, 0), "arm_l": Vector3(-2.6, 0, .4), "fore_l": Vector3(-1.0, 0, 0)},
		{"chest": Vector3(.2, .2, 0), "arm_r": Vector3(-1.4, 0, -.1), "arm_l": Vector3(-1.0, 0, .3), "fore_l": Vector3(-1.4, 0, 0)}]},
	"ult_nexusWings": {"t": [.35, .55, 1.4], "drop": [.2, -.35], "keys": [{"spine": Vector3(.4, 0, 0), "chest": Vector3(.3, 0, 0), "arm_r": Vector3(-.8, 0, .9), "fore_r": Vector3(-1.4, 0, 0), "arm_l": Vector3(-.8, 0, -.9), "fore_l": Vector3(-1.4, 0, 0), "thigh_l": Vector3(-.6, 0, 0), "thigh_r": Vector3(-.6, 0, 0), "shin_l": Vector3(1.0, 0, 0), "shin_r": Vector3(1.0, 0, 0)},
		{"spine": Vector3(-.25, 0, 0), "chest": Vector3(-.4, 0, 0), "head": Vector3(-.45, 0, 0), "arm_r": Vector3(-1.2, 0, -1.6), "arm_l": Vector3(-1.2, 0, 1.6)}]},
}
const GUARD := {"chest": Vector3(.1, -.15, 0), "arm_l": Vector3(-1.35, 0, .25), "fore_l": Vector3(-1.3, 0, 0), "arm_r": Vector3(-.9, 0, -.2), "fore_r": Vector3(-1.2, 0, 0)}
const CAST := {"chest": Vector3(-.15, 0, 0), "head": Vector3(-.2, 0, 0), "arm_r": Vector3(-1.7, 0, .2), "fore_r": Vector3(-.3, 0, 0), "arm_l": Vector3(-1.7, 0, -.2), "fore_l": Vector3(-.3, 0, 0)}
const DODGE := {"spine": Vector3(.5, 0, 0), "chest": Vector3(.3, 0, 0), "arm_r": Vector3(-.6, 0, -.3), "arm_l": Vector3(-.6, 0, .3),
	"thigh_l": Vector3(-1.0, 0, 0), "thigh_r": Vector3(-.7, 0, 0), "shin_l": Vector3(1.4, 0, 0), "shin_r": Vector3(1.2, 0, 0)}
const FLINCH := {"spine": Vector3(-.35, 0, 0), "chest": Vector3(-.25, 0, 0), "head": Vector3(-.3, 0, 0), "arm_r": Vector3(0, 0, -.5), "arm_l": Vector3(0, 0, .5)}
const AIR := {"thigh_l": Vector3(-.75, 0, 0), "thigh_r": Vector3(-.35, 0, 0), "shin_l": Vector3(1.1, 0, 0), "shin_r": Vector3(.8, 0, 0), "arm_r": Vector3(0, 0, -.45), "arm_l": Vector3(0, 0, .45)}
## In the dragon saddle: thighs forward astride, knees bent, hands forward on the horns.
const RIDE := {"thigh_l": Vector3(-1.4, 0, .22), "thigh_r": Vector3(-1.4, 0, -.22), "shin_l": Vector3(1.45, 0, 0), "shin_r": Vector3(1.45, 0, 0),
	"chest": Vector3(.18, 0, 0), "arm_r": Vector3(-.95, 0, .12), "fore_r": Vector3(-.55, 0, 0), "arm_l": Vector3(-.95, 0, -.12), "fore_l": Vector3(-.55, 0, 0)}
## Climbing: arms reaching up the face, one knee drawn up.
const CLIMB := {"chest": Vector3(.22, 0, 0), "arm_r": Vector3(-2.7, 0, .1), "fore_r": Vector3(-.35, 0, 0), "arm_l": Vector3(-2.2, 0, -.1), "fore_l": Vector3(-.6, 0, 0),
	"thigh_l": Vector3(-.95, 0, 0), "shin_l": Vector3(1.3, 0, 0), "thigh_r": Vector3(-.25, 0, 0), "shin_r": Vector3(.5, 0, 0)}
## Sliding: leaning back on the heels, lead leg out, arms wide for balance.
const SLIDE := {"spine": Vector3(-.25, 0, 0), "thigh_l": Vector3(-1.25, 0, 0), "shin_l": Vector3(.35, 0, 0), "thigh_r": Vector3(-.55, 0, 0), "shin_r": Vector3(1.55, 0, 0),
	"arm_r": Vector3(-.3, 0, -1.05), "arm_l": Vector3(-.3, 0, 1.05)}

## Set by the game every frame.
var model_root: Node3D
var attack := ""
var phase := 0.0
var windup := .3
var strike := .55
var charge := 0.0
var guard := 0.0
var cast := 0.0
## Named cast animation (CASTS) and seconds since it began; empty plays the plain CAST blend.
var cast_style := ""
var cast_time := 99.0
var dodge := 0.0
var flinch := 0.0
var air := 0.0
var ride := 0.0
var climb := 0.0
var slide := 0.0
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
	if CASTS.has(cast_style) and cast_time < float(CASTS[cast_style].t[2]): _cast_pose(pose, CASTS[cast_style], cast_time)
	else: _add(pose, CAST, cast)
	_add(pose, DODGE, dodge)
	_add(pose, FLINCH, flinch)
	_add(pose, AIR, air * (1 - dodge) * (1 - ride) * (1 - climb))
	_add(pose, RIDE, ride)
	_add(pose, CLIMB, climb)
	_add(pose, SLIDE, slide)
	return pose

## Wind-up, release and recovery weights of a cast at `t` seconds: [wind-up key, release key, progress].
static func cast_weights(spec: Dictionary, t: float) -> Vector3:
	var times: Array = spec.t
	var wind := float(times[0])
	var release := float(times[1])
	var finish := float(times[2])
	if t < 0.0 or t >= finish: return Vector3.ZERO
	if t < wind: return Vector3(ease(t / wind, .6), 0, 0)
	if t < release:
		var k := ease((t - wind) / (release - wind), .4)
		return Vector3(1.0 - k, k, (t - wind) / (finish - wind))
	# Hold the release a moment, then recover to the locomotion clip.
	var hold := release + (finish - release) * .35
	var fade := 1.0 if t < hold else 1.0 - ease((t - hold) / (finish - hold), 1.6)
	return Vector3(0, fade, (t - wind) / (finish - wind))

func _cast_pose(pose: Dictionary, spec: Dictionary, t: float) -> void:
	var w := cast_weights(spec, t)
	_add(pose, spec.keys[0], w.x)
	_add(pose, spec.keys[1], w.y)
	var spin := float(spec.get("spin", 0.0))
	if spin != 0.0 and w.z > 0.0: pose["hips"] = pose.get("hips", Vector3.ZERO) + Vector3(0, TAU * spin * ease(clampf(w.z, 0, 1), -1.4), 0)

## How far the avatar sinks (positive) or rises during the current cast, in metres.
func cast_drop() -> float:
	if not CASTS.has(cast_style): return 0.0
	var spec: Dictionary = CASTS[cast_style]
	var w := cast_weights(spec, cast_time)
	return float(spec.drop[0]) * w.x + float(spec.drop[1]) * w.y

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

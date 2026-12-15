extends RefCounted

# Local palm targets for the two poses, right hand first. The bind pose is the rest pose.
const PREP := {
	"dart": [Vector3(-.72, 1.79, .04), Vector3(.41, 1.14, .53)],
	"coconut": [Vector3(-.29, 1.94, .36), Vector3(.29, 1.94, .36)],
	"net": [Vector3(-.20, 1.32, .55), Vector3(.20, 1.32, .55)],
	"crossbow": [Vector3(-.14, 1.21, .36), Vector3(.14, 1.21, .64)],
	"drum": [Vector3(-.65, 1.78, .66), Vector3(.64, 1.62, .72)],
	"king": [Vector3(-.52, 1.29, .42), Vector3(.04, 1.48, .48)]
}
const STRIKE := {
	"dart": [Vector3(-.08, 1.43, .78), Vector3(.60, .78, -.12)],
	"coconut": [Vector3(-.30, 1.54, .78), Vector3(.30, 1.54, .78)],
	"net": [Vector3(-.94, 1.55, .58), Vector3(.94, 1.55, .58)],
	"crossbow": [Vector3(-.12, 1.40, .43), Vector3(.10, 1.40, .75)],
	"drum": [Vector3(-.15, 1.21, .82), Vector3(.15, 1.20, .82)],
	"king": [Vector3(-.12, 1.25, .58), Vector3(.39, 1.25, .58)]
}

class Arm:
	var shoulder: int
	var elbow: int
	var hand: int
	var base: Vector3
	var upper: Vector3
	var lower: Vector3
	var pole: Vector3

	func _init(rig: Skeleton3D, side: String) -> void:
		shoulder = rig.find_bone("Shoulder" + side)
		elbow = rig.find_bone("Elbow" + side)
		hand = rig.find_bone("Hand" + side)
		base = rig.get_bone_rest(shoulder).origin
		upper = rig.get_bone_rest(elbow).origin
		lower = rig.get_bone_rest(hand).origin
		pole = Vector3(signf(base.x), -.85, -.55)

	func reach(rig: Skeleton3D, goal: Vector3, weight: float, flick: float) -> Vector3:
		var direction := base.direction_to(goal)
		var length := minf(base.distance_to(goal), upper.length() + lower.length() - .002)
		var along := (upper.length_squared() - lower.length_squared() + length * length) / (2.0 * length)
		var bend := sqrt(maxf(0.0, upper.length_squared() - along * along))
		var arm := direction * along + pole.slide(direction).normalized() * bend
		var forearm := direction * length - arm
		var lift := Quaternion(upper.normalized(), arm.normalized())
		var flex := Quaternion(lower.normalized(), lift.inverse() * forearm.normalized())
		rig.set_bone_pose_rotation(shoulder, Quaternion.IDENTITY.slerp(lift, weight))
		rig.set_bone_pose_rotation(elbow, Quaternion.IDENTITY.slerp(flex, weight))
		rig.set_bone_pose_rotation(hand, Quaternion(Vector3.RIGHT, flick * weight))
		return rig.get_bone_global_pose(hand).origin

var rig: Skeleton3D
var right: Arm
var left: Arm
var grip: Vector3
var spin := 0.0
var lean := 0.0
var _drum_side: bool
var bow: Node3D
var _bow_center: Vector3


func _init(model: Node3D, kind: String, upgraded: bool) -> void:
	rig = model.find_child("Skeleton3D", true, false)
	right = Arm.new(rig, "R")
	left = Arm.new(rig, "L")
	_drum_side = kind == "drum" and upgraded
	if kind == "crossbow":
		bow = model.find_child("Bow", true, false)
		_bow_center = Vector3(.02, 1.76, -.24) if upgraded else Vector3(-.04, 1.82, -.27)


# Time is relative to release. Both hands follow the same clock as the projectile.
func pose(kind: String, time: float, windup: float, duration: float) -> bool:
	var ready := smoothstep(-windup, -windup * .41, time)
	var strike := smoothstep(-windup * .41, .008, time)
	var hold := duration if kind == "king" else .065
	var end := hold + (.21 if kind == "dart" else .29)
	var weight := ready * (1.0 - smoothstep(hold, end, time))
	var a: Vector3 = PREP[kind][0].lerp(STRIKE[kind][0], strike)
	var b: Vector3 = PREP[kind][1].lerp(STRIKE[kind][1], strike)
	var recoil := sin(PI * clampf(time / .18, 0.0, 1.0))
	var flick := .18 * strike
	spin = 0.0
	lean = weight * lerpf(-.085, .14, strike)
	match kind:
		"dart":
			spin = weight * lerpf(-.47, .19, strike)
			flick = lerpf(-.45, .60, strike)
		"coconut":
			lean *= 1.45
		"net":
			a.y -= recoil * .31
			b.y -= recoil * .31
		"crossbow":
			a.z -= recoil * .19
			b.z -= recoil * .19
			lean = -.15 * recoil
		"drum":
			if _drum_side:
				a = Vector3(-.80, 1.71, -.03).lerp(Vector3(-.55, 1.11, .22), strike)
				b = Vector3(.60, 1.68, .61).lerp(Vector3(.22, 1.14, .53), strike)
			a.y += .27 * recoil
			b.y += .16 * recoil
		"king":
			var turn := smoothstep(0.0, duration, time)
			spin = -ready * .86 + turn * (TAU + 1.10) - .24 * smoothstep(hold, end, time)
			lean = .085 * weight
			a.y += sin(turn * PI) * .18
			b.y = a.y + .20 * (1.0 - strike)
	var r := right.reach(rig, a, weight, flick)
	var l := left.reach(rig, b, weight, flick)
	grip = (r + l) * .5
	match kind:
		"dart": grip = r
		"coconut": grip += Vector3(0, .09, .12)
		"net": grip.z += .08
		"crossbow":
			var center := _bow_center.lerp(grip + Vector3(0, .035, .04), weight)
			center.y += .52 * sin(weight * PI)
			bow.rotation.x = weight * 1.39
			bow.position = center - bow.basis * _bow_center
			grip += Vector3(0, .095, .23)
		"drum": grip += Vector3(0, .0, .06)
	return time < end

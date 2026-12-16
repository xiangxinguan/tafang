extends RefCounted

const Studio := preload("res://scripts/ui/cast_studio.gd")
const Animal := preload("res://scripts/battle/animal.gd")
const Rush := preload("res://scripts/battle/bear_rush.gd")
const Fruit := preload("res://scripts/ui/banana_bunch.gd")
# Height in scene units, stride relative to height, arm swing, gallery cycles per second.
const GAIT := {
	"mouse": [2.40, .78, .47, 2.36], "weasel": [2.60, .96, .59, 2.63],
	"beetle": [2.67, .62, .28, 1.65], "raccoon": [2.88, .72, .34, 1.85],
	"fox": [3.03, .91, .47, 2.16], "bear": [3.78, .69, .37, 1.37]
}
var root: Node3D
var map_position: Vector2
var rig: Skeleton3D
var cargo: MeshInstance3D
var kind: String
var joints := {}
var phase := 0.0
var turn := 0.0
var heading := 0.0
var _previous: Vector3
var _last_clock := -1.0
var _grab_start := -1.0
var _leg_reach: float
var _hip: Vector3
var _leg: Vector3
var _shin: Vector3
var _stride: float
var _swing: float
var _grip_side: String


func _init(stage: SubViewport, species: String, detail: PackedScene = null) -> void:
	kind = species
	root = Studio.wildlife(detail if detail else Studio.ANIMALS[kind])
	stage.add_child(root)
	if not detail:
		root.scale = Vector3.ONE * GAIT[kind][0]
	_grip_side = "R" if kind == "weasel" else "L"
	_stride = GAIT[kind][1]
	_swing = GAIT[kind][2]
	rig = root.get_node("Skeleton3D")
	cargo = Fruit.create()
	rig.add_child(cargo)
	for i in rig.get_bone_count():
		joints[rig.get_bone_name(i)] = i
	_hip = rig.get_bone_rest(joints.Spine).origin
	_leg = rig.get_bone_rest(joints.KneeL).origin
	_shin = rig.get_bone_rest(joints.FootL).origin
	_leg_reach = Vector2(_leg.y, _leg.z).length() + Vector2(_shin.y, _shin.z).length()


func follow(animal: Animal, direction: Vector2, clock: float, hits: Array[Dictionary]) -> void:
	var first := _last_clock < 0
	var dt := 0.0 if first else maxf(0, clock - _last_clock)
	_last_clock = clock
	var travel := 0.0 if first else root.position.distance_to(_previous) / root.scale.x
	_previous = root.position
	var loaded := animal.carrying > 0
	if direction.length_squared() > .0001:
		var target := atan2(direction.x, direction.y + .32 * direction.length())
		var change := angle_difference(heading, target)
		turn = 0.0 if first else clampf(change, -.64, .64)
		heading = target if first else rotate_toward(heading, target, dt * 15.0)
		root.rotation.y = heading
	var hit := 0.0
	for event in hits:
		if animal == event.animal and clock >= event.time:
			hit = maxf(hit, 1.0 - (clock - event.time) / .12)
	var windup := 0.0
	var rush := false
	if animal.rush:
		if animal.rush.phase == Rush.Phase.WINDUP:
			windup = 1.0 - animal.rush.left / Rush.Rules.WINDUP
		rush = animal.rush.phase == Rush.Phase.RUSH
	phase = fmod(phase + TAU * travel / _step_length(loaded, rush), TAU)
	pose(clock, true, loaded, hit, windup, rush)


func _step_length(loaded: bool, rush: bool) -> float:
	return _stride * (1.26 if rush else .88 if loaded else 1.0)


func reset_action() -> void:
	phase = 0.0
	_grab_start = -1.0
	cargo.hide()


func pose(t: float, moving: bool, loaded: bool, hit := 0.0, windup := 0.0, rush := false) -> void:
	if loaded and _grab_start < 0:
		_grab_start = t
	elif not loaded:
		_grab_start = -1
	var age := t - _grab_start
	var reach := smoothstep(0, .18, age) * (1.0 - smoothstep(.18, .52, age)) if loaded else 0.0
	var grasp := smoothstep(.15, .60, age) if loaded else 0.0
	var basket := smoothstep(.61, 1.12, age) if loaded and kind == "raccoon" else 0.0
	var drive := (1.0 - windup) * (1.0 - .58 * reach) if moving else 0.0
	var swing := cos(phase) * drive
	var rock := sin(phase) * drive
	var stride := _step_length(loaded, rush) * drive
	var drop := .017 * grasp + .087 * reach + .034 * hit + .068 * windup
	var extend := stride * .25 * absf(swing)
	var stance := sqrt(maxf(0, _leg_reach * _leg_reach - extend * extend))
	var dip := maxf(.011 + .032 * swing * swing, -_leg.y - _shin.y - stance)
	var dy := .004 * (sin(3.2 * t) - 1.0) * (1.0 - drive) - drop - dip * drive
	rig.set_bone_pose_position(joints.Spine, _hip + Vector3(0, dy, 0))
	var lean := .09 * drive + .14 * windup + .38 * reach + (.19 if rush else 0.0)
	_rotate("Chest", lean - .17 * hit, -.108 * swing, .047 * rock - .08 * turn)
	_rotate("Neck", .345 * windup + .10 * reach - .43 * lean, turn * .44)
	_rotate("Head", -.20 * hit + .022 * sin(3.0*t), .07 * swing)
	_rotate("Tail", .036 * sin(t*3.2), .092 * rock - .26 * turn)
	_rotate("Tip", .025 * cos(t*3.2), .09 * sin(phase-.6) - .22 * turn)
	_rotate("Basket", .04 * swing, .032 * rock)
	for side in ["L", "R"]:
		var left: bool = side == "L"
		var sign_side := 1.0 if left else -1.0
		var wave := swing * sign_side
		var lifting: bool = side == _grip_side
		var carry := grasp * (1.0 - basket) if lifting else 0.0
		var stretch := reach if lifting else 0.0
		var toss := sin(PI * basket)
		var pitch := _swing * wave * (1.0 - carry) - .48 * stretch - .56 * carry
		var bend := -.13 - .22 * maxf(0, -wave) - .72 * carry
		var arc := (-.04 - .20 * carry) * sign_side
		if kind == "raccoon" and left:
			pitch -= .93 * toss
			arc += .40 * toss
		_rotate("Arm"+side, pitch, -.17 * carry * sign_side, arc)
		_rotate("Elbow"+side, bend, -.32 * carry * sign_side)
		_rotate("Palm"+side, .12 * carry, 0, -.13 * carry * sign_side)
		_rotate("Claw"+side, -.22 * wave - .14 * reach, .06 * rock)
		_step(side, phase if left else phase+PI, stride, dy)
	cargo.visible = loaded
	if loaded:
		_hold(age, basket, rock)


# Stance slides the foot backwards at ground speed. Swing brings it forward with toe clearance.
func _step(side: String, cycle: float, stride: float, dy: float) -> void:
	var u := fposmod(cycle / TAU, 1.0)
	var swing := maxf(0, u * 2.0 - 1.0)
	var offset := .25 - u if u < .5 else -.25 + .5 * smoothstep(0, 1, swing)
	var lift := sin(PI * swing)
	var a := Vector2(-_leg.y, _leg.z)
	var b := Vector2(-_shin.y, _shin.z)
	var forward := lerpf(a.y + b.y, 0.0, smoothstep(0, .44, stride)) + offset * stride
	var goal := Vector2(a.x + b.x + dy - .10 * lift * stride, forward)
	var length := minf(goal.length(), a.length() + b.length())
	var dir := goal.angle()
	var hip := dir + _joint_angle(a.length(), b.length(), length)
	var knee := dir - _joint_angle(b.length(), a.length(), length)
	var thigh := a.angle() - hip
	var lower := b.angle() - knee
	_rotate("Thigh"+side, thigh)
	_rotate("Knee"+side, lower - thigh)
	_rotate("Foot"+side, -lower + .23 * sin(TAU*swing) * stride)


func _joint_angle(a: float, b: float, c: float) -> float:
	return acos(clampf((a*a + c*c - b*b) / (2.0 * a * c), -1.0, 1.0))


func _hold(age: float, basket: float, rock: float) -> void:
	var hand := rig.get_bone_global_pose(joints["Palm"+_grip_side])
	var grip := hand.origin
	var scale_by := .89 if kind != "bear" else 1.15
	var yaw := .54 if _grip_side == "R" else -.54
	var pose_basis := Basis.from_euler(Vector3(-.15 + .17 * rock, yaw + .18 * rock, .13 * rock))
	if basket > 0:
		var pack := rig.get_bone_global_pose(joints.Basket)
		var target := pack * Vector3(-.052, .336, -.043)
		grip = grip.lerp(target, basket) + Vector3(.16,.265,0) * sin(PI * basket)
		pose_basis = pose_basis.slerp(pack.basis.rotated(Vector3.RIGHT, .20), basket)
		scale_by -= .085 * basket
	var size := scale_by * smoothstep(.09, .20, age)
	cargo.transform = Transform3D(pose_basis.scaled(Vector3.ONE * size), grip)


func _rotate(key: String, pitch: float, yaw := 0.0, roll := 0.0) -> void:
	if joints.has(key):
		rig.set_bone_pose_rotation(joints[key], Quaternion.from_euler(Vector3(pitch, yaw, roll)))

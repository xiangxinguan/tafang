extends RefCounted

const Studio := preload("res://scripts/ui/cast_studio.gd")
const Animal := preload("res://scripts/battle/animal.gd")
const Rush := preload("res://scripts/battle/bear_rush.gd")
const SIZE := {"mouse": 1.0, "weasel": 1.04, "beetle": 1.14, "raccoon": 1.09, "fox": 1.06, "bear": 1.4}
const STRIDE := {"mouse": 34., "weasel": 56., "beetle": 39., "raccoon": 48., "fox": 65., "bear": 71.}
var root: Node3D
var map_position: Vector2
var rig: Skeleton3D
var cargo: MeshInstance3D
var kind: String
var feet: Array[int] = []
var joints := {}
var phase := 0.0
var previous := -1.0
var turn := 0.0
var heading := 0.0


func _init(stage: SubViewport, species: String, detail: PackedScene = null) -> void:
	kind = species
	var scene := detail
	if not scene:
		scene = load("res://assets/models/wildlife/battle/%s.glb" % kind)
	root = Studio.wildlife(scene)
	stage.add_child(root)
	if not detail:
		root.scale = Vector3.ONE * SIZE[kind]
	rig = root.get_node("Skeleton3D")
	cargo = rig.get_node("Fruit")
	cargo.hide()
	for i in rig.get_bone_count():
		var key := rig.get_bone_name(i)
		joints[key] = i
		if key.begins_with("Foot"):
			feet.append(i)


func follow(animal: Animal, distance: float, direction: Vector2, clock: float, hits: Array[Dictionary]) -> void:
	var pace := absf(distance - previous) if previous >= 0 else 0.0
	var loaded := animal.carrying > 0
	phase += TAU * pace / STRIDE[kind] * (1.23 if loaded else 1.0)
	if direction.length_squared() > .0001:
		var target := atan2(direction.x, direction.y)
		var change := angle_difference(heading, target)
		turn = clampf(turn * exp(-pace * .073) + change, -.65, .65) if previous >= 0 else 0.0
		heading = target
		root.rotation.y = target
	previous = distance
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
	pose(clock, true, loaded, hit, windup, rush)


func pose(t: float, moving: bool, loaded: bool, hit := 0.0, windup := 0.0, rush := false) -> void:
	cargo.visible = loaded
	var weight := .052 if loaded else 0.0
	var wave := sin(phase)
	var crouch := weight + .12 * hit + .14 * windup
	var pulse := absf(wave) * .036 if moving else .013 * sin(t * 3)
	var dy := pulse - crouch
	if kind == "weasel":
		dy += .074 * absf(wave) if moving else 0.0
		rig.set_bone_pose_scale(joints.Spine, Vector3(1, 1, 1.0 - dy * .72))
	elif kind == "beetle":
		dy -= hit * .064
	elif kind == "raccoon":
		_rotate("Basket", wave * (.035 if loaded else .102), turn * .1)
	rig.set_bone_pose_position(joints.Spine, Vector3.UP * dy)
	var lean := .25 * windup + (.17 if rush else 0.0)
	_rotate("Neck", lean - .22 * hit + pulse, turn * .22)
	_rotate("Head", .042 * sin(t * (12 if kind == "mouse" else 4)) - hit * .18, .04 * wave)
	_rotate("Tail", .047 * cos(t * 3), .13 * sin(t * 3) - turn)
	_rotate("Tip", 0, .15 * sin(t * 4 - .54) - turn * .63)
	for i in feet.size():
		var index := feet[i]
		var opposite := i % 2 == 1 if feet.size() == 6 else i in [1, 2]
		var step := phase + (PI if opposite else 0.0)
		if kind == "weasel" or rush:
			step = phase + (PI if i % 2 else 0.0) + .42 * (i / 2)
		var swing := sin(step) if moving else 0.0
		var lift := maxf(0, cos(step)) if moving else 0.0
		var rest := rig.get_bone_rest(index).origin
		var angle := swing * (.26 if loaded else .39) * (1.33 if rush else 1.0) * (1.0 - windup)
		var height := lift * .113 - dy - rest.y * (1 - cos(angle))
		rig.set_bone_pose_position(index, rest + Vector3.UP * height)
		rig.set_bone_pose_rotation(index, Quaternion(Vector3.RIGHT, -angle))


func _rotate(key: String, pitch: float, yaw: float) -> void:
	if joints.has(key):
		rig.set_bone_pose_rotation(joints[key], Quaternion.from_euler(Vector3(pitch, yaw, 0)))

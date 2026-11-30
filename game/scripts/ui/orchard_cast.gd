extends Sprite2D

const Studio := preload("res://scripts/ui/cast_studio.gd")
const Battle := preload("res://scripts/battle/orchard_battle.gd")
const FX := preload("res://scripts/ui/battle_fx.gd")
const SIZE := Vector2i(968, 536)
const PIXELS := 24.0
const TILT := PI / 4.5

class Figure:
	var root: Node3D
	var feet: Array[Node3D] = []
	var tail: Node3D
	var cargo: Node3D
	var weapon: Node3D

	func _init(stage: SubViewport, kind: String) -> void:
		root = Studio.figure(kind)
		stage.add_child(root)
		for n in root.find_children("Foot*", "Node3D", true, false):
			feet.append(n)
		tail = root.find_child("Tail", true, false)
		cargo = root.find_child("Cargo", true, false)
		weapon = root.find_child("Weapon", true, false)

	func walk(phase: float) -> void:
		for i in feet.size():
			var sign_step := 1.0 if i % 4 in [0, 3] else -1.0
			feet[i].rotation.x = sin(phase) * 0.43 * sign_step
		if tail:
			tail.rotation.y = sin(phase * 0.5) * 0.22

var battle: Battle
var fx: FX
var stage := SubViewport.new()
var monkeys: Dictionary = {}
var wildlife: Dictionary = {}


func _ready() -> void:
	centered = false
	stage.size = SIZE
	stage.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(stage)
	Studio.camera_for(stage, SIZE.y / PIXELS, TILT)
	texture = stage.get_texture()
	battle.tower_sold.connect(_remove_monkey)
	sync(0)


func _remove_monkey(id: int) -> void:
	if monkeys.has(id):
		monkeys[id].root.hide()
		monkeys[id].root.queue_free()
		monkeys.erase(id)
	fx.aim.erase(id)
	fx.kicks.erase(id)


func ground(point: Vector2) -> Vector3:
	var offset := point - Vector2(SIZE) * 0.5
	return Vector3(offset.x / PIXELS, 0.0, offset.y / (PIXELS * sin(TILT)))


func sync(delta: float) -> void:
	fx.projectiles.sync(stage, ground, fx.clock)
	for id: int in battle.towers:
		var tower: Dictionary = battle.towers[id]
		if not monkeys.has(id):
			monkeys[id] = Figure.new(stage, tower.kind)
			monkeys[id].root.rotation.y = -0.34
		var monkey: Figure = monkeys[id]
		var actor := monkey.root
		var base: Vector3 = ground(tower.position)
		actor.position = base
		actor.scale = Vector3.ONE * (1.08 if tower.upgraded else 1.0)
		if fx.aim.has(id):
			var target := Vector2.from_angle(fx.aim[id])
			var angle := atan2(target.x, target.y / sin(TILT))
			actor.rotation.y = lerp_angle(actor.rotation.y, angle, minf(1.0, delta * 16.0))
			actor.rotation.x = -fx.kick(id) * 0.031
		if monkey.weapon:
			monkey.weapon.visible = not fx.projectiles.staff_in_motion(id, fx.clock)
	var visible_animals: Array[Battle.Animal] = battle.animals.duplicate()
	visible_animals.append_array(fx.fading.keys())
	for animal: Battle.Animal in visible_animals:
		if not wildlife.has(animal):
			wildlife[animal] = Figure.new(stage, animal.kind)
		var figure: Figure = wildlife[animal]
		var ahead := clampf(animal.distance + (-3.0 if animal.returning else 3.0), 0, battle.curve.get_baked_length())
		var heading := ground(battle.curve.sample_baked(ahead)) - ground(animal.position)
		if heading.length_squared() > 0.0001:
			figure.root.rotation.y = atan2(heading.x, heading.z)
		var phase := animal.distance * 0.13
		figure.root.position = ground(animal.position) + Vector3.UP * absf(sin(phase)) * 0.075
		figure.root.scale = Vector3.ONE * (1.13 if animal.kind == "beetle" else 1.04)
		if figure.cargo:
			figure.root.scale = Vector3.ONE * 1.38
			figure.cargo.visible = animal.carrying > 0
		figure.walk(phase)
	for animal in wildlife.keys():
		if not visible_animals.has(animal):
			wildlife[animal].root.queue_free()
			wildlife.erase(animal)

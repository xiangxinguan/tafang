extends Sprite2D

const Studio := preload("res://scripts/ui/cast_studio.gd")
const Battle := preload("res://scripts/battle/orchard_battle.gd")
const FX := preload("res://scripts/ui/battle_fx.gd")
const Accessory := preload("res://scripts/ui/monkey_accessory.gd")
const SIZE := Vector2i(968, 536)
const PIXELS := 24.0
const TILT := PI / 4.5

class Figure:
	var root: Node3D
	var map_position: Vector2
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
		var stride := sin(phase) * 0.43
		for i in feet.size():
			var sign_step := 1.0 if i % 4 in [0, 3] else -1.0
			feet[i].rotation.x = stride * sign_step
		if tail:
			tail.rotation.y = sin(phase * 0.5) * 0.22

var battle: Battle
var fx: FX
var appearance: Dictionary = {}
var stage := SubViewport.new()
var monkeys: Dictionary = {}
var wildlife: Dictionary = {}
var _redraw_stage := true
var _had_projectiles := false


func _ready() -> void:
	centered = false
	stage.size = SIZE
	stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(stage)
	Studio.camera_for(stage, SIZE.y / PIXELS, TILT)
	texture = stage.get_texture()
	get_window().size_changed.connect(_resize_stage)
	_resize_stage()
	battle.tower_sold.connect(_remove_monkey)
	sync(0)



func _resize_stage() -> void:
	var window := get_window()
	var design := Vector2(window.content_scale_size)
	if design.x <= 0.0 or design.y <= 0.0:
		return
	var ratio := Vector2(window.size) / design
	var density := clampf(minf(ratio.x, ratio.y), 1.0, 1.45)
	var pixels := Vector2i((Vector2(SIZE) * density).round())
	if pixels != stage.size:
		stage.size = pixels
		scale = Vector2(SIZE) / Vector2(pixels)
		stage.render_target_update_mode = SubViewport.UPDATE_ONCE


func _remove_monkey(id: int) -> void:
	if monkeys.has(id):
		monkeys[id].root.hide()
		monkeys[id].root.queue_free()
		monkeys.erase(id)
		_redraw_stage = true
	fx.aim.erase(id)
	fx.kicks.erase(id)


func ground(point: Vector2) -> Vector3:
	var offset := point - Vector2(SIZE) * 0.5
	return Vector3(offset.x / PIXELS, 0.0, offset.y / (PIXELS * sin(TILT)))


func sync(delta: float) -> void:
	var has_projectiles: bool = not fx.projectiles.flights.is_empty()
	_redraw_stage = _redraw_stage or _had_projectiles or has_projectiles
	_had_projectiles = has_projectiles
	fx.projectiles.sync(stage, ground, fx.clock)
	_sync_monkeys(delta)
	_sync_wildlife()
	if _redraw_stage:
		stage.render_target_update_mode = SubViewport.UPDATE_ONCE
		_redraw_stage = false


func visual_position(animal: Battle.Animal) -> Vector2:
	var figure: Figure = wildlife.get(animal)
	return figure.map_position if figure else animal.position


func _sync_monkeys(delta: float) -> void:
	for id: int in battle.towers:
		var tower: Dictionary = battle.towers[id]
		if not monkeys.has(id):
			monkeys[id] = Figure.new(stage, tower.kind)
			var item := StringName(appearance.get(StringName(tower.kind), &""))
			if item != &"":
				Accessory.attach(monkeys[id].root, item)
			monkeys[id].root.rotation.y = -0.34
			monkeys[id].root.position = ground(tower.position)
			_redraw_stage = true
		var monkey: Figure = monkeys[id]
		var actor := monkey.root
		var size := 1.08 if tower.upgraded else 1.0
		if not is_equal_approx(actor.scale.x, size):
			actor.scale = Vector3.ONE * size
			_redraw_stage = true
		if fx.aim.has(id):
			var target := Vector2.from_angle(fx.aim[id])
			var angle := atan2(target.x, target.y / sin(TILT))
			var rotation := actor.rotation
			var yaw := angle_difference(rotation.y, angle)
			var pitch := -fx.kick(id) * 0.031
			if absf(yaw) > 0.002 or absf(pitch - rotation.x) > 0.0003:
				actor.rotation = Vector3(pitch, rotation.y + yaw * minf(1.0, delta * 16.0), 0)
				_redraw_stage = true
		if monkey.weapon:
			var armed := not fx.projectiles.staff_in_motion(id, fx.clock)
			if monkey.weapon.visible != armed:
				monkey.weapon.visible = armed
				_redraw_stage = true


func _sync_wildlife() -> void:
	var visible_animals: Array[Battle.Animal] = battle.animals.duplicate()
	visible_animals.append_array(fx.fading.keys())
	var live: Dictionary[Battle.Animal, bool] = {}
	var length := battle.curve.get_baked_length()
	var interpolate := battle.is_physics_processing()
	var fraction := Engine.get_physics_interpolation_fraction()
	for animal: Battle.Animal in visible_animals:
		live[animal] = true
		if not wildlife.has(animal):
			var created := Figure.new(stage, animal.kind)
			created.root.scale = Vector3.ONE * (1.38 if created.cargo else 1.13 if animal.kind == "beetle" else 1.04)
			wildlife[animal] = created
		var figure: Figure = wildlife[animal]
		var distance := animal.distance
		figure.map_position = animal.position
		if interpolate and animal.health > 0 and distance != animal.previous_distance:
			distance = lerpf(animal.previous_distance, distance, fraction)
			figure.map_position = battle.curve.sample_baked(distance)
		var ahead := clampf(distance + (-3.0 if animal.returning else 3.0), 0, length)
		var step := battle.curve.sample_baked(ahead) - figure.map_position
		var heading := Vector2(step.x, step.y / sin(TILT))
		if heading.length_squared() > 0.0001:
			figure.root.rotation.y = atan2(heading.x, heading.y)
		var phase := distance * 0.13
		figure.root.position = ground(figure.map_position) + Vector3.UP * absf(sin(phase)) * 0.075
		if figure.cargo:
			figure.cargo.visible = animal.carrying > 0
		figure.walk(phase)
		_redraw_stage = true
	for animal in wildlife.keys():
		if not live.has(animal):
			wildlife[animal].root.hide()
			wildlife[animal].root.queue_free()
			wildlife.erase(animal)
			_redraw_stage = true

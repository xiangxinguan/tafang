extends Sprite2D

const Motion := preload("res://scripts/ui/monkey_motion.gd")
const Beast := preload("res://scripts/ui/wildlife_actor.gd")
const Studio := preload("res://scripts/ui/cast_studio.gd")
const Battle := preload("res://scripts/battle/orchard_battle.gd")
const FX := preload("res://scripts/ui/battle_fx.gd")
const Accessory := preload("res://scripts/ui/monkey_accessory.gd")
const SIZE := Vector2i(968, 536)
const PIXELS := 24.0
const FEET := Vector2(0, 17)
const MONKEY_SCALE := 1.50
const TILT := PI / 6.0
const TOP_SCALE := {"dart":1.40, "coconut":1.43, "crossbow":1.39, "king":1.15, "drum":1.30, "net":1.27}

class Figure:
	var root := Node3D.new()
	var map_position: Vector2
	var weapon: Node3D
	var motion: Motion
	var heading := -.34
	var tone := 0
	var upgraded := false
	var _model: Node3D

	func _init(stage: SubViewport, kind: String, improved := false, color_index := 0, detail: PackedScene = null) -> void:
		tone = color_index
		stage.add_child(root)
		show_model(kind, improved, detail)

	func show_model(kind: String, improved: bool, detail: PackedScene = null) -> void:
		if _model:
			root.remove_child(_model)
			_model.queue_free()
		upgraded = improved
		_model = Studio.figure(kind, upgraded, tone, detail)
		root.add_child(_model)
		weapon = _model.find_child("Weapon", true, false)
		if Studio.MONKEYS.has(kind):
			motion = Motion.new(_model, kind, upgraded)
			var gear := root.get_node_or_null("OrchardAccessory") as Node3D
			if gear:
				Accessory.fit(gear, upgraded)

	func perform(shot: FX.Projectiles.Flight, clock: float) -> bool:
		var time := clock - shot.starts
		var active := motion.pose(shot.kind, time, shot.windup, shot.duration)
		root.rotation = Vector3(motion.lean, heading + motion.spin, 0)
		if weapon:
			if not shot.staff_mesh:
				var prop := weapon as MeshInstance3D
				shot.staff_mesh = prop.mesh
				shot.staff_finish = prop.material_override
				shot.actor_scale = root.scale.x
			weapon.visible = time >= shot.duration
		if not shot.in_flight:
			shot.grip = root.transform * motion.grip
			shot.hand_basis = root.basis.orthonormalized()
		if not active:
			root.rotation = Vector3(0, heading, 0)
		return active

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
	fx.projectiles.locate = visual_position
	battle.tower_sold.connect(_remove_monkey)
	sync(0)



func _resize_stage() -> void:
	var window := get_window()
	var design := Vector2(window.content_scale_size)
	if design.x <= 0.0 or design.y <= 0.0:
		return
	var ratio := Vector2(window.size) / design
	var density := clampf(minf(ratio.x, ratio.y) * 1.38, 1.38, 1.90)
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
	fx.attacks.erase(id)


func ground(point: Vector2) -> Vector3:
	var offset := point - Vector2(SIZE) * 0.5
	return Vector3(offset.x / PIXELS, 0.0, offset.y / (PIXELS * sin(TILT)))


func project(point: Vector3) -> Vector2:
	return Vector2(SIZE) * .5 + Vector2(point.x, point.z * sin(TILT) - point.y * cos(TILT)) * PIXELS


func sync(delta: float) -> void:
	var has_projectiles: bool = not fx.projectiles.flights.is_empty()
	_redraw_stage = _redraw_stage or _had_projectiles or has_projectiles
	_had_projectiles = has_projectiles
	_sync_monkeys(delta)
	_sync_wildlife()
	fx.projectiles.sync(stage, ground, project, fx.clock)
	if _redraw_stage:
		stage.render_target_update_mode = SubViewport.UPDATE_ONCE
		_redraw_stage = false


func visual_position(animal: Battle.Animal) -> Vector2:
	var figure = wildlife.get(animal)
	return figure.map_position if figure else animal.position


func _sync_monkeys(delta: float) -> void:
	for id: int in battle.towers:
		var tower: Dictionary = battle.towers[id]
		if not monkeys.has(id):
			monkeys[id] = Figure.new(stage, tower.kind, tower.upgraded,
				Studio.Cosmetics.tone(appearance, tower.kind))
			var item := StringName(appearance.get(StringName(tower.kind), &""))
			if item != &"":
				Accessory.attach(monkeys[id].root, item, tower.upgraded)
			monkeys[id].root.rotation.y = -0.34
			monkeys[id].root.position = ground(tower.position + FEET)
			_redraw_stage = true
		var monkey: Figure = monkeys[id]
		if monkey.upgraded != tower.upgraded:
			monkey.show_model(tower.kind, tower.upgraded)
			_redraw_stage = true
		var actor := monkey.root
		var size := MONKEY_SCALE * (1.08 if tower.upgraded else 1.0)
		if tower.position.y < 64:
			size = minf(size, TOP_SCALE[tower.kind])
		if not is_equal_approx(actor.scale.x, size):
			actor.scale = Vector3.ONE * size
			_redraw_stage = true
		if fx.aim.has(id):
			var target := Vector2.from_angle(fx.aim[id])
			var angle := atan2(target.x, target.y / sin(TILT))
			var yaw := angle_difference(monkey.heading, angle)
			if absf(yaw) > .002:
				monkey.heading += yaw * minf(1.0, delta * battle.speed * 22.0)
				actor.rotation.y = monkey.heading
				_redraw_stage = true
		if fx.attacks.has(id):
			if not monkey.perform(fx.attacks[id], fx.clock):
				fx.attacks.erase(id)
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
			wildlife[animal] = Beast.new(stage, animal.kind)
		var figure: Beast = wildlife[animal]
		var distance := animal.distance
		figure.map_position = animal.position
		if interpolate and animal.health > 0 and distance != animal.previous_distance:
			distance = lerpf(animal.previous_distance, distance, fraction)
			figure.map_position = battle.curve.sample_baked(distance)
		# Keep combat on the centreline. The two visual lanes converge at the gate and barn.
		var back := battle.curve.sample_baked(maxf(distance - 12, 0))
		var front := battle.curve.sample_baked(minf(distance + 12, length))
		var step := back.direction_to(front) * (-1.0 if animal.returning else 1.0)
		var blend := smoothstep(0.0, 65.0, minf(distance, length - distance))
		# Fast runners pass on the inside of their lane, away from heavy creatures.
		var offset := 18.0 if animal.stats.speed < 2.0 else 1.0
		if animal.returning:
			offset = 16.0
		figure.map_position += (step.orthogonal() * offset + Vector2.DOWN * 5.0) * blend
		var heading := Vector2(step.x, step.y / sin(TILT))
		figure.root.position = ground(figure.map_position)
		figure.follow(animal, heading, fx.clock, fx.hits)
		_redraw_stage = true
	for animal in wildlife.keys():
		if not live.has(animal):
			wildlife[animal].root.hide()
			wildlife[animal].root.queue_free()
			wildlife.erase(animal)
			_redraw_stage = true

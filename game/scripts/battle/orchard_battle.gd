extends Path2D

signal changed
signal checkpoint(snapshot: Dictionary)
signal tower_sold(id: int)
signal fired(kind: String, from: Vector2, to: Vector2, radius: float, slot: int)
signal struck(animal: Animal)
signal defeated(at: Vector2, reward: int)
signal bananas_returned(at: Vector2, to: Vector2, amount: int)
signal settled(won: bool)

const Data := preload("res://data/campaign.gd")
const Animal := preload("res://scripts/battle/animal.gd")
const Aim := preload("res://scripts/battle/tower_fire.gd")

const Ground := preload("res://data/build_ground.gd")
const BETWEEN_WAVES := 3.0
const SELL_FRACTION := 0.70

var level_id := 1
var level: Dictionary
var ground := Ground.new()
var countdown := 0.0
var paused := false
var _next_id := 0
var animals: Array[Animal] = []
var towers: Dictionary = {}
var bananas := Data.BANANAS
var coins: int
var escaped := 0
var recovered := 0
var wave := 0
var active := false
var over := false
var speed := 1
var _queue: Array[String] = []
var _spawn_timer := 0.0
var _length: float


func setup(id: int, snapshot: Dictionary) -> void:
	level_id = id
	level = Data.LEVELS[id - 1]
	coins = snapshot.get("coins", level.cash)
	bananas = snapshot.get("bananas", Data.BANANAS)
	escaped = snapshot.get("escaped", 0)
	recovered = snapshot.get("recovered", 0)
	wave = snapshot.get("wave", 0)
	towers = snapshot.get("towers", {}).duplicate(true)
	ground.setup(id, level.route)
	for unplaced in ground.restore(towers, level.slots):
		coins += _investment(unplaced)
		towers.erase(unplaced)
	for key: int in towers:
		_next_id = maxi(_next_id, key + 1)
	curve = Curve2D.new()
	for point: Vector2 in level.route:
		curve.add_point(point)
	_length = curve.get_baked_length()
	set_physics_process(false)


func can_build(kind: String) -> bool:
	var stats: Dictionary = Data.MONKEYS[kind]
	return not paused and not over and level_id >= stats.level and coins >= stats.cost


func tower_at(point: Vector2) -> int:
	return ground.cells.get(Ground.center(point), -1)


func space_free(point: Vector2) -> bool:
	return ground.vacant(point)


func build_tower(point: Vector2, kind: String) -> int:
	if not can_build(kind) or not space_free(point):
		return -1
	var id := _next_id
	_next_id += 1
	var at := Ground.center(point)
	towers[id] = {"kind": kind, "upgraded": false, "cooldown": 0.0, "position": at}
	ground.cells[at] = id
	coins -= int(Data.MONKEYS[kind].cost)
	_towers_changed()
	return id


func upgrade(index: int) -> void:
	if paused or over or not towers.has(index):
		return
	var tower: Dictionary = towers[index]
	var price: int = Data.MONKEYS[tower.kind].upgrade
	if tower.upgraded or coins < price:
		return
	tower.upgraded = true
	coins -= price
	_towers_changed()


func _investment(id: int) -> int:
	var tower: Dictionary = towers[id]
	var stats: Dictionary = Data.MONKEYS[tower.kind]
	return int(stats.cost) + (int(stats.upgrade) if tower.upgraded else 0)


func sell_price(id: int) -> int:
	return floori(_investment(id) * SELL_FRACTION)


func sell(id: int) -> void:
	if paused or over or not towers.has(id):
		return
	coins += sell_price(id)
	ground.cells[towers[id].position] = -1
	towers.erase(id)
	tower_sold.emit(id)
	_towers_changed()


func _towers_changed() -> void:
	if not active:
		_save_wave_start()
	changed.emit()


func _save_wave_start() -> void:
	checkpoint.emit({
		"level": level_id, "wave": wave, "coins": coins, "bananas": bananas,
		"escaped": escaped, "recovered": recovered, "towers": towers.duplicate(true),
	})


func start_wave() -> void:
	if active or over or paused:
		return
	countdown = 0.0
	for tower: Dictionary in towers.values():
		tower.cooldown = 0.0
	_save_wave_start()
	active = true
	_queue = Data.wave_order(level.waves[wave])
	_spawn_timer = level.interval
	_spawn()
	set_physics_process(true)
	changed.emit()


func pause(value: bool) -> void:
	paused = value
	set_physics_process((active or countdown > 0.0) and not paused)


func _physics_process(delta: float) -> void:
	if paused or over:
		return
	if countdown > 0.0:
		var previous := ceili(countdown)
		countdown = maxf(0.0, countdown - delta)
		if countdown <= 0.00001:
			start_wave()
		elif ceili(countdown) != previous:
			changed.emit()
		return
	for step in speed:
		if active:
			_step(delta)


func _step(delta: float) -> void:
	_spawn_timer -= delta
	if _spawn_timer <= 0.0 and not _queue.is_empty():
		_spawn()
		_spawn_timer += float(level.interval)

	for animal in animals.duplicate():
		animal.advance(delta, curve, _length)
		if animal.returning and animal.distance == 0.0:
			escaped += animal.carrying
			animals.erase(animal)
			changed.emit()
			if escaped == Data.BANANAS:
				_finish(false)
				return
		elif not animal.returning and animal.distance == _length:
			animal.returning = true
			animal.carrying = mini(bananas, animal.stats.carry)
			bananas -= animal.carrying
			changed.emit()

	for index: int in towers:
		var tower: Dictionary = towers[index]
		tower.cooldown = maxf(0.0, float(tower.cooldown) - delta)
		if tower.cooldown <= 0.000001:
			_fire(index, tower)
	if animals.is_empty() and _queue.is_empty():
		coins += 20
		wave += 1
		active = false
		if wave == level.waves.size():
			_finish(true)
		else:
			countdown = BETWEEN_WAVES
			_save_wave_start()
			changed.emit()


func _spawn() -> void:
	animals.append(Animal.new(_queue.pop_front(), level.route[0]))


func _fire(index: int, tower: Dictionary) -> void:
	var info: Dictionary = Data.MONKEYS[tower.kind]
	var origin: Vector2 = tower.position
	var target := Aim.pick(animals, origin, float(info.range) * Data.GRID)
	if target == null:
		return
	tower.cooldown = info.interval
	var radius := 0.0
	if tower.kind == "coconut":
		radius = (1.3 if tower.upgraded else 1.0) * Data.GRID
	fired.emit(tower.kind, origin, target.position, radius, index)
	if tower.kind == "coconut":
		for animal in animals.duplicate():
			if animal.position.distance_squared_to(target.position) <= radius * radius:
				_hit(animal, 1)
	else:
		if tower.kind == "net":
			target.apply_slow(0.45 if tower.upgraded else 0.30)
		_hit(target, 2 if tower.kind == "dart" and tower.upgraded else 1)


func _hit(animal: Animal, damage: int) -> void:
	animal.damage(damage)
	struck.emit(animal)
	if animal.health > 0:
		return
	# A removed animal is no longer available to subsequent towers in this physics tick.
	animals.erase(animal)
	coins += 5
	if animal.carrying > 0:
		bananas += animal.carrying
		recovered += animal.carrying
		bananas_returned.emit(animal.position, level.route.back(), animal.carrying)
	defeated.emit(animal.position, 5)
	changed.emit()


func _finish(won: bool) -> void:
	over = true
	active = false
	set_physics_process(false)
	changed.emit()
	settled.emit(won)

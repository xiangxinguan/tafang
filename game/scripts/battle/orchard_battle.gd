extends Path2D

signal changed
signal checkpoint(snapshot: Dictionary)
signal tower_sold(id: int)
signal fired(kind: String, from: Vector2, attack: Dictionary, slot: int)
signal animal_spawned(animal: Animal)
signal struck(animal: Animal)
signal defeated(at: Vector2, reward: int)
signal bananas_returned(at: Vector2, to: Vector2, amount: int)
signal cargo_taken(at: Vector2, amount: int)
signal cargo_escaped(at: Vector2, amount: int)
signal wave_phase(event: WaveEvent)
signal settled(won: bool)

enum WaveEvent {STARTED, ENDED, TICK}
const Data := preload("res://data/campaign.gd")
const Animal := preload("res://scripts/battle/animal.gd")
const Aim := preload("res://scripts/battle/tower_fire.gd")
const Wave := preload("res://scripts/battle/wave_queue.gd")
const Ground := preload("res://data/build_ground.gd")
const Route := preload("res://data/battle_route.gd")
const BETWEEN_WAVES := 3.0
const SELL_FRACTION := 0.70

var level_id := 1
var level: Dictionary
var ground := Ground.new()
var countdown := 0.0
var paused := false
var _next_id := 0
var king_built := false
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
var _queue := Wave.new()
var _length: float


func setup(id: int, snapshot: Dictionary, challenge_level: Dictionary = {}) -> void:
	level_id = id
	level = Data.LEVELS[id - 1] if challenge_level.is_empty() else challenge_level
	coins = snapshot.get("coins", level.cash)
	bananas = snapshot.get("bananas", Data.BANANAS)
	escaped = snapshot.get("escaped", 0)
	recovered = snapshot.get("recovered", 0)
	wave = snapshot.get("wave", 0)
	king_built = snapshot.get("king_built", false)
	towers = snapshot.get("towers", {}).duplicate(true)
	var path := Route.rounded(PackedVector2Array(level.route))
	ground.setup(id, Array(path))
	for unplaced in ground.restore(towers, level.slots):
		coins += Data.tower_investment(towers[unplaced])
		towers.erase(unplaced)
	for key: int in towers:
		_next_id = maxi(_next_id, key + 1)
	curve = Curve2D.new()
	curve.bake_interval = 2.0
	for point in path:
		curve.add_point(point)
	_length = curve.get_baked_length()
	set_physics_process(false)


func can_build(kind: String) -> bool:
	var stats: Dictionary = Data.MONKEYS[kind]
	return not paused and not over and level_id >= stats.level and coins >= stats.cost \
		and not (kind == "king" and king_built)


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
	king_built = king_built or kind == "king"
	ground.cells[at] = id
	coins -= int(Data.MONKEYS[kind].cost)
	_towers_changed()
	return id


func upgrade(index: int) -> bool:
	if paused or over or not towers.has(index):
		return false
	var tower: Dictionary = towers[index]
	var price: int = Data.MONKEYS[tower.kind].upgrade
	if tower.upgraded or coins < price:
		return false
	tower.upgraded = true
	coins -= price
	_towers_changed()
	return true


func sell_price(id: int) -> int:
	return roundi(Data.tower_investment(towers[id]) * SELL_FRACTION)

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
		"king_built": king_built,
	})


func start_wave() -> void:
	if active or over or paused:
		return
	countdown = 0.0
	for tower: Dictionary in towers.values():
		tower.cooldown = 0.0
	_save_wave_start()
	active = true
	wave_phase.emit(WaveEvent.STARTED)
	_spawn(_queue.start(level.waves[wave], level.interval))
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
			wave_phase.emit(WaveEvent.TICK)
			changed.emit()
		return
	for animal in animals:
		animal.previous_distance = animal.distance
	for step in speed:
		if active:
			_step(delta)


func _step(delta: float) -> void:
	var next := _queue.advance(delta)
	if next != "":
		_spawn(next)

	for animal in animals.duplicate():
		animal.advance(delta, curve, _length)
		if animal.returning and animal.distance == 0.0:
			escaped += animal.carrying
			animals.erase(animal)
			if animal.carrying > 0:
				cargo_escaped.emit(animal.position, animal.carrying)
			changed.emit()
			if escaped == Data.BANANAS:
				_finish(false)
				return
		elif not animal.returning and animal.distance == _length:
			bananas -= animal.take_bananas(bananas)
			if animal.carrying > 0:
				cargo_taken.emit(animal.position, animal.carrying)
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
		wave_phase.emit(WaveEvent.ENDED)
		if wave == level.waves.size():
			_finish(true)
		else:
			countdown = BETWEEN_WAVES
			_save_wave_start()
			changed.emit()


func _spawn(kind: String) -> void:
	var animal := Animal.new(kind, level.route[0])
	animals.append(animal)
	animal_spawned.emit(animal)


func _fire(index: int, tower: Dictionary) -> void:
	var attack := Aim.attack(tower, animals)
	if attack.is_empty():
		return
	tower.cooldown = Data.MONKEYS[tower.kind].interval
	fired.emit(tower.kind, tower.position, attack, index)
	for animal: Animal in attack.targets:
		_hit(animal, attack.damage, tower.kind == "crossbow")


func _hit(animal: Animal, damage: int, pierce := false) -> void:
	animal.damage(damage, pierce)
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

extends "res://scripts/battle/tower_field.gd"

signal checkpoint(snapshot: Dictionary)
signal fired(kind: String, from: Vector2, attack: Dictionary, slot: int)
signal animal_spawned(animal: Animal)
signal struck(animal: Animal)
signal defeated(at: Vector2, reward: int)
signal bananas_returned(at: Vector2, to: Vector2, amount: int)
signal cargo_taken(at: Vector2, amount: int)
signal cargo_escaped(at: Vector2, amount: int)
signal wave_phase(event: WaveEvent)
signal settled(won: bool)
signal module_triggered(key: StringName, at: Vector2)
signal bear_warned(at: Vector2)

enum WaveEvent {STARTED, ENDED, TICK}
const Animal := preload("res://scripts/battle/animal.gd")
const Aim := preload("res://scripts/battle/tower_fire.gd")
const Wave := preload("res://scripts/battle/wave_queue.gd")
const Route := preload("res://data/battle_route.gd")
const Modules := preload("res://scripts/battle/barn_modules.gd")
const Prep := preload("res://data/orchard_prep.gd")
const Rules := preload("res://data/rule_challenges.gd")
const BETWEEN_WAVES := 3.0

var level: Dictionary
var rule_id: StringName = &""
var modules := Modules.new()
var countdown := 0.0
var animals: Array[Animal] = []
var staves: Array[Aim.Staff] = []
var bananas := Data.BANANAS
var capacity := Data.BANANAS
var match_id := ""
var warehouse_tier := 0
var escaped := 0
var recovered := 0
var wave := 0
var command_enabled := false
var command_charges := 0
var command_left := 0.0
var active := false
var speed := 1
var _campaign := false
var _queue := Wave.new()
var _length: float


func _init() -> void:
	bananas_returned.connect(_return_bonus)


func setup(id: int, snapshot: Dictionary, challenge_level: Dictionary = {}, cleared := 0, tier := 0) -> void:
	level_id = id
	match_id = snapshot.get("match_id", "")
	if match_id == "":
		match_id = Crypto.new().generate_random_bytes(12).hex_encode()
	level = Data.LEVELS[id - 1] if challenge_level.is_empty() else challenge_level
	tower_limit = int(Rules.MODES[rule_id].limit) if rule_id != &"" else 0
	coins = snapshot.get("coins", level.cash)
	_campaign = challenge_level.is_empty() and rule_id == &""
	if _campaign:
		level = level.duplicate()
		level.interval = Data.PRESSURE[id - 1].interval
	specializations_enabled = _campaign and id >= 2
	command_enabled = _campaign and id >= 3
	command_left = 0.0
	if command_enabled:
		command_charges = clampi(int(snapshot.get("command_charges", 1)), 0, Tactics.COMMAND_MAX)
	else:
		command_charges = 0
	warehouse_tier = 0
	capacity = Data.BANANAS
	if _campaign:
		if snapshot.has("bananas") or snapshot.has("wave"):
			warehouse_tier = int(snapshot.get("warehouse_tier", 0))
			capacity = int(snapshot.get("capacity", Data.BANANAS))
		else:
			warehouse_tier = tier
			capacity = Prep.CAPACITIES[tier]
	bananas = snapshot.get("bananas", capacity)
	escaped = snapshot.get("escaped", 0)
	recovered = snapshot.get("recovered", 0)
	wave = snapshot.get("wave", 0)
	king_built = snapshot.get("king_built", false)
	var path := Route.rounded(PackedVector2Array(level.route))
	_restore_towers(snapshot, path, level.slots)
	modules.setup(snapshot, cleared if _campaign else 0)
	curve = Curve2D.new()
	curve.bake_interval = 2.0
	for point in path:
		curve.add_point(point)
	_length = curve.get_baked_length()
	set_physics_process(false)


func equip_module(key: StringName) -> bool:
	if active or paused or over:
		return false
	var balance := modules.equip(key, coins)
	if balance < 0:
		return false
	coins = balance
	_save_wave_start()
	changed.emit()
	return true


func can_use_command() -> bool:
	return command_enabled and command_charges > 0 and command_left == 0.0 \
		and active and not paused and not over \
		and not animals.is_empty()


func use_command() -> bool:
	if not can_use_command():
		return false
	command_charges -= 1
	command_left = Tactics.COMMAND_SECONDS
	for animal in animals:
		animal.command_left = command_left
	changed.emit()
	return true


func _towers_changed() -> void:
	if not active:
		_save_wave_start()
	super._towers_changed()


func _save_wave_start() -> void:
	checkpoint.emit({
		"level": level_id, "wave": wave, "coins": coins, "bananas": bananas,
		"capacity": capacity, "warehouse_tier": warehouse_tier,
		"command_charges": command_charges,
		"match_id": match_id,
		"escaped": escaped, "recovered": recovered, "towers": towers.duplicate(true),
		"king_built": king_built, "module": String(modules.selected), "module_locked": modules.locked,
	})


func start_wave() -> void:
	if active or over or paused:
		return
	countdown = 0.0
	for tower: Dictionary in towers.values():
		tower.cooldown = 0.0
	modules.locked = true
	modules.spent = false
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
	if command_left > 0.0:
		command_left = maxf(0.0, command_left - delta)
		if command_left == 0.0:
			changed.emit()
	var next := _queue.advance(delta)
	if next != "":
		var was_empty := animals.is_empty()
		_spawn(next)
		if was_empty and can_use_command():
			changed.emit()

	for animal in animals.duplicate():
		animal.advance(delta, curve, _length)
		if animal.returning and animal.distance == 0.0:
			escaped += animal.carrying
			animals.erase(animal)
			if animal.carrying > 0:
				cargo_escaped.emit(animal.position, animal.carrying)
			changed.emit()
			if escaped >= capacity:
				_finish(false)
				return
		elif not animal.returning and animal.distance == _length:
			var triggered := modules.take(animal, bananas)
			bananas -= animal.carrying
			if triggered:
				module_triggered.emit(modules.selected, animal.position)
			if animal.carrying > 0:
				cargo_taken.emit(animal.position, animal.carrying)
			changed.emit()

	for i in range(staves.size() - 1, -1, -1):
		if not staves[i].advance(delta, animals, _hit):
			staves.remove_at(i)
	for index: int in towers:
		var tower: Dictionary = towers[index]
		tower.cooldown = maxf(0.0, float(tower.cooldown) - delta)
		if tower.cooldown <= 0.000001:
			_fire(index, tower)
	if animals.is_empty() and _queue.is_empty():
		staves.clear()
		coins += 20
		wave += 1
		command_left = 0.0
		if command_enabled and wave % Tactics.COMMAND_REFILL_WAVES == 0:
			command_charges = mini(command_charges + 1, Tactics.COMMAND_MAX)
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
	if _campaign:
		animal.stats = Data.campaign_stats(level_id, wave, kind)
		animal.health = animal.stats.hp
	if kind == "bear" and rule_id == &"bear":
		animal.rush = Animal.Rush.new()
	animals.append(animal)
	animal_spawned.emit(animal)


func _fire(index: int, tower: Dictionary) -> void:
	var attack := Aim.attack(tower, animals, curve)
	if attack.is_empty():
		return
	tower.cooldown = Data.MONKEYS[tower.kind].interval
	fired.emit(tower.kind, tower.position, attack, index)
	if attack.has("staff"):
		staves.append(attack.staff)
		return
	for animal: Animal in attack.targets:
		_hit(animal, attack.damage, tower.kind == "crossbow")


func _hit(animal: Animal, damage: int, pierce := false) -> void:
	animal.damage(damage, pierce)
	if animal.rush and animal.rush.begin(animal.health):
		bear_warned.emit(animal.position)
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
	staves.clear()
	over = true
	active = false
	set_physics_process(false)
	changed.emit()
	settled.emit(won)


func _return_bonus(_from: Vector2, to: Vector2, _amount: int) -> void:
	var reward := modules.return_bonus()
	if reward > 0:
		coins += reward
		module_triggered.emit(modules.selected, to)

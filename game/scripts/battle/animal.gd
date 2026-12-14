extends RefCounted

const Data := preload("res://data/campaign.gd")
const Rush := preload("res://scripts/battle/bear_rush.gd")
const Tactics := preload("res://data/tower_tactics.gd")

var kind: String
var stats: Dictionary
var distance := 0.0
var previous_distance := 0.0
var health: int
var returning := false
var carrying := 0
var slow := 0.0
var slow_left := 0.0
var command_left := 0.0
var position: Vector2
var rush: Rush


func _init(type: String, start: Vector2) -> void:
	kind = type
	stats = Data.ENEMIES[kind]
	health = stats.hp
	position = start


func advance(delta: float, curve: Curve2D, length: float) -> void:
	var speed: float = stats.loaded if carrying > 0 else stats.speed
	var slowed_time := minf(slow_left, delta)
	var movement := rush.movement_time(delta, slow, slow_left) if rush else delta - slow * slowed_time
	if command_left > 0.0:
		var command_time := minf(command_left, delta)
		var overlap := minf(command_time, slowed_time)
		movement -= Tactics.COMMAND_SLOW * command_time - minf(slow, Tactics.COMMAND_SLOW) * overlap
		command_left = maxf(0.0, command_left - delta)
	var travel := speed * Data.GRID * movement
	distance = maxf(0.0, distance - travel) if returning else minf(length, distance + travel)
	position = curve.sample_baked(distance)
	slow_left = maxf(0.0, slow_left - delta)
	if slow_left == 0.0:
		slow = 0.0


func apply_slow(amount: float) -> void:
	slow = maxf(slow, amount)
	slow_left = 2.0


func take_bananas(stock: int) -> int:
	returning = true
	carrying = mini(stock, stats.carry)
	return carrying


func damage(amount: int, pierce := false) -> void:
	health = maxi(0, health - (amount if pierce else maxi(1, amount - int(stats.armor))))

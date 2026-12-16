extends RefCounted

const Animal := preload("res://scripts/battle/animal.gd")
const Data := preload("res://data/campaign.gd")
const Tactics := preload("res://data/tower_tactics.gd")
const WINDUP := .19
const FLIGHT := .31
const SPIN := 2.4
const PERIOD := .4
const EPSILON := .000001

var center: Vector2
var radius: float
var damage: int
var control: bool
var age := -(WINDUP + FLIGHT)
var _next_hit: Dictionary[Animal, float] = {}


func _init(target: Animal, curve: Curve2D, upgraded: bool, branch: StringName) -> void:
	center = _intercept(target, curve) if curve else target.position
	radius = Data.GRID * (1.25 if upgraded else 1.0)
	damage = damage_for(upgraded, branch)
	control = branch == Tactics.CONTROL


static func damage_for(upgraded: bool, branch: StringName) -> int:
	return (4 if upgraded else 3) + (Tactics.bonus_damage("king") if branch == Tactics.POWER else 0)


# Predict once along the lane. A turn, a kill or a different priority cannot move a thrown staff.
func _intercept(target: Animal, curve: Curve2D) -> Vector2:
	var speed: float = target.stats.loaded if target.carrying > 0 else target.stats.speed
	var travel_time := WINDUP + FLIGHT
	var slow := target.slow * minf(travel_time, target.slow_left)
	var command := minf(travel_time, target.command_left)
	var overlap := minf(command, target.slow_left) * minf(target.slow, Tactics.COMMAND_SLOW)
	travel_time -= slow + command * Tactics.COMMAND_SLOW - overlap
	if target.rush and target.rush.phase == Animal.Rush.Phase.WINDUP:
		travel_time = maxf(0, travel_time - target.rush.left)
	var offset := travel_time * speed * Data.GRID
	var distance := target.distance + (-offset if target.returning else offset)
	return curve.sample_baked(clampf(distance, 0, curve.get_baked_length()))


# Check entry every physics step, even between pulses. Each creature has its own cooldown.
func advance(delta: float, animals: Array[Animal], hit: Callable) -> bool:
	age += delta
	if age + EPSILON >= SPIN:
		return false
	if age < -EPSILON:
		return true
	for i in range(animals.size() - 1, -1, -1):
		var animal := animals[i]
		if center.distance_squared_to(animal.position) > radius * radius:
			continue
		if age + EPSILON < _next_hit.get(animal, -INF):
			continue
		_next_hit[animal] = age + PERIOD
		if control:
			animal.apply_slow(Tactics.CONTROL_SLOW)
		hit.call(animal, damage)
	return true

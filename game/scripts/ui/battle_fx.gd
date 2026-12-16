extends Node2D

signal animal_reacted(kind: String, at: Vector2, defeated: bool)
signal reward_shown(at: Vector2)
signal return_started(at: Vector2)
signal delivered(at: Vector2)

const Art := preload("res://scripts/ui/orchard_art.gd")
const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Animal := preload("res://scripts/battle/animal.gd")
const Projectiles := preload("res://scripts/ui/projectile_fx.gd")
const Prep := preload("res://data/orchard_prep.gd")

var battle: Battle
var projectiles := Projectiles.new()
var coins: Array[Dictionary] = []
var flights: Array[Dictionary] = []
var hits: Array[Dictionary] = []
var fading: Dictionary[Animal, float] = {}
var aim: Dictionary = {}
var attacks: Dictionary[int, Projectiles.Flight] = {}
var clock := 0.0
var tremor_point: Vector2
var tremor_end := 0.0
var _arrivals: Dictionary
var _last_impact := 0.0


func _ready() -> void:
	process_priority = -1
	battle.fired.connect(_fire)
	battle.struck.connect(_strike)
	battle.defeated.connect(func(at: Vector2, reward: int) -> void:
		coins.append({"at": at, "label": "+%d" % reward, "time": _last_impact, "audible": true}))
	battle.bananas_returned.connect(func(at: Vector2, to: Vector2, amount: int) -> void:
		flights.append({"at": at, "to": to, "amount": amount, "time": _last_impact}))
	battle.module_triggered.connect(func(key: StringName, at: Vector2) -> void:
		if key == &"cart":
			coins.append({"at": at, "label": "+%d" % Prep.CART_COINS, "time": _last_impact, "audible": false}))


func _fire(kind: String, from: Vector2, attack: Dictionary, slot: int) -> void:
	var target: Animal = attack.target
	var point: Vector2 = attack.staff.center if attack.has("staff") else projectiles.position_of(target)
	aim[slot] = from.angle_to_point(point)
	var index := projectiles.flights.size()
	_arrivals = projectiles.play(kind, from, attack, slot, clock)
	var upgraded: bool = battle.towers.get(slot, {}).get("upgraded", false)
	for i in range(index, projectiles.flights.size()):
		projectiles.flights[i].enhanced = upgraded
	attacks[slot] = projectiles.flights[index]


func _strike(animal: Animal) -> void:
	# Ground hits have no flight delay. Let the next frame deliver their effects once.
	_last_impact = _arrivals.get(animal, clock + .000001)
	_arrivals.erase(animal)
	var defeated := animal.health == 0
	hits.append({"animal": animal, "time": _last_impact, "defeated": defeated})
	if defeated:
		fading[animal] = _last_impact + .07


func shake() -> Vector2:
	var strength := maxf(0.0, tremor_end - clock) * 17.0
	return Vector2(sin(clock * 148.0), cos(clock * 112.0) * .62) * strength


func _process(delta: float) -> void:
	var previous := clock
	clock += delta * battle.speed
	projectiles.advance(clock)
	for i in range(hits.size() - 1, -1, -1):
		var hit := hits[i]
		if previous < hit.time and clock >= hit.time:
			var animal: Animal = hit.animal
			animal_reacted.emit(animal.kind, animal.position, hit.defeated)
			if animal.kind == "bear":
				tremor_point = projectiles.position_of(animal)
				tremor_end = clock + .24
		if clock - float(hit.time) >= .12:
			hits.remove_at(i)
	for animal: Animal in fading.keys():
		if clock >= fading[animal]:
			fading.erase(animal)
	for i in range(coins.size() - 1, -1, -1):
		var coin := coins[i]
		if coin.audible and previous < coin.time and clock >= coin.time:
			reward_shown.emit(coin.at)
		if clock - coin.time > .75:
			coins.remove_at(i)
	for i in range(flights.size() - 1, -1, -1):
		var flight := flights[i]
		if previous < flight.time and clock >= flight.time:
			return_started.emit(flight.at)
		if clock - flight.time > .58:
			flights.remove_at(i)
			delivered.emit(flight.to)
	queue_redraw()


func _draw() -> void:
	if clock < tremor_end:
		var t := 1.0 - (tremor_end - clock) / .24
		draw_arc(tremor_point, lerpf(15, 55, t), 0, TAU, 32, Color("#ffe9ac", (1 - t) * .72), 3, true)
	projectiles.draw(self, clock)
	if battle.rule_id == &"bear":
		for animal in battle.animals:
			if animal.rush:
				_bear_phase(animal)
	for hit in hits:
		var age := clock - float(hit.time)
		if age >= 0.0:
			var center: Vector2 = projectiles.position_of(hit.animal) - Vector2(0, 20)
			var left := 1.0 - age / .12
			draw_circle(center, 4.0 * left, Color("#fff3ce", left * .79), true, -1, true)
	for token in coins:
		if clock < token.time:
			continue
		var t := clampf((clock - float(token.time)) / 0.75, 0.0, 1.0)
		var pos: Vector2 = token.at + Vector2(-16, -22 - 38 * t)
		var font := ThemeDB.fallback_font
		draw_string_outline(font, pos, token.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, 4, Color("#59361e", 1 - t))
		draw_string(font, pos, token.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color("#ffe46e", 1 - t))
	for flight in flights:
		if clock < flight.time:
			continue
		var t := clampf((clock - float(flight.time)) / 0.58, 0.0, 1.0)
		var pos: Vector2 = flight.at.lerp(flight.to, t) - Vector2(0, 4.0 * t * (1.0 - t) * 83.0)
		for i in int(flight.amount):
			Art.icon(self, "banana", pos + Vector2(i * 11, -i * 5), 12.0)


func _bear_phase(animal: Animal) -> void:
	if animal.rush.phase == Animal.Rush.Phase.WINDUP:
		var pulse := .6 + .35 * sin(clock * 9.0 * TAU)
		draw_circle(projectiles.position_of(animal), 34.0 + pulse * 10.0, Color(Color("#ee4035"), .23 * pulse), true, -1, true)
		draw_arc(projectiles.position_of(animal), 37.0 + pulse * 7.0, 0, TAU, 40, Color(Color("#ff7460"), pulse), 3.0, true)
	elif animal.rush.phase == Animal.Rush.Phase.RUSH:
		var mover := animal.position - battle.curve.sample_baked(animal.previous_distance)
		var trail := -mover.normalized() * 38.0
		for y in [-15.0, -2.0, 11.0]:
			var point := projectiles.position_of(animal) + Vector2(0, y)
			draw_line(point, point + trail, Color("#fb805b", .72), 2.8, true)

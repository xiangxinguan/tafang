extends Node2D

signal delivered

const Art := preload("res://scripts/ui/orchard_art.gd")
const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Animal := preload("res://scripts/battle/animal.gd")
const Ravine := preload("res://scripts/ui/ravine_fx.gd")

var battle: Battle
var shots: Array[Dictionary] = []
var coins: Array[Dictionary] = []
var flights: Array[Dictionary] = []
var flashes: Dictionary = {}
var aim: Dictionary = {}
var kicks: Dictionary = {}
var clock := 0.0
var tremor_point: Vector2
var tremor_end := 0.0


func _ready() -> void:
	battle.fired.connect(_fire)
	battle.chained.connect(func(points: PackedVector2Array) -> void:
		var lifted := points.duplicate()
		for i in lifted.size():
			lifted[i] -= Vector2(0, 17 if i == 0 else 9)
		shots.append({"kind": "lightning", "points": lifted, "time": clock}))
	battle.struck.connect(_strike)
	battle.defeated.connect(func(at: Vector2, reward: int) -> void:
		coins.append({"at": at, "label": "+%d" % reward, "time": clock}))
	battle.bananas_returned.connect(func(at: Vector2, to: Vector2, amount: int) -> void:
		flights.append({"at": at, "to": to, "amount": amount, "time": clock}))


func _fire(kind: String, from: Vector2, to: Vector2, radius: float, slot: int) -> void:
	aim[slot] = from.angle_to_point(to)
	kicks[slot] = clock + 0.16
	if kind != "drum":
		shots.append({"kind": kind, "from": from - Vector2(0, 19), "to": to - Vector2(0, 8),
			"radius": radius, "time": clock})


func _strike(animal: Animal) -> void:
	flashes[animal] = clock + .12
	if animal.kind == "bear":
		tremor_point = animal.position
		tremor_end = clock + .24


func shake() -> Vector2:
	var strength := maxf(0.0, tremor_end - clock) * 17.0
	return Vector2(sin(clock * 148.0), cos(clock * 112.0) * .62) * strength


func _process(delta: float) -> void:
	clock += delta
	while not shots.is_empty() and clock - shots[0].time > 0.52:
		shots.pop_front()
	while not coins.is_empty() and clock - coins[0].time > 0.75:
		coins.pop_front()
	while not flights.is_empty() and clock - flights[0].time > 0.58:
		flights.pop_front()
		delivered.emit()
	for animal in flashes.keys():
		if flashes[animal] < clock:
			flashes.erase(animal)
	queue_redraw()


func flash(animal: Animal) -> bool:
	return flashes.get(animal, 0.0) > clock


func kick(slot: int) -> float:
	return maxf(0.0, float(kicks.get(slot, 0.0)) - clock) * 29.0


func _draw() -> void:
	if clock < tremor_end:
		var t := 1.0 - (tremor_end - clock) / .24
		draw_arc(tremor_point, lerpf(15, 55, t), 0, TAU, 32, Color("#ffe9ac", (1 - t) * .72), 3, true)
	for shot in shots:
		_draw_shot(shot)
	for animal: Animal in flashes:
		var t := clampf((float(flashes[animal]) - clock) / 0.12, 0.0, 1.0)
		var center := animal.position - Vector2(0, 8)
		for i in 5:
			var ray := Vector2.from_angle(i * TAU / 5.0 + 0.35)
			draw_line(center + ray * (13.0 - 5.0 * t), center + ray * (19.0 - 4.0 * t),
				Color("#ffefb8", t), 2, true)
	for token in coins:
		var t := clampf((clock - float(token.time)) / 0.75, 0.0, 1.0)
		var pos: Vector2 = token.at + Vector2(-16, -22 - 38 * t)
		var font := ThemeDB.fallback_font
		draw_string_outline(font, pos, token.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, 4, Color("#59361e", 1 - t))
		draw_string(font, pos, token.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color("#ffe46e", 1 - t))
	for flight in flights:
		var t := clampf((clock - float(flight.time)) / 0.58, 0.0, 1.0)
		var pos: Vector2 = flight.at.lerp(flight.to, t) - Vector2(0, 4.0 * t * (1.0 - t) * 83.0)
		for i in int(flight.amount):
			Art.icon(self, "banana", pos + Vector2(i * 11, -i * 5), 12.0)


func _draw_shot(shot: Dictionary) -> void:
	var age := clock - float(shot.time)
	if shot.kind == "lightning":
		Ravine.lightning(self, shot.points, age)
		return
	var from: Vector2 = shot.from
	var to: Vector2 = shot.to
	if shot.kind == "crossbow":
		Ravine.bolt(self, from, to, age)
	elif shot.kind == "king":
		Ravine.sweep(self, from + Vector2(0, 19), to, shot.radius, age)
	elif shot.kind == "coconut":
		if age <= 0.19:
			var t := age / 0.19
			var at := from.lerp(to, t) - Vector2(0, 4.0 * t * (1.0 - t) * 58.0)
			draw_circle(at, 9, Color("#693f2a"), true, -1, true)
			draw_circle(at + Vector2(-2, -4), 4, Color("#d5ac6b"), true, -1, true)
		else:
			_ring(to, shot.radius, (age - 0.19) / 0.33)
	elif age < 0.15:
		var t := age / 0.15
		var lead := from.lerp(to, t)
		var tail := from.lerp(to, maxf(0, t - 0.26))
		var color := Color("#fbffe5") if shot.kind == "dart" else Color("#a8ff80")
		draw_line(tail, lead, Color(color, 0.85), 3.5, true)
		draw_circle(lead, 3, color, true, -1, true)


func _ring(at: Vector2, reach: float, t: float) -> void:
	var radius := lerpf(10.0, reach, t)
	draw_circle(at, radius, Color("#ffe08b", (1.0 - t) * 0.21), true, -1, true)
	draw_arc(at, radius, 0, TAU, 40, Color("#fff0b0", 1.0 - t), 4, true)
	for i in 10:
		var pos := at + Vector2.from_angle(i * TAU / 10) * (radius * 0.93)
		draw_circle(pos, 4.5 * (1.0 - t), Color("#fff2b4", 1.0 - t), true, -1, true)

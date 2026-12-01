extends RefCounted

signal landed(kind: String, at: Vector2, slot: int)

const Studio := preload("res://scripts/ui/cast_studio.gd")
const Animal := preload("res://scripts/battle/animal.gd")
const MODELS := {
	"dart": preload("res://assets/projectiles/dart.glb"),
	"coconut": preload("res://assets/projectiles/coconut.glb"),
	"net": preload("res://assets/projectiles/net.glb"),
	"crossbow": preload("res://assets/projectiles/crossbow.glb"),
	"drum": preload("res://assets/projectiles/drum.glb"),
	"king": preload("res://assets/projectiles/king.glb")
}
const TINTS := {
	"dart": Color("#d8e994"), "coconut": Color("#f9c584"), "net": Color("#b5ed91"),
	"crossbow": Color("#ffd477"), "drum": Color("#e7baff"), "king": Color("#ffd080")
}
const AFTER := 0.24

class Flight:
	var kind: String
	var origin: Vector2
	var previous: Animal
	var target: Animal
	var starts: float
	var duration: float
	var radius := 0.0
	var slot := -1
	var model: Node3D
	var landing := Vector2.INF

	func departure() -> Vector2:
		return previous.position if previous else origin

	func destination() -> Vector2:
		if landing != Vector2.INF and kind != "net":
			return landing
		return target.position

	func arrives() -> float:
		return starts + duration

var flights: Array[Flight] = []


func play(kind: String, origin: Vector2, attack: Dictionary, slot: int, now: float) -> Dictionary:
	var target: Animal = attack.target
	var targets: Array[Animal] = attack.targets
	var arrivals := {}
	if kind == "drum":
		var previous: Animal
		for current in targets:
			var at := origin if not previous else previous.position
			var span := clampf(at.distance_to(current.position) / 840.0, .16, .27)
			if previous:
				span = clampf(at.distance_to(current.position) / 1050.0, .095, .14)
			var hop := _launch(kind, at, current, now, span)
			hop.previous = previous
			hop.slot = slot
			now = hop.arrives()
			arrivals[current] = now
			previous = current
		return arrivals
	var span := _air_time(kind, origin.distance_to(target.position))
	var shot := _launch(kind, origin, target, now, span)
	shot.radius = attack.radius
	shot.slot = slot
	for current in targets:
		var arrival := shot.arrives()
		if kind == "king":
			var fraction := origin.distance_to(current.position) / maxf(shot.radius, 1.0)
			arrival = now + lerpf(.07, span, clampf(fraction, 0.0, 1.0))
		arrivals[current] = arrival
	return arrivals


func _launch(kind: String, origin: Vector2, target: Animal, now: float, duration: float) -> Flight:
	var shot := Flight.new()
	shot.kind = kind
	shot.origin = origin
	shot.target = target
	shot.starts = now
	shot.duration = duration
	flights.append(shot)
	return shot


func _air_time(kind: String, travel: float) -> float:
	match kind:
		"dart":
			return clampf(travel / 685.0, .16, .30)
		"crossbow":
			return clampf(travel / 1050.0, .15, .26)
		"net":
			return clampf(travel / 625.0, .22, .36)
		"coconut":
			return clampf(travel / 584.0, .25, .40)
		_:
			return .41


func staff_in_motion(slot: int, now: float) -> bool:
	for shot in flights:
		if shot.kind == "king" and shot.slot == slot and now < shot.arrives():
			return true
	return false


func advance(now: float) -> void:
	for shot in flights:
		if now >= shot.arrives() and shot.landing == Vector2.INF:
			shot.landing = shot.target.position
			landed.emit(shot.kind, shot.landing, shot.slot)
	for i in range(flights.size() - 1, -1, -1):
		var shot := flights[i]
		if now >= shot.arrives() + AFTER:
			if shot.model:
				shot.model.queue_free()
			flights.remove_at(i)


func sync(stage: SubViewport, ground: Callable, now: float) -> void:
	for shot in flights:
		if now < shot.starts:
			continue
		var linger := shot.kind == "net" and now < shot.arrives() + .16
		if now >= shot.arrives() and not linger:
			if shot.model:
				shot.model.hide()
			continue
		if not shot.model:
			shot.model = Studio.painted_model(MODELS[shot.kind])
			stage.add_child(shot.model)
		var t := clampf((now - shot.starts) / shot.duration, 0.0, 1.0)
		var from: Vector3 = ground.call(shot.departure())
		var to: Vector3 = ground.call(shot.destination())
		var travel := to - from
		var yaw := atan2(travel.x, travel.z)
		if shot.kind == "king":
			var spin := yaw + t * TAU * 1.12
			var arm := .42 + sin(t * PI) * .63
			shot.model.position = from + Vector3(sin(spin) * arm, 1.05 + sin(t * PI) * .27, cos(spin) * arm)
			shot.model.rotation = Vector3(.18 * cos(spin), spin + PI * .5, -.13)
			continue
		var start_y := .99 if not shot.previous else .48
		var apex := .36
		match shot.kind:
			"coconut": apex = 1.36
			"net": apex = .81
			"drum": apex = .51
			"crossbow": apex = .13
		shot.model.position = from.lerp(to, t) + Vector3.UP * (lerpf(start_y, .43, t) + 4.0 * apex * t * (1.0 - t))
		var tilt := atan2(.43 - start_y + 4.0 * apex * (1.0 - 2.0 * t), maxf(travel.length(), .01))
		shot.model.rotation = Vector3(-tilt, yaw, t * .46)
		match shot.kind:
			"coconut", "drum":
				shot.model.rotation.x -= t * TAU * .74
				shot.model.rotation.z = t * 2.2
			"net":
				var open := smoothstep(0.06, 0.86, t)
				shot.model.scale = Vector3(lerpf(.28, 1.04, open), lerpf(.56, .88, open), lerpf(.38, 1.04, open))
				shot.model.rotation = Vector3(lerpf(-.48, .02, open), yaw + t * .75, .26 * (1.0 - open))


func draw(canvas: Node2D, now: float) -> void:
	for shot in flights:
		var age := now - shot.starts
		if age < 0.0:
			continue
		if shot.kind == "king":
			_draw_staff_impact(canvas, shot, age)
		elif age >= shot.duration:
			_draw_arrival(canvas, shot, (age - shot.duration) / AFTER)


func _draw_staff_impact(canvas: Node2D, shot: Flight, age: float) -> void:
	var t := clampf(age / (shot.duration + .12), 0.0, 1.0)
	var reach := lerpf(19.0, shot.radius, smoothstep(0.0, .78, t))
	var warm: Color = TINTS.king
	canvas.draw_arc(shot.origin, reach, 0, TAU, 80, Color(warm, (1.0 - t) * .66), 3, true)
	canvas.draw_arc(shot.origin, reach - 5.0, .05, TAU, 80, Color("#e88742", (1.0 - t) * .40), 3, true)
	for i in 10:
		var direction := Vector2.from_angle(i * TAU / 10.0 + t)
		_chip(canvas, shot.origin + direction * reach, direction, (1.0 - t) * 8.0, Color(warm, 1.0 - t))


func _draw_arrival(canvas: Node2D, shot: Flight, t: float) -> void:
	var left := clampf(1.0 - t, 0.0, 1.0)
	var center := shot.destination() - Vector2(0, 7)
	var tint: Color = TINTS[shot.kind]
	var spread := 8.0 + 19.0 * t
	var count := 5
	if shot.kind == "coconut":
		spread = lerpf(12.0, shot.radius, ease(t, .54))
		count = 9
		canvas.draw_circle(center, spread, Color(tint, .10 * left), true, -1, true)
		canvas.draw_arc(center, spread, 0, TAU, 55, Color(tint, .63 * left), 2.5, true)
	elif shot.kind in ["net", "drum"]:
		canvas.draw_arc(center, spread, 0, TAU, 25, Color(tint, .64 * left), 2, true)
	for i in count:
		var direction := Vector2.from_angle(i * TAU / count + 0.36)
		var chip := center + direction * spread * (.9 if i % 2 == 0 else .68)
		_chip(canvas, chip, direction, left * (7.0 if shot.kind == "coconut" else 5.7), Color(tint, left))


func _chip(canvas: Node2D, at: Vector2, axis: Vector2, length: float, tint: Color) -> void:
	if length < .25:
		return
	var side := axis.orthogonal() * length * .32
	canvas.draw_colored_polygon(PackedVector2Array([at + axis * length, at + side, at - axis * length * .5,
		at - side]), tint)

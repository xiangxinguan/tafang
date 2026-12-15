extends RefCounted

signal released(kind: String, at: Vector2, slot: int)
signal landed(kind: String, at: Vector2, slot: int)

const Studio := preload("res://scripts/ui/cast_studio.gd")
const Animal := preload("res://scripts/battle/animal.gd")
const MODELS := {
	"dart": [preload("res://assets/projectiles/dart.glb"), preload("res://assets/projectiles/dart_upgraded.glb")],
	"coconut": [preload("res://assets/projectiles/coconut.glb"), preload("res://assets/projectiles/coconut_upgraded.glb")],
	"net": [preload("res://assets/projectiles/net.glb"), preload("res://assets/projectiles/net_upgraded.glb")],
	"crossbow": [preload("res://assets/projectiles/crossbow.glb"), preload("res://assets/projectiles/crossbow_upgraded.glb")],
	"drum": [preload("res://assets/projectiles/drum.glb"), preload("res://assets/projectiles/drum_upgraded.glb")]
}
const Trails := preload("res://scripts/ui/attack_trails.gd")
const WINDUP := {"dart": .135, "coconut": .225, "net": .185, "crossbow": .16, "drum": .195, "king": .19}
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
	var windup := 0.0
	var released := false
	var grip := Vector3.INF
	var hand_basis := Basis.IDENTITY
	var enhanced := false
	var trail := PackedVector2Array()
	var in_flight := false
	var source: Vector2
	var impact: Vector2
	var pivot: Vector2
	var staff_mesh: Mesh
	var staff_finish: Material
	var actor_scale := 1.0
	var showcase := false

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
	now += WINDUP[kind]
	if kind == "drum":
		var previous: Animal
		for current in targets:
			var at := origin if not previous else previous.position
			var span := clampf(at.distance_to(current.position) / 840.0, .16, .27)
			if previous:
				span = clampf(at.distance_to(current.position) / 1050.0, .095, .14)
			var hop := _launch(kind, at, current, now, span)
			hop.previous = previous
			hop.windup = 0.0 if previous else WINDUP[kind]
			hop.slot = slot
			now = hop.arrives()
			arrivals[current] = now
			previous = current
		return arrivals
	var span := _air_time(kind, origin.distance_to(target.position))
	var shot := _launch(kind, origin, target, now, span)
	shot.radius = attack.radius
	shot.windup = WINDUP[kind]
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


func advance(now: float) -> void:
	for shot in flights:
		if not shot.released and now >= shot.starts:
			shot.released = true
			if not shot.previous:
				released.emit(shot.kind, shot.origin, shot.slot)
		if now >= shot.arrives() and shot.landing == Vector2.INF:
			shot.landing = shot.target.position
			landed.emit(shot.kind, shot.landing, shot.slot)
	for i in range(flights.size() - 1, -1, -1):
		var shot := flights[i]
		if now >= shot.arrives() + AFTER:
			if shot.model:
				shot.model.queue_free()
			flights.remove_at(i)


func sync(stage: SubViewport, ground: Callable, project: Callable, now: float) -> void:
	for shot in flights:
		var age := now - shot.starts
		if age < 0.0 and shot.previous:
			continue
		shot.impact = project.call(ground.call(shot.destination()) + Vector3.UP * .43)
		shot.pivot = project.call(ground.call(shot.origin))
		var linger := shot.kind == "net" and age < shot.duration + .16
		if age >= shot.duration and not linger:
			if shot.model:
				shot.model.hide()
			continue
		if not shot.model:
			if shot.kind == "king":
				if not shot.staff_mesh:
					continue
				shot.model = _regalia(shot)
			else:
				shot.model = Studio.painted_model(MODELS[shot.kind][int(shot.enhanced)])
			stage.add_child(shot.model)
		var from: Vector3 = ground.call(shot.departure()) + Vector3.UP * (.43 if shot.previous else 1.15)
		if shot.grip != Vector3.INF:
			from = shot.grip
		var to: Vector3 = ground.call(shot.destination()) + Vector3.UP * .43
		var t := clampf(age / shot.duration, 0.0, 1.0)
		_move(shot, from, to, t, age)
		shot.source = project.call(from)
		if age >= 0.0:
			shot.in_flight = true
			var tip := shot.model.position
			if shot.kind == "king":
				tip += shot.model.basis.z * 1.15
			var at: Vector2 = project.call(tip)
			_trace(shot, at)


# Pivot the character's textured accessory around its centre in the hand.
func _regalia(shot: Flight) -> Node3D:
	var pivot := Node3D.new()
	var prop := MeshInstance3D.new()
	prop.mesh = shot.staff_mesh
	prop.material_override = shot.staff_finish
	prop.layers = 2
	var axis := Vector3(-.4271, 1, -.2538) if shot.enhanced else Vector3(-.1526, 1, -.0368)
	prop.basis = Basis(Quaternion(axis.normalized(), Vector3.BACK))
	prop.position = -(prop.basis * prop.get_aabb().get_center())
	pivot.add_child(prop)
	# The original prop is occluded by clothing on the back. Fill the hidden side during the turn.
	var lining := CylinderMesh.new()
	lining.height = 2.40 if shot.enhanced else 2.30
	lining.top_radius = .036
	lining.bottom_radius = .036
	lining.radial_segments = 12
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("#54291e") if shot.enhanced else Color("#643f28")
	lining.material = wood
	var core := MeshInstance3D.new()
	core.mesh = lining
	core.rotation.x = PI*.5
	pivot.add_child(core)
	return pivot


func _trace(shot: Flight, at: Vector2) -> void:
	if shot.trail.is_empty():
		shot.trail.append(at if shot.kind == "king" else shot.source)
	var previous := shot.trail[-1]
	var steps := mini(18, floori(previous.distance_to(at) / 3.0))
	for i in steps:
		shot.trail.append(previous.lerp(at, float(i + 1) / steps))
		if shot.trail.size() > 18:
			shot.trail.remove_at(0)


func _move(shot: Flight, from: Vector3, to: Vector3, t: float, age: float) -> void:
	var model := shot.model
	var scale := 1.05 if shot.enhanced else 1.0
	if shot.showcase:
		scale *= {"dart":.44, "crossbow":.49, "coconut":.72, "drum":.59, "net":.80, "king":1.0}[shot.kind]
	if age < 0.0:
		scale *= smoothstep(-shot.windup, -.025, age)
	# Keep the transform invertible even on the very first frame.
	scale = maxf(.01, scale)
	if shot.kind == "king":
		model.position = from + shot.hand_basis.x * (.12 + .13 * sin(t * PI))
		model.basis = shot.hand_basis * Basis(Vector3.UP, PI * .5) * Basis(Vector3.RIGHT, .16 * cos(t * TAU))
		model.scale = Vector3.ONE * maxf(.01, shot.actor_scale * smoothstep(-shot.windup, -.025, age))
		return
	var travel := to - from
	var yaw := atan2(travel.x, travel.z)
	var apex := .23
	match shot.kind:
		"coconut": apex = 1.42
		"net": apex = .77
		"drum": apex = .49
		"crossbow": apex = .055
	model.position = from.lerp(to, t) + Vector3.UP * (4.0 * apex * t * (1.0 - t))
	var tilt := atan2(travel.y + 4.0 * apex * (1.0 - 2.0 * t), maxf(travel.length(), .01))
	model.rotation = Vector3(-tilt, yaw, t * .46)
	match shot.kind:
		"dart":
			scale *= .77
			model.rotation.z = t * TAU
		"coconut", "drum":
			model.rotation.x -= t * TAU * .74
			model.rotation.z = t * 2.2
		"net":
			var open := smoothstep(.06, .86, t)
			model.scale = Vector3(.27, .54, .29).lerp(Vector3(1.12, .91, 1.12), open) * scale
			model.rotation = Vector3(lerpf(-.48, .02, open), yaw + t * .75, .26 * (1.0 - open))
			return
	model.scale = Vector3.ONE * scale


func draw(canvas: Node2D, now: float) -> void:
	for shot in flights:
		if now >= shot.starts:
			Trails.draw(canvas, shot, now - shot.starts, AFTER)

extends "res://scripts/ui/gallery_orbit.gd"

const Cast := preload("res://scripts/ui/orchard_cast.gd")
const Shots := preload("res://scripts/ui/projectile_fx.gd")
const Accessory := preload("res://scripts/ui/monkey_accessory.gd")

const FACE := {
	"dart": [Vector3(.05, 1.75, .07), Vector3(0, 1.66, .07)],
	"coconut": [Vector3(.01, 1.61, .18), Vector3(0, 1.64, .18)],
	"net": [Vector3(-.01, 2.01, .08), Vector3(.01, 2.065, .01)],
	"crossbow": [Vector3(-.012, 1.79, .08), Vector3(.006, 1.80, .03)],
	"drum": [Vector3(-.005, 1.83, .39), Vector3(.03, 1.85, .04)],
	"king": [Vector3(.02, 2.02, .07), Vector3(0, 2.09, .10)]
}

var _item: StringName
var _tone: int
var figure: Cast.Figure
var upgraded := false
var _shots := Shots.new()
var _trails := Node2D.new()
var _clock := 0.0
var _action: Shots.Flight
var _before_demo: Vector3


func _ready() -> void:
	super._ready()
	add_child(_trails)
	_trails.draw.connect(func() -> void: _shots.draw(_trails, _clock))
	_podium()
	set_process(false)


func show_figure(slot: String, improved: bool, item: StringName, tone: int) -> void:
	if figure:
		figure.root.free()
		figure = null
	if _action:
		_restore_view()
	for shot in _shots.flights:
		if shot.model:
			shot.model.free()
	_shots.flights.clear()
	_trails.queue_redraw()
	_action = null
	kind = slot
	upgraded = improved
	_item = item
	_tone = tone
	set_process(true)
	self_modulate.a = 0
	loading_changed.emit(true)
	_models.request(kind, upgraded)


func _display(scene: PackedScene) -> void:
	figure = Cast.Figure.new(view, kind, upgraded, _tone, scene)
	if _item != &"":
		Accessory.attach(figure.root, _item, upgraded)
	self_modulate.a = 1
	loading_changed.emit(false)
	_update_view()
	set_process(rotating)


func _update_view() -> void:
	if not figure:
		return
	var span := 3.30 if kind == "king" else 3.02
	var center := Vector3.UP * ((1.18 if kind == "king" else 1.04) + (minf(zoom, 2.0) - 1.0) * .41)
	if _action and kind == "king":
		center.x += .80
	var face: Vector3 = FACE[kind][int(upgraded)]
	if _item in [&"king_plume", &"dart_feather", &"dart_knot"]:
		face.y += .117 if kind == "king" else .184
		span = lerpf(span, 3.61, smoothstep(2.0, 3.5, zoom))
	center = center.lerp(face.rotated(Vector3.UP, yaw), smoothstep(1.7, 3.5, zoom))
	camera.size = span / zoom
	camera.look_at_from_position(center + Vector3(0, sin(pitch), cos(pitch)) * 18.0, center)
	figure.heading = yaw
	if not _action:
		figure.root.rotation.y = yaw
	view.render_target_update_mode = SubViewport.UPDATE_ONCE


func close_up() -> void:
	if _action:
		return
	set_spinning(false)
	yaw = .50 if kind == "drum" and upgraded else 0.0
	pitch = .035
	zoom = 3.65
	_update_view()


func set_spinning(enabled: bool) -> void:
	super.set_spinning(enabled)
	set_process(not figure or rotating or _action != null)


func demonstrate() -> void:
	if not figure or _action:
		return
	_before_demo = Vector3(yaw, pitch, zoom)
	reset_view()
	yaw = 1.07
	zoom = .83
	_update_view()
	_clock = 0
	_trails.scale = Vector2.ONE * (1.15 if kind == "king" else 1.55)
	var target := Shots.Animal.new("mouse", Vector2(42, 15))
	var targets: Array[Shots.Animal] = [target]
	_shots.play(kind, Vector2.ZERO, {"target":target, "targets":targets, "radius":112.0 if kind == "king" else 45.0}, 0, 0.0)
	_action = _shots.flights[0]
	_action.enhanced = upgraded
	_action.showcase = true
	if kind == "king":
		pitch = .36
		_update_view()
	set_process(true)


func _restore_view() -> void:
	yaw = _before_demo.x
	pitch = _before_demo.y
	zoom = _before_demo.z


func _process(delta: float) -> void:
	if not figure:
		_models.poll()
		return
	if rotating:
		yaw += delta * .68
		_update_view()
	if not _action:
		return
	_clock += delta * (1.0 if kind == "king" else .48)
	_shots.advance(_clock)
	var moving := figure.perform(_action, _clock)
	_shots.sync(view, _ground, _project, _clock)
	_trails.queue_redraw()
	if not moving and _shots.flights.is_empty():
		_action = null
		_restore_view()
		_update_view()
		set_process(rotating)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE


func _project(point: Vector3) -> Vector2:
	return camera.unproject_position(point) * size / Vector2(view.size) / _trails.scale


func _ground(at: Vector2) -> Vector3:
	return Vector3(at.x, 0, at.y) / Cast.PIXELS


func _podium() -> void:
	_disc(1.02, -.155, .14, Color("#214741"))
	_disc(1.06, -.095, .04, Color("#e4a044"))
	_disc(1.03, -.052, .06, Color("#385e54"))
	_disc(.999, -.021, .025, Color("#ffd583"))
	var top := _disc(.966, -.012, .02, Color.WHITE)
	var inlay := ShaderMaterial.new()
	inlay.shader = preload("res://assets/models/podium.gdshader")
	top.material_override = inlay

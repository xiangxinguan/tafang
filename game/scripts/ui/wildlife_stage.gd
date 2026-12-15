extends "res://scripts/ui/gallery_orbit.gd"

signal unavailable

const Beast := preload("res://scripts/ui/wildlife_actor.gd")
const Rules := preload("res://data/rule_challenges.gd")
# Center height, full span, eye position and close-up span.
const FRAME := {
	"mouse": [.53, 2.94, Vector3(0, .57, 1.03), .92],
	"weasel": [.54, 3.33, Vector3(0, .70, 1.23), .91],
	"raccoon": [.77, 3.03, Vector3(0, .82, 1.12), 1.16],
	"fox": [.85, 3.28, Vector3(0, 1.08, 1.13), 1.21],
	"beetle": [.49, 2.33, Vector3(0, .53, .87), 1.07],
	"bear": [.85, 3.00, Vector3(0, 1.23, 1.39), 1.58]
}
enum Action { IDLE, RUN, CARRY, HIT, CHARGE }
var figure: Beast
var action := Action.IDLE
var time := 0.0


func _ready() -> void:
	super._ready()
	_disc(1.79, -.186, .19, Color("#536e63"))
	_disc(1.81, -.106, .035, Color("#d8b274"))
	_disc(1.77, -.046, .085, Color("#c8cfbc"))
	_disc(1.62, -.012, .021, Color("#b7b19d"))
	var shade := _disc(.77, .001, .002, Color("#adaf95"))
	shade.scale.x = .55


func select(species: String) -> void:
	if figure:
		figure.root.free()
		figure = null
	kind = species
	reset_view()
	demonstrate(Action.IDLE)
	self_modulate.a = 0
	loading_changed.emit(true)
	_models.request_path("res://assets/models/wildlife/gallery/%s.glb" % kind)


func _display(scene: PackedScene) -> void:
	if not scene:
		set_process(false)
		unavailable.emit()
		return
	figure = Beast.new(view, kind, scene)
	self_modulate.a = 1
	loading_changed.emit(false)
	_update_view()


func reset_view() -> void:
	set_spinning(false)
	yaw = -.92
	pitch = .19
	zoom = 1.0
	_update_view()


func close_up() -> void:
	set_spinning(false)
	yaw = -.18
	pitch = .045
	zoom = FRAME[kind][1] / FRAME[kind][3]
	_update_view()


func _update_view() -> void:
	if not figure:
		return
	var framing: Array = FRAME[kind]
	var eye: Vector3 = framing[2]
	var center := Vector3.UP * float(framing[0])
	center = center.lerp(eye.rotated(Vector3.UP, yaw), smoothstep(1.12, framing[1] / framing[3], zoom))
	camera.size = framing[1] / zoom
	camera.look_at_from_position(center + Vector3(0, sin(pitch), cos(pitch)) * 18.0, center)
	figure.root.rotation.y = yaw


func demonstrate(next: Action) -> void:
	action = next
	time = 0.0


func _process(delta: float) -> void:
	if not figure:
		_models.poll()
		return
	time += delta
	if rotating:
		yaw += .68 * delta
		_update_view()
	var attack := fmod(time, Rules.WINDUP + Rules.RUSH_TIME + .75)
	var rush := action == Action.CHARGE and attack >= Rules.WINDUP and attack < Rules.WINDUP + Rules.RUSH_TIME
	var windup := attack / Rules.WINDUP if action == Action.CHARGE and attack < Rules.WINDUP else 0.0
	var hit := maxf(0, 1 - fmod(time, 1.24) / .28) if action == Action.HIT else 0.0
	var moving := action in [Action.RUN, Action.CARRY] or rush
	if moving:
		figure.phase += delta * (21 if rush else 11 if kind == "bear" else 17)
	figure.pose(time, moving, action == Action.CARRY, hit, windup, rush)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE

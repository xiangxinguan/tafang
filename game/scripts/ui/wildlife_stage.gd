extends "res://scripts/ui/gallery_orbit.gd"

signal unavailable

const Beast := preload("res://scripts/ui/wildlife_actor.gd")
const Rules := preload("res://data/rule_challenges.gd")
# Center height, full span, eye position and close-up span.
const FRAME := {
	"mouse": [.48, 1.18, Vector3(0,.851,.17), .387],
	"weasel": [.48, 1.18, Vector3(0,.889,.125), .37],
	"raccoon": [.51, 1.27, Vector3(0,.799,.157), .455],
	"fox": [.50, 1.29, Vector3(0,.84,.061), .405],
	"beetle": [.49, 1.23, Vector3(0,.749,.194), .55],
	"bear": [.48, 1.18, Vector3(0,.799,.115), .5]
}
enum Action { IDLE, RUN, CARRY, HIT, CHARGE }
var figure: Beast
var action := Action.IDLE
var time := 0.0
var _basket_lift := 0.0


func _ready() -> void:
	super._ready()
	_disc(.663, -.066, .064, Color("#536e63"))
	_disc(.669, -.04, .016, Color("#d8b274"))
	_disc(.651, -.018, .033, Color("#c8cfbc"))
	_disc(.609, -.006, .010, Color("#b7b19d"))
	var shade := _disc(.34, .001, .002, Color("#adaf95"))
	shade.scale.z = .52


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
	yaw = .32 if kind == "weasel" else -.34
	pitch = .13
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
	var center := Vector3.UP * (float(framing[0]) + .113 * _basket_lift)
	center = center.lerp(eye.rotated(Vector3.UP, yaw), smoothstep(1.12, framing[1] / framing[3], zoom))
	camera.size = (float(framing[1]) + .16 * _basket_lift) / zoom
	camera.look_at_from_position(center + Vector3(0, sin(pitch), cos(pitch)) * 18.0, center)
	figure.root.rotation.y = yaw


func demonstrate(next: Action) -> void:
	if figure:
		figure.reset_action()
	action = next
	time = 0.0
	_basket_lift = 0.0
	_update_view()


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
	var carrying := action == Action.CARRY
	if carrying and kind == "raccoon":
		var lift := smoothstep(.38, .80, time) * (1.0 - smoothstep(.96, 1.38, time))
		if lift != _basket_lift:
			_basket_lift = lift
			_update_view()
	var moving := action == Action.RUN or (carrying and time > .61) or rush
	if moving:
		figure.phase += delta * TAU * (2.55 if rush else float(Beast.GAIT[kind][3]))
	figure.pose(time, moving, carrying, hit, windup, rush)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE

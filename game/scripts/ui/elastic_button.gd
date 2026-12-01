extends Button

var tap := true
var _motion: Tween


func _ready() -> void:
	pressed.connect(_tap)
	button_down.connect(_animate.bind(Vector2(0.92, 0.92), 0.07, Tween.TRANS_QUAD))
	button_up.connect(_animate.bind(Vector2.ONE, 0.19, Tween.TRANS_BACK))


func _tap() -> void:
	if tap:
		get_node("/root/AudioManager").ui(&"tap")


func _animate(value: Vector2, duration: float, transition: Tween.TransitionType) -> void:
	pivot_offset = size / 2.0
	if _motion:
		_motion.kill()
	_motion = create_tween().set_trans(transition).set_ease(Tween.EASE_OUT)
	_motion.tween_property(self, "scale", value, duration)

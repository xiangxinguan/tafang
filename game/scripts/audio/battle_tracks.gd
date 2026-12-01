extends Node

const AMBIENCE := [
	preload("res://assets/audio/bamboo_path.ogg"),
	preload("res://assets/audio/shallow_stream.ogg"),
	preload("res://assets/audio/stone_pass.ogg"),
	preload("res://assets/audio/ravine_bridge.ogg"),
	preload("res://assets/audio/mist_walk.ogg"),
	preload("res://assets/audio/moon_barn.ogg"),
]
const TENSION := preload("res://assets/audio/bear_tension.ogg")

var level_id: int
var ambience := AudioStreamPlayer.new()
var tension := AudioStreamPlayer.new()
var _fade: Tween
var _boss_present := false


func _ready() -> void:
	ambience.bus = &"Ambience"
	ambience.stream = AMBIENCE[level_id - 1]
	add_child(ambience)
	ambience.play()
	tension.bus = &"Music"
	tension.stream = TENSION
	add_child(tension)


func boss_entered() -> void:
	_boss_present = true
	if _fade and _fade.is_valid():
		_fade.kill()
	tension.volume_linear = 0.0
	_fade = create_tween()
	_fade.tween_interval(.24)
	_fade.tween_callback(tension.play)
	_fade.tween_property(tension, "volume_linear", .42, .86)


func boss_left() -> void:
	if not _boss_present:
		return
	_boss_present = false
	if _fade and _fade.is_valid():
		_fade.kill()
	if tension.playing:
		_fade = create_tween()
		_fade.tween_property(tension, "volume_linear", 0.0, .36)
		_fade.tween_callback(tension.stop)


func pause(value: bool) -> void:
	ambience.stream_paused = value
	tension.stream_paused = value
	if _fade and _fade.is_valid():
		if value:
			_fade.pause()
		else:
			_fade.play()

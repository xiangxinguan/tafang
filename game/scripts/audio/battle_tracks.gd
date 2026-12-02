extends Node

const AMBIENCE := [
	preload("res://assets/audio/bamboo_path.ogg"),
	preload("res://assets/audio/shallow_stream.ogg"),
	preload("res://assets/audio/stone_pass.ogg"),
	preload("res://assets/audio/ravine_bridge.ogg"),
	preload("res://assets/audio/mist_walk.ogg"),
	preload("res://assets/audio/moon_barn.ogg"),
]
const SCORES := [
	preload("res://assets/audio/bamboo_music.ogg"),
	preload("res://assets/audio/stream_music.ogg"),
	preload("res://assets/audio/stone_music.ogg"),
	preload("res://assets/audio/bridge_music.ogg"),
	preload("res://assets/audio/mist_music.ogg"),
	preload("res://assets/audio/moon_music.ogg"),
]
const TENSION := preload("res://assets/audio/bear_tension.ogg")
const SCORE_GAIN := .92
const BOSS_SCORE_GAIN := .20

var level_id: int
var music := AudioStreamPlayer.new()
var ambience := AudioStreamPlayer.new()
var tension := AudioStreamPlayer.new()
var _fade: Tween
var _boss_present := false


func _ready() -> void:
	music.bus = &"Music"
	music.stream = SCORES[level_id - 1]
	music.volume_linear = 0.0
	add_child(music)
	music.play()
	_fade = create_tween()
	_fade.tween_property(music, "volume_linear", SCORE_GAIN, .32)
	ambience.bus = &"Ambience"
	ambience.stream = AMBIENCE[level_id - 1]
	add_child(ambience)
	ambience.play()
	tension.bus = &"Music"
	tension.stream = TENSION
	add_child(tension)


func _exit_tree() -> void:
	music.stop()
	ambience.stop()
	tension.stop()


func boss_entered() -> void:
	_boss_present = true
	if _fade and _fade.is_valid():
		_fade.kill()
	tension.volume_linear = 0.0
	_fade = create_tween().set_parallel(true)
	_fade.tween_property(music, "volume_linear", BOSS_SCORE_GAIN, .57)
	_fade.tween_callback(tension.play).set_delay(.24)
	_fade.tween_property(tension, "volume_linear", .42, .86).set_delay(.24)


func boss_left() -> void:
	if not _boss_present:
		return
	_boss_present = false
	if _fade and _fade.is_valid():
		_fade.kill()
	_fade = create_tween().set_parallel(true)
	_fade.tween_property(music, "volume_linear", SCORE_GAIN, .50)
	if tension.playing:
		_fade.tween_property(tension, "volume_linear", 0.0, .36)
		_fade.tween_callback(tension.stop).set_delay(.36)


func pause(value: bool) -> void:
	music.stream_paused = value
	ambience.stream_paused = value
	tension.stream_paused = value
	if _fade and _fade.is_valid():
		if value:
			_fade.pause()
		else:
			_fade.play()

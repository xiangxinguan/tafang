extends Node

const SETTINGS := "user://audio.cfg"
const TAP_SPACING_MS := 35
const CHANNELS := {
	&"music": [&"Music"],
	&"ambience": [&"Ambience"],
	&"effects": [&"Combat", &"UI"],
}
const UI_CUES := [
	&"tap", &"place", &"upgrade", &"sell", &"unaffordable", &"wave_start", &"wave_end", &"countdown",
	&"speed_1", &"speed_2", &"pause", &"resume", &"victory", &"defeat", &"unlock", &"star_rank", &"guide_step",
]

var _settings := ConfigFile.new()
var _base_db: Dictionary = {}
var _ui_streams: Dictionary[StringName, AudioStream]
var _music: AudioStreamPlayer
var _taps: Array[AudioStreamPlayer] = []
var _last_tap := -TAP_SPACING_MS
var _next_tap := 0


func _ready() -> void:
	_settings.load(SETTINGS)
	for channel: StringName in CHANNELS:
		for bus: StringName in CHANNELS[channel]:
			_base_db[bus] = AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus))
		_apply_level(channel, level(channel))
	for cue: StringName in UI_CUES:
		_ui_streams[cue] = load("res://assets/audio/%s.wav" % cue)
	_music = _player(&"Music", load("res://assets/audio/home_music.ogg"))
	for i in 3:
		_taps.append(_player(&"UI", _ui_streams[&"tap"]))


func level(channel: StringName) -> float:
	return _settings.get_value("volume", channel, 100.0)


func set_level(value: float, channel: StringName) -> void:
	_apply_level(channel, value)
	_settings.set_value("volume", channel, value)
	_settings.save(SETTINGS)


func _apply_level(channel: StringName, value: float) -> void:
	for bus: StringName in CHANNELS[channel]:
		var index := AudioServer.get_bus_index(bus)
		AudioServer.set_bus_mute(index, value == 0.0)
		AudioServer.set_bus_volume_db(index, float(_base_db[bus]) + linear_to_db(maxf(value, 1) / 100.0))


func menu_music(enabled: bool) -> void:
	if enabled and not _music.playing:
		_music.play()
	elif not enabled:
		_music.stop()


func ui(cue: StringName) -> void:
	if cue != &"tap":
		_one_shot(cue)
		return
	var now := Time.get_ticks_msec()
	if now - _last_tap >= TAP_SPACING_MS:
		var player := _taps[_next_tap]
		_next_tap = (_next_tap + 1) % _taps.size()
		_last_tap = now
		player.pitch_scale = randf_range(.95, 1.05)
		player.play()


func result(won: bool, bonus: bool, stars := 0) -> void:
	var player := _one_shot(&"victory" if won else &"defeat")
	if stars > 0:
		await player.finished
		player = _one_shot(&"star_rank")
		player.pitch_scale = .92 + .04 * stars
	if bonus:
		player.finished.connect(ui.bind(&"unlock"), CONNECT_ONE_SHOT)


func _one_shot(cue: StringName) -> AudioStreamPlayer:
	var player := _player(&"UI", _ui_streams[cue])
	player.finished.connect(player.queue_free)
	player.play()
	return player


func _player(bus: StringName, stream: AudioStream) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	player.stream = stream
	player.process_mode = PROCESS_MODE_ALWAYS
	add_child(player)
	return player

extends Node2D

const MIN_SPACING_MS := 35
const REGULAR := 20
const RESERVED_PER_CUE := 2
const CRITICAL := [&"banana_taken", &"banana_escaped", &"banana_delivered", &"bear_entry"]

class Voice extends AudioStreamPlayer2D:
	var order := 0
	var detail := false

var _voices: Array[Voice] = []
var _last: Dictionary[String, int]
var _order := 0


func _ready() -> void:
	for index in REGULAR + RESERVED_PER_CUE * CRITICAL.size():
		var voice := Voice.new()
		voice.bus = &"Combat"
		voice.attenuation = 0.0
		voice.panning_strength = .32
		add_child(voice)
		_voices.append(voice)


func play_cue(cue: StringName, stream: AudioStream, at: Vector2, detail := false,
		spacing := MIN_SPACING_MS, emitter := -1) -> void:
	var critical := CRITICAL.find(cue)
	if critical >= 0:
		var start := REGULAR + critical * RESERVED_PER_CUE
		var voice := _voices[start]
		var other := _voices[start + 1]
		if voice.playing and (not other.playing or other.order < voice.order):
			voice = other
		for i in REGULAR:
			var other_voice := _voices[i]
			if other_voice.playing:
				other_voice.volume_db = minf(other_voice.volume_db, -7.0)
		_play(voice, stream, at, false, 0.0, 1.0)
		return

	var key := "%s/%d" % [cue, emitter]
	var now := Time.get_ticks_msec()
	if spacing > 0 and now - _last.get(key, -spacing) < spacing:
		return
	var idle: Voice
	var oldest: Voice
	var active := 0
	for i in REGULAR:
		var voice := _voices[i]
		if voice.playing:
			active += 1
			if (oldest == null or (voice.detail and not oldest.detail)
					or (voice.detail == oldest.detail and voice.order < oldest.order)):
				oldest = voice
		elif idle == null:
			idle = voice
	if idle == null and detail:
		return
	var db := -2.0 if detail else 0.0
	if active >= 4:
		db -= 8.0 if detail else (4.0 if cue == &"coconut_impact" else 0.0)
	for i in range(REGULAR, _voices.size()):
		if _voices[i].playing:
			db = minf(db, -7.0)
			break
	if spacing > 0:
		_last[key] = now
	_play(idle if idle else oldest, stream, at, detail, db, randf_range(.95, 1.05))


func _play(voice: Voice, stream: AudioStream, at: Vector2, detail: bool, db: float, pitch: float) -> void:
	_order += 1
	voice.order = _order
	voice.detail = detail
	voice.stop()
	voice.stream = stream
	voice.position = at
	voice.volume_db = db
	voice.pitch_scale = pitch
	voice.play()


func pause(value: bool) -> void:
	process_mode = PROCESS_MODE_DISABLED if value else PROCESS_MODE_INHERIT

extends Control

const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Tactics := preload("res://data/tower_tactics.gd")
static var light := false
var battle: Battle
var wind := AudioStreamPlayer.new()
var left := 0.0


func _ready() -> void:
	name = "SnowOverlay"
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	wind.stream = preload("res://assets/audio/snow_chime.wav")
	wind.bus = &"Combat"
	add_child(wind)
	battle.changed.connect(_sync)
	hide()
	set_process(false)


func quality_text() -> String:
	return "雪景画质　轻量" if light else "雪景画质　标准"


func toggle_quality() -> void:
	light = not light
	queue_redraw()


func _sync() -> void:
	var active := battle.command_left > 0 and battle.active
	if active == visible:
		return
	visible = active
	set_process(active)
	left = battle.command_left if active else 0.0
	if active:
		wind.pitch_scale = battle.speed
		wind.play()
		queue_redraw()
	else:
		wind.stop()


func _process(_delta: float) -> void:
	wind.stream_paused = battle.paused
	if battle.paused or left == battle.command_left:
		return
	wind.pitch_scale = battle.speed
	left = battle.command_left
	queue_redraw()


func _draw() -> void:
	var t := Tactics.COMMAND_SECONDS - left
	var opacity := smoothstep(0, .5, left)
	var gust := 1.0 - smoothstep(0, .2, t)
	_corners(opacity * (1.0 - gust))
	_flakes(30 if light else 60, false, t, opacity, gust)
	_flakes(8 if light else 20, true, t, opacity, gust)


func _flakes(count: int, near: bool, t: float, alpha: float, gust: float) -> void:
	for i in count:
		var key := i + (60 if near else 0)
		var speed := (142.0 if near else 58.0) + fmod(key * 19.7, 49.0)
		var x := key * 783.62 + t * 34 + 28 * sin(t * 2 + key) - gust * 94
		var y := key * 276.83 + t * speed - gust * 32
		if near and left < .5 and fposmod(y, size.y) < (.5 - left) * speed:
			continue
		var p := Vector2(fposmod(x, size.x), fposmod(y, size.y))
		if p.y < 80 and p.x > 30 and p.x < 994:
			continue
		var tint := Color("#efffff", alpha * (.87 if near else .68))
		if gust > 0:
			draw_line(p, p - Vector2(35, 14) * gust, tint, 1.6, true)
		elif near:
			draw_set_transform(p, key + t)
			draw_texture_rect(preload("res://assets/snow/crystal.svg"), Rect2(-6, -6, 12, 12), false, tint)
			draw_set_transform(Vector2.ZERO)
		else:
			draw_circle(p, 1.3 + (i % 3) * .4, tint, true, -1, true)


func _corners(alpha: float) -> void:
	for side: Vector2 in [Vector2.ONE, Vector2(-1, 1), Vector2(1, -1), -Vector2.ONE]:
		draw_set_transform(size * (Vector2.ONE - side) * .5, 0, side)
		var bounds := Rect2(Vector2.ZERO, Vector2(106, 106) * alpha)
		draw_texture_rect(preload("res://assets/snow/corner.svg"), bounds, false, Color(Color.WHITE, alpha))
	draw_set_transform(Vector2.ZERO)

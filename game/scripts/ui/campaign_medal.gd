extends Node2D

var time := 0.0


func _ready() -> void:
	scale = Vector2(.3, .3)
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT) \
		.tween_property(self, "scale", Vector2.ONE, .53)


func _process(delta: float) -> void:
	time += delta
	queue_redraw()
	if time >= 1.85:
		set_process(false)


func _draw() -> void:
	var fade := clampf(1.0 - time / 1.85, 0.0, 1.0)
	for i in 15:
		var dir := Vector2.from_angle(i * TAU / 15.0)
		var at := dir * (26 + time * (24 + i % 3 * 14))
		draw_circle(at, 3.2, Color("#fff4a1", fade), true, -1, true)
	draw_colored_polygon(PackedVector2Array([Vector2(-21, 8), Vector2(-8, 38),
		Vector2(0, 26), Vector2(11, 38), Vector2(24, 7)]), Color("#be5544"))
	draw_circle(Vector2.ZERO, 25, Color("#a7612f"), true, -1, true)
	draw_circle(Vector2(0, -2), 22, Color("#ffdb6e"), true, -1, true)
	draw_circle(Vector2(0, -2), 16, Color("#dfa04b"), true, -1, true)
	var star := PackedVector2Array()
	for i in 10:
		star.append(Vector2(0, -2) + Vector2.from_angle(i * TAU / 10.0 - PI / 2.0)
			* (13 if i % 2 == 0 else 6))
	draw_colored_polygon(star, Color("#fff1a2"))

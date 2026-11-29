extends Node2D

const POSITIONS := [Vector2(233, 298), Vector2(587, 236), Vector2(968, 296)]


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 540), Color("#53938b"))
	for i in 63:
		var at := Vector2(20 + (i * 137) % 1240, 13 + (i * 79) % 500)
		draw_line(at, at + Vector2(11 + i % 21, -2), Color("#96d2ad6b"), 2, true)
	var island := PackedVector2Array([
		Vector2(93, 191), Vector2(188, 99), Vector2(352, 77), Vector2(489, 135),
		Vector2(681, 101), Vector2(798, 149), Vector2(978, 116), Vector2(1113, 175),
		Vector2(1191, 281), Vector2(1143, 353), Vector2(1028, 422), Vector2(861, 421),
		Vector2(740, 367), Vector2(577, 411), Vector2(467, 371), Vector2(328, 438),
		Vector2(160, 382), Vector2(79, 286),
	])
	var shadow := island.duplicate()
	for i in shadow.size():
		shadow[i] += Vector2(0, 12)
	draw_colored_polygon(shadow, Color("#487744"))
	draw_colored_polygon(island, Color("#a4be67"))
	var rim := island.duplicate()
	rim.append(rim[0])
	draw_polyline(rim, Color("#dfca85"), 6, true)
	for at in [Vector2(196, 184), Vector2(357, 211), Vector2(474, 277), Vector2(719, 196),
			Vector2(889, 185), Vector2(1064, 255), Vector2(1123, 308), Vector2(319, 365),
			Vector2(798, 312), Vector2(640, 342), Vector2(120, 260)]:
		_grove(at)
	for i in POSITIONS.size() - 1:
		var a: Vector2 = POSITIONS[i]
		var b: Vector2 = POSITIONS[i + 1]
		for dot in range(2, 19):
			var t := float(dot) / 20
			var at := a.lerp(b, t) + Vector2(0, sin(t * PI) * (72 if i == 0 else -45))
			draw_circle(at, 4.5, Color("#f9e4a9"), true, -1, true)
	for at: Vector2 in POSITIONS:
		draw_circle(at + Vector2(0, 5), 36, Color("#6b8350"), true, -1, true)
		draw_circle(at, 33, Color("#e6cc86"), true, -1, true)


func _grove(at: Vector2) -> void:
	for i in 4:
		var base := at + Vector2(i * 12, absf(i - 1) * 6)
		draw_circle(base + Vector2(2, 5), 24, Color("#719958"), true, -1, true)
		draw_circle(base, 21, Color("#527c48"), true, -1, true)
		draw_circle(base + Vector2(-4, -7), 13, Color("#76a351"), true, -1, true)
		draw_line(base + Vector2(-1, 8), base + Vector2(6, -24), Color("#c9ca70"), 3, true)

extends Node2D

const POSITIONS := [
	Vector2(218, 193), Vector2(524, 162), Vector2(866, 206),
	Vector2(1021, 326), Vector2(652, 325), Vector2(317, 343),
]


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
	_ravine()
	for at in [Vector2(196, 184), Vector2(357, 211), Vector2(474, 277), Vector2(719, 196),
			Vector2(889, 185), Vector2(1064, 255), Vector2(1123, 308), Vector2(319, 365),
			Vector2(798, 312), Vector2(640, 342), Vector2(120, 260)]:
		_grove(at)
	for i in POSITIONS.size() - 1:
		var a: Vector2 = POSITIONS[i]
		var b: Vector2 = POSITIONS[i + 1]
		var dashes := int(a.distance_to(b) / 17.0)
		for dot in range(2, dashes - 1):
			var t := float(dot) / dashes
			var bend := 27.0 if i % 2 == 0 else -24.0
			var at := a.lerp(b, t) + Vector2(0, sin(t * PI) * bend)
			var edge := at + a.direction_to(b) * 8
			draw_line(at + Vector2(0, 3), edge + Vector2(0, 3), Color("#4e6455"), 5, true)
			draw_line(at, edge, Color("#fffbec"), 4, true)
	for at: Vector2 in POSITIONS:
		draw_circle(at + Vector2(0, 7), 37, Color("#526652"), true, -1, true)
		draw_circle(at, 36, Color("#a5a594"), true, -1, true)
		draw_arc(at, 34, PI, TAU, 24, Color("#e3d9ae"), 4, true)


func _ravine() -> void:
	var water := PackedVector2Array([Vector2(1144, 233), Vector2(999, 213), Vector2(941, 277),
		Vector2(804, 282), Vector2(750, 348), Vector2(652, 367), Vector2(560, 347)])
	draw_polyline(water, Color("#5d774a"), 34, true)
	draw_polyline(water, Color("#73babe"), 23, true)
	draw_polyline(water, Color("#9ed3c1"), 7, true)
	draw_circle(water[0], 11, Color("#73babe"), true, -1, true)
	draw_circle(water[-1], 13, Color("#73babe"), true, -1, true)


func _grove(at: Vector2) -> void:
	for i in 4:
		var base := at + Vector2(i * 12, absf(i - 1) * 6)
		draw_circle(base + Vector2(2, 5), 24, Color("#719958"), true, -1, true)
		draw_circle(base, 21, Color("#527c48"), true, -1, true)
		draw_circle(base + Vector2(-4, -7), 13, Color("#76a351"), true, -1, true)
		draw_line(base + Vector2(-1, 8), base + Vector2(6, -24), Color("#c9ca70"), 3, true)

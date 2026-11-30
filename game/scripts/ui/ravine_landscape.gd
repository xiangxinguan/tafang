extends RefCounted

const Ground := preload("res://data/build_ground.gd")


static func paint(canvas: Node2D, level: int) -> void:
	var night := level == 6
	var colors := [Color("#779c46"), Color("#77ae8c"), Color("#3d685d")]
	var base: Color = colors[level - 4]
	canvas.draw_rect(Ground.AREA, base.darkened(.3))
	canvas.draw_rect(Ground.AREA.grow(-5), base)
	var rng := RandomNumberGenerator.new()
	rng.seed = 712 * level
	for i in 91:
		var pos := Vector2(rng.randf_range(15, 953), rng.randf_range(16, 520))
		var shade := base.lightened(.24) if i % 3 == 0 else base.darkened(.17)
		canvas.draw_set_transform(pos, rng.randf_range(-0.8, 0.8), Vector2(1.0, .54))
		canvas.draw_circle(Vector2.ZERO, rng.randf_range(4, 28), Color(shade, .35), true, -1, true)
		canvas.draw_set_transform(Vector2.ZERO)
	if level == 4:
		var river := PackedVector2Array(Ground.RIVER)
		_river(canvas, river)
	else:
		var pond: Array = Ground.PONDS[level]
		_pond(canvas, pond[0], pond[1], night)
	for rock: Vector2 in Ground.RAVINE_ROCKS[level]:
		_cliff(canvas, rock, night)
	if level == 5:
		for i in 4:
			var at := Vector2(130 + i * 230, 75 + (i % 2) * 370)
			canvas.draw_line(at, at + Vector2(125, -16), Color("#c3eee151"), 7.0, true)


static func _river(canvas: Node2D, river: PackedVector2Array) -> void:
	canvas.draw_polyline(river, Color("#526f49"), 102, true)
	canvas.draw_polyline(river, Color("#d1c68e"), 90, true)
	canvas.draw_polyline(river, Color("#217f96"), 75, true)
	canvas.draw_polyline(river, Color("#46bbae"), 53, true)
	canvas.draw_polyline(river, Color("#87dfc275"), 22, true)
	for i in river.size() - 1:
		var start := river[i]
		var end := river[i + 1]
		var delta := start.direction_to(end)
		for j in range(19, int(start.distance_to(end)) - 8, 34):
			var at := start + delta * j + delta.orthogonal() * (5 if j % 3 == 0 else -13)
			canvas.draw_line(at, at + delta * 17, Color("#d0ffdc91"), 2.5, true)


static func _pond(canvas: Node2D, at: Vector2, size: Vector2, night: bool) -> void:
	canvas.draw_set_transform(at + Vector2(0, 6), 0, Vector2(1, size.y / size.x))
	canvas.draw_circle(Vector2.ZERO, size.x + 11, Color("#475e54"), true, -1, true)
	canvas.draw_circle(Vector2.ZERO, size.x + 4, Color("#b6b990"), true, -1, true)
	canvas.draw_circle(Vector2.ZERO, size.x, Color("#235272") if night else Color("#368f94"), true, -1, true)
	canvas.draw_circle(Vector2(-8, -15), size.x - 22, Color("#3986a6") if night else Color("#65c6b0"), true, -1, true)
	for i in 3:
		canvas.draw_arc(Vector2(i * 24 - 25, i * 20 - 10), 22 + i * 2, .2, 2.8, 20,
			Color("#c3f2d89a"), 3, true)
	canvas.draw_set_transform(Vector2.ZERO)


static func _cliff(canvas: Node2D, at: Vector2, night: bool) -> void:
	canvas.draw_set_transform(at, 0, Vector2(1, .58))
	canvas.draw_circle(Vector2(3, 10), 54, Color("#263e3d58"), true, -1, true)
	canvas.draw_set_transform(Vector2.ZERO)
	for i in 3:
		var pos := at + Vector2(i * 29 - 29, absf(i - 1) * 9)
		var face := PackedVector2Array([pos + Vector2(-23, 11), pos + Vector2(-14, -17),
			pos + Vector2(3, -27), pos + Vector2(20, -10), pos + Vector2(23, 15)])
		var stone := Color("#53697b") if night else Color("#7b8974")
		canvas.draw_colored_polygon(face, stone)
		canvas.draw_colored_polygon(PackedVector2Array([face[1], face[2], face[3], pos + Vector2(1,-2)]),
			stone.lightened(.31))
		canvas.draw_line(face[0], face[4], stone.darkened(.22), 4, true)


static func bridge(canvas: Node2D) -> void:
	var deck := Rect2(408, 98, 96, 46)
	canvas.draw_rect(deck.grow(3), Color("#4b3a29"))
	for i in 10:
		canvas.draw_rect(Rect2(410 + 9 * i, 100, 8, 42), Color("#cd9d56") if i % 2 == 0 else Color("#b78045"))
	for y in [97, 145]:
		canvas.draw_line(Vector2(400, y), Vector2(505, y), Color("#863f2b"), 7, true)
		canvas.draw_line(Vector2(401, y - 2), Vector2(504, y - 2), Color("#f2c477"), 2, true)

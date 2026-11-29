extends Node2D

const Art := preload("res://scripts/ui/orchard_art.gd")
const Data := preload("res://data/campaign.gd")

var level_id: int
var route: PackedVector2Array


func _draw() -> void:
	var backdrop := Art.texture("maps", "level_%d" % level_id)
	if backdrop:
		draw_texture_rect(backdrop, Rect2(0, 0, 968, 536), false)
		return
	var colors := [Color("#94b65a"), Color("#91bc75"), Color("#9eb477")]
	draw_rect(Rect2(0, 0, 968, 536), Color("#38583f"))
	draw_rect(Rect2(4, 4, 960, 528), colors[level_id - 1])
	var random := RandomNumberGenerator.new()
	random.seed = 173 * level_id
	for index in 95:
		var dot := Vector2(random.randf_range(18, 950), random.randf_range(18, 518))
		var tint := Color("#e2df8b5e") if index % 3 == 0 else Color("#6f954f65")
		draw_circle(dot, random.randf_range(2, 7), tint, true, -1, true)
		if index % 5 == 0:
			draw_line(dot, dot + Vector2(-3, -7), tint, 2, true)
			draw_line(dot, dot + Vector2(5, -9), tint, 2, true)
	if level_id == 2:
		_stream()
	if level_id == 3:
		_rocks()
	for pos in [Vector2(76, 67), Vector2(361, 63), Vector2(626, 70), Vector2(893, 75),
			Vector2(145, 462), Vector2(434, 468), Vector2(743, 472), Vector2(890, 458)]:
		_grove(pos)
	_road()
	_landmarks()


func _stream() -> void:
	var stream := PackedVector2Array([Vector2(39, 412), Vector2(205, 393), Vector2(325, 429),
		Vector2(462, 401), Vector2(575, 437), Vector2(717, 413), Vector2(929, 427)])
	draw_polyline(stream, Color("#72a971"), 78, true)
	draw_polyline(stream, Color("#58a7b0"), 50, true)
	draw_polyline(stream, Color("#7accbb"), 29, true)


func _rocks() -> void:
	for at in [Vector2(110, 73), Vector2(552, 90), Vector2(439, 397), Vector2(865, 353)]:
		draw_circle(at + Vector2(3, 8), 31, Color("#64745674"), true, -1, true)
		var stone := PackedVector2Array([at + Vector2(-30, 11), at + Vector2(-16, -14),
			at + Vector2(3, -24), at + Vector2(26, -12), at + Vector2(35, 14), at + Vector2(10, 21)])
		draw_colored_polygon(stone, Color("#8c8d76"))
		draw_polyline(PackedVector2Array([stone[0], stone[1], stone[2], stone[3]]),
			Color("#c5bc95"), 4, true)


func _grove(at: Vector2) -> void:
	for id in 5:
		var base := at + Vector2((id - 2) * 15, absf(id - 2) * 6)
		draw_circle(base + Vector2(3, 6), 22, Color("#506a3d6b"), true, -1, true)
		draw_circle(base - Vector2(0, 12), 22, Color("#47773f"), true, -1, true)
		draw_circle(base - Vector2(4, 19), 13, Color("#69a44c"), true, -1, true)
		draw_line(base + Vector2(0, 8), base + Vector2(6, -35), Color("#d2c66d"), 3, true)
		draw_line(base - Vector2(4, 10), base + Vector2(16, -24), Color("#a6bf5b"), 3, true)


func _road() -> void:
	var stone := Color("#777967") if level_id == 3 else Color("#927355")
	draw_polyline(route, Color("#536847"), 64, true)
	draw_polyline(route, stone, 53, true)
	draw_polyline(route, Color("#e4bf83"), 41, true)
	for i in route.size() - 1:
		var from := route[i]
		var to := route[i + 1]
		var dir := from.direction_to(to)
		for offset in range(35, int(from.distance_to(to)) - 19, 30):
			var at := from + dir * offset
			draw_circle(at - dir.orthogonal() * 24, 4, stone.lightened(0.24), true, -1, true)
			draw_circle(at + dir.orthogonal() * 24, 4, stone.darkened(0.12), true, -1, true)
			if offset % 60 == 35:
				draw_line(at - dir * 7, at + dir * 7, Color("#ba8f62"), 2, true)


func _landmarks() -> void:
	var gate := route[0]
	var barn := route[-1]
	draw_rect(Rect2(gate + Vector2(-28, -29), Vector2(54, 58)), Color("#684527"))
	draw_rect(Rect2(gate + Vector2(-22, -24), Vector2(40, 49)), Color("#3c573d"))
	draw_line(gate + Vector2(-22, -24), gate + Vector2(26, -24), Color("#f2cf80"), 5, true)
	draw_colored_polygon(PackedVector2Array([gate + Vector2(-8,-5), gate + Vector2(6,0),
		gate + Vector2(-8,5)]), Color("#f2cf80"))
	draw_rect(Rect2(barn + Vector2(-27, -18), Vector2(53, 50)), Color("#81512e"))
	draw_rect(Rect2(barn + Vector2(-21, -11), Vector2(41, 35)), Color("#b6814a"))
	draw_colored_polygon(PackedVector2Array([barn + Vector2(-34,-13), barn + Vector2(0,-43),
		barn + Vector2(35,-13)]), Color("#a8462d"))
	draw_line(barn + Vector2(-32,-15), barn + Vector2(0,-43), Color("#ec9560"), 4, true)
	Art.icon(self, "banana", barn + Vector2(0, 5), 16.0)

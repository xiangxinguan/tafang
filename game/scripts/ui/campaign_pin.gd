extends "res://scripts/ui/elastic_button.gd"

const Style := preload("res://scripts/ui/orchard_style.gd")
const CENTER := Vector2(83, 44)
const INK := Color("#392812")
const GOLD := Color("#ffd574")
const PALE := Color("#fff4b5")

var unlocked: bool
var current: bool
var earned: int


func setup(id: int, title: String, at: Vector2, open: bool, active: bool, stars: int) -> void:
	unlocked = open
	current = active
	earned = stars
	name = "Level%d" % id
	text = str(id)
	size = Vector2(166, 148)
	position = at - CENTER
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		add_theme_color_override(state, Color.TRANSPARENT)
	var number := Style.label(self, text, Vector2(0, 14), 37, PALE if unlocked else Color("#dfebdf"))
	var label := Style.label(self, title, Vector2(0, 79), 22)
	for line in [number, label]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.size.x = size.x
		line.add_theme_color_override("font_outline_color", Color("#1b2924"))
		line.add_theme_constant_override("outline_size", 4 if line == number else 2)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	if current:
		_pointer()


func _pointer() -> void:
	var arrow := Polygon2D.new()
	arrow.polygon = PackedVector2Array([Vector2(-15, -8), Vector2(0, -4), Vector2(15, -8), Vector2(0, 9)])
	arrow.color = Color("#874515")
	arrow.position = Vector2(CENTER.x, -19)
	add_child(arrow)
	var inner := Polygon2D.new()
	inner.polygon = arrow.polygon
	inner.scale = Vector2.ONE * .81
	inner.position.y = -3
	inner.color = Color("#fff383")
	arrow.add_child(inner)
	var bounce := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	bounce.tween_property(arrow, "position:y", -12.0, .54)
	bounce.tween_property(arrow, "position:y", -19.0, .54)


func _draw() -> void:
	var rim := GOLD if unlocked else Color("#b9c9b7")
	var base := Color("#206e45") if unlocked else Color("#415358")
	if current:
		base = Color("#cf6416")
	var highlight := is_hovered() or has_focus()
	if highlight:
		base = base.lightened(.22)
		rim = PALE
	if current or highlight:
		draw_circle(CENTER, 50, Color("#ffdc574f"), true, -1, true)
		draw_circle(CENTER, 47, PALE, false, 2, true)
	var shadow := CENTER + Vector2(0, 5)
	draw_circle(shadow, 41, Color("#10271e99"), true, -1, true)
	draw_circle(CENTER, 41, INK, true, -1, true)
	draw_circle(CENTER, 38, rim.darkened(.27), true, -1, true)
	draw_circle(CENTER + Vector2.UP * 2, 36, rim, true, -1, true)
	draw_circle(CENTER, 32, base.darkened(.5), true, -1, true)
	draw_circle(CENTER, 29, base, true, -1, true)
	draw_arc(CENTER, 27, PI * 1.1, PI * 1.9, 36, Color("#ffffff4d"), 3, true)
	var plate := Color("#18382d") if unlocked else Color("#223638")
	_plate(2, 76, 162, 39, INK)
	_plate(4, 77, 158, 36, rim)
	_plate(6, 79, 154, 32, plate)
	for x in [17, 149]:
		draw_circle(Vector2(x, 95), 3, rim, true, -1, true)
	if unlocked:
		for i in 3:
			_star(Vector2(53 + i * 30, 131 if i == 1 else 127), i < earned)
	else:
		_lock()


func _plate(x: int, y: int, width: int, height: int, color: Color) -> void:
	var edge := PackedVector2Array([Vector2(x + 12, y), Vector2(x + width - 12, y),
		Vector2(x + width, y + height * .5), Vector2(x + width - 12, y + height),
		Vector2(x + 12, y + height), Vector2(x, y + height * .5)])
	draw_colored_polygon(edge, color)
	edge.append(edge[0])
	draw_polyline(edge, color, 1.0, true)


func _lock() -> void:
	var at := Vector2(111, 58)
	draw_circle(at, 17, Color("#192e31"), true, -1, true)
	draw_arc(at + Vector2.UP * 2, 6, PI, TAU, 18, Style.PAPER, 3, true)
	draw_rect(Rect2(at - Vector2(9, 2), Vector2(18, 12)), Style.PAPER)
	draw_circle(at + Vector2.DOWN * 3, 2.6, INK, true, -1, true)


func _star(at: Vector2, lit: bool) -> void:
	var points := PackedVector2Array()
	for i in 10:
		points.append(at + Vector2.UP.rotated(i * TAU / 10) * (14 if i % 2 == 0 else 7.3))
	points.append(points[0])
	draw_polyline(points, INK, 5, true)
	draw_colored_polygon(points, Color("#ffbe20") if lit else Color("#294137"))
	draw_polyline(points, PALE if lit else Color("#cead68"), 1.6, true)
	if lit:
		draw_colored_polygon(PackedVector2Array([points[0], points[1], points[3], at, points[9]]), PALE)

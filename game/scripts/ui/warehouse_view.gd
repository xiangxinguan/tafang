extends Node2D

const ATLAS := preload("res://assets/landscape/scenery_atlas.png")
const BAMBOO := Rect2(1040, 500, 489, 480)
const EDGE := Color("#3b281f")
const GOLD := Color("#ffcf69")
const Piece := preload("res://scripts/ui/warehouse_piece.gd")

var tier := 0
var appearance: Dictionary = {}:
	set(value):
		appearance = value
		if is_node_ready():
			_refresh_parts()
var module: StringName = &"":
	set(value):
		if module != value:
			module = value
			queue_redraw()
var _flash := 0.0:
	set(value):
		_flash = value
		queue_redraw()
var _animation: Tween


func _ready() -> void:
	_refresh_parts()


func _refresh_parts() -> void:
	for part: Piece in get_children():
		part.item = appearance.get(part.slot, &"")


func trigger(_key: StringName, _at: Vector2) -> void:
	if _animation:
		_animation.kill()
	_flash = 1.0
	_animation = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_animation.tween_property(self, "_flash", 0.0, .57)


func pause(value: bool) -> void:
	if _animation and _animation.is_valid():
		if value:
			_animation.pause()
		else:
			_animation.play()


func _draw() -> void:
	draw_set_transform(Vector2(0, 34), 0, Vector2(1.0, .39))
	for radius in [40.0, 34.0]:
		draw_circle(Vector2.ZERO, radius, Color("#241d2050"), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
	if tier == 0:
		draw_texture_rect_region(ATLAS, Rect2(-45.5, -11.5, 91, 81), BAMBOO)
	else:
		_planks()
	if tier == 2:
		_station()
	if module == &"lockbox":
		_box_latch()
	elif module == &"bell":
		_bell()
	elif module == &"cart":
		_cart()
	if _flash > 0.0:
		draw_arc(Vector2(0, 26), lerpf(55, 26, _flash), 0, TAU, 32,
			Color(GOLD, _flash * .9), 2.3, true)


func _planks() -> void:
	draw_rect(Rect2(-35, 6, 70, 42), EDGE)
	draw_rect(Rect2(-32, 8, 64, 38), Color("#b5794e"))
	for row in 5:
		var y := float(9 + row * 7)
		draw_line(Vector2(-32, y + 4), Vector2(32, y + 4), Color("#704431"), 1.5, true)
		draw_line(Vector2(-30, y), Vector2(29, y), Color("#d19862"), 1.0, true)
	for x in [-31.0, 31.0]:
		draw_line(Vector2(x, 8), Vector2(x, 43), Color("#553624"), 5.0, true)
		for y in [15, 31, 42]:
			draw_circle(Vector2(x, y), 1.35, Color("#e1bd86"), true, -1.0, true)
	draw_rect(Rect2(-12, 18, 24, 26), Color("#644a35"))
	draw_rect(Rect2(-8, 19, 16, 24), Color("#2d4a45"))
	draw_rect(Rect2(-9, 43, 18, 4), Color("#d2a06b"))
	var roof := PackedVector2Array([Vector2(-44, 12), Vector2(-29, -8), Vector2(0, -22),
		Vector2(32, -8), Vector2(45, 12), Vector2(0, 17)])
	draw_colored_polygon(roof, Color("#823f34"))
	roof.append(roof[0])
	draw_polyline(roof, EDGE, 2.4, true)
	for side in [-1, 1]:
		for i in range(1, 5):
			var t := float(i) / 5.0
			draw_line(Vector2(side * 31 * t, -20 + 13 * t), Vector2(side * 43 * t, 15 - 3 * t),
				Color("#bd6245"), 1.5, true)
	draw_line(Vector2(-26, -8), Vector2(0, -20), Color("#e29062"), 2.2, true)


func _box_latch() -> void:
	var box := Vector2(-29, 32 + _flash * 2.5)
	draw_rect(Rect2(box - Vector2(8, 3), Vector2(16, 12)), EDGE)
	draw_rect(Rect2(box - Vector2(6, 1), Vector2(12, 8)), Color("#a86a3b"))
	draw_line(box - Vector2(5, 0), box + Vector2(5, 0), GOLD, 2.0, true)
	draw_circle(box + Vector2(0, 4), 2.5, GOLD, true, -1.0, true)


func _bell() -> void:
	var pivot := Vector2(29, 12)
	draw_line(pivot - Vector2(0, 7), pivot, EDGE, 3.0, true)
	draw_set_transform(pivot, sin(_flash * 27.0) * _flash * .42)
	draw_circle(Vector2(0, 4), 5.0, Color("#cb883d"), true, -1.0, true)
	draw_line(Vector2(-6, 7), Vector2(6, 7), GOLD, 2.1, true)
	draw_circle(Vector2(0, 9), 1.9, GOLD, true, -1.0, true)
	draw_set_transform(Vector2.ZERO)


func _station() -> void:
	for side in [-1, 1]:
		for x in [18.0, 28.0, 38.0]:
			draw_line(Vector2(x * side, 36), Vector2(x * side, 49), EDGE, 3.7, true)
		draw_line(Vector2(17 * side, 38), Vector2(40 * side, 36), Color("#d49a64"), 3.2, true)
		draw_line(Vector2(34 * side, 10), Vector2(34 * side, 18), Color("#caa776"), 2.4, true)


func _cart() -> void:
	draw_set_transform(Vector2(-35 + _flash * 13, 43))
	draw_rect(Rect2(-10, -5, 20, 8), EDGE)
	draw_rect(Rect2(-8, -5, 16, 5), Color("#d78f42"))
	for x in [-6.0, 6.0]:
		draw_circle(Vector2(x, 3), 3.4, EDGE, true, -1.0, true)
		draw_circle(Vector2(x, 3), 1.6, GOLD, true, -1.0, true)
	draw_set_transform(Vector2.ZERO)

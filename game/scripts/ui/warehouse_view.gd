extends Node2D

const ATLAS := preload("res://assets/landscape/warehouse_atlas.png")
const SPRITES := [Rect2(28, 238, 616, 455), Rect2(656, 140, 676, 553), Rect2(1358, 10, 727, 683)]
const WIDTHS := [90.0, 98.0, 104.0]
const ROOFLINES := [0.54, 0.53, 0.59]
const ROOF_TINTS := {&"leaf_roof": Color("#a7df75"), &"moon_roof": Color("#a3b4ff"),
	&"moss_roof": Color("#72d6a0"), &"copper_roof": Color("#ff9571"), &"frost_roof": Color("#9ae8ff")}
const GROUND_Y := 25.0
const EDGE := Color("#3b281f")
const GOLD := Color("#ffcf69")
const Piece := preload("res://scripts/ui/warehouse_piece.gd")

var tier := 0:
	set(value):
		tier = value
		queue_redraw()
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
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_refresh_parts()


func _refresh_parts() -> void:
	for part: Piece in get_children():
		part.item = appearance.get(part.slot, &"")
	queue_redraw()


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
	draw_set_transform(Vector2(0, GROUND_Y - 1), 0, Vector2(1.0, .33))
	for radius in [40.0, 34.0]:
		draw_circle(Vector2.ZERO, radius, Color("#241d2050"), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
	_structure()
	if module == &"lockbox":
		_box_latch()
	elif module == &"bell":
		_bell()
	elif module == &"cart":
		_cart()
	if _flash > 0.0:
		draw_set_transform(Vector2(0, GROUND_Y), 0, Vector2(1, .34))
		draw_arc(Vector2.ZERO, lerpf(61, 39, _flash), 0, TAU, 36, Color(GOLD, _flash * .72), 2.0, true)
		draw_set_transform(Vector2.ZERO)


func _structure() -> void:
	var source: Rect2 = SPRITES[tier]
	var width: float = WIDTHS[tier]
	var height := width * source.size.y / source.size.x
	var destination := Rect2(-width * 0.5, GROUND_Y - height, width, height)
	var roof: StringName = appearance.get(&"roof", &"")
	if roof == &"":
		draw_texture_rect_region(ATLAS, destination, source)
		return
	var ratio: float = ROOFLINES[tier]
	var top := Rect2(destination.position, Vector2(width, height * ratio))
	var top_source := Rect2(source.position, Vector2(source.size.x, source.size.y * ratio))
	var tint: Color = ROOF_TINTS.get(roof, Color.WHITE)
	draw_texture_rect_region(ATLAS, top, top_source, tint)
	draw_texture_rect_region(ATLAS, Rect2(top.position.x, top.end.y, width, height - top.size.y),
		Rect2(source.position.x, top_source.end.y, source.size.x, source.size.y - top_source.size.y))


func _box_latch() -> void:
	var box := Vector2(-29, 15 + _flash * 2.5)
	draw_rect(Rect2(box - Vector2(8, 3), Vector2(16, 12)), EDGE)
	draw_rect(Rect2(box - Vector2(6, 1), Vector2(12, 8)), Color("#a86a3b"))
	draw_line(box - Vector2(5, 0), box + Vector2(5, 0), GOLD, 2.0, true)
	draw_circle(box + Vector2(0, 4), 2.5, GOLD, true, -1.0, true)


func _bell() -> void:
	var pivot := Vector2(28, -1)
	draw_line(pivot - Vector2(0, 7), pivot, EDGE, 3.0, true)
	draw_set_transform(pivot, sin(_flash * 27.0) * _flash * .42)
	draw_circle(Vector2(0, 4), 5.0, Color("#cb883d"), true, -1.0, true)
	draw_line(Vector2(-6, 7), Vector2(6, 7), GOLD, 2.1, true)
	draw_circle(Vector2(0, 9), 1.9, GOLD, true, -1.0, true)
	draw_set_transform(Vector2.ZERO)


func _cart() -> void:
	draw_set_transform(Vector2(-37 + _flash * 13, 24))
	draw_rect(Rect2(-10, -5, 20, 8), EDGE)
	draw_rect(Rect2(-8, -5, 16, 5), Color("#d78f42"))
	for x in [-6.0, 6.0]:
		draw_circle(Vector2(x, 3), 3.4, EDGE, true, -1.0, true)
		draw_circle(Vector2(x, 3), 1.6, GOLD, true, -1.0, true)
	draw_set_transform(Vector2.ZERO)

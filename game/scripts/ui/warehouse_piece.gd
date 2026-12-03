extends Marker2D

const GLOW := preload("res://assets/landscape/warehouse_glow.png")
const EDGE := Color("#2c2632")
const Rules := preload("res://data/rule_challenges.gd")

@export var slot: StringName
var _lights: Array[Sprite2D] = []
var item: StringName = &"":
	set(value):
		item = value
		_refresh()


func _ready() -> void:
	if slot == &"lamp":
		var material := CanvasItemMaterial.new()
		material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		for x in [0.0, -68.0]:
			var light := Sprite2D.new()
			light.position = Vector2(x, 7)
			light.texture = GLOW
			light.scale = Vector2.ONE * .79
			light.material = material
			add_child(light)
			_lights.append(light)
	_refresh()


func _refresh() -> void:
	if not _lights.is_empty():
		_lights[0].visible = item != &""
		_lights[1].visible = item == &"moon_lamps"
	queue_redraw()


func _draw() -> void:
	if item == &"":
		return
	match slot:
		&"roof": _roof()
		&"plaque": _plaque()
		&"lamp":
			_lamp(0.0)
			if item == &"moon_lamps":
				_lamp(-68.0)


func _roof() -> void:
	var moon := item == &"moon_roof"
	var roof := PackedVector2Array([Vector2(-46, 20), Vector2(-31, -1), Vector2(0, -16),
		Vector2(33, -2), Vector2(45, 19), Vector2(0, 27)])
	draw_colored_polygon(roof, Color("#343b74") if moon else Color("#456a35"))
	roof.append(roof[0])
	draw_polyline(roof, EDGE, 2.6, true)
	for side in [-1, 1]:
		for i in range(1, 7):
			var t := float(i) / 7
			var ridge := PackedVector2Array([Vector2(side * t * 31, -14 + t * 12),
				Vector2(side * (4 + t * 31), 1 + t * 4), Vector2(side * t * 44, 24 - t * 5)])
			draw_polyline(ridge, Color("#a9b8fa") if moon else Color("#a9c766"), 2.3, true)
	draw_line(Vector2(-25, -3), Vector2(0, -15), Color("#e5d29c"), 1.4, true)


func _plaque() -> void:
	if Rules.MODES.has(item):
		_rule_plaque()
		return
	var stone := item == &"stone_plaque"
	var moon := item == &"moon_plaque"
	var fill := Color("#516767") if stone else (Color("#385180") if moon else Color("#a0743d"))
	draw_rect(Rect2(-13, -3, 26, 14), EDGE)
	draw_rect(Rect2(-11.5, -1.5, 23, 11), fill)
	if moon:
		draw_circle(Vector2(0, 4), 4.3, Color("#f7ddb2"), true, -1.0, true)
		draw_circle(Vector2(2, 3), 3.4, fill, true, -1.0, true)
	else:
		for x in [-6.0, 0.0, 6.0]:
			draw_line(Vector2(x - 1, 7), Vector2(x + 2, 1), Color("#cfe2cc") if stone
				else Color("#efd08e"), 1.9, true)


func _rule_plaque() -> void:
	var fill: Color = Rules.MODES[item].color
	draw_rect(Rect2(-14, -3, 28, 15), EDGE)
	draw_rect(Rect2(-12, -1, 24, 11), fill)
	match item:
		&"bridges":
			for x in [-5.0, 5.0]:
				draw_arc(Vector2(x, 7), 4.0, PI, TAU, 8, EDGE, 1.5, true)
		&"mist":
			for i in 3:
				draw_line(Vector2(-7 + i * 2, 1 + i * 3), Vector2(7 + i * 2, 1 + i * 3), EDGE, 1.5, true)
		&"bear":
			draw_circle(Vector2(0, 5), 3.5, EDGE, true, -1.0, true)
			for x in [-4.5, 4.5]:
				draw_circle(Vector2(x, 1.2), 2.3, EDGE, true, -1.0, true)


func _lamp(x: float) -> void:
	var origin := Vector2(x, 4)
	var amber := item == &"amber_lamp"
	draw_line(origin - Vector2(0, 11), origin, Color("#ae8e68"), 2.2, true)
	draw_rect(Rect2(origin - Vector2(6, 1), Vector2(12, 16)), EDGE)
	draw_rect(Rect2(origin - Vector2(4, -1), Vector2(8, 12)),
		Color("#ffa64d") if amber else Color("#ffe192"))
	draw_line(origin + Vector2(-4, 8), origin + Vector2(4, 8), Color("#b77648"), 1.6, true)

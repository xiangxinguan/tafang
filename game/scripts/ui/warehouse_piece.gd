extends Marker2D

const GLOW := preload("res://assets/landscape/warehouse_glow.png")
const EDGE := Color("#2c2632")
const Rules := preload("res://data/rule_challenges.gd")
const LIGHT_COLORS := {&"amber_lamp": Color("#ffa64d"), &"jade_lamp": Color("#99f8b1"),
	&"peach_lamp": Color("#ffc0c9"), &"river_lamps": Color("#9bdcff")}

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
		_lights[1].visible = item in [&"moon_lamps", &"river_lamps"]
		for light in _lights:
			light.modulate = LIGHT_COLORS.get(item, Color.WHITE)
	queue_redraw()


func _draw() -> void:
	if item == &"":
		return
	match slot:
		&"plaque": _plaque()
		&"lamp":
			_lamp(0.0)
			if item in [&"moon_lamps", &"river_lamps"]:
				_lamp(-68.0)


func _plaque() -> void:
	if Rules.MODES.has(item):
		_rule_plaque()
		return
	if item == &"leaf_plaque" or item == &"sun_plaque":
		_emblem_plaque()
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


func _emblem_plaque() -> void:
	var leaf := item == &"leaf_plaque"
	var banner := PackedVector2Array([Vector2(-13, -2), Vector2(13, -2),
		Vector2(11, 8), Vector2(0, 13), Vector2(-11, 8)])
	draw_colored_polygon(banner, Color("#285e42") if leaf else Color("#9a5329"))
	banner.append(banner[0])
	draw_polyline(banner, Color("#e6bc76"), 1.5, true)
	if leaf:
		draw_colored_polygon(PackedVector2Array([Vector2(-7, 7), Vector2(2, 0),
			Vector2(8, 1), Vector2(3, 7)]), Color("#c5ef92"))
	else:
		draw_circle(Vector2(0, 4), 3.2, Color("#ffdb84"), true, -1.0, true)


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
	draw_line(origin - Vector2(0, 11), origin, Color("#ae8e68"), 2.2, true)
	if item in [&"jade_lamp", &"peach_lamp", &"river_lamps"]:
		draw_circle(origin + Vector2(0, 6), 7.0, EDGE, true, -1.0, true)
		draw_circle(origin + Vector2(0, 6), 5.2, LIGHT_COLORS[item], true, -1.0, true)
	else:
		draw_rect(Rect2(origin - Vector2(6, 1), Vector2(12, 16)), EDGE)
		draw_rect(Rect2(origin - Vector2(4, -1), Vector2(8, 12)), LIGHT_COLORS.get(item, Color("#ffe192")))
	draw_line(origin + Vector2(-4, 8), origin + Vector2(4, 8), Color("#b77648"), 1.6, true)

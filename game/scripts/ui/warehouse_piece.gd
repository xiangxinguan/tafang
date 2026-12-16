extends Marker2D

const GLOW := preload("res://assets/landscape/warehouse_glow.png")
const SIGNS := preload("res://assets/landscape/warehouse_plaques.png")
const TRIM := preload("res://assets/landscape/warehouse_ornaments.png")
const PLAQUES := {
	&"woven_plaque": Rect2(16, 0, 806, 231), &"stone_plaque": Rect2(849, 0, 811, 231),
	&"moon_plaque": Rect2(13, 234, 809, 230), &"leaf_plaque": Rect2(845, 234, 818, 230),
	&"sun_plaque": Rect2(10, 467, 816, 232), &"bridges": Rect2(845, 467, 819, 232),
	&"mist": Rect2(9, 701, 819, 233), &"bear": Rect2(843, 701, 823, 235),
}
const CRESTS := {
	&"leaf_roof": Rect2(2, 726, 414, 211), &"moon_roof": Rect2(421, 720, 414, 215),
	&"moss_roof": Rect2(837, 723, 416, 214), &"copper_roof": Rect2(4, 949, 411, 253),
	&"frost_roof": Rect2(420, 947, 415, 257),
}
const LAMPS := {
	&"night_lamp": Rect2(78, 6, 268, 364), &"amber_lamp": Rect2(462, 5, 332, 365),
	&"moon_lamps": Rect2(904, 5, 282, 365), &"jade_lamp": Rect2(99, 376, 225, 337),
	&"peach_lamp": Rect2(450, 376, 351, 335), &"river_lamps": Rect2(922, 376, 244, 337),
}
const LIGHT_COLORS := {
	&"night_lamp": Color("#96caff"), &"amber_lamp": Color("#ff9841"),
	&"moon_lamps": Color("#ffdb8c"), &"jade_lamp": Color("#75ffb1"),
	&"peach_lamp": Color("#ff81a1"), &"river_lamps": Color("#5ce9ff"),
}
const RIDGE := [-34.0, -46.0, -59.0]
const LINTEL := [-7.5, -11.0, -13.5]
const HOOK := [Vector2(33,-9), Vector2(39,-16), Vector2(41,-20)]

@export var slot: StringName
var _lights: Array[Sprite2D] = []
var tier := 0
var item: StringName = &"":
	set(value):
		item = value
		_refresh()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if slot == &"lamp":
		var lit := CanvasItemMaterial.new()
		lit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = lit
		var glow := CanvasItemMaterial.new()
		glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		for i in 2:
			var light := Sprite2D.new()
			light.texture = GLOW
			light.scale = Vector2.ONE * .56
			light.material = glow
			light.show_behind_parent = true
			add_child(light)
			_lights.append(light)
	_refresh()


func mount(level: int, look: Dictionary) -> void:
	tier = level
	match slot:
		&"roof": position = Vector2(0, RIDGE[tier])
		&"plaque": position = Vector2(0, LINTEL[tier])
		&"lamp": position = HOOK[tier]
	item = look.get(slot, &"")


func _refresh() -> void:
	for i in _lights.size():
		var light := _lights[i]
		light.visible = item != &"" and (i == 0 or item in [&"moon_lamps", &"river_lamps"])
		light.position = Vector2(-2 * position.x * i, 12)
		light.modulate = Color(LIGHT_COLORS.get(item, Color.WHITE), .63)
	queue_redraw()


func _draw() -> void:
	if item == &"":
		return
	match slot:
		&"roof":
			var width := 35.0 + tier * 3.0
			_relief(TRIM, CRESTS[item], Rect2(-width * .5, -10, width, 20))
		&"plaque":
			var width := 35.0 + tier * 2.0
			_relief(SIGNS, PLAQUES[item], Rect2(-width * .5, -6, width, 12))
		&"lamp":
			for lamp in _lights:
				if lamp.visible:
					var source: Rect2 = LAMPS[item]
					var width := 23.0 * source.size.x / source.size.y
					_relief(TRIM, source, Rect2(lamp.position.x - width * .5, -1, width, 23))


func _relief(sheet: Texture2D, source: Rect2, dest: Rect2) -> void:
	var shadow := Rect2(dest.position + Vector2(.5, 1.3), dest.size)
	draw_texture_rect_region(sheet, shadow, source, Color("#1c100fbf"))
	draw_texture_rect_region(sheet, dest, source)

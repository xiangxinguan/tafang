extends Node2D

const Air := preload("res://scripts/ui/garden_air.gd")
const Ground := preload("res://data/build_ground.gd")
const Data := preload("res://data/campaign.gd")
const Warehouse := preload("res://scenes/warehouse.tscn")
const WarehouseView := preload("res://scripts/ui/warehouse_view.gd")

var air := Air.new()
var level_id: int
var route: PackedVector2Array
var backdrop: Texture2D
var warehouse_tier := 0
var warehouse_appearance: Dictionary = {}
var warehouse: WarehouseView


func _ready() -> void:
	if route == PackedVector2Array(Data.LEVELS[level_id - 1].route):
		backdrop = load("res://assets/landscape/maps/level_%d.webp" % level_id)
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var daylight := ShaderMaterial.new()
		daylight.shader = preload("res://assets/landscape/daylight.gdshader")
		daylight.set_shader_parameter("lift", [.05, .06, .08, .09, .03, .18][level_id - 1])
		daylight.set_shader_parameter("moon", level_id == 6)
		material = daylight
	else:
		var painter: Node2D = load("res://scripts/ui/landscape_painter.gd").new()
		painter.level_id = level_id
		painter.route = route
		add_child(painter)
		painter.material.set_shader_parameter("lift", .08)
	air.level = level_id
	air.prepare_water(route)
	add_child(air)
	warehouse = Warehouse.instantiate() as WarehouseView
	warehouse.position = route[-1]
	warehouse.tier = warehouse_tier
	warehouse.appearance = warehouse_appearance
	add_child(warehouse)


func _draw() -> void:
	if backdrop:
		draw_texture_rect(backdrop, Ground.AREA, false)

extends Node2D

const Ground := preload("res://data/build_ground.gd")
const Data := preload("res://data/campaign.gd")
const Warehouse := preload("res://scenes/warehouse.tscn")
const WarehouseView := preload("res://scripts/ui/warehouse_view.gd")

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
	else:
		var painter: Node2D = load("res://scripts/ui/landscape_painter.gd").new()
		painter.level_id = level_id
		painter.route = route
		add_child(painter)
	warehouse = Warehouse.instantiate() as WarehouseView
	warehouse.position = route[-1]
	warehouse.tier = warehouse_tier
	warehouse.appearance = warehouse_appearance
	add_child(warehouse)


func _draw() -> void:
	if backdrop:
		draw_texture_rect(backdrop, Ground.AREA, false)

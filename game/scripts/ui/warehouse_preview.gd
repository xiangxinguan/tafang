extends SubViewportContainer

const Scene := preload("res://scenes/warehouse.tscn")
const WarehouseView := preload("res://scripts/ui/warehouse_view.gd")
const Ground := preload("res://assets/landscape/ground_atlas.png")
const Style := preload("res://scripts/ui/orchard_style.gd")

var tier := 0
var barn: WarehouseView
var view := SubViewport.new()
var light := CanvasModulate.new()
var _day: Button
var _night: Button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stretch = true
	view.world_2d = World2D.new()
	view.disable_3d = true
	add_child(view)
	var floor := TextureRect.new()
	var tile := AtlasTexture.new()
	tile.atlas = Ground
	tile.region = Rect2(Vector2.ZERO, Vector2(Ground.get_size()) / Vector2(3, 2))
	floor.texture = tile
	floor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	floor.size = size
	floor.modulate = Color("#afc18b")
	view.add_child(floor)
	view.add_child(light)
	barn = Scene.instantiate() as WarehouseView
	barn.tier = tier
	barn.position = Vector2(size.x / 2, 143)
	barn.scale = Vector2.ONE * 3.25
	view.add_child(barn)
	_day = Style.button(self, "昼", Rect2(size.x - 120, 14, 50, 50))
	_night = Style.button(self, "夜", Rect2(size.x - 64, 14, 50, 50))
	_day.pressed.connect(set_night.bind(false))
	_night.pressed.connect(set_night.bind(true))
	set_night(false)


func set_night(value: bool) -> void:
	light.color = Color("#465274") if value else Color.WHITE
	_day.self_modulate = Color.WHITE if value else Color("#d1eda1")
	_night.self_modulate = Color("#a9bee9") if value else Color.WHITE

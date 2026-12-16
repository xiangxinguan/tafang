extends SubViewportContainer

const Scene := preload("res://scenes/warehouse.tscn")
const WarehouseView := preload("res://scripts/ui/warehouse_view.gd")
const Ground := preload("res://assets/landscape/ground_atlas.png")
const Style := preload("res://scripts/ui/orchard_style.gd")
const Studio := preload("res://scripts/ui/cast_studio.gd")
const Accessory := preload("res://scripts/ui/monkey_accessory.gd")
const Data := preload("res://data/campaign.gd")
const DISPLAY_SCALE := [3.08, 2.81, 2.45]

var tier := 0
var barn: WarehouseView
var view := SubViewport.new()
var light := CanvasModulate.new()
var _day: Button
var _night: Button
var _title: Label
var _lighting: Tween
var _reveal: Tween
var _trial: Tween
var _monkey_stage: SubViewport
var _monkey_picture: TextureRect
var _monkey: Node3D
var _camera: Camera3D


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
	floor.modulate = Color("#829678")
	view.add_child(floor)
	var falloff := Gradient.new()
	falloff.colors = PackedColorArray([Color("#354a2600"), Color("#171f28b5")])
	var vignette := GradientTexture2D.new()
	vignette.gradient = falloff
	vignette.fill = GradientTexture2D.FILL_RADIAL
	vignette.fill_from = Vector2(.51, .49)
	vignette.fill_to = Vector2(.95, .9)
	var shade := Sprite2D.new()
	shade.texture = vignette
	shade.position = size * .5
	shade.scale = size / vignette.get_size()
	view.add_child(shade)
	view.add_child(light)
	barn = Scene.instantiate() as WarehouseView
	barn.tier = tier
	view.add_child(barn)
	_title = Style.label(self, "", Vector2(17, 15), 27)
	Style.outline(_title)
	_day = Style.button(self, "昼", Rect2(size.x - 120, 14, 50, 50))
	_night = Style.button(self, "夜", Rect2(size.x - 64, 14, 50, 50))
	_day.pressed.connect(set_night.bind(false))
	_night.pressed.connect(set_night.bind(true))
	show_warehouse("")
	set_night(false)


func set_night(value: bool) -> void:
	if _lighting:
		_lighting.kill()
	_lighting = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_lighting.tween_property(light, "color", Color("#758bb4") if value else Color.WHITE, .42)
	_day.self_modulate = Color.WHITE if value else Color("#d1eda1")
	_night.self_modulate = Color("#a9bee9") if value else Color.WHITE


func show_warehouse(title: String, animate := false) -> void:
	_title.text = title
	var factor: float = DISPLAY_SCALE[barn.tier]
	barn.position = Vector2(size.x * .5, size.y - 17 - WarehouseView.GROUND_Y * factor)
	if _reveal:
		_reveal.kill()
	barn.scale = Vector2.ONE * factor
	barn.modulate.a = 1.0
	barn.show()
	if _monkey_picture:
		_monkey_picture.hide()
		_monkey_stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if not animate:
		return
	barn.scale = Vector2.ONE * (factor * .955)
	barn.modulate.a = .84
	_reveal = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_reveal.tween_property(barn, "scale", Vector2.ONE * factor, .26)
	_reveal.tween_property(barn, "modulate:a", 1.0, .23)


func show_monkey(kind: StringName, item: StringName, tone := 0) -> Mesh:
	if not _monkey_stage:
		_monkey_stage = SubViewport.new()
		_monkey_stage.size = Vector2i(480, 480)
		_monkey_picture = TextureRect.new()
		_monkey_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_monkey_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_monkey_picture.position = Vector2(size.x * .5 - 136, 0)
		_monkey_picture.size = Vector2(272, 272)
		add_child(_monkey_picture)
		_monkey_picture.add_child(_monkey_stage)
		_camera = Studio.camera_for(_monkey_stage, 2.95, .10, true)
		_monkey_picture.texture = _monkey_stage.get_texture()
	if _monkey:
		_monkey.free()
	_monkey = Studio.figure(String(kind), false, tone)
	_monkey_stage.add_child(_monkey)
	_monkey.position = Vector3(0, -1.10, 0)
	_monkey.rotation.y = .24 if kind == &"dart" or kind == &"king" else -.24
	_camera.size = 2.95
	var mesh: Mesh
	if item != &"":
		Accessory.attach(_monkey, item)
		var gear := _monkey.get_node("OrchardAccessory") as MeshInstance3D
		mesh = gear.mesh
		_monkey.position.y = -clampf(gear.position.y, 1.55, 1.87)
		_camera.size = 1.86
	barn.hide()
	_monkey_picture.show()
	_title.text = Data.MONKEYS[kind].name
	_monkey_stage.render_target_update_mode = SubViewport.UPDATE_ONCE
	return mesh


func demonstrate(key: StringName, title: String) -> void:
	if _trial:
		_trial.kill()
	show_warehouse(title)
	barn.module = key
	barn.trigger(key, Vector2.ZERO)
	_trial = create_tween()
	_trial.tween_interval(1.8)
	_trial.tween_callback(func() -> void: barn.module = &"")

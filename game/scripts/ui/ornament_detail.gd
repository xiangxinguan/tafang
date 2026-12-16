extends Control

const Style := preload("res://scripts/ui/orchard_style.gd")
const Piece := preload("res://scripts/ui/warehouse_piece.gd")
const Studio := preload("res://scripts/ui/cast_studio.gd")

var _picture := TextureRect.new()
var _stage: SubViewport
var _camera: Camera3D
var _sample: MeshInstance3D


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	Style.box(self, Rect2(Vector2.ZERO, size), Color("#193c34"), 12, Color("#c18c48"), 2)
	_picture.position = Vector2(10, 6)
	_picture.size = size - Vector2(20, 14)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.mouse_filter = MOUSE_FILTER_IGNORE
	_picture.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_picture)


func display_trim(slot: StringName, item: StringName) -> void:
	visible = item != &""
	if not visible:
		return
	var icon := AtlasTexture.new()
	icon.atlas = Piece.SIGNS if slot == &"plaque" else Piece.TRIM
	match slot:
		&"roof": icon.region = Piece.CRESTS[item]
		&"lamp": icon.region = Piece.LAMPS[item]
		&"plaque": icon.region = Piece.PLAQUES[item]
	icon.filter_clip = true
	_picture.texture = icon


func display_mesh(mesh: Mesh) -> void:
	visible = mesh != null
	if not visible:
		return
	if not _stage:
		_stage = SubViewport.new()
		_stage.size = Vector2i(540, 180)
		add_child(_stage)
		_camera = Studio.camera_for(_stage, 1.0, .24)
		_sample = MeshInstance3D.new()
		_stage.add_child(_sample)
	_sample.mesh = mesh
	var bounds := mesh.get_aabb()
	_sample.position = -bounds.get_center()
	_camera.size = (bounds.size.y + .26 * bounds.size.z) * 1.09
	_picture.texture = _stage.get_texture()
	_stage.render_target_update_mode = SubViewport.UPDATE_ONCE

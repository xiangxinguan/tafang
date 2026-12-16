@abstract
extends TextureRect

const Studio := preload("res://scripts/ui/cast_studio.gd")
const GalleryModel := preload("res://scripts/ui/gallery_model.gd")
signal loading_changed(busy: bool)
signal rotation_changed(enabled: bool)

var _models := GalleryModel.new()
var view := SubViewport.new()
var camera: Camera3D
var kind := ""
var home_yaw := -.33
var yaw := home_yaw
var pitch := .18
var zoom := 1.0
var rotating := false
var _touches := {}
var _dragging := false


func _ready() -> void:
	_models.loaded.connect(_display)
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	view.size = Vector2i(size * 1.75)
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(view)
	camera = Studio.camera_for(view, 3.1, pitch, true)
	view.msaa_3d = Viewport.MSAA_4X
	texture = view.get_texture()


@abstract func _display(scene: PackedScene) -> void


@abstract func _update_view() -> void


func _exit_tree() -> void:
	_models.clear()


func magnify(factor: float) -> void:
	zoom = clampf(zoom * factor, .77, 4.1)
	_update_view()


func set_spinning(enabled: bool) -> void:
	rotating = enabled
	set_process(true)
	rotation_changed.emit(rotating)


func reset_view() -> void:
	set_spinning(false)
	yaw = home_yaw
	pitch = .18
	zoom = 1.0
	_update_view()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
	elif event is InputEventScreenDrag:
		if _touches.size() == 2:
			var ids := _touches.keys()
			var other: Vector2 = _touches[ids[1] if event.index == ids[0] else ids[0]]
			var span := other.distance_to(_touches[event.index])
			if span > 1:
				magnify(other.distance_to(event.position) / span)
		else:
			_orbit(event.relative)
		_touches[event.index] = event.position
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			magnify(1.10)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			magnify(1.0 / 1.10)
	elif event is InputEventMouseMotion and _dragging and _touches.is_empty():
		_orbit(event.relative)
	elif event is InputEventMagnifyGesture:
		magnify(event.factor)
	accept_event()


func _orbit(movement: Vector2) -> void:
	if rotating:
		set_spinning(false)
	yaw += movement.x * .012
	pitch = clampf(pitch + movement.y * .008, .015, 1.12)
	_update_view()


func _disc(radius: float, y: float, height: float, ink: Color) -> MeshInstance3D:
	var disc := CylinderMesh.new()
	disc.radial_segments = 80
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = height
	var surface := StandardMaterial3D.new()
	surface.albedo_color = ink
	surface.roughness = .62
	var piece := MeshInstance3D.new()
	piece.mesh = disc
	piece.material_override = surface
	piece.position.y = y
	view.add_child(piece)
	return piece

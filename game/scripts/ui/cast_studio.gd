extends RefCounted

const MODELS := {
	"dart": preload("res://assets/models/dart.glb"),
	"coconut": preload("res://assets/models/coconut.glb"),
	"net": preload("res://assets/models/net.glb"),
	"crossbow": preload("res://assets/models/crossbow.glb"),
	"drum": preload("res://assets/models/drum.glb"),
	"king": preload("res://assets/models/king.glb"),
	"mouse": preload("res://assets/models/mouse.glb"),
	"weasel": preload("res://assets/models/weasel.glb"),
	"beetle": preload("res://assets/models/beetle.glb"),
	"raccoon": preload("res://assets/models/raccoon.glb"),
	"fox": preload("res://assets/models/fox.glb"),
	"bear": preload("res://assets/models/bear.glb"),
}


static var clay: ShaderMaterial


static func figure(kind: String) -> Node3D:
	var actor := painted_model(MODELS[kind])
	var cargo := actor.find_child("Cargo", true, false) as Node3D
	if cargo:
		cargo.hide()
	return actor


static func painted_model(scene: PackedScene) -> Node3D:
	if not clay:
		clay = ShaderMaterial.new()
		clay.shader = preload("res://assets/models/clay.gdshader")
	var actor: Node3D = scene.instantiate()
	for part: MeshInstance3D in actor.find_children("*", "MeshInstance3D", true, false):
		part.material_override = clay
	return actor


static func camera_for(view: SubViewport, span: float, elevation: float) -> Camera3D:
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_2X
	var light_env := Environment.new()
	light_env.background_mode = Environment.BG_COLOR
	light_env.background_color = Color(0, 0, 0, 0)
	light_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	light_env.ambient_light_color = Color("#ffeedc")
	light_env.ambient_light_energy = 0.68
	var camera := Camera3D.new()
	camera.environment = light_env
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = span
	view.add_child(camera)
	camera.position = Vector3(0, sin(elevation), cos(elevation)) * 65.0
	camera.look_at_from_position(camera.position, Vector3.ZERO)
	camera.current = true
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-42, -32, 0)
	key.light_color = Color("#fff1d9")
	key.light_energy = 0.91
	view.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-31, 150, 0)
	rim.light_color = Color("#d4ecff")
	rim.light_energy = 0.39
	view.add_child(rim)
	return camera

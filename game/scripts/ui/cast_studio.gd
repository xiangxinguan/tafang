extends RefCounted

const Cosmetics := preload("res://data/orchard_cosmetics.gd")
const TINTS := [Color.WHITE, Color("#ffcd7b"), Color("#9ce3ff"), Color("#ff9393")]
const MONKEYS := {
	"dart": [preload("res://assets/models/monkeys/dart.glb"), preload("res://assets/models/monkeys/dart_upgraded.glb")],
	"coconut": [preload("res://assets/models/monkeys/coconut.glb"), preload("res://assets/models/monkeys/coconut_upgraded.glb")],
	"net": [preload("res://assets/models/monkeys/net.glb"), preload("res://assets/models/monkeys/net_upgraded.glb")],
	"crossbow": [preload("res://assets/models/monkeys/crossbow.glb"), preload("res://assets/models/monkeys/crossbow_upgraded.glb")],
	"drum": [preload("res://assets/models/monkeys/drum.glb"), preload("res://assets/models/monkeys/drum_upgraded.glb")],
	"king": [preload("res://assets/models/monkeys/king.glb"), preload("res://assets/models/monkeys/king_upgraded.glb")],
}

const ANIMALS := {
	"mouse": preload("res://assets/models/wildlife/battle/mouse.glb"),
	"weasel": preload("res://assets/models/wildlife/battle/weasel.glb"),
	"beetle": preload("res://assets/models/wildlife/battle/beetle.glb"),
	"raccoon": preload("res://assets/models/wildlife/battle/raccoon.glb"),
	"fox": preload("res://assets/models/wildlife/battle/fox.glb"),
	"bear": preload("res://assets/models/wildlife/battle/bear.glb"),
}


static var clay: ShaderMaterial
static var _finishes := {}


static func figure(kind: String, upgraded := false, tone := 0, detail: PackedScene = null) -> Node3D:
	if MONKEYS.has(kind):
		var scene: PackedScene = detail if detail else MONKEYS[kind][int(upgraded)]
		var model := scene.instantiate() as Node3D
		# Gallery textures must be released with the current figure.
		var finishes := {} if detail else _finishes
		var key := scene.resource_path + str(tone)
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			if not finishes.has(key):
				var finish := mesh.get_active_material(0).duplicate() as StandardMaterial3D
				finish.albedo_color = TINTS[tone]
				finish.emission_enabled = true
				finish.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
				finish.emission_texture = finish.albedo_texture
				finish.emission = TINTS[tone]
				finish.emission_energy_multiplier = .68 if tone == 0 else .94
				if detail:
					finish.metallic = .55
					finish.emission_energy_multiplier = .52 if tone == 0 else .82
				else:
					finish.rim_enabled = true
					finish.rim = .29
					finish.rim_tint = .65
					finish.normal_scale = .27
					finish.metallic = .10
					finish.roughness = .90
				finish.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				finishes[key] = finish
			mesh.material_override = finishes[key]
			mesh.lod_bias = 4.0
			mesh.layers = 2
		return model
	return wildlife(ANIMALS[kind])


static func wildlife(scene: PackedScene) -> Node3D:
	var actor := scene.instantiate() as Node3D
	for part: MeshInstance3D in actor.find_children("*", "MeshInstance3D", true, false):
		var finish := part.get_active_material(0) as StandardMaterial3D
		part.layers = 2
		finish.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		finish.normal_scale = .58
		finish.metallic = .44 if finish.metallic_texture else .06
		if scene.resource_path.contains("/battle/"):
			finish.emission_enabled = true
			finish.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			finish.emission_texture = finish.albedo_texture
			finish.emission = Color.WHITE
			finish.emission_energy_multiplier = .63
			finish.rim_enabled = true
			finish.rim = .41
			finish.rim_tint = .55
	return actor


static func painted_model(scene: PackedScene) -> Node3D:
	if not clay:
		clay = ShaderMaterial.new()
		clay.shader = preload("res://assets/models/clay.gdshader")
	var actor: Node3D = scene.instantiate()
	for part: MeshInstance3D in actor.find_children("*", "MeshInstance3D", true, false):
		part.material_override = clay
	return actor


static func camera_for(view: SubViewport, span: float, elevation: float, close_up := false) -> Camera3D:
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_2X
	var light_env := Environment.new()
	light_env.background_mode = Environment.BG_COLOR
	light_env.background_color = Color(0, 0, 0, 0)
	light_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	light_env.ambient_light_color = Color("#e6ebff")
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
	key.rotation_degrees = Vector3(-43, -34, 0)
	key.light_color = Color("#fff2e4")
	key.light_energy = .94 if close_up else 1.02
	view.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-30, 142, 0)
	rim.light_color = Color("#bddbff")
	rim.light_energy = 0.73
	view.add_child(rim)
	var fill := DirectionalLight3D.new()
	fill.light_cull_mask = 2
	fill.rotation_degrees = Vector3(-18, 43, 0)
	fill.light_color = Color("#fff6dd")
	fill.light_energy = .58 if close_up else .82
	view.add_child(fill)
	return camera

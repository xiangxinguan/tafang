extends Node2D

const Ground := preload("res://data/build_ground.gd")
const Route := preload("res://data/battle_route.gd")
const Dressing := preload("res://scripts/ui/landscape_dressing.gd")
const Surface := preload("res://assets/landscape/terrain.gdshader")
const GARDEN := "res://assets/landscape/gardens/garden_%d.png"

var level_id: int
var route: PackedVector2Array


func _ready() -> void:
	var terrain_material := ShaderMaterial.new()
	terrain_material.shader = Surface
	terrain_material.set_shader_parameter("garden", load(GARDEN % level_id))
	terrain_material.set_shader_parameter("level", level_id)
	terrain_material.set_shader_parameter("road_radius", Ground.ROAD_RADIUS)
	var path := Route.rounded(route)
	var shader_route := path.duplicate()
	shader_route.resize(Route.MAX_POINTS)
	terrain_material.set_shader_parameter("route_count", path.size())
	terrain_material.set_shader_parameter("route", shader_route)
	if level_id == 2:
		terrain_material.set_shader_parameter("water_type", 1)
		terrain_material.set_shader_parameter("stream", PackedVector2Array(Ground.STREAM))
	elif level_id == 4:
		var river := PackedVector2Array(Ground.RIVER)
		while river.size() < 7:
			river.append(river[-1])
		terrain_material.set_shader_parameter("water_type", 2)
		terrain_material.set_shader_parameter("stream", river)
	elif Ground.PONDS.has(level_id):
		var pond: Array = Ground.PONDS[level_id]
		terrain_material.set_shader_parameter("water_type", 3)
		terrain_material.set_shader_parameter("pond", Vector4(pond[0].x, pond[0].y, pond[1].x, pond[1].y))
	material = terrain_material
	var props := Dressing.new()
	props.level_id = level_id
	props.route = path
	add_child(props)


func _draw() -> void:
	draw_rect(Ground.AREA, Color.WHITE)

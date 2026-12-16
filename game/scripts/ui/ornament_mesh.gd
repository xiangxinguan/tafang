extends RefCounted

# Rings run counterclockwise around the direction of the sweep.
const GOLD := Color("#db9534")
const LIGHT := Color("#ffda77")
const BRONZE := Color("#86441d")
const SILVER := Color("#bccfe1")
const JADE := Color("#129379")
const RUBY := Color("#981631")
const SATIN := 0.0
const STONE := .5
const METAL := 1.0
const FRONT := Vector3(0, 0, 1)

var _vertices := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()
var _normals := PackedVector3Array()
static var _material: ShaderMaterial


func bake() -> ArrayMesh:
	if not _material:
		_material = ShaderMaterial.new()
		_material.shader = preload("res://assets/models/ornament.gdshader")
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _indices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	result.surface_set_material(0, _material)
	return result


func loft(rows: Array, shades: Array, finish: float) -> void:
	var count: int = rows[0].size()
	for i in rows.size():
		var next: PackedVector3Array = rows[mini(i + 1, rows.size() - 1)]
		var prev: PackedVector3Array = rows[maxi(0, i - 1)]
		var ring: PackedVector3Array = rows[i]
		var start := _vertices.size()
		var shade: Color = shades[i]
		for j in count:
			var k := (j + 1) % count
			var tangent := ring[k] - ring[(j + count - 1) % count]
			_normals.append(tangent.cross(next[j] - prev[j]).normalized())
			_vertices.append(ring[j])
			_colors.append(Color(shade, finish))
			if i < rows.size() - 1:
				var a := start + j
				var b := start + k
				_indices.append_array(PackedInt32Array([a, a + count, b, b, a + count, b + count]))


func tube(path: PackedVector3Array, radius: float, ink: Color, finish := METAL, sides := 7) -> void:
	var rows := []
	var shades := []
	var axis := FRONT
	for i in path.size():
		var forward := path[maxi(0, i-1)].direction_to(path[mini(path.size()-1, i+1)])
		if absf(forward.dot(axis)) > .98:
			axis = Vector3.UP if absf(forward.y) < .9 else Vector3.RIGHT
		axis = axis.slide(forward).normalized()
		var across := forward.cross(axis)
		var ring := PackedVector3Array()
		for j in sides:
			var a := TAU * j / sides
			ring.append(path[i] + (axis * cos(a) + across * sin(a)) * radius)
		rows.append(ring)
		shades.append(ink)
	loft(rows, shades, finish)


func loop(at: Vector3, span: Vector2, radius: float, ink := GOLD, angle := 0.0) -> void:
	var path := PackedVector3Array()
	for j in 25:
		var a := TAU * j / 24
		path.append(at + Vector3(span.x * cos(a), span.y * sin(a), 0).rotated(FRONT, angle))
	tube(path, radius, ink)


func bead(at: Vector3, radius: float, ink: Color, finish := STONE, sides := 12) -> void:
	var rows := []
	var shades := []
	for i in 9:
		var a := lerpf(-1.56, 1.56, i / 8.0)
		var ring := PackedVector3Array()
		for j in sides:
			var b := j * TAU / sides
			ring.append(at + radius * Vector3(cos(a)*cos(b), cos(a)*sin(b), sin(a)))
		rows.append(ring)
		shades.append(ink.darkened(.42 * (1.0 - i / 8.0)))
	loft(rows, shades, finish)


# Bevel a closed XY profile, ending in a raised central facet.
func relief(at: Vector3, outline: PackedVector2Array, depth: float, ink: Color, finish := METAL) -> void:
	var rows := []
	var shades := [ink.darkened(.45), ink.darkened(.3), ink, ink.lightened(.16), ink]
	for section: Vector2 in [Vector2(.01, -.5), Vector2(.91, -.48), Vector2(1, .13),
			Vector2(.82, .48), Vector2(.001, .65)]:
		var ring := PackedVector3Array()
		for point in outline:
			ring.append(at + Vector3(point.x * section.x, point.y * section.x, depth * section.y))
		rows.append(ring)
	loft(rows, shades, finish)


func jewel(at: Vector3, radius: float, ink: Color, rim := GOLD, sides := 8) -> void:
	var outline := PackedVector2Array()
	for i in sides:
		outline.append(Vector2.UP.rotated(i * TAU / sides) * radius)
	relief(at, outline, radius * .60, rim)
	loop(at + FRONT * radius * .35, Vector2.ONE * radius * .69, radius * .09, BRONZE)
	bead(at + FRONT * radius * .31, radius * .6, ink, STONE, sides)
	bead(at + Vector3(-.19, .25, .82) * radius, radius * .095, Color("#fff7ce"))

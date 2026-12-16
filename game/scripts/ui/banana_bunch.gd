extends RefCounted

# The local origin is the stem held between the fingers.
static var _mesh: ArrayMesh


static func create() -> MeshInstance3D:
	if not _mesh:
		_mesh = _build()
	var bunch := MeshInstance3D.new()
	bunch.mesh = _mesh
	bunch.name = "Fruit"
	bunch.hide()
	return bunch


static func _build() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var spread := float(i % 3 - 1)
		var depth := 0.0 if i < 3 else 1.0
		var start := Vector3(.011 * spread, -.043, depth * .019)
		var bend := Vector3(.12 * spread, -.21, depth * .114 - .013)
		var end := Vector3(.084 * spread, -.223 + .04 * absf(spread), .109 + depth * .077)
		var rings := []
		for j in 13:
			var t := j / 12.0
			var a := start.lerp(bend, t)
			var b := bend.lerp(end, t)
			var radius := .008 + .023 * pow(maxf(0, sin(PI * t)), .48)
			var tone := Color("#da8f13").lerp(Color("#ffdc42"), sin(PI * t))
			if j >= 11:
				tone = Color("#663c1f") if j == 12 else Color("#e6ab31")
			elif j == 0:
				tone = Color("#aac032")
			rings.append([a.lerp(b, t), (b-a).normalized(), radius, tone])
		_tube(surface, rings)
	_tube(surface, [[Vector3(0,.028,0), Vector3.DOWN, .014, Color("#4b6726")],
		[Vector3.ZERO, Vector3.DOWN, .018, Color("#8baf28")],
		[Vector3(0,-.056,.01), Vector3.DOWN, .034, Color("#bdc134")]])
	surface.index()
	var finish := StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo = true
	finish.roughness = .55
	finish.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.set_material(finish)
	return surface.commit()


static func _tube(surface: SurfaceTool, rings: Array) -> void:
	const SIDES := 8
	var previous: Array = []
	for ring in rings:
		var normal: Vector3 = ring[1]
		var u := normal.cross(Vector3.RIGHT).normalized()
		var v := normal.cross(u)
		var current := []
		for j in SIDES:
			var angle := j * TAU / SIDES
			var axis := u * cos(angle) + v * sin(angle)
			current.append([ring[0] + axis * ring[2], axis, ring[3]])
		if previous:
			for j in SIDES:
				var k := (j+1) % SIDES
				for point in [previous[j], current[j], current[k], previous[j], current[k], previous[k]]:
					surface.set_color(point[2])
					surface.set_normal(point[1])
					surface.add_vertex(point[0])
		previous = current

extends RefCounted


static func attach(actor: Node3D, item: StringName) -> void:
	var accessory := Node3D.new()
	accessory.name = "OrchardAccessory"
	accessory.set_meta(&"item", item)
	actor.add_child(accessory)
	match item:
		&"dart_knot":
			_oval(accessory, Vector3(-.44, 2.02, .23), Vector3(.15, .50, .14), -.65, Color("#bde86d"))
			_oval(accessory, Vector3(-.54, 1.92, .28), Vector3(.16, .44, .10), 1.08, Color("#60b549"))
			_oval(accessory, Vector3(-.36, 1.84, .30), Vector3(.24, .20, .17), .0, Color("#f9d786"))
		&"net_belt":
			var band := TorusMesh.new()
			band.inner_radius = .252
			band.outer_radius = .367
			var strap := _mesh(accessory, band, Vector3(0, .71, .0), Color("#82ead4"))
			strap.scale.y = 1.36
			for index in 10:
				var heading := index * TAU / 10
				var brooch := BoxMesh.new()
				brooch.size = Vector3(.104, .117, .064)
				var at := Vector3(sin(heading) * .357, .712, cos(heading) * .357)
				var stitch := _mesh(accessory, brooch, at, Color("#ffe29a"))
				stitch.rotation = Vector3(.0, heading, .57)
		&"drum_ribbon":
			_oval(accessory, Vector3(-.49, 1.84, .23), Vector3(.38, .22, .15), .47, Color("#f5aab5"))
			_oval(accessory, Vector3(-.19, 1.84, .24), Vector3(.35, .22, .16), -.53, Color("#ffda83"))
			_oval(accessory, Vector3(-.36, 1.69, .31), Vector3(.16, .33, .12), -.28, Color("#80ead1"))
			_oval(accessory, Vector3(-.34, 1.82, .33), Vector3(.16, .19, .12), .0, Color("#fff1bf"))


static func _oval(parent: Node3D, at: Vector3, size: Vector3, angle: float, ink: Color) -> void:
	var shape := SphereMesh.new()
	shape.radius = .5
	shape.height = 1.0
	shape.radial_segments = 12
	shape.rings = 6
	var piece := _mesh(parent, shape, at, ink)
	piece.scale = size
	piece.rotation.z = angle


static func _mesh(parent: Node3D, shape: Mesh, at: Vector3, ink: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = ink
	material.roughness = .82
	material.emission_enabled = true
	material.emission = ink
	material.emission_energy_multiplier = .22
	var piece := MeshInstance3D.new()
	piece.mesh = shape
	piece.material_override = material
	piece.position = at
	parent.add_child(piece)
	return piece

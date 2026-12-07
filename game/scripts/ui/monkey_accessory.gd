extends RefCounted

const SHOP_GEAR := {
	&"dart_feather": ["plume", "#60e295", "#ffd273"], &"dart_scarf": ["scarf", "#f07a58", "#ffe4ac"],
	&"coco_necklace": ["beads", "#ec9a48", "#ffe9a1"], &"coco_badge": ["badge", "#fff1bd", "#af7145"],
	&"net_ribbon": ["scarf", "#76cfe7", "#d9fff6"], &"net_bead": ["beads", "#4d8ae5", "#c5eaff"],
	&"bow_pin": ["badge", "#9bedef", "#dfedfa"], &"bow_collar": ["scarf", "#5377d2", "#dbecff"],
	&"drum_ring": ["beads", "#e7a954", "#ffed92"], &"drum_sash": ["scarf", "#df505e", "#ffe0a2"],
	&"king_plume": ["plume", "#ffcf57", "#fff2ac"], &"king_clasp": ["badge", "#cc9df1", "#ffe9a1"],
}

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
		_:
			if SHOP_GEAR.has(item):
				_shop_piece(accessory, SHOP_GEAR[item])


static func _shop_piece(parent: Node3D, design: Array) -> void:
	var main := Color(design[1])
	var trim := Color(design[2])
	match String(design[0]):
		"plume":
			_oval(parent, Vector3(-.52, 2.15, .16), Vector3(.24, .67, .13), -.56, main)
			_oval(parent, Vector3(-.65, 2.07, .19), Vector3(.17, .50, .12), -.94, trim)
			_oval(parent, Vector3(-.39, 1.88, .27), Vector3(.25, .20, .14), 0, trim)
		"scarf":
			_oval(parent, Vector3(0, 1.14, .29), Vector3(.66, .18, .27), -.12, main)
			_oval(parent, Vector3(-.11, .96, .37), Vector3(.22, .42, .11), -.28, main)
			_oval(parent, Vector3(-.04, 1.14, .41), Vector3(.15, .14, .11), .0, trim)
		"beads":
			for i in range(-2, 3):
				var x := i * .12
				_oval(parent, Vector3(x, 1.02 + absf(x) * .34, .41 - absf(x) * .43),
					Vector3.ONE * (.18 if i == 0 else .13), 0, trim if i == 0 else main)
		"badge":
			var plate := BoxMesh.new()
			plate.size = Vector3(.28, .26, .07)
			var brooch := _mesh(parent, plate, Vector3(-.22, 1.03, .37), main)
			brooch.rotation.z = PI / 4.0
			_oval(parent, Vector3(-.22, 1.03, .42), Vector3(.16, .16, .10), 0, trim)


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

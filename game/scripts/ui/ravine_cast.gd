extends RefCounted

static var materials: Dictionary = {}


static func figure(kind: String) -> Node3D:
	if kind in ["crossbow", "drum", "king"]:
		return _monkey(kind)
	if kind == "bear":
		return _bear()
	return _wildlife(kind)


static func _monkey(kind: String) -> Node3D:
	var actor := Node3D.new()
	var cloth: Color = {"crossbow": Color("#56817b"), "drum": Color("#8757b9"), "king": Color("#d74534")}[kind]
	var fur := Color("#9e603c")
	var cream := Color("#facc8a")
	var gold := Color("#edba52")
	_oval(actor, Vector3(0, .57, 0), Vector3(.89, 1.05, .67), cloth)
	_oval(actor, Vector3(0, 1.25, .08), Vector3(1.04, .93, .81), fur)
	_oval(actor, Vector3(0, 1.17, .45), Vector3(.64, .59, .33), cream)
	for side in [-1, 1]:
		_oval(actor, Vector3(side * .50, 1.28, .04), Vector3(.35, .37, .30), cream)
		_oval(actor, Vector3(side * .15, 1.31, .60), Vector3(.095, .12, .078), Color("#302338"))
		_oval(actor, Vector3(side * .34, .16, .17), Vector3(.33, .30, .48), fur)
		_oval(actor, Vector3(side * .46, .66, .44), Vector3(.26, .32, .31), cream)
	_oval(actor, Vector3(0, 1.57, .10), Vector3(.96, .20, .78), gold if kind == "king" else cloth.darkened(.2))
	match kind:
		"crossbow":
			_box(actor, Vector3(.02, .71, .62), Vector3(.17, .15, .93), Color("#64391f"))
			_box(actor, Vector3(.02, .68, .95), Vector3(1.1, .14, .19), gold)
			for side in [-1, 1]:
				var limb := _box(actor, Vector3(side * .45, .69, .88), Vector3(.27, .13, .15), gold)
				limb.rotation.y = -side * .6
		"drum":
			_oval(actor, Vector3(0, .55, .59), Vector3(.97, .83, .66), Color("#432872"))
			_oval(actor, Vector3(0, .87, .61), Vector3(.91, .18, .65), Color("#fee1a2"))
			for side in [-1, 1]:
				_box(actor, Vector3(side * .31, .54, .90), Vector3(.11, .54, .11), gold)
		"king":
			_box(actor, Vector3(.47, .70, .60), Vector3(1.45, .13, .14), Color("#9a422e"))
			for side in [-1, 1]:
				_oval(actor, Vector3(.47 + side * .69, .70, .60), Vector3(.33, .25, .26), gold)
			_oval(actor, Vector3(0, 1.74, .21), Vector3(.23, .32, .24), Color("#ff724a"))
	return actor


static func _wildlife(kind: String) -> Node3D:
	var actor := Node3D.new()
	var fox := kind == "fox"
	var fur := Color("#d76537") if fox else Color("#77747c")
	var pale := Color("#f5dbb5") if fox else Color("#c4b8a3")
	_oval(actor, Vector3(0, .33, 0), Vector3(.65, .62, 1.21), fur)
	_oval(actor, Vector3(0, .50, .49), Vector3(.65, .60, .66), fur)
	_oval(actor, Vector3(0, .42, .78), Vector3(.37, .27, .49), pale)
	_oval(actor, Vector3(0, .46, 1.01), Vector3(.14, .10, .14), Color("#2e253a"))
	for side in [-1, 1]:
		_oval(actor, Vector3(side * .25, .77, .49), Vector3(.24, .36 if fox else .22, .22), fur)
		_oval(actor, Vector3(side * .14, .57, .76), Vector3(.21 if not fox else .12, .13, .12), Color("#302633"))
	for i in 4:
		var foot := _oval(actor, Vector3((i % 2 - .5) * .50, .16, (i / 2 - .5) * .50),
			Vector3(.20, .30, .25), fur.darkened(.30))
		foot.name = "Foot%d" % i
	var tail := Node3D.new()
	tail.name = "Tail"
	tail.position = Vector3(0, .35, -.40)
	actor.add_child(tail)
	_oval(tail, Vector3(0, .12, -.35), Vector3(.34, .38, .84), fur)
	if fox:
		_oval(tail, Vector3(0, .15, -.69), Vector3(.26, .29, .29), pale)
	else:
		for offset in [-.20, -.43, -.62]:
			_oval(tail, Vector3(0, .12, offset), Vector3(.35, .40, .12), Color("#484151"))
		_box(actor, Vector3(0, .69, -.19), Vector3(.63, .58, .53), Color("#8d5032"))
		_box(actor, Vector3(0, .94, -.19), Vector3(.70, .11, .60), Color("#dfae69"))
	return actor


static func _bear() -> Node3D:
	var actor := Node3D.new()
	var fur := Color("#39303c")
	var plate := Color("#687180")
	var trim := Color("#ac8256")
	_oval(actor, Vector3(0, .60, -.12), Vector3(1.42, 1.25, 1.66), fur)
	_oval(actor, Vector3(0, 1.04, .45), Vector3(1.03, .83, .85), fur.lightened(.13))
	_oval(actor, Vector3(0, .88, .86), Vector3(.60, .46, .43), Color("#946d5a"))
	_oval(actor, Vector3(0, .97, 1.05), Vector3(.28, .19, .16), Color("#251d2a"))
	_oval(actor, Vector3(0, 1.11, -.24), Vector3(1.31, .48, 1.36), plate)
	_oval(actor, Vector3(0, 1.23, -.26), Vector3(.76, .24, .99), plate.lightened(.20))
	_box(actor, Vector3(0, 1.36, .54), Vector3(.73, .18, .67), trim)
	for side in [-1, 1]:
		_oval(actor, Vector3(side * .44, 1.41, .45), Vector3(.34, .35, .29), fur)
		_oval(actor, Vector3(side * .21, 1.13, .83), Vector3(.16, .12, .085), Color("#ffbb52"))
		_oval(actor, Vector3(side * .62, .86, .11), Vector3(.47, .54, .69), plate)
		for row in 2:
			var foot := _oval(actor, Vector3(side * .46, .24, .48 - row * .93),
				Vector3(.47, .48, .61), fur)
			foot.name = "Foot%d" % (row * 2 + int(side > 0))
	var cargo := Node3D.new()
	cargo.name = "Cargo"
	actor.add_child(cargo)
	_oval(cargo, Vector3(0, 1.31, -.65), Vector3(1.0, .68, .96), Color("#9d6239"))
	_box(cargo, Vector3(0, 1.53, -.65), Vector3(.87, .20, .77), Color("#d5a557"))
	cargo.hide()
	return actor


static func _oval(root: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 16
	mesh.rings = 8
	return _part(root, mesh, at, size, color)


static func _box(root: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	return _part(root, BoxMesh.new(), at, size, color)


static func _part(root: Node3D, mesh: Mesh, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	if not materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = .82
		materials[color] = material
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	part.scale = size
	part.material_override = materials[color]
	root.add_child(part)
	return part

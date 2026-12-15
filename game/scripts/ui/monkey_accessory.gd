extends RefCounted

const SHOP_GEAR := {
	&"dart_feather": ["plume", "#60e295", "#ffd273"], &"dart_scarf": ["scarf", "#f07a58", "#ffe4ac"],
	&"coco_necklace": ["beads", "#ec9a48", "#ffe9a1"], &"coco_badge": ["badge", "#fff1bd", "#af7145"],
	&"net_ribbon": ["scarf", "#76cfe7", "#d9fff6"], &"net_bead": ["beads", "#4d8ae5", "#c5eaff"],
	&"bow_pin": ["badge", "#9bedef", "#dfedfa"], &"bow_collar": ["scarf", "#5377d2", "#dbecff"],
	&"drum_ring": ["beads", "#e7a954", "#ffed92"], &"drum_sash": ["scarf", "#df505e", "#ffe0a2"],
	&"king_plume": ["plume", "#ffcf57", "#fff2ac"], &"king_clasp": ["badge", "#cc9df1", "#ffe9a1"],
}

# Each pair locates the attachment on the two separately sculpted meshes.
const MOUNTS := {
	&"dart_knot": [Vector3(-.16,2.00,.135), Vector3(-.15,1.99,.155)],
	&"dart_feather": [Vector3(-.16,2.00,.135), Vector3(-.15,1.99,.155)],
	&"dart_scarf": [Vector3(0,1.48,-.08), Vector3(.02,1.44,-.045)],
	&"coco_necklace": [Vector3(.01,1.22,.333), Vector3(0,1.22,.325)],
	&"coco_badge": [Vector3(.16,1.29,.286), Vector3(.16,1.29,.275)],
	&"net_belt": [Vector3(0,.94,-.04), Vector3(.03,.94,-.105)],
	&"net_ribbon": [Vector3(0,1.67,.012), Vector3(0,1.73,-.08)],
	&"net_bead": [Vector3(0,1.48,.209), Vector3(.03,1.48,.113)],
	&"bow_pin": [Vector3(.14,1.38,.253), Vector3(.14,1.38,.21)],
	&"bow_collar": [Vector3(0,1.53,.055), Vector3(0,1.54,-.005)],
	&"drum_ribbon": [Vector3(.253,1.55,.555), Vector3(.24,1.56,.255)],
	&"drum_ring": [Vector3(0,1.45,.582), Vector3(0,1.56,.305)],
	&"drum_sash": [Vector3(0,1.6,.35), Vector3(0,1.67,-.04)],
	&"king_plume": [Vector3(-.11,2.135,.14), Vector3(-.09,2.16,.11)],
	&"king_clasp": [Vector3(.12,1.56,.17), Vector3(.12,1.56,.185)],
}


static func attach(actor: Node3D, item: StringName, upgraded := false) -> void:
	var accessory := Node3D.new()
	accessory.name = "OrchardAccessory"
	accessory.set_meta(&"item", item)
	actor.add_child(accessory)
	match item:
		&"dart_knot":
			_plume(accessory, Color("#55992d"), Color("#cdea5d"))
		&"net_belt":
			_band(accessory, Color("#279a98"), Color("#eda948"))
		&"drum_ribbon":
			for side in [-1.0,1.0]:
				_oval(accessory, Vector3(side*.079,.027,0), Vector3(.169,.095,.062), side*.38, Color("#ba2545"))
				_oval(accessory, Vector3(side*.045,-.086,0), Vector3(.058,.19,.036), side*.36, Color("#e54346"))
			_oval(accessory, Vector3(0,0,.03), Vector3(.09,.09,.08), 0, Color("#f4c858"))
		_:
			_shop_piece(accessory, SHOP_GEAR[item])
	fit(accessory, upgraded)


static func fit(accessory: Node3D, upgraded: bool) -> void:
	var item: StringName = accessory.get_meta(&"item")
	accessory.position = MOUNTS[item][int(upgraded)]
	match item:
		&"drum_ring", &"drum_ribbon", &"drum_sash":
			accessory.rotation.y = -.5 if upgraded else 0.0
			if item == &"drum_sash":
				accessory.scale = Vector3(1.28,1.0,1.37)
		&"net_belt": accessory.scale = Vector3(1.19,1,1.15 if not upgraded else .97)
		&"bow_collar": accessory.scale = Vector3(1.17,1,1.18)
		&"net_bead": accessory.scale = Vector3.ONE * .8
		&"net_ribbon", &"dart_scarf": accessory.scale = Vector3(.92,1,.96)


static func _band(parent: Node3D, main: Color, trim: Color) -> void:
	for i in [-1,0,1]:
		var band := TorusMesh.new()
		band.inner_radius = .185
		band.outer_radius = .286 if i == 0 else .277
		band.rings = 28
		band.ring_segments = 8
		var strap := _mesh(parent, band, Vector3(0,i*.044,0), main if i == 0 else trim)
		strap.scale = Vector3(1,1.2 if i == 0 else .4,.84)
	_oval(parent, Vector3(0,0,.24), Vector3(.104,.11,.058), 0, trim)


static func _plume(parent: Node3D, main: Color, trim: Color) -> void:
	for i in 3:
		var angle := .22 + i * .55
		var height := .29 - i * .04
		var tip := Vector3(-sin(angle), cos(angle), .12)
		_oval(parent, tip * height * .46, Vector3(.077,height,.035), angle, main)
		_oval(parent, tip * height * .39 + Vector3(0,0,.018), Vector3(.014,height*.71,.008), angle, trim)
	_oval(parent, Vector3.ZERO, Vector3(.118,.112,.10), 0, Color("#ba7521"))
	_oval(parent, Vector3(0,0,.047), Vector3(.069,.069,.032), 0, trim)


static func _shop_piece(parent: Node3D, design: Array) -> void:
	var main := Color(design[1])
	var trim := Color(design[2])
	match String(design[0]):
		"plume":
			_plume(parent, main, trim)
		"scarf":
			_band(parent, main, trim)
			_oval(parent, Vector3(-.09,-.135,.237), Vector3(.103,.32,.06), -.58, main)
			_oval(parent, Vector3(-.023,-.101,.252), Vector3(.088,.22,.045), -.13, main)
		"beads":
			for i in range(-4,5):
				var x := i * .068
				var at := Vector3(x, x * x * 1.65, .025 - x * x * 1.38)
				_oval(parent, at, Vector3.ONE * (.117 if i == 0 else .078), 0, trim if i % 2 == 0 else main)
		"badge":
			for i in 2:
				var plate := BoxMesh.new()
				plate.size = Vector3(.166,.166,.054) * (1.0 if i == 0 else .72)
				var pin := _mesh(parent, plate, Vector3(0,0,i*.027), trim if i == 0 else main)
				pin.rotation.z = PI / 4.0
			_oval(parent, Vector3(0,0,.05), Vector3(.085,.085,.061), 0, trim)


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
	material.roughness = .47
	material.emission_enabled = true
	material.emission = ink
	material.emission_energy_multiplier = .06
	var piece := MeshInstance3D.new()
	piece.mesh = shape
	piece.material_override = material
	piece.position = at
	parent.add_child(piece)
	return piece

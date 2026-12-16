extends RefCounted

const Finery := preload("res://scripts/ui/monkey_finery.gd")
const Weave := preload("res://scripts/ui/monkey_weave.gd")
const CLOTH := [&"dart_scarf", &"net_belt", &"net_ribbon", &"bow_collar", &"drum_ribbon", &"drum_sash"]

# Centers measured in the base and upgraded figures' local coordinates.
const MOUNTS := {
	&"dart_knot": [Vector3(-.16,2.00,.135), Vector3(-.15,1.99,.155)],
	&"dart_feather": [Vector3(-.16,2.00,.135), Vector3(-.15,1.99,.155)],
	&"dart_scarf": [Vector3(0,1.52,-.085), Vector3(.015,1.49,-.04)],
	&"coco_necklace": [Vector3(.01,1.22,.342), Vector3(0,1.22,.34)],
	&"coco_badge": [Vector3(.16,1.29,.301), Vector3(.16,1.29,.281)],
	&"net_belt": [Vector3(0,1.237,-.05), Vector3(.03,1.326,-.128)],
	&"net_ribbon": [Vector3(0,1.793,.016), Vector3(0,1.827,-.059)],
	&"net_bead": [Vector3(0,1.535,.229), Vector3(.03,1.56,.137)],
	&"bow_pin": [Vector3(.14,1.38,.264), Vector3(.14,1.38,.212)],
	&"bow_collar": [Vector3(0,1.612,.026), Vector3(0,1.625,-.014)],
	&"drum_ribbon": [Vector3(.216,1.545,.568), Vector3(.128,1.575,.254)],
	&"drum_ring": [Vector3(0,1.46,.605), Vector3(-.087,1.58,.17)],
	&"drum_sash": [Vector3(0,1.659,.336), Vector3(.023,1.669,-.085)],
	&"king_plume": [Vector3(-.147,2.225,.142), Vector3(-.145,2.259,.134)],
	&"king_clasp": [Vector3(.12,1.56,.188), Vector3(.12,1.56,.19)],
}

static var _meshes := {}


static func mesh_for(item: StringName) -> Mesh:
	if not _meshes.has(item):
		_meshes[item] = Weave.new().sculpt(item) if item in CLOTH else Finery.new().sculpt(item)
	return _meshes[item]


static func attach(actor: Node3D, item: StringName, upgraded := false) -> void:
	var accessory := MeshInstance3D.new()
	accessory.mesh = mesh_for(item)
	accessory.name = "OrchardAccessory"
	accessory.set_meta(&"item", item)
	actor.add_child(accessory)
	fit(accessory, upgraded)


static func fit(accessory: Node3D, upgraded: bool) -> void:
	var item: StringName = accessory.get_meta(&"item")
	accessory.position = MOUNTS[item][int(upgraded)]
	match item:
		&"drum_ring", &"drum_ribbon", &"drum_sash":
			accessory.rotation.y = -.5 if upgraded else 0.0
			if item == &"drum_ring":
				accessory.scale = Vector3(1, .86, .45 if upgraded else .78)
			if item == &"drum_sash":
				accessory.scale = Vector3(1.19,1,1.09 if upgraded else 1.23)
		&"net_belt": accessory.scale = Vector3(.97,1,1.04 if not upgraded else 1.10)
		&"bow_collar": accessory.scale = Vector3(1.15,1,1.13)
		&"net_bead": accessory.scale = Vector3(.84,1,.72)
		&"net_ribbon": accessory.scale = Vector3(.88,1,.97)
		&"dart_scarf": accessory.scale = Vector3(.81,1,.87)
		&"coco_badge", &"bow_pin", &"king_clasp": accessory.rotation.y = .36
		&"king_plume":
			accessory.rotation.y = -.62
			accessory.scale = Vector3.ONE * .79
		&"dart_feather", &"dart_knot":
			accessory.rotation.y = -.46
			accessory.scale = Vector3.ONE * .91

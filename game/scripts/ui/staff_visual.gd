extends RefCounted

const Staff := preload("res://scripts/battle/spinning_staff.gd")

# Pivot the character's textured accessory around its centre in the hand.
static func create(shot) -> Node3D:
	var pivot := Node3D.new()
	var prop := MeshInstance3D.new()
	prop.mesh = shot.staff_mesh
	prop.material_override = shot.staff_finish
	prop.layers = 2
	var axis := Vector3(-.4271, 1, -.2538) if shot.enhanced else Vector3(-.1526, 1, -.0368)
	prop.basis = Basis(Quaternion(axis.normalized(), Vector3.BACK))
	prop.position = -(prop.basis * prop.get_aabb().get_center())
	pivot.add_child(prop)
	# Complete the part hidden by the cape and reinforce the ends of the rotating staff.
	var half := 1.20 if shot.enhanced else 1.15
	var lacquer := Color("#a62518") if shot.enhanced else Color("#6e3621")
	var trim := Color("#ffbf46") if shot.enhanced else Color("#cf8a3c")
	_sleeve(pivot, 0, half * 2, .042, lacquer)
	for side: float in [-1.0, 1.0]:
		_sleeve(pivot, side * (half - .108), .22, .062, trim)
		_sleeve(pivot, side * (half - .265), .034, .057, trim)
		if shot.enhanced:
			_sleeve(pivot, side * (half - .048), .046, .069, Color("#fff2b0"))
			_sleeve(pivot, side * .36, .056, .056, trim)
	return pivot


static func _sleeve(pivot: Node3D, z: float, length: float, radius: float, tint: Color) -> void:
	var sleeve := MeshInstance3D.new()
	var metal := StandardMaterial3D.new()
	metal.albedo_color = tint
	metal.metallic = .54
	metal.roughness = .32
	metal.emission_enabled = true
	metal.emission = tint
	metal.emission_energy_multiplier = .48
	var mesh := CylinderMesh.new()
	mesh.height = length
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.radial_segments = 12
	mesh.rings = 1
	mesh.material = metal
	sleeve.mesh = mesh
	sleeve.position.z = z
	sleeve.rotation.x = PI * .5
	sleeve.layers = 2
	pivot.add_child(sleeve)


static func move(shot, from: Vector3, to: Vector3, t: float, age: float) -> void:
	var model: Node3D = shot.model
	var spinning: float = maxf(age - shot.duration, 0)
	var fade := 1.0 - smoothstep(Staff.SPIN - .17, Staff.SPIN, spinning)
	var span: float = shot.radius / 28.0 if not shot.showcase else 1.04
	var stretch: float = lerpf(shot.actor_scale, span, smoothstep(.25, 1.0, t))
	var growth := maxf(.01, smoothstep(-shot.windup, -.025, age) * fade)
	var yaw: float = shot.hand_basis.get_euler().y + PI * .5 - TAU * (t * .75 + spinning * 2.25)
	var height := .56 if shot.showcase else .87
	model.position = from.lerp(to, t) + Vector3.UP * (4.0 * height * t * (1.0 - t))
	model.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -.21 * sin(t * PI))
	model.scale = Vector3.ONE * maxf(.01, growth * stretch)

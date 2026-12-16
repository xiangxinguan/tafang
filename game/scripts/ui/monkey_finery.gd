extends "res://scripts/ui/ornament_mesh.gd"


func sculpt(item: StringName) -> ArrayMesh:
	match item:
		&"dart_knot":
			for i in 4:
				_frond(.06 + i * .49, .27 - i * .024, .046, Color("#42822b"), false)
			loop(Vector3(-.035, .028, .014), Vector2(.069, .035), .012, RUBY, -.75)
			jewel(Vector3(0, 0, .025), .072, JADE)
		&"dart_feather":
			_frond(.98, .28, .053, Color("#148a83"), true)
			_frond(.36, .37, .06, Color("#167150"), true)
			_eye(Vector3(-.034, .237, .041), .38, Color("#07569c"))
			jewel(Vector3(0, 0, .025), .064, RUBY)
		&"king_plume":
			_frond(1.24, .26, .046, GOLD, true)
			_frond(.81, .39, .058, Color("#d84917"), true)
			_frond(.41, .50, .060, Color("#ffc13a"), true)
			_eye(Vector3(-.085, .326, .036), .51, RUBY)
			_wings(Vector3(0, 0, .019), GOLD)
			jewel(Vector3(0, 0, .042), .084, RUBY, LIGHT, 10)
		&"coco_necklace", &"net_bead", &"drum_ring": _necklace(item)
		&"bow_pin": _shield()
		&"coco_badge": _ivory()
		&"king_clasp":
			_wings(Vector3.ZERO, GOLD)
			for i in 8:
				var tip := Vector3.UP.rotated(FRONT, i * PI / 4)
				bead(tip * .096, .017, LIGHT, METAL, 8)
			jewel(Vector3.ZERO, .092, Color("#8c30be"))
			_drop(Vector3(0, -.09, .01), Color("#b06ee8"))
	return bake()


func _frond(angle: float, length: float, width: float, ink: Color, feather: bool) -> void:
	var rows := []
	var shades := []
	var spine := PackedVector3Array()
	for i in 21:
		var t := i / 20.0
		var radius := width * (.014 + pow(maxf(0, sin(t * PI)), .71))
		var curl := length * (.19 * sin(t * PI) - .20 * t * t)
		var at := Vector3(curl, length * t, .042 * sin(t * PI) - .04 * t * t).rotated(FRONT, angle)
		var axis := Vector3.RIGHT.rotated(FRONT, angle + .84 * t - .24)
		var ring := PackedVector3Array()
		for j in 10:
			var a := TAU * j / 10
			var notch := .53 if feather and (i + 2 * int(cos(a) > 0)) % 5 == 1 else 1.0
			ring.append(at + radius * (axis * cos(a) * notch - FRONT * sin(a) * .36))
		rows.append(ring)
		shades.append(ink.darkened(.5).lerp(ink.lightened(.23), t))
		spine.append(at + FRONT * radius * .36)
		if i in [4, 9, 14] or (feather and i in [6, 11, 16]):
			for sign_x: int in [-1, 1]:
				var tip := ring[5 if sign_x < 0 else 0].lerp(spine[i], .22)
				var ridge := spine[i-2].lerp(tip, .48) + FRONT * .006
				tube([spine[i-2], ridge, tip], .0027, GOLD if feather else LIGHT)
	loft(rows, shades, SATIN)
	tube(spine, .005, GOLD)


func _eye(at: Vector3, angle: float, gem: Color) -> void:
	loop(at, Vector2(.036, .059), .009, LIGHT, angle)
	jewel(at, .035, gem)


func _wings(at: Vector3, shade: Color) -> void:
	for side in [-1, 1]:
		var path := PackedVector3Array()
		for i in 17:
			var a := i * .32
			var r := .05 - i * .0022
			path.append(at + Vector3(side * (.088 + r * sin(a)), .024 - r * cos(a), 0))
		tube(path, .012, shade)
		bead(path[-1], .016, LIGHT, METAL)
		loop(at + Vector3(side * .067, -.027, 0), Vector2(.048, .017), .006, shade, side * .45)


func _drop(at: Vector3, ink: Color) -> void:
	loop(at, Vector2(.014, .025), .006, GOLD)
	var pendant := at - Vector3.UP * .056
	var shape := PackedVector2Array([Vector2(0,.04), Vector2(-.027,-.012),
		Vector2(-.015,-.031), Vector2(.015,-.031), Vector2(.027,-.012)])
	relief(pendant, shape, .037, ink, STONE)


func _shield() -> void:
	var shape := PackedVector2Array([Vector2(0,.116), Vector2(-.101,.078),
		Vector2(-.083,-.036), Vector2(0,-.128), Vector2(.083,-.036), Vector2(.101,.078)])
	relief(Vector3.ZERO, shape, .054, SILVER)
	for i in shape.size():
		shape[i] *= .77
	relief(FRONT * .021, shape, .036, Color("#204267"), STONE)
	for side in [-1, 1]:
		tube([Vector3(0,-.077,.055), Vector3(side*.047,-.016,.055), Vector3(side*.061,.04,.055)], .009, SILVER)
		bead(Vector3(.078*side,.061,.027), .012, GOLD, METAL)
	jewel(Vector3(0,.023,.049), .049, Color("#2174a0"), SILVER, 4)


func _ivory() -> void:
	for s in [-1, 1]:
		var rows := []
		var shades := []
		for i in 17:
			var t := i / 16.0
			var at := Vector3(s * (.034 + .07 * sin(PI * .85 * t)), -.044 + .138 * t, .014)
			var axis := Vector3(1, -s * 1.34 * cos(PI * .85 * t), 0).normalized()
			var ring := PackedVector3Array()
			for j in 12:
				var a := TAU * j / 12
				ring.append(at + (axis * cos(a) - FRONT * sin(a)) * .032 * (1.02 - t))
			rows.append(ring)
			shades.append(Color("#b99350").lerp(Color("#fff2ce"), sqrt(t)))
		loft(rows, shades, STONE)
	jewel(Vector3(0, -.008, .027), .069, Color("#8a3515"), GOLD, 10)
	_drop(Vector3(0,-.07,.024), Color("#d47b20"))


func _necklace(item: StringName) -> void:
	var blue := item == &"net_bead"
	var copper := item == &"drum_ring"
	var stone := Color("#1466aa") if blue else Color("#da6311")
	var rim := SILVER if blue else GOLD
	var cord := PackedVector3Array()
	for i in range(-9, 10):
		var t := i / 9.0
		var at := Vector3(.286 * t, .193 * t * t, -.157 * t * t)
		cord.append(at)
		if copper:
			loop(at, Vector2(.035, .028 if i % 2 == 0 else .013), .009, GOLD, t * .98)
		elif i % 2 == 0:
			bead(at, .025, stone)
			loop(at, Vector2(.026, .026), .004, rim)
		else:
			bead(at, .014, rim, METAL, 8)
	if not copper:
		tube(cord, .009, BRONZE)
	else:
		loop(Vector3(0, -.053, .02), Vector2.ONE * .073, .014, GOLD)
	jewel(Vector3(0, -.038, .026), .054 if copper else .063, RUBY if copper else stone, rim)
	if not copper:
		_drop(Vector3(0, -.105, .024), stone)

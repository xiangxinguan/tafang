extends "res://scripts/ui/ornament_mesh.gd"

const RED := Color("#b52c18")
const BLUE := Color("#126182")
const INDIGO := Color("#243967")


func sculpt(item: StringName) -> ArrayMesh:
	match item:
		&"dart_scarf":
			_wrap(RED, Color("#e49340"), .07, .046)
			var knot := Vector3(-.097,-.034,.221)
			_tail(knot, Vector3(-.105,-.245,.073), .057, RED, LIGHT)
			_tail(knot, Vector3(.068,-.164,.111), .049, RED, LIGHT)
			_knot(knot, RED)
		&"net_ribbon":
			_wrap(BLUE, SILVER, .042, .056)
			var knot := Vector3(0,-.055,.238)
			_tail(knot, Vector3(.034,-.293,.073), .059, BLUE, SILVER)
			jewel(knot, .062, JADE, SILVER, 4)
		&"net_belt":
			_wrap(Color("#13605b"), GOLD, .066, .006)
			for i in range(-5, 6):
				var path := PackedVector3Array()
				for j in 5:
					var a := i * .269 + absf(j - 2.0) * .052
					path.append(Vector3(sin(a)*.303, (j-2)*.022, cos(a)*.246))
				tube(path, .007, Color("#dbc075"), SATIN)
			jewel(Vector3(0, 0, .25), .084, JADE)
		&"bow_collar":
			_wrap(INDIGO, SILVER, .096, .091)
			for i in range(-4, 5):
				var a := i * .32
				bead(Vector3(sin(a)*.297, -.084*cos(a), .24*cos(a)), .016, GOLD, METAL)
			jewel(Vector3(0,-.085,.26), .068, Color("#244db0"), SILVER, 6)
		&"drum_sash":
			_wrap(RUBY, GOLD, .067, .068)
			var knot := Vector3(.12,-.043,.219)
			_tail(knot, Vector3(.17,-.23,.026), .054, RUBY, GOLD)
			_tail(knot, Vector3(.013,-.187,.082), .048, RED, GOLD)
			_knot(knot, RUBY)
		&"drum_ribbon":
			for side in [-1, 1]:
				_bow(side)
				_tail(Vector3.ZERO, Vector3(.092*side,-.204,.049), .041, RUBY, GOLD)
			jewel(Vector3(0,0,.046), .064, RUBY)
	return bake()


# Curved fabric follows the shoulders. Gold piping and the central fold follow the same ellipse.
func _wrap(ink: Color, trim: Color, height: float, drop: float) -> void:
	var rows := []
	var shades := []
	var upper := PackedVector3Array()
	var lower := PackedVector3Array()
	var seam := PackedVector3Array()
	for i in 49:
		var a := TAU * i / 48
		var out := Vector3(sin(a), 0, cos(a))
		var center := Vector3(.258 * sin(a), -drop * cos(a), .201 * cos(a))
		var ring := PackedVector3Array()
		for j in 20:
			var b := TAU * j / 20
			var dy := cos(b)
			var thickness := .035 * sin(b) + .006 * sin(dy * 8 + 3*a) - .009 * dy
			ring.append(center + Vector3.UP * dy * height + out * thickness)
		rows.append(ring)
		shades.append(ink.darkened(.12 + .11 * cos(a * 9)))
		upper.append(ring[2])
		lower.append(ring[8])
		seam.append(ring[5])
	loft(rows, shades, SATIN)
	tube(upper, .008, trim)
	tube(lower, .009, trim)
	tube(seam, .006, ink.lightened(.14), SATIN)


func _tail(start: Vector3, hang: Vector3, width: float, dye: Color, trim: Color) -> void:
	var rows := []
	var shades := []
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	var axis := Vector3(-hang.y, hang.x, 0).normalized()
	for i in 17:
		var t := i / 16.0
		var center := start + hang * t + Vector3(.016*sin(t*TAU), 0, .023*sin(t*PI))
		var ring := PackedVector3Array()
		for j in 16:
			var a := TAU * j / 16
			var x := cos(a)
			var edge := center + axis * x * width * (.6 + .52*t)
			edge.z += .011 * sin(5*x + 3*t) + .012 * sin(a)
			edge.y += pow(t, 5) * (.038 * absf(x) if dye == BLUE else -.022 * x)
			ring.append(edge)
		rows.append(ring)
		shades.append(dye.darkened(.32 * (1.0 - t)))
		left.append(ring[8])
		right.append(ring[0])
		if i in [13, 15]:
			tube(ring.slice(0, 9), .005, trim)
	loft(rows, shades, SATIN)
	tube(left, .004, trim)
	tube(right, .004, trim)
	tube(rows[-1].slice(0, 9), .009, dye, SATIN)


func _knot(at: Vector3, dye: Color) -> void:
	bead(at, .074, dye, SATIN)
	for i in [-1, 1]:
		loop(at + Vector3(i*.012,0,0), Vector2(.029,.072), .007, GOLD, -.42)
	jewel(at + FRONT * .058, .038, JADE)


func _bow(side: int) -> void:
	var rows := []
	var shades := []
	var border := PackedVector3Array()
	for i in 25:
		var a := TAU * i / 24
		var at := Vector3(side * .083 * (1 - cos(a)), .047 * sin(a) + .04 * (1 - cos(a)), -.02*sin(a))
		var ring := PackedVector3Array()
		for j in 10:
			var b := TAU * j / 10
			var normal := Vector3(cos(a), -side*sin(a), 0)
			ring.append(at + FRONT * cos(b)*.031 + normal * sin(b)*.014)
		rows.append(ring)
		border.append(ring[0])
		shades.append(RUBY.lerp(RED, .5 + .5 * sin(a)))
	loft(rows, shades, SATIN)
	tube(border, .006, GOLD)

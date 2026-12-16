extends Node2D

const Ground := preload("res://data/build_ground.gd")
const Atlas := preload("res://assets/landscape/scenery_atlas.png")
const Landmarks := preload("res://assets/landscape/landmark_atlas.png")

const GOLD_BAMBOO := Rect2(20, 12, 473, 452)
const JADE_BAMBOO := Rect2(515, 12, 490, 457)
const BLUE_BAMBOO := Rect2(1031, 12, 490, 456)
const BOULDERS := Rect2(4, 534, 469, 444)
const GATE := Rect2(510, 506, 509, 472)
const THEMES := [
	[1, Rect2(48, 39, 444, 436), Vector2(108, 94), Color("#fff3d7")],
	[4, Rect2(540, 60, 450, 409), Vector2(100, 78), Color("#dcf4e9")],
	[2, Rect2(1030, 65, 469, 405), Vector2(121, 91), Color("#f4e7c9")],
	[5, Rect2(35, 540, 450, 454), Vector2(98, 92), Color("#f1e9cb")],
	[2, Rect2(530, 542, 463, 446), Vector2(114, 82), Color("#ddebe4")],
	[5, Rect2(1036, 535, 451, 453), Vector2(106, 93), Color("#ced4e9")],
]

var level_id: int
var route: PackedVector2Array


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _draw() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 4731 + level_id * 137
	_verge(random)
	_water_plants(random)
	if level_id == 4:
		_bridges()
	var theme: Array = THEMES[level_id - 1]
	for i in Ground.GROVES.size():
		var at := Ground.grove(level_id, i)
		if i == int(theme[0]):
			_theme_prop(at, theme)
		elif i in [0, 3, 4, 7]:
			# The painted corner clusters mark these blocked cells.
			continue
		elif level_id in [2, 5] and i % 2 == 0:
			_theme_prop(at, theme)
		elif level_id in [3, 4] and i == 6:
			_rock(at, random)
		else:
			_grove(at, random)
	var rocks: Array = Ground.ROCKS if level_id == 3 else Ground.RAVINE_ROCKS.get(level_id, [])
	for at: Vector2 in rocks:
		_rock(at, random)
	var gate := route[0]
	var moonlit := level_id == 6
	_shadow(gate + Vector2(0, 8), 35)
	if moonlit:
		_glow(gate + Vector2(0, -4), 42.0)
	_paint_prop(GATE, gate + Vector2(0, 24), Vector2(80, 79), Color("#c7d4ed") if moonlit else Color.WHITE)
	if moonlit:
		_glow(gate + Vector2(20, -13), 13.0)
		_fireflies(random)


func _paint_prop(source: Rect2, at: Vector2, size: Vector2, tint: Color, flip := false, atlas := Atlas) -> void:
	var destination := Rect2(Vector2(-size.x / 2.0, -size.y), size)
	draw_set_transform(at, 0.0, Vector2(-1 if flip else 1, 1))
	draw_texture_rect_region(atlas, destination, source, tint)
	draw_set_transform(Vector2.ZERO)


func _shadow(at: Vector2, radius: float, depth := 0.44) -> void:
	draw_set_transform(at + Vector2(4, 2), -0.1, Vector2(1, depth))
	for i in range(4, 0, -1):
		draw_circle(Vector2.ZERO, radius * (0.68 + i * 0.115), Color("#11282428"), true, -1, true)
	draw_set_transform(Vector2.ZERO)


func _grove(at: Vector2, random: RandomNumberGenerator) -> void:
	var atlas := JADE_BAMBOO
	var tint := Color.WHITE
	match level_id:
		1:
			atlas = GOLD_BAMBOO if random.randf() < 0.62 else JADE_BAMBOO
			tint = Color("#f4f0cc")
		2:
			tint = Color("#d7f6db")
		3:
			atlas = GOLD_BAMBOO if random.randf() < 0.3 else JADE_BAMBOO
			tint = Color("#ffbc74")
		4:
			tint = Color("#d4f5e4")
		5:
			atlas = BLUE_BAMBOO if random.randf() < 0.7 else JADE_BAMBOO
			tint = Color("#ffebfc")
		6:
			atlas = BLUE_BAMBOO
			tint = Color("#dfd2ff")
	var width := random.randf_range(82.0, 108.0)
	var height := width * random.randf_range(0.63, 0.74)
	var base := at + Vector2(random.randf_range(-6.0, 6.0), 24)
	_shadow(base + Vector2(0, -height * .19), width * .37, .38)
	if width < 115.0:
		_paint_prop(atlas, base + Vector2(28, -9), Vector2(44, 39), tint.darkened(0.21), true)
	_paint_prop(atlas, base, Vector2(width, height), tint, random.randf() > 0.5)


func _theme_prop(at: Vector2, theme: Array) -> void:
	var base := at + Vector2(0, 26)
	var size: Vector2 = theme[2]
	_shadow(base + Vector2(2, -size.y * .16), size.x * .37, .40)
	if level_id == 6:
		_glow(base + Vector2(22, -30), 50.0)
	_paint_prop(theme[1], base, size, theme[3], false, Landmarks)
	if level_id == 6:
		_glow(base + Vector2(30, -40), 18.0)


func _verge(random: RandomNumberGenerator) -> void:
	for i in range(1, route.size()):
		var a := route[i - 1]
		var b := route[i]
		var direction := a.direction_to(b)
		for step in range(40, int(a.distance_to(b)) - 34, 33):
			var side := -1.0 if random.randf() < 0.5 else 1.0
			var at := a + direction * step + direction.orthogonal() * side * (Ground.ROAD_RADIUS + random.randf_range(2, 12))
			if Ground.AREA.grow(-17).has_point(at) and not Ground.near_line(at, Array(route), Ground.ROAD_RADIUS + 1.0):
				if level_id == 6 and step % 2 == 0:
					_glow(at, 11)
					draw_circle(at, 2.0, Color("#ffdf87"), true, -1, true)
				elif level_id in [3, 4, 5, 6]:
					var tone := Color("#a5b7c8") if level_id == 6 else Color("#aea88a")
					draw_set_transform(at, random.randf_range(-0.55, 0.55), Vector2(1, 0.61))
					var radius := random.randf_range(1.6, 4.1)
					draw_circle(Vector2(1.3, 1.3), radius + 1, Color("#15271c66"), true, -1, true)
					draw_circle(Vector2.ZERO, radius, tone.darkened(random.randf_range(.12, .33)), true, -1, true)
					draw_arc(Vector2.ZERO, radius - 0.4, 3.6, 5.6, 10, Color(tone, .73), 0.8, true)
					draw_set_transform(Vector2.ZERO)
				else:
					var petal := Color("#f2d988") if level_id == 1 else Color("#beefe1")
					draw_circle(at + Vector2(0, 1), 2.8, Color("#243f2859"), true, -1, true)
					draw_circle(at, random.randf_range(1.0, 2.2), Color(petal, .78), true, -1, true)


func _rock(at: Vector2, random: RandomNumberGenerator) -> void:
	var tint := Color("#a9bde1") if level_id == 6 else Color("#e0dfc8")
	var width := random.randf_range(78.0, 104.0)
	_shadow(at + Vector2(2, 17), width * 0.45, 0.51)
	_paint_prop(BOULDERS, at + Vector2(0, 26), Vector2(width, width * 0.68), tint, random.randf() > 0.5)


func _water_plants(random: RandomNumberGenerator) -> void:
	if Ground.PONDS.has(level_id):
		var pond: Array = Ground.PONDS[level_id]
		for i in 10:
			var angle := i * TAU / 10.0 + random.randf_range(-0.13, 0.13)
			var at: Vector2 = pond[0] + Vector2.from_angle(angle) * pond[1] * random.randf_range(0.67, 0.93)
			if not Ground.near_line(at, Array(route), Ground.ROAD_RADIUS + 4.0):
				_lily(at, random.randf_range(4.0, 8.5), angle, i % 4 == 0)
	elif level_id in [2, 4]:
		var stream: Array = Ground.STREAM if level_id == 2 else Ground.RIVER
		var offset := 24.0 if level_id == 2 else 37.0
		for i in range(1, stream.size()):
			var a: Vector2 = stream[i - 1]
			var b: Vector2 = stream[i]
			var normal := a.direction_to(b).orthogonal()
			for side in [-1, 1]:
				var at: Vector2 = a.lerp(b, random.randf_range(0.17, 0.85)) + normal * offset * side
				if Ground.AREA.grow(-15).has_point(at) and not Ground.near_line(at, Array(route), Ground.ROAD_RADIUS + 9.0):
					_reeds(at, random)


func _lily(at: Vector2, size: float, angle: float, bloom: bool) -> void:
	draw_set_transform(at, angle, Vector2(1, 0.62))
	draw_arc(Vector2.ZERO, size + 2, 0.2, 5.7, 18, Color("#c3edc24d"), 0.8, true)
	draw_circle(Vector2(1, 2), size, Color("#113c458e"), true, -1, true)
	var polygon := PackedVector2Array([Vector2.ZERO])
	for i in 27:
		polygon.append(Vector2.from_angle(0.36 + i * TAU / 29.0) * size)
	draw_colored_polygon(polygon, Color("#688d66") if level_id == 6 else Color("#84a666"))
	draw_arc(Vector2.ZERO, size - 0.7, 3.1, 5.6, 13, Color("#d2de9e9c"), 1.1, true)
	draw_set_transform(Vector2.ZERO)
	if bloom:
		for i in 5:
			draw_circle(at + Vector2.from_angle(i * TAU / 5.0) * 2.1, 2.0, Color("#d9bbd0"), true, -1, true)
		draw_circle(at, 1.1, Color("#f4d78b"), true, -1, true)


func _reeds(at: Vector2, random: RandomNumberGenerator) -> void:
	_shadow(at, 7.0, 0.56)
	for i in range(-3, 4):
		var tip := at + Vector2(i * 3.4, -random.randf_range(5.0, 16.0))
		var bend := tip.lerp(at, 0.47) - Vector2(i * 0.55, 0)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-1.1, 0), bend + Vector2(-1.8, 0),
			tip, bend + Vector2(1.5, 0), at + Vector2(1.4, 0)]),
			Color("#98af61").lerp(Color("#354f3b"), random.randf_range(0.12, 0.73)))


func _bridges() -> void:
	for i in range(1, route.size()):
		var a := route[i - 1]
		var b := route[i]
		var direction := a.direction_to(b)
		for j in range(1, Ground.RIVER.size()):
			var bank_start: Vector2 = Ground.RIVER[j - 1]
			var bank_end: Vector2 = Ground.RIVER[j]
			var at: Variant = Geometry2D.segment_intersects_segment(a, b, bank_start, bank_end)
			if at is Vector2:
				var slope := absf(direction.cross(bank_start.direction_to(bank_end)))
				_bridge(at, direction.angle(), 112.0 / maxf(0.6, slope))


func _bridge(at: Vector2, angle: float, width: float) -> void:
	draw_set_transform(at, angle)
	var radius := Ground.ROAD_RADIUS - 4.0
	var deck := Rect2(-width * 0.5, -radius, width, 2 * radius)
	draw_style_box(_deck_shadow(), deck.grow(3))
	var planks := roundi(width / 8.4)
	var step := width / planks
	for i in planks:
		var x := deck.position.x + i * step
		var plank := Rect2(x, deck.position.y, step - 0.35, deck.size.y)
		var pigment := Color("#bd9052").lerp(Color("#87633f"), fmod(i * 0.64, 1))
		draw_rect(plank, pigment)
		draw_line(plank.position + Vector2(1, 1), plank.position + Vector2(1, deck.size.y - 1),
			pigment.lightened(0.33), 1, true)
		draw_line(plank.position + Vector2(5, 9), plank.position + Vector2(4, deck.size.y - 11),
			Color("#613e2b68"), 0.9, true)
	for y: float in [-radius, radius]:
		var start := Vector2(deck.position.x - 3, y)
		var end := Vector2(deck.end.x + 3, y)
		draw_line(start + Vector2(0, 2), end + Vector2(0, 2), Color("#2631259e"), 7, true)
		draw_line(start, end, Color("#99623b"), 5.5, true)
		draw_line(start - Vector2(0, 1.4), end - Vector2(0, 1.4), Color("#dbb884"), 1.4, true)
		for i in 4:
			var x := lerpf(deck.position.x, deck.end.x, float(i) / 3)
			draw_circle(Vector2(x, y), 4.1, Color("#614632"), true, -1, true)
			draw_circle(Vector2(x - 0.5, y - 1), 2.6, Color("#dbb786"), true, -1, true)
			if i in [0,3]:
				var lantern := Vector2(x, y-6)
				draw_line(Vector2(x,y),lantern,Color("#593825"),4,true)
				draw_circle(lantern,5,Color("#813d22"),true,-1,true)
				draw_circle(lantern,3.7,Color("#ffcf68"),true,-1,true)
				draw_circle(lantern-Vector2.ONE,2,Color("#fff3b0"),true,-1,true)
	draw_set_transform(Vector2.ZERO)


func _deck_shadow() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#42342b")
	box.set_corner_radius_all(4)
	box.shadow_size = 9
	box.shadow_color = Color("#132a3394")
	box.shadow_offset = Vector2(3, 9)
	return box


func _glow(at: Vector2, radius: float) -> void:
	for i in range(9, 0, -1):
		draw_circle(at, radius * i / 9.0, Color("#ffd78810"), true, -1, true)


func _fireflies(random: RandomNumberGenerator) -> void:
	for i in 22:
		var at := Vector2(random.randf_range(26, 942), random.randf_range(23, 516))
		if not Ground.near_line(at, Array(route), Ground.ROAD_RADIUS + 4.0):
			draw_circle(at, random.randf_range(3.1, 6.0), Color("#f7eb9233"), true, -1, true)
			draw_circle(at, random.randf_range(0.8, 1.6), Color("#fff6b4b5"), true, -1, true)

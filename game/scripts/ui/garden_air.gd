extends Node2D

const Ground := preload("res://data/build_ground.gd")
const VALLEY := preload("res://assets/landscape/bamboo_valley.png")
const LEAVES := [Color("#9eca46"), Color("#ffdc71"), Color("#95dcaa"), Color("#ffba55")]
var water: Array[Vector2] = []
var level := 0
var elapsed := 0.0
var _until_draw := 0.0


static func background(page: Control, shade := Color.TRANSPARENT) -> void:
	var art := TextureRect.new()
	art.texture = VALLEY
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.size = Vector2(1280, 720)
	page.add_child(art)
	if shade.a > 0:
		var veil := ColorRect.new()
		veil.size = art.size
		veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		veil.color = shade
		page.add_child(veil)
	page.add_child(new())


func prepare_water(route: PackedVector2Array) -> void:
	if level in [2, 4]:
		var line: Array = Ground.STREAM if level == 2 else Ground.RIVER
		for i in range(1, line.size()):
			var a: Vector2 = line[i - 1]
			for part: float in [.26, .76]:
				var spot := a.lerp(line[i], part)
				if not Ground.near_line(spot, Array(route), 60):
					water.append(spot)
	elif Ground.PONDS.has(level):
		var center: Vector2 = Ground.PONDS[level][0]
		for shift: Vector2 in [Vector2(-55,-15),Vector2(27,-21),Vector2(-20,23),Vector2(66,9)]:
			if not Ground.near_line(center + shift, Array(route), 50):
				water.append(center + shift)


func _process(delta: float) -> void:
	elapsed += delta
	_until_draw -= delta
	if _until_draw <= 0:
		_until_draw = 1.0 / 30
		queue_redraw()


func _draw() -> void:
	var span := Vector2(1280, 720) if level == 0 else Vector2(968, 536)
	for i in water.size():
		var t := fposmod(elapsed * .28 + i * .617, 1.0)
		var shimmer := Color("#c5ffff", .45 * sin(PI * t))
		var drift := Vector2.DOWN if level == 4 else Vector2.RIGHT
		draw_set_transform(water[i] + drift * (t - .5) * 16, 0, Vector2(1, .37))
		var radius := 4 + (10 if level == 2 else 18) * t
		draw_arc(Vector2.ZERO, radius, .3, 2.4, 18, shimmer, 1.45, true)
		draw_arc(Vector2.ZERO, radius + 3, 3.5, 5.9, 18, shimmer, 1.2, true)
	draw_set_transform(Vector2.ZERO)
	var night := level == 6
	var glow := Color("#ffea88") if night else Color("#fff6be")
	for i in (26 if night or level == 0 else 12):
		var phase := i * 13.73
		var wave := .5 + .5 * sin(phase + elapsed * (1.2 + .15 * (i % 4)))
		var at := Vector2(fposmod(i * 371.83, span.x), fposmod(i * 193.6, span.y))
		at += Vector2(22 * sin(phase + elapsed * .38), 11 * cos(phase - elapsed * .61))
		draw_circle(at, 6.7 * wave, Color(glow, wave * .12), true, -1, true)
		draw_circle(at, 1.8 * wave, Color(glow, wave * .86), true, -1, true)
	for i in (12 if level in [0,3,5] else 5):
		draw_set_transform(Vector2.ZERO)
		var time := elapsed + i * 18.13
		var wind := 25 * sin(time * .81)
		var x := fposmod(i * 329 + time * 16 + wind, span.x + 64) - 32.0
		var y := fposmod(i * 177 + time * (12 + i % 5), span.y + 60) - 30.0
		var leaf: Color = LEAVES[(level + i) % LEAVES.size()]
		if level > 0:
			leaf = [Color("#ffd767"), Color("#c6fbce"), Color("#ef5529"),
				Color("#d3f07f"), Color("#ffaccb"), Color("#dab4ff")][level-1]
		if level == 5:
			draw_circle(Vector2(x,y),2.7,Color(leaf,.85),true,-1,true)
			continue
		var r := 11.0 if level == 0 else 6.0
		var opacity := .84 if level == 0 else .48
		var side := r * (.17 + .13 * cos(time * 2.4))
		draw_set_transform(Vector2(x,y), sin(time * .7) * 1.25 + .25)
		draw_colored_polygon(PackedVector2Array([Vector2(-r,0),Vector2(-r*.3,-side),Vector2(r,-1),
			Vector2(.1*r,side)]), Color(leaf, opacity))
		draw_line(Vector2(-r,0),Vector2(r*.64,-1),Color("#fffad6", opacity * .58),.8,true)
	draw_set_transform(Vector2.ZERO)

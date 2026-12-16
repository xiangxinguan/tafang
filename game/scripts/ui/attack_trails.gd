extends RefCounted

const Staff := preload("res://scripts/battle/spinning_staff.gd")
const TINT := {
	"dart": Color("#cdf866"), "coconut": Color("#ffae54"), "net": Color("#57f5b2"),
	"crossbow": Color("#87dbff"), "drum": Color("#ce91ff"), "king": Color("#ffb232")
}


const AURA := {
	"dart": Color("#5dffbc"), "coconut": Color("#ff7431"), "net": Color("#62f8f5"),
	"crossbow": Color("#5bb6ff"), "drum": Color("#ffb952"), "king": Color("#ff632c")
}


static func draw(canvas: Node2D, shot, age: float, fade: float) -> void:
	var color: Color = AURA[shot.kind] if shot.enhanced else TINT[shot.kind]
	var t := clampf(age / shot.duration, 0, 1)
	var size := 1.22 if shot.enhanced else 1.0
	if age < shot.duration:
		var flash := 1.0 - minf(1, age / .105)
		if flash > 0 and not shot.previous:
			_star(canvas, shot.source, 10.0 * size * flash, color, age * 6)
		_flight(canvas, shot, color, size, t)
		if shot.enhanced and shot.trail.size() > 1:
			_aura(canvas, shot, color, t)
	elif shot.kind == "king":
		_spin(canvas, shot, color, age - shot.duration)
	else:
		var at: Vector2 = shot.impact
		_impact(canvas, shot, at, color, size, clampf((age - shot.duration) / fade, 0, 1))


static func _flight(c: Node2D, shot, color: Color, size: float, t: float) -> void:
	var path: PackedVector2Array = shot.trail
	if path.size() < 2:
		return
	var at := path[-1]
	var heading := path[-2].direction_to(at)
	var side := heading.orthogonal()
	match shot.kind:
		"dart":
			_ribbon(c, path, color, 3.4 * size, 8)
			for i in range(1, mini(path.size(), 10), 3):
				var leaf := path[-1-i] + side * 4 * cos(i * 3.0)
				_chip(c, leaf, heading.rotated(.6 * sin(i * 1.7)), (5.5 - .41 * i) * size, color)
		"coconut":
			for i in range(1, mini(path.size(), 12), 2):
				var p := path[-1-i] + side * sin(i * 2.3) * i * .88
				c.draw_circle(p, size * (1.8 + i * .19), Color(color, .42 - i * .034), true, -1, true)
			c.draw_arc(at, 11 * size, t * TAU, t * TAU + 2.3, 14, Color("#ffdf91"), 1.6, true)
		"net":
			for sign_x: int in [-1, 1]:
				var edge := at + side * sign_x * (5 + t * 11)
				c.draw_arc(edge, 4 * size, PI * t, PI * t + PI * 1.2, 9, color, 1.6, true)
				_chip(c, edge - heading * 6, heading.rotated(.45 * sign_x), 4 * size, color)
		"crossbow":
			_ribbon(c, path, color, 5 * size, 10)
			for s: int in [-1, 1]:
				var p := at + side * s * 5 - heading * 8
				_chip(c, p, heading, 7.5 * size, Color("#e3fbff"))
		"drum":
			c.draw_circle(at, size * 14, Color(color, .22), true, -1, true)
			_lightning(c, path[0], at, color, t)
			_star(c, at, 6.0 * size, Color.WHITE, t * 5.0)
		"king":
			_ribbon(c, path, color, 10 * size, 16)
			_star(c, at, 8 * size, Color("#ffe477"), t * TAU)


static func _ribbon(c: Node2D, path: PackedVector2Array, color: Color, width: float, limit: int) -> void:
	var count := mini(path.size(), limit)
	for i in range(1, count):
		var f := 1.0 - float(i) / count
		var a := path[-i]
		var b := path[-i-1]
		c.draw_line(a, b, Color(color, .46 * f), maxf(.6, width * f), true)
		c.draw_line(a, b, Color("#fffad5", .85 * f), maxf(.4, width * .32 * f), true)


static func _lightning(c: Node2D, a: Vector2, b: Vector2, color: Color, t: float) -> void:
	var line := PackedVector2Array([a])
	var side := a.direction_to(b).orthogonal()
	for j in range(1, 7):
		var wobble := sin(j * 2.37 + floorf(t * 7.0) * 3.7)
		line.append(a.lerp(b, j / 7.0) + side * wobble * 5)
	line.append(b)
	c.draw_polyline(line, Color(color, .58 * color.a), 4.8, true)
	c.draw_polyline(line, Color("#fff0ff", color.a), 1.5, true)


static func _spin(c: Node2D, shot, color: Color, elapsed: float) -> void:
	var center: Vector2 = shot.impact
	var depth := .35 if shot.showcase else .5
	var tip: Vector2 = (shot.tip - center) / Vector2(1, depth)
	var reach := tip.length()
	if reach < 2.0:
		return
	var fade := 1.0 - smoothstep(Staff.SPIN - .18, Staff.SPIN, elapsed)
	var angle := tip.angle()
	var gold := Color("#fff1a5", fade)
	# Follow both ends of the physical staff in the camera's projected ground plane.
	c.draw_set_transform(center, 0, Vector2(1, depth))
	if elapsed < .26:
		var t := elapsed / .26
		c.draw_arc(Vector2.ZERO, reach * (.52 + .72*t), 0, TAU, 64, Color(gold, 1-t), 3, true)
	for i in 2:
		var end := angle + PI * i
		for j in 7:
			var head := end - j * .23
			var strength := (1.0 - j / 7.0) * fade
			c.draw_arc(Vector2.ZERO, reach, head - .23, head, 7, Color(color, strength * .72), 8 * strength, true)
			c.draw_arc(Vector2.ZERO, reach, head - .23, head, 7, Color(gold, strength), 2.5 * strength, true)
		if shot.enhanced:
			c.draw_arc(Vector2.ZERO, reach * .78, end - 1.9, end, 28, Color("#ff8535", .8*fade), 3.4, true)
			for j in 4:
				var dir := Vector2.from_angle(end - .53*j)
				_chip(c, dir * (reach + 7), dir, 5*fade, gold)
	c.draw_set_transform(Vector2.ZERO)
	for side: float in [-1.0, 1.0]:
		_star(c, center + (shot.tip-center)*side, (9 if shot.enhanced else 6)*fade, gold, angle)


static func _impact(c: Node2D, shot, at: Vector2, color: Color, size: float, t: float) -> void:
	var left := 1.0 - t
	var spread := (8 + 17 * t) * size
	var axis: Vector2 = shot.source.direction_to(at)
	var tint := Color(color, left)
	match shot.kind:
		"dart":
			for i in 5:
				var direction := axis.rotated((i - 2) * .83)
				_chip(c, at + direction * spread, direction, 6 * left, tint)
		"coconut":
			var wave := lerpf(11.0, shot.radius, ease(t, .51))
			c.draw_circle(at, wave, Color(color, .11 * left), true, -1, true)
			c.draw_arc(at, wave, 0, TAU, 50, tint, 2.6, true)
			for i in 9:
				var direction := Vector2.from_angle(i * TAU / 9)
				var p := at + direction * wave * (.46 + .06 * (i % 4)) + Vector2.UP * sin(t * PI) * 9
				_chip(c, p, direction.rotated(5 * t), 8 * left, Color("#713c20", left))
				_chip(c, p + Vector2.UP * 2, direction.rotated(5 * t), 6 * left, Color("#fff2c0", left))
		"net":
			for i in 6:
				var angle := i * TAU / 6 + t
				var p := at + Vector2.from_angle(angle) * (22 - t * 10) * size
				c.draw_arc(at, (22 - t * 10) * size, angle, angle + .95, 12, tint, 2, true)
				_chip(c, p, Vector2.from_angle(angle - .92), 6 * left, tint)
		"crossbow":
			_chip(c, at + axis * spread, axis, 15 * left * size, Color("#fff5dd", left))
			for i in 6:
				var direction := axis.rotated((i - 2.5) * .61 + PI)
				_chip(c, at + direction * spread, direction, 9 * left, tint)
		"drum":
			for i in 4:
				var direction := Vector2.from_angle(i * PI * .5 + .4)
				_lightning(c, at, at + direction * spread, tint, t)
	_star(c, at, left * 10 * size, tint, t * 2.6)
	if shot.enhanced:
		_burst(c, shot, at, axis, tint, t)


static func _aura(c: Node2D, shot, color: Color, t: float) -> void:
	var path: PackedVector2Array = shot.trail
	var at := path[-1]
	var axis := path[-2].direction_to(at)
	var normal := axis.orthogonal()
	match shot.kind:
		"dart":
			for sign_y in [-1.0,1.0]:
				var last := at
				for i in range(1, mini(path.size(),12)):
					var pt: Vector2 = path[-1-i] + normal * (sign_y * 6.0 * sin(i*.53 + t*TAU))
					c.draw_line(last,pt,Color(color,1.0-i/12.0),2.2,true)
					last = pt
		"coconut":
			for i in 6:
				var flare := Vector2.from_angle(i*TAU/6+t*5)
				_chip(c,at+flare*12,flare,6,Color("#ffe980"))
				_chip(c,at-axis*16+flare*8,axis,11,Color(color,.68))
		"net":
			for i in 6:
				var a := i*TAU/6+t*3.0
				var r := 7.0+14.0*t
				c.draw_arc(at,r,a,a+.78,9,Color(color,.85),1.6,true)
				_chip(c,at+Vector2.from_angle(a)*r,Vector2.from_angle(a+1.1),4,Color("#fcda75"))
		"crossbow":
			for i in [-1.0,1.0]:
				var edge: Vector2 = at+normal*(i*7)
				c.draw_line(edge,edge-axis*23,Color(color,.82),2.3,true)
				c.draw_line(edge,at+axis*9,Color.WHITE,1.4,true)
		"drum":
			for i in 3:
				var end := at+Vector2.from_angle(i*TAU/3+t*4.5)*16
				_lightning(c,at,end,Color("#d3a0ff",.9),t+i)
		"king":
			for i in range(2,mini(path.size(),17),3):
				_chip(c,path[-i]+normal*sin(i*3.7)*7,axis.rotated(.65),8-i*.41,Color("#ffe675"))


static func _burst(c: Node2D, shot, at: Vector2, axis: Vector2, color: Color, t: float) -> void:
	var gold := Color("#ffe88e", 1-t)
	var radius := 10.0+23*t
	match shot.kind:
		"dart":
			for i in 7:
				var leaf := Vector2.from_angle(i*TAU/7 + t*1.65)
				_chip(c,at+leaf*radius,leaf.rotated(.72),9*(1-t),color)
		"coconut":
			var wave := lerpf(7.0, shot.radius*.82, ease(t,.44))
			c.draw_arc(at,wave,0,TAU,40,gold,2.4,true)
			for i in 12:
				var ember := Vector2.from_angle(i*TAU/12)
				_star(c,at+ember*wave,5*(1-t),color,t)
		"net":
			var points := PackedVector2Array()
			for i in 7:
				var dir := Vector2.from_angle(i*TAU/6 + t*.75)
				points.append(at+dir*(30-t*18))
				_chip(c,points[-1],dir,5*(1-t),gold)
			c.draw_polyline(points,color,1.6,true)
		"crossbow":
			for i in [-1.0,1.0]:
				var ray := axis.rotated(i*.33)
				c.draw_line(at,at+ray*radius*1.4,color,2.0,true)
				_star(c,at+ray*radius*1.4,5*(1-t),gold,t)
		"drum":
			for i in 2:
				c.draw_arc(at,radius+i*7,0,TAU,32,Color("#eac1ff",1-t),1.7,true)
			_star(c,at,14*(1-t),gold,t*3)


static func _star(c: Node2D, at: Vector2, radius: float, color: Color, angle: float) -> void:
	if radius < .6:
		return
	c.draw_circle(at, radius * .95, Color(color, color.a * .19), true, -1, true)
	for i in 4:
		_chip(c, at, Vector2.from_angle(angle + i * PI * .5), radius, color)
	c.draw_circle(at, radius * .24, Color(Color.WHITE, color.a), true, -1, true)


static func _chip(c: Node2D, at: Vector2, axis: Vector2, length: float, tint: Color) -> void:
	if length < .35:
		return
	var side := axis.orthogonal() * length * .30
	c.draw_colored_polygon(PackedVector2Array([at + axis * length, at + side,
		at - axis * length * .64, at - side]), tint)

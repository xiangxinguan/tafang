extends RefCounted


static func bolt(canvas: Node2D, start: Vector2, end: Vector2, age: float) -> void:
	if age < .13:
		var t := age / .13
		var lead := start.lerp(end, t)
		var tail := start.lerp(end, maxf(0, t - .46))
		canvas.draw_line(tail, lead, Color("#f09536"), 8, true)
		canvas.draw_line(tail, lead, Color("#fff5a3"), 3, true)
	elif age < .36:
		var life := 1.0 - (age - .13) / .23
		for i in 8:
			var ray := Vector2.from_angle(i * TAU / 8)
			var length := 20.0 if i % 2 == 0 else 13.0
			canvas.draw_line(end + ray * 4, end + ray * length,
				Color("#ffdf73", life), 3, true)
		canvas.draw_circle(end, 5, Color("#fff5cd", life), true, -1, true)


static func lightning(canvas: Node2D, points: PackedVector2Array, age: float) -> void:
	for i in range(1, points.size()):
		var elapsed := age - float(i - 1) * .043
		if elapsed < 0.0 or elapsed > .29:
			continue
		var alpha := 1.0 - elapsed / .29
		var start := points[i - 1]
		var end := points[i]
		var side := start.direction_to(end).orthogonal()
		var line := PackedVector2Array([start])
		for step in range(1, 5):
			var jag := side * (1 if step % 2 == 1 else -1) * (8 + 2 * sin(age * 48))
			line.append(start.lerp(end, step / 5.0) + jag)
		line.append(end)
		canvas.draw_polyline(line, Color("#9153f0", alpha * .66), 10, true)
		canvas.draw_polyline(line, Color("#efddff", alpha), 3.5, true)
		for spark in 5:
			var at := end + Vector2.from_angle(spark * 1.26) * (10.0 + elapsed * 36.0)
			canvas.draw_circle(at, 2.7 * alpha, Color("#f7c7ff", alpha), true, -1, true)


static func sweep(canvas: Node2D, at: Vector2, to: Vector2, reach: float, age: float) -> void:
	var t := clampf(age / .48, 0, 1)
	var radius := lerpf(20, reach, t)
	canvas.draw_arc(at, radius, 0, TAU, 72, Color("#f77b39", (1 - t) * .78), 7, true)
	canvas.draw_arc(at, radius + 2.5, 0, TAU, 72, Color("#fff4a2", 1 - t), 2.5, true)
	var angle := at.angle_to_point(to) + lerpf(-2.0, 2.0, t)
	for i in 4:
		var sweep_angle := angle - i * .20
		var start := at + Vector2.from_angle(sweep_angle) * 23
		var end := at + Vector2.from_angle(sweep_angle) * reach
		canvas.draw_line(start, end, Color("#ffc24f", (1 - t) * (4 - i) / 5.0), 8 - i, true)

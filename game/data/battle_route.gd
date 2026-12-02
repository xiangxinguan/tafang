extends RefCounted

const MAX_POINTS := 64
const CORNER_STEPS := 4


static func rounded(points: PackedVector2Array) -> PackedVector2Array:
	var path := PackedVector2Array([points[0]])
	for i in range(1, points.size() - 1):
		var corner := points[i]
		var before := points[i - 1]
		var after := points[i + 1]
		var reach := minf(26.0, minf(corner.distance_to(before), corner.distance_to(after)) * 0.22)
		var entry := corner.move_toward(before, reach)
		var exit := corner.move_toward(after, reach)
		for step in range(CORNER_STEPS + 1):
			var t := float(step) / CORNER_STEPS
			path.append(entry.lerp(corner, t).lerp(corner.lerp(exit, t), t))
	path.append(points[-1])
	return path


static func length(path: PackedVector2Array) -> float:
	var pixels := 0.0
	for i in range(1, path.size()):
		pixels += path[i - 1].distance_to(path[i])
	return pixels

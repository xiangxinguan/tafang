extends RefCounted

const DATA_PATH := "res://data/device_regions.json"
static var _regions: Array = []


static func find(lat: float, lon: float) -> String:
	if _regions.is_empty() and FileAccess.file_exists(DATA_PATH):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		if data is Array:
			_regions = data
	var point := Vector2(lon * 1000.0, lat * 1000.0)
	for region: Array in _regions:
		var bounds: Array = region[1]
		if point.x < bounds[0] or point.x > bounds[2] or point.y < bounds[1] or point.y > bounds[3]:
			continue
		for polygon: Array in region[2]:
			if not _contains(point, polygon[0]):
				continue
			var in_hole := false
			for i in range(1, polygon.size()):
				if _contains(point, polygon[i]):
					in_hole = true
					break
			if not in_hole:
				return region[0]
	return ""


static func _contains(point: Vector2, ring: Array) -> bool:
	var vertices := PackedVector2Array()
	for i in range(0, ring.size(), 2):
		vertices.append(Vector2(ring[i], ring[i + 1]))
	return Geometry2D.is_point_in_polygon(point, vertices)

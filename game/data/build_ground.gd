extends RefCounted

const AREA := Rect2(0, 0, 968, 536)
const ROAD_RADIUS := 43.0
const CELL := 64
const ORIGIN := Vector2(4, 21)
const HALF := Vector2(CELL, CELL) * 0.5
const FOOTPRINT := CELL * 0.5
const GROVES := [Vector2(76,67), Vector2(361,63), Vector2(626,70), Vector2(893,75),
	Vector2(145,462), Vector2(434,468), Vector2(743,472), Vector2(890,458)]
const GROVE_CHANGES := {4: {4: Vector2(145, 488)}, 5: {2: Vector2(650, 56)}}
const STREAM := [Vector2(39,412), Vector2(205,393), Vector2(325,429), Vector2(462,401),
	Vector2(575,437), Vector2(717,413), Vector2(929,427)]
const ROCKS := [Vector2(110,73), Vector2(552,90), Vector2(439,397), Vector2(865,353)]
const RIVER := [Vector2(432, 6), Vector2(450, 103), Vector2(483, 235), Vector2(543, 400), Vector2(575, 530)]
const PONDS := {
	5: [Vector2(704, 247), Vector2(137, 84)],
	6: [Vector2(282, 403), Vector2(125, 70)],
}
const RAVINE_ROCKS := {
	4: [Vector2(132, 93), Vector2(815, 397)],
	5: [Vector2(110, 103), Vector2(402, 465), Vector2(801, 445)],
	6: [Vector2(115, 421), Vector2(449, 304), Vector2(604, 216), Vector2(865, 406)],
}

# Only buildable cells appear here. Their values are tower IDs, or -1 for vacant.
var cells: Dictionary[Vector2, int] = {}


func setup(level_id: int, route: Array) -> void:
	cells.clear()
	for y in range(int(ORIGIN.y), int(AREA.end.y) - CELL + 1, CELL):
		for x in range(int(ORIGIN.x), int(AREA.end.x) - CELL + 1, CELL):
			var point := Vector2(x, y) + HALF
			if allows(level_id, route, point):
				cells[point] = -1


static func center(point: Vector2) -> Vector2:
	return ORIGIN + ((point - ORIGIN) / CELL).floor() * CELL + HALF


static func square(at: Vector2) -> Rect2:
	return Rect2(at - HALF, HALF * 2)


func vacant(point: Vector2) -> bool:
	var at := center(point)
	return cells.has(at) and cells[at] == -1


func restore(towers: Dictionary, old_slots: Array) -> Array[int]:
	# Reserve saved grid positions before relocating older free-placed towers.
	var displaced: Array[int] = []
	for id: int in towers:
		var tower: Dictionary = towers[id]
		if not tower.has("position"):
			tower.position = old_slots[id]
		var at: Vector2 = tower.position
		if cells.has(at) and cells[at] == -1:
			cells[at] = id
		else:
			displaced.append(id)
	var overflow: Array[int] = []
	displaced.sort()
	for id in displaced:
		var original: Vector2 = towers[id].position
		var closest := Vector2.INF
		var best := INF
		for at: Vector2 in cells:
			var distance := original.distance_squared_to(at)
			if cells[at] == -1 and distance < best:
				best = distance
				closest = at
		if closest == Vector2.INF:
			overflow.append(id)
		else:
			towers[id].position = closest
			cells[closest] = id
	return overflow


static func near_line(point: Vector2, line: Array, clearance: float) -> bool:
	for i in range(1, line.size()):
		var closest := Geometry2D.get_closest_point_to_segment(point, line[i - 1], line[i])
		if point.distance_squared_to(closest) < clearance * clearance:
			return true
	return false


static func grove(level_id: int, index: int) -> Vector2:
	return GROVE_CHANGES.get(level_id, {}).get(index, GROVES[index])


static func allows(level_id: int, route: Array, point: Vector2) -> bool:
	if near_line(point, route, ROAD_RADIUS + FOOTPRINT):
		return false
	for place: Vector2 in [route.front(), route.back()]:
		if Rect2(place - Vector2(35,39), Vector2(70,78)).grow(FOOTPRINT).has_point(point):
			return false
	for i in GROVES.size():
		if ((point - grove(level_id, i)) / Vector2(69, 48)).length_squared() < 1.0:
			return false
	if level_id == 2 and near_line(point, STREAM, 25.0 + FOOTPRINT):
		return false
	if level_id == 3:
		for rock: Vector2 in ROCKS:
			if ((point - rock) / Vector2(53,43)).length_squared() < 1.0:
				return false
	if level_id == 4 and near_line(point, RIVER, 39.0 + FOOTPRINT):
		return false
	if PONDS.has(level_id):
		var pond: Array = PONDS[level_id]
		if ((point - pond[0]) / (pond[1] + HALF)).length_squared() < 1.0:
			return false
	for rock: Vector2 in RAVINE_ROCKS.get(level_id, []):
		if ((point - rock) / Vector2(66, 54)).length_squared() < 1.0:
			return false
	return true

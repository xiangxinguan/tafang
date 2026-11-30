extends RefCounted

const Data := preload("res://data/campaign.gd")
const Animal := preload("res://scripts/battle/animal.gd")


static func pick(animals: Array[Animal], origin: Vector2, reach: float) -> Animal:
	var target: Animal
	var best_group := -1
	var best_distance := -INF
	for animal in animals:
		if animal.health == 0 or origin.distance_squared_to(animal.position) > reach * reach:
			continue
		var group := 0
		var distance := -animal.distance
		if animal.carrying > 0:
			group = 2
		elif not animal.returning:
			group = 1
			distance = animal.distance
		if group > best_group or (group == best_group and distance > best_distance):
			best_group = group
			best_distance = distance
			target = animal
	return target


static func attack(tower: Dictionary, animals: Array[Animal]) -> Dictionary:
	var kind: String = tower.kind
	var upgraded: bool = tower.upgraded
	var origin: Vector2 = tower.position
	var info: Dictionary = Data.MONKEYS[kind]
	var reach := float(info.range) * Data.GRID
	var target := pick(animals, origin, reach)
	if not target:
		return {}
	var targets: Array[Animal] = [target]
	var radius := 0.0
	var damage := 1
	match kind:
		"dart":
			damage = 2 if upgraded else 1
		"coconut":
			radius = (1.3 if upgraded else 1.0) * Data.GRID
			targets = _within(animals, target.position, radius)
		"net":
			target.apply_slow(0.45 if upgraded else 0.30)
		"crossbow":
			damage = 6 if upgraded else 4
		"drum":
			damage = 3
			var remaining := animals.duplicate()
			remaining.erase(target)
			while targets.size() < (4 if upgraded else 3):
				var next := pick(remaining, targets.back().position, 1.8 * Data.GRID)
				if not next:
					break
				targets.append(next)
				remaining.erase(next)
		"king":
			damage = 9 if upgraded else 6
			radius = reach
			targets = _within(animals, origin, reach)
	return {"target": target.position, "targets": targets, "radius": radius, "damage": damage}


static func _within(animals: Array[Animal], center: Vector2, radius: float) -> Array[Animal]:
	var hits: Array[Animal] = []
	for animal in animals:
		if center.distance_squared_to(animal.position) <= radius * radius:
			hits.append(animal)
	return hits

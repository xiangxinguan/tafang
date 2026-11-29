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

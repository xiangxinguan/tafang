extends RefCounted

const Data := preload("res://data/campaign.gd")
const Staff := preload("res://scripts/battle/spinning_staff.gd")
const Animal := preload("res://scripts/battle/animal.gd")
const Tactics := preload("res://data/tower_tactics.gd")


static func pick(animals: Array[Animal], origin: Vector2, reach: float,
		priority: StringName = Tactics.RESCUE) -> Animal:
	var target: Animal
	var best := Vector2(-INF, -INF)
	var max_distance := reach * reach
	for animal in animals:
		var distance := origin.distance_squared_to(animal.position)
		if animal.health == 0 or distance > max_distance:
			continue
		var score := _score(animal, distance, priority)
		if score.x > best.x or (score.x == best.x and score.y > best.y):
			best = score
			target = animal
	return target


static func _score(animal: Animal, distance: float, priority: StringName) -> Vector2:
	match priority:
		Tactics.VANGUARD:
			return Vector2(0, -animal.distance) if animal.returning else Vector2(1, animal.distance)
		Tactics.STRONG:
			return Vector2(animal.health, -distance)
		Tactics.NEAREST:
			return Vector2(-distance, 0)
	if animal.carrying > 0:
		return Vector2(2, -animal.distance)
	if not animal.returning:
		return Vector2(1, animal.distance)
	return Vector2(0, -animal.distance)


static func attack(tower: Dictionary, animals: Array[Animal], curve: Curve2D = null) -> Dictionary:
	var kind: String = tower.kind
	var upgraded: bool = tower.upgraded
	var origin: Vector2 = tower.position
	var branch: StringName = tower.get("specialization", &"")
	var priority: StringName = tower.get("priority", Tactics.RESCUE)
	var reach := Data.tower_range(kind, branch)
	var target := pick(animals, origin, reach, priority)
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
			var net_slow := 0.45 if upgraded else 0.30
			target.apply_slow(Tactics.CONTROL_NET_SLOW if branch == Tactics.CONTROL else net_slow)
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
			var staff := Staff.new(target, curve, upgraded, branch)
			targets.clear()
			return {"target": target, "targets": targets, "radius": staff.radius, "staff": staff}
	if branch == Tactics.POWER:
		damage += Tactics.bonus_damage(kind)
	elif branch == Tactics.CONTROL and kind != "net":
		for animal in targets:
			animal.apply_slow(Tactics.CONTROL_SLOW)
	return {"target": target, "targets": targets, "radius": radius, "damage": damage}


static func _within(animals: Array[Animal], center: Vector2, radius: float) -> Array[Animal]:
	var hits: Array[Animal] = []
	for animal in animals:
		if center.distance_squared_to(animal.position) <= radius * radius:
			hits.append(animal)
	return hits

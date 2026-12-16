extends SceneTree

const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Staff := preload("res://scripts/battle/spinning_staff.gd")
const Animal := Battle.Animal
const Tactics := Battle.Tactics
const STEP := 1.0 / 60.0
var checks := 0
var failures := 0


func _initialize() -> void:
	zone()
	specialization()
	for speed in [1, 2]:
		overlap(speed)
	real_wave()
	print("Spinning staff: %d checks, %d failures" % [checks, failures])
	quit(int(failures > 0))


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func zone() -> void:
	var b := Battle.new()
	b.setup(6, {})
	var point := Vector2(270, 190)
	var original := Animal.new("mouse", point)
	var staff := Staff.new(original, null, false, &"")
	original.health = 0
	original.position += Vector2(500, 0)
	var first := Animal.new("raccoon", point + Vector2(64, 0))
	var later := Animal.new("beetle", point + Vector2(65, 0))
	b.animals.append_array([first, later])
	for i in 29:
		staff.advance(STEP, b.animals, b._hit)
	check(first.health == 12 and later.health == 10, "no pre-impact damage")
	staff.advance(STEP, b.animals, b._hit)
	check(staff.center == point and first.health == 9 and later.health == 10, "fixed landing and radius")
	later.position = point
	staff.advance(STEP, b.animals, b._hit)
	check(later.health == 8 and first.health == 9, "late entrant hit immediately, armor respected")
	for i in 22:
		staff.advance(STEP, b.animals, b._hit)
	check(first.health == 9, "no duplicate hits before cooldown")
	staff.advance(STEP, b.animals, b._hit)
	check(first.health == 6 and later.health == 8, "each visitor has a separate cooldown")
	later.position = point + Vector2(75, 0)
	var carrier := Animal.new("mouse", point)
	carrier.take_bananas(1)
	b.bananas -= 1
	b.animals.append(carrier)
	var cash := b.coins
	staff.advance(STEP, b.animals, b._hit)
	check(not b.animals.has(carrier) and b.bananas == 20 and b.recovered == 1 and b.coins == cash + 5,
		"staff kill returns cargo and rewards once")
	var alive := true
	for i in 118:
		alive = alive and staff.advance(STEP, b.animals, b._hit)
	check(alive, "still spinning before 2.4s")
	later.position = point
	check(not staff.advance(STEP, b.animals, b._hit) and later.health == 8, "expired before next contact")
	b.free()


func specialization() -> void:
	var b := Battle.new()
	b.setup(6, {})
	var animal := Animal.new("raccoon", Vector2.ZERO)
	b.animals.append(animal)
	var power := Staff.new(animal, null, true, Tactics.POWER)
	var control := Staff.new(animal, null, true, Tactics.CONTROL)
	animal.position.x = 79
	check(power.radius == 80 and power.damage == 6, "upgraded radius and power")
	power.advance(.5, b.animals, b._hit)
	check(animal.health == 6 and animal.slow == 0, "power without control")
	control.advance(.5, b.animals, b._hit)
	check(animal.health == 2 and animal.slow == Tactics.CONTROL_SLOW, "overlap and control on impact")
	b.free()


func overlap(speed: int) -> void:
	var b := Battle.new()
	b.setup(6, {})
	var slot := b.build_tower(Vector2(356, 309), "king")
	var enemy := Animal.new("bear", b.curve.sample_baked(340))
	enemy.distance = 340
	enemy.stats = enemy.stats.duplicate()
	enemy.stats.speed = 0.0
	b.animals.append(enemy)
	b.active = true
	b.speed = speed
	b._physics_process(STEP)
	check(b.staves.size() == 1 and enemy.health == 60, "throw without immediate damage")
	if b.staves.is_empty():
		b.free()
		return
	var first := b.staves.front() as Staff
	b.pause(true)
	var frozen := first.age
	b._physics_process(1.0)
	check(first.age == frozen and enemy.health == 60, "pause freezes spin and cooldown")
	b.pause(false)
	for i in int(126.0 / speed):
		b._physics_process(STEP)
	check(b.staves.size() == 2 and enemy.health == 54, "second throw overlaps first at %dx" % speed)
	b.sell(slot)
	for i in int(156.0 / speed):
		b._physics_process(STEP)
	check(b.staves.is_empty() and enemy.health == 48, "two complete spins, no throws after sale")
	b.free()


func real_wave() -> void:
	var b := Battle.new()
	b.setup(6, {})
	b.build_tower(Vector2(356, 117), "king")
	b.start_wave()
	var shots := [0]
	b.fired.connect(func(kind: String, _from: Vector2, attack: Dictionary, _slot: int) -> void:
		if kind == "king":
			shots[0] += 1
			check(b.curve.get_closest_point(attack.staff.center).distance_to(attack.staff.center) < .1,
				"landing lies on the road"))
	for i in 4800:
		b._physics_process(STEP)
		if not b.active:
			break
	check(shots[0] >= 3 and b.wave == 1 and b.staves.is_empty(), "repeat, settle and clear at wave end")
	check(b.coins > 20, "real moving enemies defeated by staff")
	b.free()

extends SceneTree

const Data := preload("res://data/campaign.gd")
const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Animal := preload("res://scripts/battle/animal.gd")
const Save := preload("res://scripts/save/campaign_save.gd")

class TestSave extends Save:
	func _write() -> void:
		pass

var checks := 0
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var bosses := 0
	for index in Data.LEVELS.size():
		for wave: Array in Data.LEVELS[index].waves:
			bosses += Data.wave_order(wave).count("bear")
	check(bosses == 1, "bear appears once across the entire campaign")
	for speed in [1, 2]:
		final_wave(speed)
	carry_and_return()
	carry_and_escape()
	results()
	print("Boss finale: %d checks, %d failures" % [checks, failures])
	quit(int(failures > 0))


func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", description)


func make(snapshot: Dictionary) -> Battle:
	var battle := Battle.new()
	battle.setup(6, snapshot)
	root.add_child(battle)
	return battle


func final_wave(speed: int) -> void:
	var battle := make({"wave": 9})
	var tick := [0]
	var spawns: Array[String] = []
	var boss_ticks: Array[int] = []
	battle.animal_spawned.connect(func(animal: Animal) -> void:
		spawns.append(animal.kind)
		if animal.kind == "bear":
			boss_ticks.append(tick[0]))
	battle.speed = speed
	battle.start_wave()
	for frame in range(1, 1056 / speed):
		tick[0] = frame
		battle._physics_process(1.0 / 60.0)
	check(spawns.size() == 22 and boss_ticks.is_empty(), "22 ordinary animals before 17.6 s (%dx)" % speed)
	tick[0] += 1
	battle._physics_process(1.0 / 60.0)
	check(spawns.size() == 23 and spawns[-1] == "bear" and boss_ticks == [1056 / speed],
		"bear is #23 at simulation second 17.6 (%dx)" % speed)
	var boss: Animal = battle.animals.back()
	check(boss.health == 220 and boss.stats.hp == boss.health and boss.stats.armor == 2 and boss.stats.carry == 5, "boss stats")
	print("%dx: bear spawned at frame %d, wave time 17.6 s, slot #%d" % [speed, tick[0], spawns.size()])
	battle.free()


func take_last_two(battle: Battle) -> Animal:
	var end := battle.curve.get_baked_length()
	var bear := Animal.new("bear", battle.curve.sample_baked(end - .1))
	bear.distance = end - .1
	battle.animals.append(bear)
	battle.active = true
	battle._step(1.0 / 60.0)
	check(bear.returning and bear.carrying == 2 and battle.bananas == 0, "bear takes only the last two")
	check(battle.active and not battle.over and battle.escaped == 18, "stock zero in transit stays active")
	return bear


func carry_and_return() -> void:
	var battle := make({"wave": 9, "bananas": 2, "escaped": 18})
	var returned: Array[int] = []
	battle.bananas_returned.connect(func(_at: Vector2, _to: Vector2, amount: int) -> void: returned.append(amount))
	var bear := take_last_two(battle)
	battle._hit(bear, 60, true)
	check(battle.bananas == 2 and battle.recovered == 2 and returned == [2], "two bananas returned once")
	battle.free()


func carry_and_escape() -> void:
	var battle := make({"wave": 9, "bananas": 2, "escaped": 18})
	var outcomes: Array[bool] = []
	battle.settled.connect(func(won: bool) -> void: outcomes.append(won))
	var bear := take_last_two(battle)
	check(outcomes.is_empty(), "no defeat at the warehouse")
	bear.distance = .1
	battle._step(1.0 / 60.0)
	check(battle.escaped == 20 and outcomes == [false] and battle.over, "defeat on exit with banana #20")
	battle.free()


func results() -> void:
	var save := TestSave.new()
	save.best = 5
	save.final_best = 0
	save.pending = {"level": 6, "wave": 9}
	check(save.finish(6, true, 7) and save.complete and save.pending.is_empty(), "first victory completes campaign")
	check(not save.finish(6, true, 5) and save.final_best == 7, "lower score keeps history")
	save.finish(6, false, 0)
	check(save.final_best == 7, "defeat keeps history")
	save.finish(6, true, 13)
	check(save.final_best == 13, "higher score updates history")

extends SceneTree

const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Prep := preload("res://data/orchard_prep.gd")
const Animal := preload("res://scripts/battle/animal.gd")
const Modules := preload("res://scripts/battle/barn_modules.gd")
const PATH := "user://orchard_prep_fixture.cfg"

var checks := 0
var errors := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ", label)


func run() -> void:
	var legacy := ConfigFile.new()
	legacy.set_value("campaign", "cleared", 4)
	legacy.set_value("campaign", "final_best", 13)
	legacy.set_value("campaign", "wave_start", {"level": 5, "wave": 3, "coins": 97})
	legacy.save(PATH)
	var old := Save.new(PATH)
	check(old.best == 4 and old.final_best == 13 and old.pending.coins == 97 and old.total_stars() == 4,
		"old progress and checkpoint load with one star per clear")
	check(old.stars(4) == 1 and old.stars(5) == 0, "unplayed levels have no star")
	old.finish(1, true, 20)
	old.finish(1, true, 15)
	check(Save.new(PATH).stars(1) == 3, "lower replay keeps saved three stars")
	check(Prep.stars_for(true, 15) == 1 and Prep.stars_for(true, 16) == 2
		and Prep.stars_for(true, 20) == 3 and Prep.stars_for(false, 20) == 0, "star thresholds")

	DirAccess.remove_absolute(PATH)
	var fresh := Save.new(PATH)
	var opening := Battle.new()
	opening.setup(1, {})
	check(not opening.equip_module(&"bell"), "new campaign starts without modules")
	var won := play_opening(opening)
	check(won and opening.wave == 8, "first campaign level completed")
	check(fresh.finish(1, won, opening.bananas) and Prep.warehouse(fresh.best) == 1,
		"first clear unlocks the reinforced barn")
	opening.free()
	level_two(fresh)
	lockbox()
	var daily := Battle.new()
	var schedule: Dictionary = Battle.Data.LEVELS[1].duplicate()
	schedule.cash = 197
	daily.setup(2, {}, schedule, 6)
	check(daily.bananas == 20 and daily.coins == 197 and not daily.equip_module(&"bell"),
		"daily starts with rule-set funding, basic stock and no modules")
	daily.free()
	DirAccess.remove_absolute(PATH)
	print("Orchard prep: %d checks, %d failures" % [checks, errors])
	quit(int(errors > 0))


func play_opening(battle: Battle) -> bool:
	var positions := battle.ground.cells.keys()
	positions.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return coverage(battle.curve, a) > coverage(battle.curve, b))
	battle.speed = 2
	var last := -1
	for i in 20000:
		if battle.over:
			return battle.wave == 8
		if battle.wave != last:
			last = battle.wave
			for at: Vector2 in positions:
				if battle.can_build("dart"):
					battle.build_tower(at, "dart")
			for id: int in battle.towers:
				battle.upgrade(id)
			if last == 0:
				battle.start_wave()
		battle._physics_process(1.0 / 60.0)
	return false


func coverage(curve: Curve2D, point: Vector2) -> float:
	var score := 0.0
	for step in range(0, int(curve.get_baked_length()), 24):
		if point.distance_squared_to(curve.sample_baked(step)) < 192.0 ** 2:
			score += 2.0 - step / 1500.0
	return score


func level_two(save: Save) -> void:
	var battle := Battle.new()
	battle.setup(2, {}, {}, save.best)
	battle.checkpoint.connect(save.snapshot)
	var starting := battle.coins
	check(battle.equip_module(&"lockbox") and battle.coins == starting - 45, "lockbox costs 45")
	check(battle.equip_module(&"bell") and battle.coins == starting - 40, "swap refunds the full price")
	check(battle.equip_module(&"") and battle.coins == starting, "removal refunds the full price")
	battle.equip_module(&"bell")
	battle.start_wave()
	check(not battle.equip_module(&"lockbox") and save.pending.module_locked, "wave start locks loadout")
	battle.free()

	var resumed := Battle.new()
	var reloaded := Save.new(PATH)
	resumed.setup(2, reloaded.pending, {}, reloaded.best)
	check(resumed.coins == starting - 40 and resumed.modules.selected == &"bell"
		and resumed.modules.locked, "resume restores already-paid module")
	var triggers: Array[StringName] = []
	resumed.module_triggered.connect(func(key: StringName, _at: Vector2) -> void: triggers.append(key))
	resumed.start_wave()
	var mouse: Animal = resumed.animals[0]
	for i in 2400:
		resumed._physics_process(1.0 / 60.0)
		if mouse.returning:
			break
	check(triggers == [&"bell"] and mouse.carrying == 1 and is_equal_approx(mouse.slow, .25)
		and is_equal_approx(mouse.slow_left, 2), "first carrier gets 25 percent for two seconds")
	var barn: Vector2 = resumed.level.route.back()
	var cells := resumed.ground.cells.keys()
	cells.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return a.distance_squared_to(barn) < b.distance_squared_to(barn))
	var id := resumed.build_tower(cells[0], "dart")
	resumed.upgrade(id)
	for i in 120:
		resumed._physics_process(1.0 / 60.0)
		if not resumed.animals.has(mouse):
			break
	check(mouse.health == 0 and resumed.recovered > 0 and triggers.size() == 1,
		"slowed carrier was intercepted and bananas returned")
	resumed.free()


func lockbox() -> void:
	var barn := Modules.new()
	barn.setup({}, 1)
	barn.equip(&"lockbox", 180)
	var mouse := Animal.new("mouse", Vector2.ZERO)
	var bear := Animal.new("bear", Vector2.ZERO)
	var beetle := Animal.new("beetle", Vector2.ZERO)
	check(not barn.take(mouse, 20) and mouse.carrying == 1, "lockbox excludes mouse")
	check(not barn.take(bear, 20) and bear.carrying == 5, "lockbox excludes bear")
	check(not barn.take(beetle, 1), "one remaining banana does not spend lockbox")
	check(barn.take(beetle, 20) and beetle.carrying == 1, "lockbox prevents one bunch")
	check(not barn.take(beetle, 20) and beetle.carrying == 2, "later animals in wave take normal amount")
	barn.equip(&"bell", 180)
	barn.spent = false
	beetle.apply_slow(.45)
	beetle.slow_left = .4
	check(barn.take(beetle, 20) and is_equal_approx(beetle.slow, .45) and beetle.slow_left == 2,
		"bell refreshes duration and keeps stronger net slow")

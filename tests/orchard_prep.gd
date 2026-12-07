extends SceneTree

const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Prep := preload("res://data/orchard_prep.gd")
const Animal := preload("res://scripts/battle/animal.gd")
const Modules := preload("res://scripts/battle/barn_modules.gd")
const Wallet := preload("res://scripts/save/orchard_wallet.gd")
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
	check(old.warehouse_tier == 2, "legacy progress preserves the unlocked warehouse")
	old.finish(1, true, 20)
	old.finish(1, true, 15)
	check(Save.new(PATH).stars(1) == 3, "lower replay keeps saved three stars")
	check(Prep.stars_for(true, 15) == 1 and Prep.stars_for(true, 16) == 2
		and Prep.stars_for(true, 20) == 3 and Prep.stars_for(false, 20) == 0, "star thresholds")

	DirAccess.remove_absolute(PATH)
	var fresh := Save.new(PATH)
	check(fresh.warehouse_tier == 0 and not fresh.upgrade_warehouse(), "new save cannot skip the first tier")
	var opening := Battle.new()
	opening.setup(1, {})
	check(not opening.equip_module(&"bell"), "new campaign starts without modules")
	var won := play_opening(opening)
	check(won and opening.wave == 8, "first campaign level completed")
	check(fresh.finish(1, won, opening.bananas) and Prep.warehouse(fresh.best) == 1,
		"first clear unlocks the reinforced barn")
	check(fresh.upgrade_warehouse() and Save.new(PATH).warehouse_tier == 1 and not fresh.upgrade_warehouse(),
		"reinforcement persists, and the final tier requires level four")
	opening.free()
	level_two(fresh)
	lockbox()
	var daily := Battle.new()
	var schedule: Dictionary = Battle.Data.LEVELS[1].duplicate()
	schedule.cash = 197
	daily.setup(2, {}, schedule, 6, 2)
	check(daily.bananas == 20 and daily.coins == 197 and not daily.equip_module(&"bell"),
		"daily starts with rule-set funding, basic stock and no modules")
	daily.free()
	capacity(fresh)
	wallet()
	check_in_history()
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
	battle.setup(2, {}, {}, save.best, save.warehouse_tier)
	check(battle.bananas == 24 and battle.capacity == 24, "reinforced warehouse starts full at 24")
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
	resumed.setup(2, reloaded.pending, {}, reloaded.best, 2)
	check(resumed.bananas == 24 and resumed.capacity == 24 and resumed.warehouse_tier == 1,
		"resuming after a later upgrade restores the original warehouse and capacity")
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


func capacity(save: Save) -> void:
	var old := Battle.new()
	old.setup(3, {"bananas": 16, "escaped": 4, "wave": 2}, {}, 4, 2)
	check(old.capacity == 20 and old.bananas == 16 and old.escaped == 4,
		"legacy in-progress battle keeps its original banana budget")
	old.free()
	save.finish(4, true, 20, 20, "four-level-clear")
	check(not save.upgrade_warehouse(), "final warehouse checks permanent gold balance")
	save.check_in("2026-12-05")
	save.check_in("2026-12-06")
	save.check_in("2026-12-07")
	check(save.upgrade_warehouse() and Save.new(PATH).warehouse_tier == 2,
		"clearing level four allows buying the 28-stock warehouse upgrade")
	var station := Battle.new()
	station.setup(5, {}, {}, 4, save.warehouse_tier)
	check(station.capacity == 28 and station.bananas == 28, "station starts with 28 bananas")
	station.free()
	check(Prep.stars_for(true, 19, 24) == 1 and Prep.stars_for(true, 20, 24) == 2
		and Prep.stars_for(true, 24, 24) == 3 and Prep.stars_for(true, 23, 28) == 2
		and Prep.stars_for(true, 28, 28) == 3, "star boundaries scale with warehouse capacity")
	save.finish(2, true, 24, 24)
	check(Save.new(PATH).stars(2) == 3, "full upgraded warehouse awards and persists three stars")
	var rule := Battle.new()
	rule.rule_id = &"bridges"
	rule.setup(4, {}, {}, 6, 2)
	check(rule.capacity == 20 and rule.bananas == 20 and not rule.equip_module(&"bell"),
		"rule challenges have fixed stock and modules")
	rule.free()
	var defeat := Battle.new()
	defeat.setup(5, {"bananas": 0, "escaped": 27, "wave": 0, "capacity": 28, "warehouse_tier": 2}, {}, 4, 2)
	var carrier := Animal.new("mouse", defeat.level.route[0])
	carrier.distance = 1.0
	carrier.returning = true
	carrier.carrying = 1
	defeat.animals.append(carrier)
	defeat.active = true
	defeat._physics_process(1.0 / 60.0)
	check(defeat.over and defeat.escaped == 28, "defeat occurs only when all 28 are escaped")
	defeat.free()


func wallet() -> void:
	DirAccess.remove_absolute(PATH)
	var save := Save.new(PATH)
	check(save.wallet.balance == Wallet.START, "new profile receives starter gold")
	check(save.check_in("2026-12-01") == 45 and save.check_in("2026-12-01") == 0,
		"Shanghai check-in pays only once per day")
	check(save.check_in("2026-11-30") == 0 and save.check_in("2026-12-02") == 45
		and save.check_in("2026-12-03") == 75, "check-in rejects earlier dates and rewards three days")
	var funds := save.wallet.balance
	check(not save.buy_appearance(&"roof", &"dart_feather") and save.wallet.balance == funds,
		"shop rejects cross-slot purchases")
	check(save.buy_appearance(&"dart", &"dart_feather") and save.wallet.balance == funds - 55,
		"new monkey accessory charges permanent gold and equips")
	check(not save.buy_appearance(&"dart", &"dart_feather"), "owned accessory is never charged twice")
	check(save.equip_bamboo_set() and save.wallet.balance == funds - 55 - 145,
		"warehouse bundle charges the discounted price")
	check(save.equip_bamboo_set() and save.wallet.balance == funds - 55 - 145,
		"equipping an owned bundle costs nothing")
	var reloaded := Save.new(PATH)
	check(reloaded.wallet.balance == save.wallet.balance and reloaded.owns(&"dart_feather")
		and reloaded.appearance[&"lamp"] == &"jade_lamp" and not reloaded.wallet.can_check_in("2026-12-03"),
		"gold, purchases, equipment and claimed day persist across load")
	check(reloaded.wallet.check_in_status("2026-12-01") == Wallet.CheckInStatus.CLAIMED
		and reloaded.wallet.check_in_status("2026-12-04") == Wallet.CheckInStatus.MISSED,
		"check-in dates persist independently of the transaction list")
	var battle := Battle.new()
	battle.setup(1, {})
	var opening_cash := battle.coins
	battle.checkpoint.connect(reloaded.snapshot)
	battle.start_wave()
	var resumed := Battle.new()
	var on_disk := Save.new(PATH)
	resumed.setup(1, on_disk.pending)
	check(battle.match_id != "" and battle.match_id == resumed.match_id
		and resumed.coins == opening_cash, "battle identity survives reload without changing match cash")
	var start := on_disk.wallet.balance
	on_disk.finish(1, true, 20, 20, resumed.match_id)
	check(on_disk.wallet.balance == start + 105 and on_disk.stars(1) == 3,
		"campaign pays win and improvement once")
	var after := Save.new(PATH)
	after.finish(1, true, 20, 20, resumed.match_id)
	check(after.wallet.balance == start + 105, "repeated settlement is harmless after reload")
	check(after.reward_other_match("sample-daily", false) == 20
		and after.reward_other_match("sample-rule", true, true) == 100
		and after.reward_other_match("sample-rule", true, true) == 0,
		"daily defeat and first rule completion reward the same permanent balance")
	battle.free()
	resumed.free()


func check_in_history() -> void:
	var legacy := ConfigFile.new()
	legacy.set_value("orchard", "wallet", {"last_check_in": "2026-03-01", "streak": 3})
	legacy.save(PATH)
	var old := Save.new(PATH)
	check(old.wallet.check_in_status("2026-02-27") == Wallet.CheckInStatus.CLAIMED
		and old.wallet.check_in_status("2026-02-28") == Wallet.CheckInStatus.CLAIMED
		and old.wallet.check_in_status("2026-03-01") == Wallet.CheckInStatus.CLAIMED,
		"legacy consecutive days are recovered across month boundaries")
	check(old.wallet.check_in_status("2026-02-26") == Wallet.CheckInStatus.MISSED
		and old.wallet.check_in_status("2026-02-25") == Wallet.CheckInStatus.UNKNOWN,
		"legacy unknown days are distinct from a confirmed missed day")
	check(old.wallet.streak_on("2026-03-02") == 3 and old.wallet.streak_on("2026-03-03") == 0
		and old.check_in("2026-03-03") == 45, "missed days reset the check-in streak")
	check(Save.new(PATH).wallet.check_in_status("2026-02-25") == Wallet.CheckInStatus.UNKNOWN,
		"legacy history boundary survives future check-ins")
	check(Wallet.days_before("2024-03-01", 1) == "2024-02-29"
		and Wallet.days_before("2026-01-02", 29) == "2025-12-04",
		"calendar covers leap day and crosses year boundaries")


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

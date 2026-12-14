extends SceneTree

const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Garden := preload("res://data/daily_garden.gd")
const Daily := preload("res://scripts/services/daily_config.gd")
const Scores := preload("res://scripts/save/daily_scores.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Result := preload("res://scripts/ui/battle_result.gd")
const Regions := preload("res://scripts/services/device_regions.gd")
const SCORE_PATH := "user://daily_garden_test.cfg"
const SAVE_PATH := "user://daily_garden_save_test.cfg"

var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(valid: bool, label: String) -> void:
	checks += 1
	if not valid:
		failures += 1
		printerr("FAIL ", label)


func run() -> void:
	check(Regions.find(31.230, 121.474) == "上海市" and Regions.find(23.129, 113.264) == "广东省",
		"offline location resolves municipalities and provinces by name")
	check(Regions.find(30.572, 104.067) == "四川省" and Regions.find(0.0, -140.0).is_empty(),
		"offline location resolves an inland province and leaves ocean locations unnamed")
	var levels: Array[int] = []
	for date in ["2026-12-06", "2026-12-07", "2026-12-08"]:
		var plan := Garden.schedule(date)
		levels.append(plan.level_id)
		check(plan.built_in and plan == Garden.schedule(date) and not Daily.parse(plan, date).is_empty(),
			"stable valid built-in schedule for " + date)
		var battle := Battle.new()
		battle.setup(plan.level_id, {}, Daily.battle_level(plan))
		check(battle.coins == plan.initial_coins and battle.level.waves.size() == 6 and battle.capacity == 20,
			"the daily battle uses its own funding, waves and warehouse")
		battle.free()
	check(levels.has(1) and levels.has(2) and levels.has(3), "three consecutive days rotate through all three maps")
	rewards()
	print("Daily garden: %d checks, %d failures" % [checks, failures])
	quit(int(failures > 0))


func rewards() -> void:
	DirAccess.remove_absolute(SCORE_PATH)
	DirAccess.remove_absolute(SAVE_PATH)
	var scores := Scores.new(SCORE_PATH)
	var save := Save.new(SAVE_PATH)
	save.finish(1, true, 20)
	save.snapshot({"level": 2, "wave": 2, "coins": 111})
	var balance := save.wallet.balance
	var plan := Garden.schedule("2026-12-07")
	scores.record(plan.date, plan.config_version, 19)
	var battle := Battle.new()
	battle.setup(plan.level_id, {}, Daily.battle_level(plan))
	battle.over = true
	battle.bananas = 17
	var report := Result.record(battle, true, save, plan, scores, null)
	check(report.best == 17 and report.bonus and report.gold == 60 and save.wallet.balance == balance + 60,
		"daily victory updates the built-in record and awards gold")
	var reopened := Scores.new(SCORE_PATH)
	check(reopened.best(plan.date, plan.config_version) == 19
		and reopened.best(plan.date, plan.config_version, true) == 17,
		"online and built-in records survive reload in separate sections")
	check(Result.record(battle, true, save, plan, scores, null).gold == 0,
		"repeated settlement of the same match does not grant gold")
	var reloaded := Save.new(SAVE_PATH)
	check(reloaded.best == 1 and reloaded.total_stars() == 3 and reloaded.pending.coins == 111,
		"daily victory leaves the campaign stars and checkpoint intact")
	battle.free()
	DirAccess.remove_absolute(SCORE_PATH)
	DirAccess.remove_absolute(SAVE_PATH)

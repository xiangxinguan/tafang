extends SceneTree

const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Scores := preload("res://scripts/save/rule_scores.gd")
const Result := preload("res://scripts/ui/battle_result.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Rules := preload("res://data/rule_challenges.gd")
const ScorePath := "user://rule_challenges_fixture.cfg"
const CampaignPath := "user://rule_campaign_fixture.cfg"

var checks := 0
var failed := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL ", label)


func run() -> void:
	DirAccess.remove_absolute(ScorePath)
	DirAccess.remove_absolute(CampaignPath)
	var scores := Scores.new(ScorePath)
	var save := Save.new(CampaignPath)
	save.finish(1, true, 20)
	var before := FileAccess.get_file_as_bytes(CampaignPath)
	bridges(scores, save)
	mist(scores, save)
	bear(scores, save)
	check(FileAccess.get_file_as_bytes(CampaignPath) == before and save.total_stars() == 3,
		"three challenge modes leave campaign progress byte for byte")
	var reopened := Scores.new(ScorePath)
	check(reopened.best(&"bridges").completed and reopened.best(&"mist").completed
		and reopened.best(&"bear").completed, "all three independent completions persist")
	check(reopened.plaque == &"mist" and reopened.appearance({}).plaque == &"mist", "earned plaque restored")
	DirAccess.remove_absolute(ScorePath)
	DirAccess.remove_absolute(CampaignPath)
	print("Rule challenges: %d checks, %d failures" % [checks, failed])
	quit(failed)


func fixture(key: StringName) -> Battle:
	var battle := Battle.new()
	battle.rule_id = key
	battle.setup(Rules.MODES[key].level, {"coins": 1000})
	return battle


func bridges(scores: Scores, save: Save) -> void:
	var battle := fixture(&"bridges")
	var spots := battle.ground.cells.keys()
	var first := battle.build_tower(spots[0], "dart")
	for i in range(1, 4):
		battle.build_tower(spots[i], "dart")
	check(battle.towers.size() == 4 and battle.tower_limit_reached(), "four simultaneous towers allowed")
	var cash := battle.coins
	check(battle.build_tower(spots[4], "dart") == -1 and battle.coins == cash, "fifth tower blocked before debit")
	battle.sell(first)
	check(battle.build_tower(spots[4], "dart") >= 0 and battle.towers.size() == 4, "sale frees one slot")
	check(not Result.record(battle, false, save, {}, null, scores).passed, "bridge loss does not meet rule")
	check(Result.record(battle, true, save, {}, null, scores).first, "bridge win earns plaque")
	battle.free()


func mist(scores: Scores, save: Save) -> void:
	var battle := fixture(&"mist")
	battle.recovered = 5
	var near := Result.record(battle, true, save, {}, null, scores)
	check(not near.passed and near.best.recovered == 5 and not scores.equip_plaque(&"mist"),
		"five recoveries on a win record progress without unlocking the plaque")
	battle.recovered = 6
	check(not Result.record(battle, false, save, {}, null, scores).passed, "six recoveries still require victory")
	check(Result.record(battle, true, save, {}, null, scores).first and scores.equip_plaque(&"mist"),
		"winning with six recoveries unlocks the plaque")
	check(not Result.record(battle, true, save, {}, null, scores).first, "subsequent win has no repeat unlock")
	battle.free()


func bear(scores: Scores, save: Save) -> void:
	var battle := fixture(&"bear")
	var warnings: Array[Vector2] = []
	battle.bear_warned.connect(func(at: Vector2) -> void: warnings.append(at))
	battle._spawn("bear")
	var boss := battle.animals[0]
	battle._hit(boss, 29, true)
	check(boss.health == 31 and warnings.is_empty(), "above half health stays in normal movement")
	battle._hit(boss, 1, true)
	check(boss.health == 30 and warnings.size() == 1 and boss.rush.phase == Battle.Animal.Rush.Phase.WINDUP,
		"half-health hit starts one windup")
	var length := battle.curve.get_baked_length()
	var delta := 1.0 / 60.0
	for i in 48:
		boss.advance(delta, battle.curve, length)
	check(is_zero_approx(boss.distance) and boss.rush.phase == Battle.Animal.Rush.Phase.RUSH,
		"48 ticks of windup and no movement")
	boss.apply_slow(.45)
	for i in 90:
		boss.advance(delta, battle.curve, length)
	var rush_length: float = 1.1 * 64.0 * 2.2 * .55 * 1.5
	check(absf(boss.distance - rush_length) < .002 and boss.rush.phase == Battle.Animal.Rush.Phase.SPENT,
		"90 rush ticks and the strongest existing slow multiply")
	battle._hit(boss, 1, true)
	boss.advance(.6, battle.curve, length)
	check(warnings.size() == 1 and absf(boss.distance - rush_length - 1.1 * 64.0 * (.6 - .45 * .5)) < .002,
		"normal pace restored and later hits do not restart the rush")
	check(not Result.record(battle, false, save, {}, null, scores).passed
		and Result.record(battle, true, save, {}, null, scores).first, "bear challenge scores loss and win separately")
	battle.free()
	var campaign := Battle.new()
	campaign.setup(6, {})
	campaign._spawn("bear")
	campaign._hit(campaign.animals[0], 35, true)
	check(campaign.animals[0].rush == null, "campaign bear keeps base behavior")
	campaign.free()

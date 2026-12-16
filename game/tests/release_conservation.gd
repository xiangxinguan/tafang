extends SceneTree

const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Rules := preload("res://data/rule_challenges.gd")
const Daily := preload("res://scripts/services/daily_config.gd")
const STOCK := Battle.Data.BANANAS
const TICK := 1.0 / 60.0

class Cargo:
	var taken := 0
	var returned := 0
	var escaped := 0
	var result: Array[bool] = []

	func _init(battle: Battle) -> void:
		battle.cargo_taken.connect(func(_at: Vector2, amount: int) -> void: taken += amount)
		battle.bananas_returned.connect(func(_at: Vector2, _to: Vector2, amount: int) -> void: returned += amount)
		battle.cargo_escaped.connect(func(_at: Vector2, amount: int) -> void: escaped += amount)
		battle.settled.connect(func(won: bool) -> void: result.append(won))

var checked := 0
var failed := 0
var saw_return := false
var saw_escape := false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	for id in range(1, Battle.Data.LEVELS.size() + 1):
		matchup("campaign-%d" % id, id, true)
	matchup("campaign-defeat", 1, false)
	for key: StringName in Rules.MODES:
		matchup(String(key) + "-clear", Rules.MODES[key].level, true, key)
		matchup(String(key) + "-defeat", Rules.MODES[key].level, false, key)
	var daily := Daily.battle_level({"level_id": 2, "initial_coins": 192, "waves": [{"mouse": 4}, {"mouse": 5, "weasel": 2}]})
	matchup("daily", 2, true, &"", daily)
	check(saw_return and saw_escape, "sample matches exercise both recovery and escape")
	print("Banana conservation: %d checks, %d failures" % [checked, failed])
	quit(failed)


func match_up_result(label: String, battle: Battle, cargo: Cargo, defend: bool) -> void:
	check(cargo.result == [defend], label + " settles once with expected outcome")
	check(battle.bananas + cargo.escaped == STOCK and cargo.escaped == battle.escaped,
		label + " warehouse + escaped = 20")
	check(cargo.taken - cargo.returned == cargo.escaped and cargo.returned == battle.recovered,
		label + " taken - returned = escaped")
	if battle.rule_id != &"":
		check(Rules.reached(battle.rule_id, cargo.result == [true], battle.recovered) == defend,
			label + " independent rule result")
	saw_return = saw_return or cargo.returned > 0
	saw_escape = saw_escape or cargo.escaped > 0
	print("%s: wave=%d, warehouse=%d, taken=%d, returned=%d, escaped=%d" %
		[label, battle.wave, battle.bananas, cargo.taken, cargo.returned, cargo.escaped])


func matchup(label: String, id: int, defend: bool, rule := &"", daily: Dictionary = {}) -> void:
	var battle := Battle.new()
	battle.rule_id = rule
	battle.setup(id, {}, daily)
	var cargo := Cargo.new(battle)
	var spots := battle.ground.cells.keys()
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return coverage(battle.curve, a) > coverage(battle.curve, b))
	var wait_for_cargo := rule == &"mist"
	var fitted_wave := -1
	battle.speed = 2
	battle.start_wave()
	for _tick in 60000:
		if battle.over:
			break
		if wait_for_cargo and STOCK - battle.bananas - battle.escaped >= 9:
			wait_for_cargo = false
		if defend and not wait_for_cargo and fitted_wave != battle.wave:
			fitted_wave = battle.wave
			if id == 6 and rule == &"" and daily.is_empty() and not battle.king_built:
				battle.build_tower(spots[0], "king")
			for at: Vector2 in spots:
				if battle.can_build("dart") and battle.space_free(at):
					battle.build_tower(at, "dart")
			for tower: int in battle.towers:
				battle.upgrade(tower)
		battle._physics_process(TICK)
	match_up_result(label, battle, cargo, defend)
	battle.free()


func coverage(curve: Curve2D, at: Vector2) -> float:
	var value := 0.0
	for offset in range(0, int(curve.get_baked_length()), 24):
		if at.distance_squared_to(curve.sample_baked(offset)) < 192.0 ** 2:
			value += 2.0 - offset / 1500.0
	return value


func check(ok: bool, label: String) -> void:
	checked += 1
	if not ok:
		failed += 1
		printerr("FAIL ", label)

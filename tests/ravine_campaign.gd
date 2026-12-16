extends SceneTree

const Data := preload("res://data/campaign.gd")
const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Animal := preload("res://scripts/battle/animal.gd")
const Fire := preload("res://scripts/battle/tower_fire.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Route := preload("res://data/battle_route.gd")

class TestSave extends Save:
	func _write() -> void:
		pass

var errors := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL ", label)


func run() -> void:
	advanced_towers()
	for id in range(1, Data.LEVELS.size() + 1):
		pressure(id)
	for id in range(1, Data.LEVELS.size() + 1):
		check(Data.introduced_animals(id) == [Data.ANIMALS[id - 1]],
			"stage %d lists its first-time animal even when it arrives in a later wave" % id)
	var progress := TestSave.new()
	progress.best = 3
	progress.pending = {}
	for id in [4, 5, 6]:
		var battle := Battle.new()
		root.add_child(battle)
		battle.setup(id, {})
		var count := 0
		for row: Array in battle.level.waves:
			count += Data.wave_order(row).size()
		check(count == [126, 165, 185][id - 4], "wave population")
		var path := Route.rounded(PackedVector2Array(battle.level.route))
		check(absf(battle.curve.get_baked_length() - Route.length(path)) < 2.0, "route length")
		var kind: String = Data.TOWERS[id - 1]
		check(battle.can_build(kind), "new tower available in its own level")
		var won := play(battle, "crossbow" if id == 6 else "dart")
		check(won, "offline victory in level %d" % id)
		check(progress.finish(id, won, battle.bananas), "first clear advances saved progress")
		print("%s: %d animals, %d waves cleared, %d bananas" %
			[battle.level.name, count, battle.wave, battle.bananas])
		battle.free()
	check(progress.complete and progress.final_best > 0, "all six clears and final score recorded")
	print("Ravine campaign: %d failures" % errors)
	quit(int(errors > 0))


func pressure(id: int) -> void:
	var basic := Battle.new()
	basic.setup(id, {})
	var cleared := play(basic, "fixed")
	check(not cleared and basic.escaped == basic.capacity, "two starter towers cannot coast through %d" % id)
	var strong := Battle.new()
	strong.setup(id, {})
	var strategy := "king" if id == 6 else ("crossbow" if id >= 4 else "dart")
	check(play(strong, strategy) and strong.bananas == strong.capacity, "three stars reachable in %d" % id)
	print("Level %d: two starters %d, active %s %d" % [id, basic.bananas, strategy, strong.bananas])
	basic.free()
	strong.free()
	var replay := Battle.new()
	replay.setup(id, {"wave": Data.LEVELS[id - 1].waves.size() - 1})
	replay.start_wave()
	var mouse := replay.animals[0]
	check(mouse.health > Data.campaign_stats(id, 0, "mouse").hp and mouse.stats.hp == mouse.health,
		"resumed final wave has stronger enemies")
	check(mouse.stats.speed > Data.ENEMIES.mouse.speed, "campaign pace increased")
	check(mouse.stats.loaded > Data.ENEMIES.mouse.loaded and mouse.stats.loaded <= mouse.stats.speed,
		"loaded speed stays bounded")
	replay.free()
	var challenge := Battle.new()
	challenge.setup(id, {}, Data.LEVELS[id - 1].duplicate())
	challenge.start_wave()
	check(challenge.animals[0].stats == Data.ENEMIES.mouse and challenge.level.interval == Data.LEVELS[id - 1].interval,
		"custom schedules keep base stats and intervals")
	challenge.free()


func play(battle: Battle, strategy := "dart") -> bool:
	var spots := battle.ground.cells.keys()
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return coverage(battle.curve, a) > coverage(battle.curve, b))
	var last := -1
	var elapsed := 0
	battle.speed = 2
	for i in 90000:
		if battle.over:
			break
		if battle.wave != last:
			last = battle.wave
			elapsed = 0
			if strategy == "fixed" and last == 0:
				for at: Vector2 in spots.slice(0, 2):
					battle.build_tower(at, "dart")
			elif strategy == "dart":
				for at: Vector2 in spots:
					if battle.can_build("dart") and battle.space_free(at):
						battle.build_tower(at, "dart")
				for id: int in battle.towers:
					battle.upgrade(id)
			if last == 0:
				battle.start_wave()
		if battle.active and strategy in ["crossbow", "king"]:
			# Reinvest every four game seconds, including during the wave.
			if elapsed % 240 == 0:
				reinvest(battle, spots, strategy)
			elapsed += battle.speed
			if battle.animals.size() >= 7 and battle.can_use_command():
				battle.use_command()
		battle._physics_process(1.0 / 60.0)
	return battle.over and battle.wave == battle.level.waves.size()


func reinvest(battle: Battle, spots: Array, strategy: String) -> void:
	for id: int in battle.towers:
		battle.upgrade(id)
	for at: Vector2 in spots:
		if not battle.space_free(at):
			continue
		var kind := "king" if strategy == "king" and not battle.king_built else "crossbow"
		var built := battle.build_tower(at, kind)
		if built < 0:
			break
		battle.upgrade(built)


func coverage(curve: Curve2D, at: Vector2) -> float:
	var score := 0.0
	for offset in range(0, int(curve.get_baked_length()), 24):
		if at.distance_squared_to(curve.sample_baked(offset)) < 192 * 192:
			score += 2.0 - offset / 1500.0
	return score


func advanced_towers() -> void:
	var armored := Animal.new("beetle", Vector2(50, 0))
	armored.damage(4)
	check(armored.health == 7, "normal damage honors armor")
	armored.damage(4, true)
	check(armored.health == 3, "crossbow bypasses armor")
	var animals: Array[Animal] = []
	for i in 5:
		var enemy := Animal.new("raccoon", Vector2(10 + i * 100, 0))
		enemy.distance = 1000.0 - i
		animals.append(enemy)
	var tower := {"kind": "drum", "position": Vector2.ZERO, "upgraded": false}
	var chain: Array = Fire.attack(tower, animals).targets
	check(chain.size() == 3 and chain[0] == animals[0] and chain[2] == animals[2], "three distinct chain targets")
	tower.upgraded = true
	check(Fire.attack(tower, animals).targets == animals.slice(0, 4), "upgraded chain reaches four")
	tower.kind = "king"
	var hit := Fire.attack(tower, animals)
	check(hit.targets.is_empty() and hit.staff.damage == 4 and hit.staff.center == hit.target.position,
		"king throws a staff without immediate damage")

	var battle := Battle.new()
	root.add_child(battle)
	battle.setup(6, {"coins": 600})
	var first: Vector2 = battle.ground.cells.keys()[0]
	var second: Vector2 = battle.ground.cells.keys()[1]
	var id := battle.build_tower(first, "king")
	check(id >= 0 and battle.build_tower(second, "king") < 0, "one king allowed per match")
	battle.sell(id)
	check(battle.king_built and not battle.can_build("king") and battle.coins == 534, "king cap persists after sale")
	battle.free()
	battle = Battle.new()
	root.add_child(battle)
	battle.setup(3, {"coins": 600})
	check(not battle.can_build("crossbow"), "replayed early stage caps tower choices")
	battle.free()

extends SceneTree

const Data := preload("res://data/campaign.gd")
const Tactics := preload("res://data/tower_tactics.gd")
const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Animal := preload("res://scripts/battle/animal.gd")
const Aim := preload("res://scripts/battle/tower_fire.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Main := preload("res://scenes/main.tscn")
const Screen := preload("res://scripts/ui/battle_screen.gd")
const Daily := preload("res://scripts/services/daily_config.gd")
const SAVE_PATH := "user://tower_tactics_test.cfg"
const TICK := 1.0 / 60.0

var checks := 0
var failed := 0


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	targeting()
	training()
	command()
	campaign_battle()
	await controls()
	print("Tower tactics: %d checks, %d failures" % [checks, failed])
	quit(failed)


func targeting() -> void:
	var nearest := Animal.new("mouse", Vector2(10, 0))
	var loaded := Animal.new("mouse", Vector2(72, 0))
	loaded.returning = true
	loaded.carrying = 1
	loaded.distance = 440
	var first := Animal.new("weasel", Vector2(40, 0))
	first.distance = 500
	var strong := Animal.new("beetle", Vector2(63, 0))
	strong.distance = 430
	var outside := Animal.new("bear", Vector2(81, 0))
	outside.distance = 600
	var animals: Array[Animal] = [outside, nearest, loaded, first, strong]
	check(Aim.pick(animals, Vector2.ZERO, 80) == loaded, "legacy target prioritizes stolen bananas")
	check(Aim.pick(animals, Vector2.ZERO, 80, Tactics.VANGUARD) == first, "vanguard intercepts the inbounds")
	check(Aim.pick(animals, Vector2.ZERO, 80, Tactics.STRONG) == strong, "strong excludes enemies outside range")
	check(Aim.pick(animals, Vector2.ZERO, 80, Tactics.NEAREST) == nearest, "nearest uses map distance")
	nearest.health = 0
	check(Aim.pick(animals, Vector2.ZERO, 80, Tactics.NEAREST) == first, "nearest skips dead animals")


func training() -> void:
	var battle := Battle.new()
	battle.setup(2, {"coins": 420})
	var at: Vector2 = battle.ground.cells.keys()[0]
	var id := battle.build_tower(at, "dart")
	check(not battle.specialize(id, Tactics.POWER), "base upgrade is required")
	check(battle.upgrade(id) and battle.set_priority(id, Tactics.STRONG), "base upgrade and priority can coexist")
	check(not battle.set_priority(id, &"unknown"), "invalid priority is rejected")
	var save := Save.new(SAVE_PATH)
	battle.checkpoint.connect(save.snapshot)
	var price := Data.specialization_price("dart")
	var cash := battle.coins
	battle.coins = price - 1
	check(not battle.specialize(id, Tactics.CONTROL), "cannot train with insufficient funds")
	battle.coins = cash
	check(battle.specialize(id, Tactics.CONTROL) and battle.coins == cash - price, "specialization spends shells once")
	check(not battle.specialize(id, Tactics.POWER), "second specialization is rejected")
	var restored := Battle.new()
	restored.setup(2, Save.new(SAVE_PATH).pending)
	var tower: Dictionary = restored.towers.get(id, {})
	check(tower.get("priority") == Tactics.STRONG and tower.get("specialization") == Tactics.CONTROL,
		"fresh save reader restores targeting and specialization")
	check(restored.coins == battle.coins, "restore retains the price paid")
	var base_range := Data.tower_range("dart")
	var target := Animal.new("beetle", at + Vector2(base_range + 1, 0))
	var animals: Array[Animal] = [target]
	var standard := {"kind": "dart", "upgraded": true, "position": at}
	check(Aim.attack(standard, animals).is_empty(), "base upgrade keeps original range")
	animals.append(Animal.new("mouse", at + Vector2(8, 0)))
	var attack := Aim.attack(tower, animals)
	check(attack.get("target") == target and is_equal_approx(target.slow, Tactics.CONTROL_SLOW),
		"the real attack uses both its chosen target policy and its control range")
	var power := {"kind": "crossbow", "upgraded": true, "position": at, "specialization": Tactics.POWER}
	check(Aim.attack(power, animals).get("damage") == 8, "power increases crossbow damage")
	var net := {"kind": "net", "upgraded": true, "position": at, "specialization": Tactics.CONTROL,
		"priority": Tactics.STRONG}
	Aim.attack(net, animals)
	check(is_equal_approx(target.slow, Tactics.CONTROL_NET_SLOW), "control improves the net's own slow")
	var refund := roundi((int(Data.MONKEYS.dart.cost) + int(Data.MONKEYS.dart.upgrade) + price) * 0.70)
	var balance := restored.coins
	restored.sell(id)
	check(restored.coins == balance + refund and restored.space_free(at), "refund includes training and frees tile")
	restored.free()
	battle.free()


func command() -> void:
	var battle := Battle.new()
	battle.setup(3, {"wave": 2})
	check(battle.command_charges == 1 and not battle.use_command(), "old save grants one charge, usable in a wave")
	battle.start_wave()
	var animal := battle.animals[0]
	check(battle.use_command() and battle.command_charges == 0, "command spends a charge on current enemies")
	animal.apply_slow(0.20)
	animal.advance(1.0, battle.curve, battle.curve.get_baked_length())
	check(is_equal_approx(animal.distance, float(animal.stats.speed) * Data.GRID * 0.50),
		"command and tower slows use the stronger effect")
	animal.advance(3.0, battle.curve, battle.curve.get_baked_length())
	check(animal.command_left == 0.0 and animal.slow == 0.0, "both timers expire")
	battle._step(TICK)
	battle._spawn("mouse")
	check(battle.animals.back().command_left == 0.0, "animals arriving later are unaffected")
	battle.animals.clear()
	while not battle._queue.is_empty():
		battle._queue.advance(battle.level.interval)
	var snapshots: Array[Dictionary] = []
	battle.checkpoint.connect(func(snapshot: Dictionary) -> void: snapshots.append(snapshot))
	battle._step(TICK)
	check(battle.wave == 3 and battle.command_charges == 1, "third wave completion recharges one use")
	check(not snapshots.is_empty() and snapshots.back().get("command_charges") == 1, "recharge enters the checkpoint")
	battle.free()

	var stocked := Battle.new()
	stocked.setup(3, {"command_charges": 2})
	stocked.start_wave()
	stocked.pause(true)
	check(not stocked.use_command(), "paused battles reject command")
	stocked.pause(false)
	check(stocked.use_command() and not stocked.use_command() and stocked.command_charges == 1,
		"a second charge cannot be spent until the current command ends")
	stocked.wave = 2
	stocked.command_charges = 2
	while not stocked._queue.is_empty():
		stocked._queue.advance(stocked.level.interval)
	stocked.animals.clear()
	stocked._step(TICK)
	check(stocked.command_charges == 2, "third wave completion obeys the charge cap")
	stocked.free()

	var daily := Battle.new()
	daily.setup(3, {}, Daily.battle_level({"level_id": 3, "initial_coins": 300, "waves": [{"mouse": 4}]}))
	var rule := Battle.new()
	rule.rule_id = &"bear"
	rule.setup(6, {})
	var first := Battle.new()
	first.setup(1, {})
	check(not daily.specializations_enabled and not rule.specializations_enabled and not first.specializations_enabled,
		"training unlocks in main campaign from stage two")
	check(not daily.command_enabled and not rule.command_enabled and not first.command_enabled,
		"command unlocks in main campaign from stage three")
	for match_state in [daily, rule, first]:
		match_state.free()


func campaign_battle() -> void:
	var battle := Battle.new()
	battle.setup(3, {})
	battle.speed = 2
	var lead := battle.build_tower(Vector2(484, 309), "dart")
	battle.upgrade(lead)
	battle.set_priority(lead, Tactics.VANGUARD)
	var spots := [Vector2(100, 245), Vector2(548, 245), Vector2(548, 309), Vector2(356, 437), Vector2(100, 181)]
	var uses: Array[int] = []
	var outcomes: Array[bool] = []
	battle.settled.connect(func(won: bool) -> void: outcomes.append(won))
	var last_wave := -1
	battle.start_wave()
	for frame in 60000:
		if battle.over:
			break
		if last_wave != battle.wave:
			last_wave = battle.wave
			if battle.wave >= 2:
				battle.specialize(lead, Tactics.CONTROL)
			for at: Vector2 in spots:
				var id := battle.tower_at(at)
				if id == -1:
					id = battle.build_tower(at, "dart")
				if id >= 0:
					battle.upgrade(id)
		if battle.use_command():
			uses.append(battle.wave)
		battle._physics_process(TICK)
	check(outcomes == [true] and battle.wave == 9 and battle.bananas > 0,
		"stage three completes all nine waves with the new tactics")
	check(battle.towers[lead].get("specialization") == Tactics.CONTROL and uses == [0, 3, 6],
		"normal starting funds support training and three timed uses across the full battle")
	battle.free()


func controls() -> void:
	var app = Main.instantiate()
	app.save = Save.new(SAVE_PATH)
	root.add_child(app)
	await process_frame
	app._start(3, {"coins": 500})
	await process_frame
	var screen: Screen = app.current
	var dock := screen.dock
	check(not dock.tactics_button.visible and dock.command_button.disabled, "tactics needs a tower, command needs a wave")
	click(dock.cards.dart.get_global_rect().get_center())
	var at: Vector2 = screen.battle.ground.cells.keys()[0]
	click(screen.board.get_global_transform() * at)
	var id := screen.battle.tower_at(at)
	check(id >= 0 and dock.tactics_button.visible, "placing a monkey exposes its tactics")
	if id < 0:
		app.free()
		return
	click(dock.upgrade_button.get_global_rect().get_center())
	click(dock.tactics_button.get_global_rect().get_center())
	check(dock.tactics.visible and not dock.cards.dart.visible, "tactics opens in the right dock")
	var nearest := dock.tactics.get_node("nearest") as Button
	click(nearest.get_global_rect().get_center())
	click(dock.tactics._branches[Tactics.CONTROL].get_global_rect().get_center())
	check(nearest.button_pressed and screen.battle.towers[id].priority == Tactics.NEAREST,
		"tapping a target policy updates the selected monkey")
	check(screen.battle.towers[id].get("specialization") == Tactics.CONTROL
		and dock.tactics._branches[Tactics.POWER].disabled, "specializing closes the other path")
	click(dock.action.get_global_rect().get_center())
	check(not dock.command_button.disabled, "starting the wave enables command")
	click(dock.command_button.get_global_rect().get_center())
	check(dock.command_button.disabled and screen.battle.command_charges == 0
		and screen.battle.animals[0].command_left > 0.0, "command button slows live animals once")
	var capture := OS.get_environment("TAFANG_TACTICS_CAPTURE")
	if not capture.is_empty() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(capture) == OK, "captured live tactics panel")
	click(dock.sell_button.get_global_rect().get_center())
	check(not dock.tactics.visible and dock.cards.dart.visible, "selling restores the build cards")
	app.free()
	DirAccess.remove_absolute(SAVE_PATH)
	await create_timer(0.15).timeout


func click(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = point
		event.global_position = point
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		root.push_input(event, true)


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL ", label)

extends SceneTree

const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Campaign := preload("res://data/campaign.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Ground := preload("res://data/build_ground.gd")
const Main := preload("res://scenes/main.tscn")
const DEFENSE_SPOTS := [
	[Vector2(292,309), Vector2(676,309), Vector2(356,309), Vector2(740,309), Vector2(612,309), Vector2(548,309)],
	[Vector2(484,181), Vector2(484,245), Vector2(548,181), Vector2(740,309), Vector2(676,309), Vector2(804,245)],
	[Vector2(484,309), Vector2(100,245), Vector2(548,245), Vector2(548,309), Vector2(356,437), Vector2(100,181)],
]

class TestSave extends Save:
	func _write() -> void:
		pass

var failures := 0
var checks := 0


func _initialize() -> void:
	call_deferred("run")


func check(valid: bool, label: String) -> void:
	checks += 1
	if not valid:
		failures += 1
		printerr("FAIL ", label)


func button(page: Node, title: String) -> Button:
	for node: Button in page.find_children("*", "Button", true, false):
		if node.text == title:
			return node
	return null


func move_pointer(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)


func click(point: Vector2) -> void:
	move_pointer(point)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = point
		event.global_position = point
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		root.push_input(event, true)


func test_input() -> void:
	var app = Main.instantiate()
	app.save = TestSave.new()
	app.save.best = 0
	app.save.pending.clear()
	root.add_child(app)
	await process_frame
	var launch := button(app.current, "开始游戏")
	check(launch != null and app.current.find_children("*", "Button", true, false).size() == 1,
		"title page has exactly one action")
	if launch == null:
		app.free()
		return
	click(launch.get_global_rect().get_center())
	check(button(app.current, "开始战役") != null and button(app.current, "每日守园") != null
		and button(app.current, "规则挑战") != null and button(app.current, "我的蕉园") != null
		and button(app.current, "音量设置") != null and button(app.current, "每日签到") != null
		and button(app.current, "蕉园金币  %d" % app.save.wallet.balance) != null,
		"main menu has independent gold and check-in actions")
	click(button(app.current, "返回开始页").get_global_rect().get_center())
	check(button(app.current, "开始游戏") != null and button(app.current, "开始战役") == null,
		"back from the main menu restores the title")
	click(button(app.current, "开始游戏").get_global_rect().get_center())
	click(button(app.current, "开始战役").get_global_rect().get_center())
	var first := button(app.current, "1")
	check(first != null, "home to campaign via pointer")
	if first == null:
		app.free()
		return
	click(first.get_global_rect().get_center())
	var enter := button(app.current, "进入战斗")
	check(enter != null and not enter.disabled, "first stage preview offers play")
	if enter == null:
		app.free()
		return
	click(enter.get_global_rect().get_center())
	var screen = app.current
	check(screen.get("battle") != null, "campaign to battle via pointer")
	if screen.get("battle") == null:
		app.free()
		return
	var dart_card: Vector2 = screen.dock.cards.dart.get_global_rect().get_center()
	move_pointer(dart_card)
	check(screen.dock.heading.text == Campaign.MONKEYS.dart.name
		and screen.dock.detail.text == Campaign.MONKEYS.dart.intro
		and screen.dock.note.text == Campaign.MONKEYS.dart.detail
		and not screen.board.building, "hover describes a tower without entering placement")
	move_pointer(screen.dock.cards.king.get_global_rect().get_center())
	check(screen.dock.detail.text == Campaign.MONKEYS.king.intro
		and screen.dock.note.text == "第 6 关开放", "locked card previews its ability and unlock level")
	move_pointer(Vector2(570, 60))
	check(screen.dock.heading.text == screen.battle.level.name, "leaving the card restores the level title")
	click(dart_card)
	var at := Vector2(292, 309)
	move_pointer(Vector2(24, 88) + at)
	check(screen.board.building and screen.dock.detail.text == Campaign.MONKEYS.dart.intro
		and screen.dock.note.text == "点高亮方格放置", "selected ability remains while aiming to place")
	click(Vector2(24,88) + Vector2(447,190))
	check(screen.battle.towers.is_empty() and screen.battle.coins == 180, "road rejects without cost")
	click(Vector2(24,88) + at)
	var id: int = screen.battle.tower_at(at)
	var snapped := Ground.center(at)
	check(id >= 0 and screen.battle.coins == 110, "grass square builds once")
	if id < 0:
		app.free()
		return
	check(screen.battle.towers[id].position.is_equal_approx(snapped), "tower snaps to square center")
	check(screen.battle.tower_at(at + Vector2(10, 8)) == id, "click inside same square finds tower")
	click(Vector2(24,88) + at - Vector2(0,31))
	move_pointer(screen.dock.cards.coconut.get_global_rect().get_center())
	check(screen.dock.detail.text == Campaign.MONKEYS.coconut.intro
		and not screen.dock.upgrade_button.visible, "another card temporarily previews its own ability")
	move_pointer(Vector2(570, 60))
	check(screen.dock.detail.text == Campaign.MONKEYS.dart.detail
		and screen.dock.upgrade_button.visible and screen.dock.sell_button.visible,
		"leaving the card restores the selected tower controls")
	click(screen.dock.upgrade_button.get_global_rect().get_center())
	check(screen.battle.towers[id].upgraded and screen.battle.coins == 50, "select visible monkey and upgrade")
	click(screen.dock.speed_buttons[1].get_global_rect().get_center())
	check(screen.battle.speed == 2 and not screen.battle.active
		and screen.dock.speed_buttons[1].button_pressed, "2x selected before first wave without starting")
	click(screen.dock.action.get_global_rect().get_center())
	check(screen.battle.active and app.save.pending.towers[id].upgraded, "first wave and checkpoint")
	click(screen.dock.speed_buttons[0].get_global_rect().get_center())
	check(screen.battle.speed == 1 and screen.dock.speed_buttons[0].button_pressed
		and not screen.dock.speed_buttons[1].button_pressed, "1x during fight and exclusive selection")
	click(screen.dock.speed_buttons[0].get_global_rect().get_center())
	check(screen.battle.speed == 1 and screen.dock.speed_buttons[0].button_pressed, "current speed stays selected")
	screen.board.cast_layer.sync(0.016)
	check(screen.board.cast_layer.monkeys.size() == 1 and screen.board.cast_layer.wildlife.size() == 1,
		"real 3D models for tower and animal")
	click(screen.pause_button.get_global_rect().get_center())
	check(screen.battle.paused, "pause from HUD")
	click(button(screen, "返回选关").get_global_rect().get_center())
	var resume := button(app.current, "继续  竹林小径 · 第 1 波")
	check(resume != null, "checkpoint offered on campaign map")
	if resume:
		click(resume.get_global_rect().get_center())
		screen = app.current
		check(not screen.battle.active and screen.battle.towers[id].position == snapped
			and screen.battle.coins == 50, "continue restores tower on its square")
		var payout: int = screen.battle.sell_price(id)
		click(Vector2(24,88) + snapped)
		click(screen.dock.sell_button.get_global_rect().get_center())
		check(payout == 91 and not screen.battle.towers.has(id)
			and screen.battle.coins == 50 + payout, "sell upgraded tower refunds seventy percent")
		check(screen.battle.space_free(snapped), "sold square becomes buildable")
		check(not app.save.pending.towers.has(id), "sell updates checkpoint")
	app.free()


func test_placement_and_save() -> void:
	var battle := Battle.new()
	root.add_child(battle)
	var old_tower := {"kind":"dart","upgraded":true,"cooldown":0.0}
	battle.setup(2, {"coins":400, "wave":2, "towers":{4:old_tower}})
	var legacy: Vector2 = battle.towers[4].position
	check(battle.ground.cells.has(legacy) and battle.ground.cells[legacy] == 4
		and legacy == Ground.center(legacy), "legacy tower relocates onto a square")
	for at in [battle.level.route[0], battle.level.route[3], Vector2(361,63),
			legacy + Vector2(10,10)]:
		check(battle.build_tower(at, "dart") == -1, "blocked ground " + str(at))
	var point := Vector2(499.25,222.75)
	var snapped := Ground.center(point)
	var id := battle.build_tower(point,"net")
	check(id == 5 and battle.coins == 320 and battle.towers[id].position == snapped,
		"new ID after noncontiguous old IDs")
	if id >= 0:
		var saved := []
		battle.checkpoint.connect(func(snapshot: Dictionary) -> void: saved.append(snapshot))
		battle.start_wave()
		var config := ConfigFile.new()
		config.set_value("campaign", "wave_start", saved[0])
		var reread := ConfigFile.new()
		reread.parse(config.encode_to_text())
		var restored := Battle.new()
		root.add_child(restored)
		restored.setup(2,reread.get_value("campaign","wave_start"))
		check(restored.towers[id].position == snapped and restored.towers[4].upgraded and restored.wave == 2,
			"both save formats survive serialization")
		restored.free()
	var payout := battle.sell_price(id)
	battle.sell(id)
	check(payout == 56 and battle.coins == 376, "sell refunds seventy percent")
	check(not battle.towers.has(id) and battle.ground.cells[snapped] == -1, "sell frees the square")
	battle.free()
	battle = Battle.new()
	root.add_child(battle)
	battle.setup(3,{})
	check(not battle.space_free(Vector2(865,353)), "stone rejects tower")
	battle.free()
	battle = Battle.new()
	root.add_child(battle)
	var former_tile := Vector2(412, 172)
	var unchanged_tile := Vector2(356, 309)
	battle.setup(1, {"coins": 97, "wave": 2, "towers": {
		8: {"kind": "dart", "position": former_tile, "upgraded": true, "cooldown": 0.0},
		9: {"kind": "dart", "position": unchanged_tile, "upgraded": false, "cooldown": 0.0}}})
	check(battle.towers[8].position != former_tile and battle.tower_at(battle.towers[8].position) == 8
		and battle.tower_at(unchanged_tile) == 9 and battle.towers[8].upgraded
		and battle.wave == 2 and battle.coins == 97, "old grid save moves a tower off the new road")
	battle.free()


func simulation(level: int, defend: bool, speed: int) -> void:
	var battle := Battle.new()
	root.add_child(battle)
	battle.setup(level, {})
	var settlements := []
	battle.settled.connect(func(won: bool) -> void: settlements.append(won))
	var previous := -1
	var transitions := 0
	var frames := 0
	var checked_pause := false
	battle.speed = speed
	while not battle.over and frames < 200000:
		if battle.wave != previous:
			previous = battle.wave
			transitions += 1
			if defend:
				for at: Vector2 in DEFENSE_SPOTS[level - 1]:
					var id := battle.tower_at(at)
					if id == -1:
						id = battle.build_tower(at,"dart")
					if id >= 0:
						battle.upgrade(id)
			if battle.wave == 0:
				battle.start_wave()
			elif not checked_pause:
				battle.pause(true)
				battle._physics_process(10.0)
				check(battle.countdown == Battle.BETWEEN_WAVES and not battle.active, "countdown pauses")
				battle.pause(false)
				for frame in 179:
					battle._physics_process(1.0 / 60)
				check(not battle.active, "full three seconds at either speed")
				battle._physics_process(1.0 / 60)
				check(battle.active, "auto wave begins without button")
				checked_pause = true
		battle._physics_process(1.0 / 60)
		frames += 1
	check(settlements == [defend] and not battle.active and battle.countdown == 0, "single final result")
	if defend:
		check(transitions == battle.level.waves.size(), "all waves start exactly once")
	else:
		check(battle.escaped == 20, "loss on twenty escaped bananas")
	print("Level %d, %dx, defend=%s, waves cleared=%d, bananas=%d" % [
		level,speed,defend,battle.wave,battle.bananas])
	battle.free()


func run() -> void:
	await test_input()
	test_placement_and_save()
	for level in [1,2,3]:
		simulation(level,true,1)
		simulation(level,true,2)
	simulation(1,false,2)
	await create_timer(.10).timeout
	print("%d checks, %d failures" % [checks, failures])
	quit(int(failures > 0))

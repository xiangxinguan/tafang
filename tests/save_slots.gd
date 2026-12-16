extends SceneTree

const Main := preload("res://scenes/main.tscn")
const Slots := preload("res://scripts/save/save_slots.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Daily := preload("res://scripts/save/daily_scores.gd")
const Rules := preload("res://scripts/save/rule_scores.gd")
const DATE := "2026-12-16"

var app: Control
var checks := 0
var failures := 0
var folder := "user://slot-test-%d" % Time.get_ticks_usec()
var proof := ""


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func launch() -> void:
	app = Main.instantiate()
	app.slots = Slots.new(folder)
	app._read_slot()
	root.add_child(app)


func button(label: String) -> Button:
	var actions: Array[Node] = app.current.find_children("*", "Button", true, false)
	actions.reverse()
	for node: Button in actions:
		if node.text == label or node.name == label:
			return node
	return null


func click(label: String) -> void:
	var target := button(label)
	check(target != null and not target.disabled, label)
	if not target:
		return
	var pos := target.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	root.push_input(motion, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = pos
		event.global_position = pos
		root.push_input(event, true)


func capture(label: String) -> void:
	await create_timer(.32).timeout
	if proof != "":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(proof.path_join(label + ".png"))


func old_game() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	var old := Save.new(folder.path_join(Save.PATH.get_file()))
	for level in range(1, 7):
		old.finish(level, true, [12, 20, 14, 10, 11, 23][level - 1], 28 if level == 6 else 20, str(level))
	old.complete_tutorial()
	old.snapshot({"level": 6, "wave": 2, "coins": 321, "capacity": 28})
	Daily.new(folder.path_join(Daily.PATH.get_file())).record(DATE, 1, 18)
	var rules := Rules.new(folder.path_join(Rules.PATH.get_file()))
	rules.finish(&"bridges", true, 12, 4)
	rules.equip_plaque(&"bridges")


func create_game(title: String) -> void:
	click("新游戏")
	var entry: LineEdit = app.current.find_children("*", "LineEdit", true, false)[0]
	entry.text = title
	click("开始游戏")
	check(button("开始战役") != null, "created")
	check(app.save.best == 0 and app.save.pending.is_empty() and app.save.wallet.balance == 120,
		"new campaign")
	check(not app.save.tutorial_done and app.save.appearance.is_empty() and app.save.warehouse_tier == 0,
		"new orchard")
	check(app.daily_scores.best(DATE, 1) == 0 and not app.rule_scores.best(&"bridges").completed
		and app.rule_scores.plaque == &"", "new challenges")


func first_run() -> void:
	launch()
	check(button("继续游戏") == null, "empty title")
	await capture("first")
	click("读取存档")
	await capture("empty")
	click("新游戏")
	check(button("开始游戏") != null, "empty list opens new game form")
	await capture("new")
	click("返回")
	await process_frame
	check(app.slots.names.is_empty(), "cancel creates nothing")
	app.free()
	old_game()
	var legacy := folder.path_join(Save.PATH.get_file())
	var before := FileAccess.get_sha256(legacy)
	launch()
	check(app.slots.active == 0 and app.save.complete and app.save.final_best == 23, "legacy discovered")
	create_game("我的蕉园")
	click("开始战役")
	await capture("locked")
	click("6")
	check(button("进入战斗").disabled, "locked preview")
	click("返回地图")
	await process_frame
	click("前往  竹林小径")
	check(not button("进入战斗").disabled, "next level preview")
	click("返回地图")
	await process_frame
	click("返回主菜单")
	app.save.finish(1, true, 20, 20, "won")
	app.save.check_in(DATE)
	app.save.upgrade_warehouse()
	app.save.equip_appearance(&"dart", &"dart_knot")
	app.save.complete_tutorial()
	app.save.snapshot({"level": 2, "wave": 1, "coins": 240})
	app.daily_scores.record(DATE, 1, 13)
	app.rule_scores.finish(&"mist", true, 16, 9)
	app.rule_scores.equip_plaque(&"mist")
	for title in ["我的蕉园", "竹林探险", ""]:
		click("返回开始页")
		create_game(title)
	check(app.slots.names[4] == "蕉园 04", "automatic name")
	click("返回开始页")
	click("读取存档")
	click("下一页")
	check(button("下一页").disabled and button("Load0") != null, "second page")
	click("上一页")
	click("下一页")
	click("Load0")
	check(app.save.best == 6 and app.daily_scores.best(DATE, 1) == 18
		and app.rule_scores.plaque == &"bridges", "original scores")
	check(FileAccess.get_sha256(legacy) == before, "original untouched")
	click("开始战役")
	await capture("campaign")
	for id in range(1, 7):
		click(str(id))
		check(not button("进入战斗").disabled, "unlocked preview")
		click("返回地图")
		await process_frame
	click("继续  月下蕉仓 · 第 3 波")
	check(app.current.battle.wave == 2 and app.current.battle.coins == 321, "old checkpoint")
	click("Ⅱ")
	click("返回选关")
	click("返回主菜单")
	click("返回开始页")
	click("读取存档")
	click("下一页")
	click("Load1")
	check(app.slots.active == 1, "switch to first of two identical names")
	app.free()


func restart() -> void:
	launch()
	check(app.slots.active == 1 and app.slots.names.size() == 5, "last active slot")
	await capture("title")
	click("读取存档")
	await capture("load")
	click("Load1")
	await capture("home")
	check(app.save.stars(1) == 3 and app.save.warehouse_tier == 1 and app.save.tutorial_done, "progress")
	check(app.save.appearance.get(&"dart") == &"dart_knot" and app.save.check_in(DATE) == 0, "orchard")
	check(app.daily_scores.best(DATE, 1) == 13 and app.rule_scores.plaque == &"mist", "scores")
	click("开始战役")
	await capture("partial")
	click("继续  竹溪浅滩 · 第 2 波")
	check(app.current.battle.level_id == 2 and app.current.battle.wave == 1
		and app.current.battle.coins == 240, "resume across restart")
	app.free()


func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--folder="):
			folder = "user://slot-test-" + arg.trim_prefix("--folder=").get_file()
		if arg.begins_with("--proof="):
			proof = arg.trim_prefix("--proof=")
	if not OS.get_cmdline_user_args().has("--restart"):
		await first_run()
	if not OS.get_cmdline_user_args().has("--write"):
		await restart()
	await create_timer(.2).timeout
	print("Slots: %d checks, %d failures" % [checks, failures])
	quit(int(failures > 0))

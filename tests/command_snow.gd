extends SceneTree

const Screen := preload("res://scripts/ui/battle_screen.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Scores := preload("res://scripts/save/rule_scores.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", message)


func click(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	root.push_input(motion, true)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		root.push_input(e, true)


func press(control: Control) -> void:
	click(control.get_global_rect().get_center())


func run() -> void:
	var save := Save.new("user://snow-test-%d.cfg" % Time.get_ticks_usec())
	for level in range(1, 7):
		var page := Screen.new()
		page.level_id = level
		page.save = save
		page.rule_scores = Scores.new()
		page.theme = page.Style.THEME
		page.size = Vector2(1280, 720)
		root.add_child(page)
		await process_frame
		if level < 3:
			check(not page.snow and not page.dock.command_button, "early level")
			page.free()
			continue
		var battle := page.battle
		var snow := page.snow
		check(not battle.use_command() and not snow.visible, "empty")
		press(page.dock.action)
		battle.set_physics_process(false)
		var first := battle.animals[0]
		first.apply_slow(.3)
		check(not snow.visible and first.command_left == 0, "net only")
		press(page.dock.command_button)
		check(snow.visible and snow.wind.playing and not battle.use_command(), "single chime")
		for i in 82:
			battle._physics_process(1.0 / 60)
		await process_frame
		check(first.command_left > 0 and battle.animals.back().command_left == 0, "late spawn")
		press(page.dock.cards.dart)
		var cell: Vector2 = battle.ground.cells.keys()[0]
		click(page.board.to_global(cell))
		check(page.slot >= 0, "build")
		press(page.dock.upgrade_button)
		check(battle.towers[page.slot].upgraded, "upgrade")
		press(page.dock.sell_button)
		check(battle.towers.is_empty(), "sell")
		press(page.dock.speed_buttons[1])
		check(battle.speed == 2, "speed")
		press(page.pause_button)
		var left := snow.left
		battle._physics_process(.3)
		await process_frame
		await process_frame
		check(battle.paused and snow.left == left and snow.wind.stream_paused, "pause")
		for button: Button in page.modal.find_children("*", "Button", true, false):
			if button.text.begins_with("雪景"):
				var old := button.text
				press(button)
				check(old != button.text, "light mode")
		page._resume()
		battle.set_physics_process(false)
		await RenderingServer.frame_post_draw
		if OS.get_cmdline_user_args():
			var folder := OS.get_cmdline_user_args()[0].trim_prefix("--proof=")
			root.get_texture().get_image().save_png(folder + "/snow%d.png" % level)
		for i in 79:
			battle._physics_process(1.0 / 60)
		check(is_zero_approx(first.command_left) and not battle.use_command(), "mixed speed")
		battle._physics_process(1.0 / 60)
		check(not snow.visible and not snow.wind.playing, "cleared")
		for speed in [1, 2]:
			battle.command_charges = 1
			battle.speed = speed
			battle.use_command()
			for i in range(240 / speed - 1):
				battle._physics_process(1.0 / 60)
			check(snow.visible and battle.command_left > 0, "before expiry")
			battle._physics_process(1.0 / 60)
			battle._physics_process(1.0 / 60)
			check(not snow.visible, "expiry")
		battle.command_charges = 1
		battle.use_command()
		battle.animals.clear()
		while not battle._queue.is_empty():
			battle._queue.advance(10)
		battle._physics_process(.02)
		check(not snow.visible and not snow.wind.playing, "wave end")
		page.free()
		check(not is_instance_valid(snow), "left battle")
	print("Snow checks ", checks, " failures ", failures)
	quit(int(failures > 0))

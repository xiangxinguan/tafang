extends SceneTree

const Main := preload("res://scenes/main.tscn")
const Items := preload("res://data/orchard_cosmetics.gd")
const Piece := preload("res://scripts/ui/warehouse_piece.gd")

var app: Control
var proof := ""
var checks := 0
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func click(title: String) -> void:
	for button: Button in app.current.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and (button.text == title or button.name == title):
			var pos := button.get_global_rect().get_center()
			var move := InputEventMouseMotion.new()
			move.position = pos
			root.push_input(move, true)
			for down in [true, false]:
				var event := InputEventMouseButton.new()
				event.position = pos
				event.global_position = pos
				event.button_index = MOUSE_BUTTON_LEFT
				event.pressed = down
				root.push_input(event, true)
			return
	check(false, title)


func capture(label: String) -> void:
	await create_timer(.48).timeout
	if proof:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(proof.path_join(label + ".png"))


func select_item(item: StringName) -> void:
	var menu: OptionButton = app.current.find_child("CosmeticChoices", true, false)
	for i in menu.item_count:
		if menu.get_item_metadata(i) == item:
			menu.select(i)
			menu.item_selected.emit(i)
			return
	check(false, String(item))


func fittings() -> void:
	var barn = app.current.preview.barn
	var parts := {&"roof": barn.get_node("Ridge"), &"plaque": barn.get_node("Plaque"),
		&"lamp": barn.get_node("Lantern")}
	for tier in 3:
		if tier:
			click("Strengthen")
		check(barn.tier == tier, "warehouse tier")
		for slot in Items.WAREHOUSE_SLOTS:
			click(Items.SLOTS[slot].name)
			var options: Array = Items.SLOTS[slot].items.keys()
			if slot == &"plaque":
				options.append_array(app.Rules.MODES.keys())
			for item in options:
				select_item(item)
				var part: Piece = parts[slot]
				check(part.item == item and part.tier == tier, String(item))
				check(app.current._wardrobe._detail.visible, "detail " + item)
				if slot == &"lamp":
					check(part._lights[0].visible and part._lights[1].visible ==
						(item in [&"moon_lamps", &"river_lamps"]), String(item))
				await process_frame
			select_item(&"")
			check(parts[slot].item == &"" and not app.current._wardrobe._detail.visible, "clear " + slot)
		click("月夜整套 · 18 星")
		await capture("tier-%d" % tier)
	click("门牌")
	select_item(&"bear")
	click("BuyOrEquip")
	check(app.rule_scores.plaque == &"bear" and parts.plaque.item == &"bear", "reward equipped")
	await capture("bear")
	click("夜")
	await capture("night")
	click("昼")


func check_frame(slot: StringName, improved: bool, item: StringName) -> void:
	var stage = app.current._wardrobe.stage
	while not stage.figure:
		await process_frame
	var suffix := "_upgraded" if improved else ""
	var path := "res://assets/models/gallery/%s%s.glb" % [slot, suffix]
	check(stage.figure._model.scene_file_path == path, path)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image: Image = stage.view.get_texture().get_image()
	var rect := image.get_used_rect()
	check(rect.has_area() and rect.position.x > 0 and rect.position.y > 0 and
		rect.end.x < image.get_width() and rect.end.y < image.get_height(),
		"full body %s%s %s %s" % [slot, suffix, item, rect])
	var gear: MeshInstance3D = stage.figure.root.get_node("OrchardAccessory")
	check(gear.mesh.get_surface_count() == 1 and gear.get_meta("item") == item, item)
	check(app.current._wardrobe._detail._sample.mesh == gear.mesh, "detail " + item)


func check_controls() -> void:
	var stage = app.current._wardrobe.stage
	var pos: Vector2 = stage.get_global_rect().get_center()
	var event := InputEventMouseButton.new()
	event.position = pos
	event.button_index = MOUSE_BUTTON_WHEEL_UP
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)
	check(stage.zoom > 1, "zoom")
	var yaw: float = stage.yaw
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event, true)
	var drag := InputEventMouseMotion.new()
	drag.relative = Vector2(30, 0)
	drag.position = pos + drag.relative
	root.push_input(drag, true)
	event.pressed = false
	root.push_input(event, true)
	check(stage.yaw != yaw, "drag")
	click("视角复位")
	check(stage.zoom == 1 and is_equal_approx(stage.yaw, yaw), "reset")
	click("夜")
	check(app.current._scenery.self_modulate != Color.WHITE, "night")
	click("昼")
	check(app.current._scenery.self_modulate == Color.WHITE, "day")


func monkeys() -> void:
	click("猴塔装饰")
	var stage = app.current._wardrobe.stage
	for slot in Items.MONKEY_SLOTS:
		click(Items.SLOTS[slot].name)
		var mounts := {}
		for improved in [false, true]:
			if stage.upgraded != improved:
				click("升级形态" if improved else "基础形态")
			for item in Items.SLOTS[slot].items:
				select_item(item)
				await check_frame(slot, improved, item)
				var gear: MeshInstance3D = stage.figure.root.get_node("OrchardAccessory")
				if improved:
					check(gear.mesh == mounts[item][0] and gear.position != mounts[item][1], "mount " + item)
					if item == &"king_plume":
						await capture("king-upgraded")
				else:
					mounts[item] = [gear.mesh, gear.position]
					if item in [&"dart_scarf",&"coco_badge",&"king_plume",&"net_belt",&"drum_ring",&"bow_pin"]:
						await capture(item)
	select_item(&"king_plume")
	check_controls()
	click("BuyOrEquip")
	check(app.save.appearance.king == &"king_plume", "purchase")
	click("功能模块")
	check(app.current.preview.visible and stage.is_queued_for_deletion(), "return to warehouse")
	await process_frame
	await process_frame
	check(not is_instance_valid(stage), "release fitting stage")


func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--proof="):
			proof = arg.trim_prefix("--proof=")
	app = Main.instantiate()
	app.slots = app.Slots.new("user://wardrobe-%d" % Time.get_ticks_usec())
	root.add_child(app)
	await process_frame
	click("新游戏")
	click("开始游戏")
	for level in range(1, 7):
		app.save.finish(level, true, 20, 20, str(level))
	app.rule_scores.finish(&"bear", true, 16, 9)
	click("我的蕉园")
	await fittings()
	await monkeys()
	click("返回主菜单")
	app._read_slot()
	check(app.save.appearance.king == &"king_plume" and app.rule_scores.plaque == &"bear", "reload")
	click("规则挑战")
	await capture("rewards")
	click("返回主菜单")
	click("猴塔图鉴")
	click("king")
	click("升级形态")
	while not app.current.stage.figure:
		await process_frame
	check(app.current.stage.figure.root.get_node("OrchardAccessory").get_meta("item") == &"king_plume",
		"gallery uses saved gear")
	await capture("king-gallery")
	click("面部特写")
	await capture("king-detail")
	click("返回主菜单")
	await capture("main")
	app.free()
	await create_timer(.2).timeout
	print("Wardrobe: %d checks, %d failures" % [checks, failures])
	quit(int(failures > 0))

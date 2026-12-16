extends SceneTree

const Main := preload("res://scenes/main.tscn")
const Page := preload("res://scripts/ui/wildlife_gallery.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Data := preload("res://data/campaign.gd")
var checks := 0
var failures := 0
var app: Control


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, key: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", key)


func press(button: Button) -> void:
	var at := button.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	root.push_input(move, true)
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.position = at
		click.global_position = at
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		root.push_input(click, true)


func choose(text: String) -> void:
	for button: Button in app.current.find_children("*", "Button", true, false):
		if button.text == text and button.is_visible_in_tree():
			press(button)
			return
	check(false, text)


func capture(key: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	for flag in OS.get_cmdline_user_args():
		if flag.begins_with("--proof="):
			var folder := flag.trim_prefix("--proof=")
			root.get_texture().get_image().save_png(folder.path_join(key+".png"))


func shown(page: Page, kind: String) -> void:
	while not page.stage.figure and not page.retry.visible:
		await process_frame
	var actor := page.stage.figure
	check(actor != null and actor.kind == kind, "loaded "+kind)
	check(actor.rig.get_bone_count() >= 9 and actor.cargo != null, "rig "+kind)
	for side in ["L","R"]:
		for part in ["Foot","Knee","Thigh","Arm","Elbow","Palm"]:
			check(actor.joints.has(part+side), part+side+" "+kind)
		check(actor.joints.has("Claw"+side) == (kind == "beetle"), "extra arm "+kind)
	check(actor.root.scene_file_path.ends_with("/gallery/"+kind+".glb"), "gallery detail "+kind)
	check(not page.portrait.visible and not page.retry.visible, "placeholder removed")


func run() -> void:
	app = Main.instantiate()
	app.save = Save.new("user://wildlife-%d.cfg" % Time.get_ticks_usec())
	root.add_child(app)
	await process_frame
	check(app.current.find_children("*", "Button", true, false).size() == 1, "title only")
	choose("开始游戏")
	await capture("home")
	choose("怪物图鉴")
	var page := app.current as Page
	await shown(page, "mouse")
	for i in Data.ANIMALS.size():
		var key: String = Data.ANIMALS[i]
		if i:
			press(page.roster[i])
			await shown(page, key)
		check(page.title.text == Data.ENEMIES[key].name, "name "+key)
		check(page.debut.text.ends_with("第 %d 波" % [1,2,2,3,3,10][i]), "first wave "+key)
		check(page.stats[0].text == str(Data.ENEMIES[key].hp), "base health "+key)
		var final_hp: int = Data.campaign_stats(6, 9, key).hp
		check(page.campaign_stats[0].text.ends_with(str(final_hp)), "campaign health "+key)
		check(page.actions[4].visible == (i==5), "rush mode "+key)
		await capture("book-"+key)
		choose("自动旋转")
		page.stage._process(.15)
		check(page.stage.rotating and page.stage.yaw > -.92, "orbit")
		choose("面部特写")
		check(not page.stage.rotating and page.stage.zoom > 1.7, "face")
		await capture("face-"+key)
		choose("复位")
		check(page.stage.zoom == 1 and not page.stage.rotating, "reset")
		for j in (5 if i == 5 else 4):
			press(page.actions[j])
			page.stage._process(.045)
			check(page.stage.action == j and page.stage.figure.cargo.visible == (j == 2), "action "+str(j))
			if j == 2:
				var figure := page.stage.figure
				page.stage._process(.18)
				var lowered := figure.cargo.position
				check(figure.cargo.scale.x > .45, "grab "+key)
				page.stage._process(.42)
				var palm := "PalmR" if key == "weasel" else "PalmL"
				var hand := figure.rig.get_bone_global_pose(figure.joints[palm])
				check(figure.cargo.position.is_equal_approx(hand.origin), "hold "+key)
				check(figure.cargo.position.y > lowered.y + .08, "lift "+key)
				page.stage._process(.6)
				if key == "raccoon":
					var pack := figure.rig.get_bone_global_pose(figure.joints.Basket)
					var stored := pack.affine_inverse() * figure.cargo.position
					check(stored.y > .25 and stored.z < 0, "loaded basket")
				await capture("lift-"+key)
				page.stage._orbit(Vector2(315,28))
				await capture("carry-"+key)
				page.stage.reset_view()
	for i in 30:
		press(page.roster[i%6])
	await shown(page, "bear")
	var viewer := page.stage
	for i in 2:
		var touch := InputEventScreenTouch.new()
		touch.pressed = true
		touch.index = i
		touch.position = Vector2(300 + i*130, 240)
		root.push_input(touch, true)
	var drag := InputEventScreenDrag.new()
	drag.position = Vector2(500, 240)
	drag.relative = Vector2(70,0)
	drag.index = 1
	root.push_input(drag, true)
	check(viewer.zoom > 1.0, "pinch")
	# Simulate the loader returning a missing scene without deleting a shipped asset.
	viewer.select("mouse")
	viewer._models.clear()
	viewer._display(null)
	check(page.retry.visible and page.portrait.visible, "retry and portrait")
	press(page.retry)
	await shown(page, "mouse")
	var samples: Array[int] = []
	for i in 10:
		var model: WeakRef = weakref(page.stage.figure.root)
		var scene: WeakRef = weakref(page.stage._models.scene)
		choose("返回主菜单")
		await process_frame
		await process_frame
		check(not model.get_ref() and not scene.get_ref(), "release "+str(i))
		samples.append(OS.get_static_memory_usage()/1024)
		if i < 9:
			choose("怪物图鉴")
			page = app.current
			await shown(page, "mouse")
	print("After closing (KiB): ", samples, " peak ", OS.get_static_memory_peak_usage()/1024)
	app.free()
	await create_timer(.24).timeout
	print("Wildlife checks ", checks, " failures ", failures)
	quit(int(failures > 0))

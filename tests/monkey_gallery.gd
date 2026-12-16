extends SceneTree

const Main := preload("res://scenes/main.tscn")
const Gallery := preload("res://scripts/ui/monkey_gallery.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Ground := preload("res://data/build_ground.gd")

var checks := 0
var failed := 0


func _initialize() -> void:
	run.call_deferred()


func check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failed += 1
		printerr("FAIL ", label)


func press(button: Button) -> void:
	var pos := button.get_global_rect().get_center()
	point(pos)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = pos
		event.global_position = pos
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(event, true)


func point(pos: Vector2, drag := Vector2.ZERO) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	motion.relative = drag
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT if drag != Vector2.ZERO else 0
	root.push_input(motion, true)


func find(page: Node, label: String) -> Button:
	for button: Button in page.find_children("*", "Button", true, false):
		if button.text == label and button.visible:
			return button
	return null


func run() -> void:
	var app := Main.instantiate()
	app.slots = app.Slots.new("user://gallery-test-%d" % Time.get_ticks_usec())
	root.add_child(app)
	await process_frame
	press(find(app.current, "新游戏"))
	press(find(app.current, "开始游戏"))
	var path: String = app.slots.path(Save.PATH)
	press(find(app.current, "猴塔图鉴"))
	var page := app.current as Gallery
	check(page != null, "menu opens gallery")
	if not page:
		quit(1)
		return
	await process_frame
	check_camera(page)
	await check_models(page)
	press(page._roster[3])
	press(page._roster[0])
	await wait_model(page)
	check(page.stage.figure._model.scene_file_path.ends_with("/gallery/dart_upgraded.glb"),
		"rapid switching displays the last selection")
	press(find(page, "霜蓝"))
	press(find(page, "竹叶发结"))
	check(page._apply.disabled and page.stage.figure.root.has_node("OrchardAccessory"),
		"star reward preview without unlocking")
	press(find(page, "无配件"))
	press(page._apply)
	var wallet: int = app.save.wallet.balance
	var restored := Save.new(path)
	check(restored.wallet.balance == Save.Wallet.START and Gallery.Looks.tone(restored.appearance, &"dart") == 2,
		"free tint persists after reload")
	press(find(page, "柿红围巾"))
	check(app.save.wallet.balance == wallet and not app.save.owns(&"dart_scarf"), "preview costs nothing")
	press(page._apply)
	restored = Save.new(path)
	check(restored.wallet.balance == wallet - 70 and restored.appearance.dart == &"dart_scarf",
		"one purchase saved")
	press(page._roster[5])
	press(find(page, "金冠羽饰"))
	check(page._apply.disabled and not app.save.owns(&"king_plume"), "insufficient funds")
	press(page._roster[1])
	press(find(page, "返回主菜单"))
	check(find(app.current, "开始战役") != null and not app.save.appearance.has(&"king"),
		"return discards previews")
	app.save = restored
	app._start(1, {"coins": 400})
	var battle: Battle = app.current.battle
	var at: Vector2 = battle.ground.cells.keys()[0]
	var id := battle.build_tower(at, "dart")
	var cast = app.current.board.cast_layer
	cast.sync(0)
	var figure = cast.monkeys[id]
	check(figure.tone == 2 and figure.root.scale.x > 1.32, "battle uses saved tone and larger model")
	var gear: Node3D = figure.root.get_node("OrchardAccessory")
	var before := gear.position
	battle.upgrade(id)
	cast.sync(0)
	check(figure.upgraded and gear.position != before and gear.get_meta(&"item") == &"dart_scarf",
		"upgrade refits the same item")
	app.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	check_cells()
	await create_timer(.2).timeout
	print("Monkey gallery: %d checks, %d failures" % [checks, failed])
	quit(int(failed != 0))


func check_camera(page: Gallery) -> void:
	var viewer := page.stage
	var pos := viewer.get_global_rect().get_center()
	var event := InputEventMouseButton.new()
	event.position = pos
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event, true)
	var old := viewer.yaw
	point(pos + Vector2(70, 22), Vector2(70, 22))
	event.pressed = false
	root.push_input(event, true)
	check(viewer.yaw != old and viewer.pitch > .18, "drag rotates and tilts")
	press(find(page, "放大"))
	check(viewer.zoom > 1.0, "zoom in")
	press(find(page, "自动旋转"))
	viewer._process(.05)
	check(viewer.rotating, "automatic rotation")
	press(find(page, "视角复位"))
	check(viewer.zoom == 1.0 and viewer.yaw == old and not viewer.rotating, "reset camera")


func wait_model(page: Gallery) -> void:
	while not page.stage.figure:
		await process_frame


func check_models(page: Gallery) -> void:
	for index in Gallery.Data.TOWERS.size():
		press(page._roster[index])
		for form in 2:
			press(page._forms[form])
			await wait_model(page)
			var viewer := page.stage
			var key: String = Gallery.Data.TOWERS[index]
			check(viewer.kind == key and int(viewer.figure.upgraded) == form, "gallery model " + key)
			var model := viewer.figure._model
			var suffix := "_upgraded" if form else ""
			check(model.scene_file_path == "res://assets/models/gallery/" + key + suffix + ".glb",
				"dedicated high-detail scene " + key)
			var meshes := model.find_children("*", "MeshInstance3D", true, false)
			var triangles := 0
			for mesh: MeshInstance3D in meshes:
				triangles += mesh.mesh.surface_get_array_index_len(0) / 3
			var finish := meshes[0].get_active_material(0) as StandardMaterial3D
			check(triangles >= 290000 and finish.albedo_texture.get_width() == 4096
				and finish.normal_texture.get_width() == 4096 and finish.roughness_texture.get_width() == 4096,
				"detailed geometry and material maps " + key)
			press(find(page, "面部特写"))
			check(viewer.zoom > 3.0 and viewer.camera.size < 1.0, "face close-up " + key)
			press(find(page, "视角复位"))
			for choice in page._items:
				if choice.visible:
					press(choice)
					var gear := viewer.figure.root.get_node_or_null("OrchardAccessory")
					check((gear != null) == (page.item != &""), "try accessory " + String(page.item))
			press(find(page, "演示攻击"))
			viewer._process(.27)
			check(viewer._action != null and viewer._action.model != null, "animated " + key)
			viewer._process(3.0)
			check(not viewer._action and viewer.zoom == 1.0, "preview ends " + key)


func check_cells() -> void:
	for level in range(1, 7):
		var b := Battle.new()
		b.setup(level, {})
		var legal := b.ground.cells.size() >= 12
		for at: Vector2 in b.ground.cells:
			legal = legal and Ground.square(at).size == Vector2(64, 64) and Ground.center(at) == at
			legal = legal and Ground.AREA.encloses(Ground.square(at))
			legal = legal and b.curve.get_closest_point(at).distance_to(at) >= Ground.ROAD_RADIUS + Ground.FOOTPRINT - .01
		check(legal, "legal and aligned grid for map %d" % level)
		b.free()

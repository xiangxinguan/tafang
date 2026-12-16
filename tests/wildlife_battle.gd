extends SceneTree

const Main := preload("res://scenes/main.tscn")
const Page := preload("res://scripts/ui/battle_screen.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Rush := preload("res://scripts/battle/bear_rush.gd")
const Actor := preload("res://scripts/ui/wildlife_actor.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, key: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", key)


func shot(key: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	for flag in OS.get_cmdline_user_args():
		if flag.begins_with("--proof="):
			var folder := flag.trim_prefix("--proof=")
			root.get_texture().get_image().save_png(folder.path_join(key+".png"))


func run() -> void:
	var app := Main.instantiate()
	app.save = Save.new("user://beasts-%d.cfg" % Time.get_ticks_usec())
	root.add_child(app)
	app._start(6, {"wave":9})
	var page := app.current as Page
	var battle := page.battle
	battle.start_wave()
	battle.set_physics_process(false)
	while battle.animals.back().kind != "bear":
		battle._physics_process(1.0/60)
	for i in 94:
		battle._physics_process(1.0/60)
	check(battle.use_command(), "moon command")
	for i in 39:
		battle._physics_process(1.0/60)
	await create_timer(.42).timeout
	if battle.paused:
		page._resume()
		battle.set_physics_process(false)
	await shot("moon-wave10")
	var actors := page.board.cast_layer.wildlife
	var seen := {}
	for animal in battle.animals:
		var actor: Actor = actors[animal]
		check(actor.cargo.visible == (animal.carrying > 0), "cargo sync")
		var mesh := actor.rig.get_node("Coat") as MeshInstance3D
		check(mesh.material_override == null, "original material")
		if seen.has(animal.kind):
			check(seen[animal.kind] == mesh.mesh, "shared mesh")
		seen[animal.kind] = mesh.mesh
	check(seen.size() == 6, "all six actors")
	for kind: String in seen:
		check_gait(page.board.cast_layer.stage, kind)
	var snow := weakref(page.snow) as WeakRef
	page.replay_requested.emit()
	await process_frame
	check(not snow.get_ref() and not app.current.snow.visible, "restart")
	page = app.current
	page.battle.start_wave()
	page.battle.use_command()
	snow = weakref(page.snow)
	page._pause()
	page.quit_requested.emit()
	app._home()
	await process_frame
	check(not snow.get_ref(), "home")
	app._start_rule(&"bear")
	page = app.current
	check(not page.snow and not page.dock.command_button, "rule mode")
	battle = page.battle
	battle.active = true
	battle.set_physics_process(false)
	battle._spawn("bear")
	var boss := battle.animals[0]
	boss.distance = 396
	boss.position = battle.curve.sample_baked(boss.distance)
	battle._hit(boss, 30, true)
	for i in 47:
		battle._physics_process(1.0/60)
	await create_timer(.25).timeout
	await shot("windup")
	var bear: Actor = page.board.cast_layer.wildlife[boss]
	var tilt := bear.rig.get_bone_pose_rotation(bear.joints.Neck).get_euler().x
	check(tilt > .18 and boss.distance == 396 and boss.rush.phase == Rush.Phase.WINDUP, "brace")
	battle._physics_process(1.0/60)
	check(boss.rush.phase == Rush.Phase.RUSH, "48th tick")
	for i in 45:
		battle._physics_process(1.0/60)
	await shot("charge")
	check(boss.distance > 500 and bear.phase > 0, "charging")
	for i in 45:
		battle._physics_process(1.0/60)
	check(boss.rush.phase == Rush.Phase.SPENT, "90 ticks of rush")
	app._start_daily({"date":page.DailyConfig.today(), "level_id":6,
		"initial_coins":220, "waves":[{"raccoon":2,"bear":1}]})
	page = app.current
	check(not page.snow and not page.dock.command_button, "daily")
	page.battle.start_wave()
	await process_frame
	await process_frame
	check(page.board.cast_layer.wildlife.values()[0] is Actor, "daily actor")
	app.free()
	await create_timer(.2).timeout
	print("Wildlife battle ", checks, " failures ", failures)
	quit(int(failures>0))


func check_gait(stage: SubViewport, kind: String) -> void:
	var actor := Actor.new(stage, kind)
	var animal := Actor.Animal.new(kind, Vector2.ZERO)
	var hits: Array[Dictionary] = []
	actor.follow(animal, Vector2.DOWN, 0, hits)
	var foot := actor.joints.FootL as int
	var height := actor.rig.get_bone_global_rest(foot).origin.y
	var stride: float = actor.root.scale.x * Actor.GAIT[kind][1]
	var planted := actor.root.transform * actor.rig.get_bone_global_pose(foot).origin
	actor.root.position.z = .25 * stride
	actor.follow(animal, Vector2.DOWN, .10, hits)
	var middle := actor.root.transform * actor.rig.get_bone_global_pose(foot).origin
	check(absf(middle.z - planted.z) < .012, "stance foot stays planted "+kind)
	check(absf(middle.y / actor.root.scale.x - height) < .009, "foot at ground "+kind)
	var phase := actor.phase
	actor.follow(animal, Vector2.DOWN, .14, hits)
	check(actor.phase == phase, "stationary phase "+kind)
	actor.root.position.z = .75 * stride
	actor.follow(animal, Vector2.DOWN, .25, hits)
	check(actor.rig.get_bone_global_pose(foot).origin.y > height + .04, "swing foot clears ground "+kind)
	animal.carrying = 1
	actor.follow(animal, Vector2.UP, .30, hits)
	actor.follow(animal, Vector2.UP, .95, hits)
	check(actor.cargo.visible and actor.cargo.position.y > .40, "return holding fruit "+kind)
	animal.carrying = 0
	actor.follow(animal, Vector2.UP, 1.0, hits)
	check(not actor.cargo.visible, "no phantom fruit "+kind)
	actor.root.free()

extends SceneTree

const Main := preload("res://scenes/main.tscn")
const Screen := preload("res://scripts/ui/battle_screen.gd")
const Cast := preload("res://scripts/ui/orchard_cast.gd")
const Data := preload("res://data/campaign.gd")
const Save := preload("res://scripts/save/campaign_save.gd")

class TestSave extends Save:
	func _write() -> void:
		pass

var checks := 0
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var app := Main.instantiate()
	app.save = TestSave.new("user://monkey-variant-test.cfg")
	app.save.best = 6
	app.save.appearance[&"dart"] = &"dart_scarf"
	root.add_child(app)
	app._start(6, {"coins": 5000})
	var screen: Screen = app.current
	var ids: Array[int] = []
	for kind: String in Data.TOWERS:
		var spot: Vector2 = screen.battle.ground.cells.find_key(-1)
		var id := screen.battle.build_tower(spot, kind)
		check(id >= 0, "built " + kind)
		if id < 0:
			app.free()
			quit(1)
			return
		ids.append(id)
	screen.board.cast_layer.sync(0.0)
	for i in ids.size():
		var kind: String = Data.TOWERS[i]
		var id := ids[i]
		var figure: Cast.Figure = screen.board.cast_layer.monkeys[id]
		var actor := figure.root
		var accessory := actor.get_node_or_null("OrchardAccessory")
		var position := actor.position
		var old := figure._model
		if kind == "dart":
			check(accessory != null, "equipped accessory appears on the new base monkey")
		check(old.scene_file_path.ends_with("/monkeys/" + kind + ".glb"), "base variant for " + kind)
		check(has_texture(old), "base texture for " + kind)
		screen.slot = id
		screen._upgrade()
		screen.board.cast_layer.sync(0.0)
		var replacement := figure._model
		check(screen.battle.towers[id].upgraded and figure.upgraded and old.get_parent() == null,
			"upgrading replaces the displayed model for " + kind)
		check(replacement.scene_file_path.ends_with("/monkeys/" + kind + "_upgraded.glb") and has_texture(replacement),
			"upgrade variant and texture for " + kind)
		check(figure.root == actor and actor.position == position
			and actor.get_node_or_null("OrchardAccessory") == accessory,
			"upgrading preserves tower placement and accessories for " + kind)
	app._start(6, app.save.pending)
	screen = app.current
	screen.board.cast_layer.sync(0.0)
	for i in ids.size():
		var figure: Cast.Figure = screen.board.cast_layer.monkeys[ids[i]]
		var model := figure._model
		check(figure.upgraded and model.scene_file_path.ends_with("_upgraded.glb"),
			"resume shows upgraded " + String(Data.TOWERS[i]))
	screen.battle.start_wave()
	screen.board.cast_layer.sync(0.0)
	check(not screen.board.cast_layer.wildlife.is_empty(), "normal animal scene still appears in the first wave")
	app.free()
	await create_timer(0.15).timeout
	print("Monkey variants: %d checks, %d failures" % [checks, failures])
	quit(failures)


func has_texture(actor: Node) -> bool:
	var meshes := actor.find_children("*", "MeshInstance3D", true, false)
	if meshes.is_empty():
		return false
	var mesh: MeshInstance3D = meshes[0]
	var material := mesh.get_active_material(0) as StandardMaterial3D
	return material != null and material.albedo_texture != null


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)

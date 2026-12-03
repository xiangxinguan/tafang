extends SceneTree

const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Animal := preload("res://scripts/battle/animal.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Prep := preload("res://data/orchard_prep.gd")
const Cosmetics := preload("res://data/orchard_cosmetics.gd")
const PATH := "user://orchard_cosmetics_fixture.cfg"

var checks := 0
var errors := 0


func _initialize() -> void:
	call_deferred("run")


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ", label)


func run() -> void:
	DirAccess.remove_absolute(PATH)
	rewards()
	cart()
	DirAccess.remove_absolute(PATH)
	print("Orchard cosmetics: %d checks, %d failures" % [checks, errors])
	quit(int(errors > 0))


func rewards() -> void:
	var save := Save.new(PATH)
	var limits: Array[int] = []
	for reward: Dictionary in Cosmetics.REWARDS:
		limits.append(reward.stars)
	check(limits == [2, 4, 8, 12, 16, 18], "six star reward thresholds")
	check(not save.equip_appearance(&"roof", &"leaf_roof"), "locked decoration cannot be equipped")
	save.finish(1, true, 16)
	check(save.total_stars() == 2 and save.equip_appearance(&"roof", &"leaf_roof"), "first tier unlocks at two")
	check(save.equip_appearance(&"dart", &"dart_knot"), "two-star dart accessory is selectable")
	check(not save.equip_appearance(&"roof", &"dart_knot"), "an item belongs to its own slot")
	for id in range(1, 6):
		save.finish(id, true, 20)
	save.finish(6, true, 16)
	check(save.total_stars() == 17 and not save.equip_moon(), "moon set locked at 17")
	check(Cosmetics.next_reward(17).stars == 18, "next award is one more star")
	save.finish(6, true, 20)
	check(save.total_stars() == 18 and save.equip_moon(), "perfect six-level result unlocks full set")
	check(save.equip_appearance(&"roof", &"leaf_roof")
		and save.equip_appearance(&"plaque", &"stone_plaque")
		and save.equip_appearance(&"net", &"net_belt")
		and save.equip_appearance(&"drum", &"drum_ribbon"), "moon set pieces can mix with earlier rewards")
	var old := Save.new(PATH)
	check(old.appearance == {&"roof": &"leaf_roof", &"plaque": &"stone_plaque",
		&"lamp": &"moon_lamps", &"dart": &"dart_knot", &"net": &"net_belt", &"drum": &"drum_ribbon"},
		"all six slots persisted and reloaded together")
	check(old.total_stars() == 18 and Cosmetics.next_reward(18).is_empty(), "18 stored with no next tier")


func cart() -> void:
	var early := Battle.new()
	early.setup(4, {}, {}, 3)
	check(Prep.warehouse(3) == 1 and not early.equip_module(&"cart"), "station and cart locked before clear four")
	early.free()
	var battle := Battle.new()
	battle.setup(4, {"coins": 500}, {}, 4)
	check(Prep.warehouse(4) == 2 and battle.equip_module(&"cart") and battle.coins == 465,
		"clear four activates station and cart costs 35")
	var switches: Array[StringName] = []
	battle.module_triggered.connect(func(key: StringName, _at: Vector2) -> void: switches.append(key))
	var spots := battle.ground.cells.keys()
	var first: Vector2 = spots[0]
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return a.distance_squared_to(first) < b.distance_squared_to(first))
	var one := battle.build_tower(first, "dart")
	var two := battle.build_tower(spots[1], "dart")
	battle.start_wave()
	battle.animals.clear()
	for i in 2:
		carrier(battle, first + Vector2(40, 0), 130.0 + i)
	var base := battle.coins
	battle._fire(one, battle.towers[one])
	battle._fire(two, battle.towers[two])
	check(battle.recovered == 2 and battle.coins == base + 15 and switches == [&"cart"],
		"two kills in one tick return both cargoes and pay one cart bonus")
	battle.active = false
	battle.wave += 1
	battle.start_wave()
	carrier(battle, first + Vector2(40, 0), 150.0)
	battle._fire(one, battle.towers[one])
	check(battle.recovered == 3 and battle.coins == base + 25 and switches.size() == 2,
		"next wave permits one more cart bonus")
	battle.free()


func carrier(battle: Battle, at: Vector2, distance: float) -> void:
	var mouse := Animal.new("mouse", at)
	mouse.health = 1
	mouse.distance = distance
	mouse.take_bananas(battle.bananas)
	battle.bananas -= mouse.carrying
	battle.animals.append(mouse)

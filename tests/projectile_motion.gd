extends SceneTree

const Data := preload("res://data/campaign.gd")
const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Board := preload("res://scripts/ui/orchard_board.gd")

var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr(message)


func _run() -> void:
	for kind: String in Data.TOWERS:
		_check_attack(kind)
	await create_timer(.10).timeout
	print("Projectile motion: %d checks, %d failures" % [checks, failures])
	quit(int(failures > 0))


func _check_attack(kind: String) -> void:
	var battle := Battle.new()
	battle.setup(6, {})
	root.add_child(battle)
	var board := Board.new()
	board.battle = battle
	root.add_child(board)
	board.pause(true)
	var anchor: Vector2 = battle.ground.cells.keys()[65]
	battle.coins = 500
	var id := battle.build_tower(anchor, kind)
	if id < 0:
		_check(false, kind + ": tower could not be built")
		board.free()
		battle.free()
		return
	var target := Battle.Animal.new("mouse", anchor + Vector2(100, 15))
	target.health = 1
	target.distance = 100.0
	battle.animals.append(target)
	if kind in ["drum", "king"]:
		battle.animals.append(Battle.Animal.new("mouse", anchor + Vector2(105, 40)))
		battle.animals.append(Battle.Animal.new("mouse", anchor + Vector2(125, 50)))
	battle._fire(id, battle.towers[id])
	var fx := board.fx
	var pending := fx.projectiles.flights
	_check(target.health == 0 and not battle.animals.has(target), kind + ": immediate battle resolution")
	_check(pending.size() == (3 if kind == "drum" else 1), kind + ": expected sequence")
	if pending.is_empty():
		board.free()
		battle.free()
		return
	var shot := pending[0]
	_check(shot.kind == kind and shot.target == target, kind + ": correct projectile and target")
	_check(shot.duration > 0 and fx.hits[0].time > fx.clock, kind + ": sparks wait for arrival")
	battle.speed = 2
	fx._process(shot.duration / 4.0)
	board.cast_layer.sync(1.0 / 60.0)
	_check(shot.model != null and shot.model.visible, kind + ": 3D projectile visible midflight")
	_check(board.cast_layer.wildlife.has(target), kind + ": target stays visible until impact")
	if kind == "drum":
		_check(is_equal_approx(pending[1].starts, shot.arrives())
			and pending[1].previous == target, "thunder bead jumps from the last hit")
	elif kind == "king":
		_check(not board.cast_layer.monkeys[id].weapon.visible, "held staff hidden during sweep")
	elif kind == "net":
		_check(shot.model.scale.x > 0.35, "mesh opened in flight")
	_check(is_equal_approx(fx.clock, shot.duration / 2.0), kind + ": double speed updates the timeline")
	_check(not fx.is_processing() and not board.is_processing(), kind + ": pause freezes rendering updates")
	fx._process(1.0)
	board.cast_layer.sync(1.0 / 60.0)
	_check(fx.projectiles.flights.is_empty() and not board.cast_layer.wildlife.has(target),
		kind + ": expired projectile and defeated model are cleared")
	if kind == "king":
		_check(board.cast_layer.monkeys[id].weapon.visible, "staff returns after sweep")
	board.free()
	battle.free()

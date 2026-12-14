extends Path2D

signal changed
signal tower_sold(id: int)
signal tower_placed(kind: String)

const Data := preload("res://data/campaign.gd")
const Tactics := preload("res://data/tower_tactics.gd")
const Ground := preload("res://data/build_ground.gd")
const SELL_FRACTION := 0.70

var level_id := 1
var ground := Ground.new()
var paused := false
var over := false
var coins: int
var king_built := false
var towers: Dictionary = {}
var tower_limit := 0
var specializations_enabled := false
var _next_id := 0


func _restore_towers(snapshot: Dictionary, path: PackedVector2Array, slots: Array) -> void:
	towers = snapshot.get("towers", {}).duplicate(true)
	ground.setup(level_id, Array(path))
	for unplaced in ground.restore(towers, slots):
		coins += Data.tower_investment(towers[unplaced])
		towers.erase(unplaced)
	for key: int in towers:
		_next_id = maxi(_next_id, key + 1)


func can_build(kind: String) -> bool:
	var stats: Dictionary = Data.MONKEYS[kind]
	return not paused and not over and level_id >= stats.level and coins >= stats.cost \
		and not (kind == "king" and king_built) and not tower_limit_reached()


func tower_limit_reached() -> bool:
	return tower_limit > 0 and towers.size() >= tower_limit


func tower_at(point: Vector2) -> int:
	return ground.cells.get(Ground.center(point), -1)


func space_free(point: Vector2) -> bool:
	return ground.vacant(point)


func build_tower(point: Vector2, kind: String) -> int:
	if not can_build(kind) or not space_free(point):
		return -1
	var id := _next_id
	_next_id += 1
	var at := Ground.center(point)
	towers[id] = {"kind": kind, "upgraded": false, "cooldown": 0.0, "position": at}
	king_built = king_built or kind == "king"
	ground.cells[at] = id
	coins -= int(Data.MONKEYS[kind].cost)
	tower_placed.emit(kind)
	_towers_changed()
	return id


func upgrade(index: int) -> bool:
	if paused or over or not towers.has(index):
		return false
	var tower: Dictionary = towers[index]
	var price: int = Data.MONKEYS[tower.kind].upgrade
	if tower.upgraded or coins < price:
		return false
	tower.upgraded = true
	coins -= price
	_towers_changed()
	return true


func set_priority(id: int, priority: StringName) -> bool:
	if paused or over or not towers.has(id) or not Tactics.PRIORITIES.has(priority):
		return false
	var tower: Dictionary = towers[id]
	if tower.get("priority", Tactics.RESCUE) == priority:
		return false
	tower.priority = priority
	_towers_changed()
	return true


func can_specialize(id: int) -> bool:
	if not specializations_enabled or paused or over or not towers.has(id):
		return false
	var tower: Dictionary = towers[id]
	return tower.upgraded and tower.get("specialization", &"") == &"" \
		and coins >= Data.specialization_price(tower.kind)


func specialize(id: int, branch: StringName) -> bool:
	if not Tactics.BRANCHES.has(branch) or not can_specialize(id):
		return false
	var tower: Dictionary = towers[id]
	tower.specialization = branch
	coins -= Data.specialization_price(tower.kind)
	_towers_changed()
	return true


func sell_price(id: int) -> int:
	return roundi(Data.tower_investment(towers[id]) * SELL_FRACTION)

func sell(id: int) -> void:
	if paused or over or not towers.has(id):
		return
	coins += sell_price(id)
	ground.cells[towers[id].position] = -1
	towers.erase(id)
	tower_sold.emit(id)
	_towers_changed()


func _towers_changed() -> void:
	changed.emit()

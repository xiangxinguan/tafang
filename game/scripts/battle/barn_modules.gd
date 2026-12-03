extends RefCounted

const Prep := preload("res://data/orchard_prep.gd")
const Animal := preload("res://scripts/battle/animal.gd")

var cleared := 0
var selected: StringName = &""
var locked := false
var spent := false


func setup(snapshot: Dictionary, campaign_cleared: int) -> void:
	cleared = campaign_cleared
	locked = bool(snapshot.get("module_locked", int(snapshot.get("wave", 0)) > 0))
	var saved := StringName(snapshot.get("module", ""))
	if available(saved):
		selected = saved


func available(key: StringName) -> bool:
	return cleared >= int(Prep.MODULES[key].clear) if Prep.MODULES.has(key) else key == &""


func price(key: StringName) -> int:
	return int(Prep.MODULES[key].price) if key != &"" else 0


func equip(key: StringName, coins: int) -> int:
	if locked or key == selected or not available(key):
		return -1
	var balance := coins + price(selected) - price(key)
	if balance >= 0:
		selected = key
	return balance


func take(animal: Animal, stock: int) -> bool:
	var limit := stock
	var used := false
	if not spent and animal.kind != "bear":
		if selected == &"lockbox" and animal.kind != "mouse" and mini(stock, animal.stats.carry) >= 2:
			limit = mini(stock, animal.stats.carry) - 1
			used = true
		elif selected == &"bell" and stock > 0:
			animal.apply_slow(.25)
			used = true
	animal.take_bananas(limit)
	spent = spent or used
	return used


func return_bonus() -> int:
	if selected != &"cart" or spent:
		return 0
	spent = true
	return Prep.CART_COINS

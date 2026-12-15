extends RefCounted

const PATH := "user://campaign.cfg"
const Data := preload("res://data/campaign.gd")
const Prep := preload("res://data/orchard_prep.gd")
const Cosmetics := preload("res://data/orchard_cosmetics.gd")
const Wallet := preload("res://scripts/save/orchard_wallet.gd")

var best := 0
var final_best := 0
var pending: Dictionary = {}
var appearance: Dictionary = {}
var warehouse_tier := 0
var wallet := Wallet.new()
var tutorial_done := false
var _stars: Dictionary = {}
var _path: String
var _save_error := OK
var complete: bool:
	get: return best >= Data.LEVELS.size()


func _init(path := PATH) -> void:
	_path = path
	var config := ConfigFile.new()
	if config.load(_path) == OK:
		best = config.get_value("campaign", "cleared", 0)
		final_best = config.get_value("campaign", "final_best", 0)
		pending = config.get_value("campaign", "wave_start", {})
		_stars = config.get_value("campaign", "stars", {})
		appearance = config.get_value("orchard", "appearance", {})
		warehouse_tier = clampi(int(config.get_value("orchard", "warehouse_tier", Prep.warehouse(best))),
			0, Prep.warehouse(best))
		tutorial_done = config.get_value("orchard", "tutorial_done", false)
		wallet.restore(config.get_value("orchard", "wallet", {}))


func stars(level: int) -> int:
	return int(_stars.get(level, int(level <= best)))


func total_stars() -> int:
	var total := 0
	for level in range(1, Data.LEVELS.size() + 1):
		total += stars(level)
	return total


func upgrade_warehouse() -> bool:
	if warehouse_tier >= Prep.warehouse(best):
		return false
	var previous := wallet.snapshot()
	var price: int = Prep.UPGRADE_PRICES[warehouse_tier + 1]
	if not wallet.spend(price, Prep.WAREHOUSES[warehouse_tier + 1]):
		return false
	warehouse_tier += 1
	_write()
	if _save_error != OK:
		wallet.restore(previous)
		warehouse_tier -= 1
		return false
	return true


func owns(item: StringName) -> bool:
	var target := Cosmetics.threshold(item)
	return item == &"" or wallet.owned.has(item) or (target > 0 and total_stars() >= target)


func equip_appearance(slot: StringName, item: StringName, tone := -1) -> bool:
	if not Cosmetics.allowed(slot, item) or not owns(item):
		return false
	var previous := appearance.duplicate()
	_set_tone(slot, tone)
	if item == &"":
		appearance.erase(slot)
	else:
		appearance[slot] = item
	_write()
	if _save_error != OK:
		appearance = previous
		return false
	return true


func _set_tone(slot: StringName, tone: int) -> void:
	if not Cosmetics.MONKEY_SLOTS.has(slot) or tone < 0 or tone >= Cosmetics.TONES.size():
		return
	var key := String(slot) + "_tone"
	if tone == 0:
		appearance.erase(key)
	else:
		appearance[key] = tone


func buy_appearance(slot: StringName, item: StringName, tone := -1) -> bool:
	if not Cosmetics.allowed(slot, item) or not Cosmetics.PRICES.has(item) or owns(item):
		return false
	return _purchase({slot: item}, Cosmetics.PRICES[item], Cosmetics.SLOTS[slot].items[item], tone)


func bamboo_set_price() -> int:
	var remaining := 0
	for item: StringName in Cosmetics.BAMBOO_SET.values():
		if not owns(item):
			remaining += int(Cosmetics.PRICES[item])
	return mini(remaining, Cosmetics.SET_PRICE)


func equip_bamboo_set() -> bool:
	return _purchase(Cosmetics.BAMBOO_SET, bamboo_set_price(), "苔竹蕉仓套装")


func _purchase(items: Dictionary, price: int, title: String, tone := -1) -> bool:
	var funds := wallet.snapshot()
	var look := appearance.duplicate()
	if price > 0 and not wallet.spend(price, title):
		return false
	for slot: StringName in items:
		_set_tone(slot, tone)
		wallet.owned[items[slot]] = true
		appearance[slot] = items[slot]
	_write()
	if _save_error != OK:
		wallet.restore(funds)
		appearance = look
		return false
	return true


func check_in(date: String) -> int:
	var funds := wallet.snapshot()
	var award := wallet.check_in(date)
	if award > 0:
		_write()
		if _save_error != OK:
			wallet.restore(funds)
			return 0
	return award


func reward_other_match(match_id: String, won: bool, first_challenge := false) -> int:
	var funds := wallet.snapshot()
	var award := wallet.reward(match_id, won, 0, first_challenge)
	if award > 0:
		_write()
		if _save_error != OK:
			wallet.restore(funds)
			return 0
	return award


func equip_moon() -> bool:
	if total_stars() < Cosmetics.threshold(&"campaign_badge"):
		return false
	appearance.merge(Cosmetics.MOON, true)
	_write()
	return true


func snapshot(value: Dictionary) -> void:
	pending = value
	_write()


func complete_tutorial() -> void:
	tutorial_done = true
	_write()


func finish(level: int, won: bool, bananas: int, capacity := Data.BANANAS, match_id := "") -> bool:
	var previous_best := best
	var previous_final := final_best
	var previous_pending := pending
	var previous_stars := _stars.duplicate()
	var before := stars(level)
	var funds := wallet.snapshot()
	var first := won and level > best
	if won:
		_stars[level] = maxi(stars(level), Prep.stars_for(true, bananas, capacity))
	if first:
		best = level
	if won and level == Data.LEVELS.size():
		final_best = maxi(bananas, final_best)
	if pending.get("level") == level:
		pending = {}
	wallet.reward(match_id, won, maxi(0, stars(level) - before), false)
	_write()
	if _save_error != OK:
		best = previous_best
		final_best = previous_final
		pending = previous_pending
		_stars = previous_stars
		wallet.restore(funds)
		return false
	return first


func _write() -> void:
	var config := ConfigFile.new()
	config.set_value("campaign", "cleared", best)
	config.set_value("campaign", "final_best", final_best)
	config.set_value("campaign", "wave_start", pending)
	config.set_value("campaign", "stars", _stars)
	config.set_value("orchard", "appearance", appearance)
	config.set_value("orchard", "warehouse_tier", warehouse_tier)
	config.set_value("orchard", "tutorial_done", tutorial_done)
	config.set_value("orchard", "wallet", wallet.snapshot())
	var temporary := _path + ".tmp"
	_save_error = config.save(temporary)
	if _save_error == OK:
		_save_error = DirAccess.rename_absolute(temporary, _path)

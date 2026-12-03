extends RefCounted

const PATH := "user://campaign.cfg"
const Data := preload("res://data/campaign.gd")
const Prep := preload("res://data/orchard_prep.gd")
const Cosmetics := preload("res://data/orchard_cosmetics.gd")

var best := 0
var final_best := 0
var pending: Dictionary = {}
var appearance: Dictionary = {}
var tutorial_done := false
var _stars: Dictionary = {}
var _path: String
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
		tutorial_done = config.get_value("orchard", "tutorial_done", false)


func stars(level: int) -> int:
	return int(_stars.get(level, int(level <= best)))


func total_stars() -> int:
	var total := 0
	for level in range(1, Data.LEVELS.size() + 1):
		total += stars(level)
	return total


func equip_appearance(slot: StringName, item: StringName) -> bool:
	if item != &"" and (not Cosmetics.SLOTS[slot].items.has(item)
			or total_stars() < Cosmetics.threshold(item)):
		return false
	if item == &"":
		appearance.erase(slot)
	else:
		appearance[slot] = item
	_write()
	return true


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


func finish(level: int, won: bool, bananas: int) -> bool:
	var first := won and level > best
	if won:
		_stars[level] = maxi(stars(level), Prep.stars_for(true, bananas))
	if first:
		best = level
	if won and level == Data.LEVELS.size():
		final_best = maxi(bananas, final_best)
	if pending.get("level") == level:
		pending = {}
	_write()
	return first


func _write() -> void:
	var config := ConfigFile.new()
	config.set_value("campaign", "cleared", best)
	config.set_value("campaign", "final_best", final_best)
	config.set_value("campaign", "wave_start", pending)
	config.set_value("campaign", "stars", _stars)
	config.set_value("orchard", "appearance", appearance)
	config.set_value("orchard", "tutorial_done", tutorial_done)
	config.save(_path)

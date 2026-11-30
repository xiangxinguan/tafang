extends RefCounted

const PATH := "user://campaign.cfg"
const Data := preload("res://data/campaign.gd")

var best := 0
var final_best := 0
var pending: Dictionary = {}
var complete: bool:
	get: return best >= Data.LEVELS.size()


func _init() -> void:
	var config := ConfigFile.new()
	if config.load(PATH) == OK:
		best = config.get_value("campaign", "cleared", 0)
		final_best = config.get_value("campaign", "final_best", 0)
		pending = config.get_value("campaign", "wave_start", {})


func snapshot(value: Dictionary) -> void:
	pending = value
	_write()


func finish(level: int, won: bool, bananas: int) -> bool:
	var first := won and level > best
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
	config.save(PATH)

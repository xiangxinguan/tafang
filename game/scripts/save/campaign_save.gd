extends RefCounted

const PATH := "user://campaign.cfg"

var best := 0
var pending: Dictionary = {}


func _init() -> void:
	var config := ConfigFile.new()
	if config.load(PATH) == OK:
		best = config.get_value("campaign", "cleared", 0)
		pending = config.get_value("campaign", "wave_start", {})


func snapshot(value: Dictionary) -> void:
	pending = value
	_write()


func finish(level: int, won: bool) -> bool:
	var first := won and level > best
	if first:
		best = level
	if pending.get("level") == level:
		pending = {}
	_write()
	return first


func _write() -> void:
	var config := ConfigFile.new()
	config.set_value("campaign", "cleared", best)
	config.set_value("campaign", "wave_start", pending)
	config.save(PATH)

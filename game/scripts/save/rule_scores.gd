extends RefCounted

const Rules := preload("res://data/rule_challenges.gd")
const PATH := "user://rule_challenges.cfg"

var plaque: StringName:
	get: return StringName(_data.get_value("rewards", "plaque", ""))
var _data := ConfigFile.new()
var _path: String


func _init(path := PATH) -> void:
	_path = path
	_data.load(_path)


func best(key: StringName) -> Dictionary:
	return _data.get_value("scores", key, {"completed": false, "bananas": 0, "recovered": 0})


func finish(key: StringName, won: bool, bananas: int, recovered: int) -> bool:
	var record := best(key)
	var reached := Rules.reached(key, won, recovered)
	var first := reached and not bool(record.completed)
	if won:
		record.bananas = maxi(record.bananas, bananas)
		record.recovered = maxi(record.recovered, recovered)
	if reached:
		record.completed = true
	_data.set_value("scores", key, record)
	_data.save(_path)
	return first


func equip_plaque(key: StringName) -> bool:
	if key != &"" and not best(key).completed:
		return false
	if key == plaque:
		return true
	_data.set_value("rewards", "plaque", String(key))
	_data.save(_path)
	return true


func appearance(campaign: Dictionary) -> Dictionary:
	if plaque == &"":
		return campaign
	var look := campaign.duplicate()
	look[&"plaque"] = plaque
	return look

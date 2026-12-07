extends RefCounted

const PATH := "user://daily_scores.cfg"

var _scores := ConfigFile.new()
var _path: String


func _init(path := PATH) -> void:
	_path = path
	_scores.load(_path)


func best(date: String, version: int, built_in := false) -> int:
	var section := "built_in/" + date if built_in else date
	return _scores.get_value(section, str(version), 0)


func record(date: String, version: int, bananas: int, built_in := false) -> int:
	var previous := best(date, version, built_in)
	if bananas > previous:
		var section := "built_in/" + date if built_in else date
		_scores.set_value(section, str(version), bananas)
		_scores.save(_path)
	return maxi(previous, bananas)

extends RefCounted

const PATH := "user://daily_scores.cfg"

var _scores := ConfigFile.new()


func _init() -> void:
	_scores.load(PATH)


func best(date: String, version: int) -> int:
	return _scores.get_value(date, str(version), 0)


func record(date: String, version: int, bananas: int) -> int:
	var previous := best(date, version)
	if bananas > previous:
		_scores.set_value(date, str(version), bananas)
		_scores.save(PATH)
	return maxi(previous, bananas)

extends RefCounted

const Data := preload("res://data/campaign.gd")

var _upcoming: Array[String] = []
var _interval: float
var _until_next: float


func start(counts: Array, interval: float) -> String:
	_upcoming = Data.wave_order(counts)
	_interval = interval
	_until_next = interval
	return _upcoming.pop_front()


func advance(delta: float) -> String:
	if _upcoming.is_empty():
		return ""
	_until_next -= delta
	if _until_next > 0.000001:
		return ""
	_until_next += _interval
	return _upcoming.pop_front()


func is_empty() -> bool:
	return _upcoming.is_empty()

extends RefCounted

const ROTATION := [
	{"level_id": 1, "initial_coins": 220, "waves": [
		{"mouse": 4}, {"mouse": 6}, {"mouse": 5, "weasel": 1}, {"mouse": 7, "weasel": 1},
		{"mouse": 8, "weasel": 2}, {"mouse": 10, "weasel": 3},
	]},
	{"level_id": 2, "initial_coins": 240, "waves": [
		{"mouse": 5, "weasel": 1}, {"mouse": 6, "weasel": 2}, {"mouse": 5, "weasel": 3},
		{"mouse": 7, "weasel": 3}, {"mouse": 6, "weasel": 5}, {"mouse": 8, "weasel": 6},
	]},
	{"level_id": 3, "initial_coins": 250, "waves": [
		{"mouse": 5, "weasel": 1}, {"mouse": 6, "weasel": 2}, {"mouse": 6, "beetle": 1},
		{"mouse": 6, "weasel": 3, "beetle": 1}, {"mouse": 6, "weasel": 3, "beetle": 2},
		{"mouse": 8, "weasel": 4, "beetle": 3},
	]},
]
const VERSION := 1


static func schedule(date: String) -> Dictionary:
	var midnight := Time.get_unix_time_from_datetime_string(date + "T00:00:00")
	var day := floori(midnight / 86400.0)
	var result: Dictionary = ROTATION[posmod(day, ROTATION.size())].duplicate(true)
	result.merge({"date": date, "config_version": VERSION, "built_in": true})
	return result

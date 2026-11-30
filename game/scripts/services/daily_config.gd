extends RefCounted

const Data := preload("res://data/campaign.gd")
const SHANGHAI_OFFSET := 8 * 60 * 60


static func shanghai_date(unix_seconds: int) -> String:
	return Time.get_date_string_from_unix_time(unix_seconds + SHANGHAI_OFFSET)


static func today() -> String:
	return shanghai_date(int(Time.get_unix_time_from_system()))


static func parse(payload: Variant, date: String) -> Dictionary:
	if typeof(payload) != TYPE_DICTIONARY or payload.get("date") != date:
		return {}
	var level_id := _integer(payload.get("level_id"))
	var coins := _integer(payload.get("initial_coins"))
	var version := _integer(payload.get("config_version"))
	var waves: Variant = payload.get("waves")
	if level_id < 1 or level_id > Data.LEVELS.size() or coins < 0 or version < 1:
		return {}
	if typeof(waves) != TYPE_ARRAY or waves.is_empty():
		return {}
	var normalized: Array[Dictionary] = []
	for wave: Variant in waves:
		if typeof(wave) != TYPE_DICTIONARY:
			return {}
		var counts := {}
		for kind in wave:
			var count := _integer(wave[kind])
			if not Data.ENEMIES.has(kind) or count < 0:
				return {}
			if count > 0:
				counts[kind] = count
		if counts.is_empty():
			return {}
		normalized.append(counts)
	return {"date": date, "level_id": level_id, "initial_coins": coins,
		"config_version": version, "waves": normalized}


static func _integer(value: Variant) -> int:
	if typeof(value) not in [TYPE_FLOAT, TYPE_INT]:
		return -1
	if not (value >= 0 and value <= 2147483647 and value == floorf(value)):
		return -1
	return int(value)


static func battle_level(challenge: Dictionary) -> Dictionary:
	if challenge.is_empty():
		return {}
	var level: Dictionary = Data.LEVELS[challenge.level_id - 1].duplicate()
	var waves: Array = []
	for wave: Dictionary in challenge.waves:
		var counts: Array[int] = []
		for kind: String in Data.ANIMALS:
			counts.append(int(wave.get(kind, 0)))
		waves.append(counts)
	level.waves = waves
	level.cash = challenge.initial_coins
	return level


static func uses_boss(challenge: Dictionary) -> bool:
	for wave: Dictionary in challenge.get("waves", []):
		if wave.has("bear"):
			return true
	return false

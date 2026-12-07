extends Node

signal updated(state: int, schedule: Dictionary)

enum State { LOADING, READY, CACHED, BUILT_IN }

const Config := preload("res://scripts/services/daily_config.gd")
const Garden := preload("res://data/daily_garden.gd")
const CACHE_PATH := "user://daily_schedule.json"

var request := HTTPRequest.new()


func _ready() -> void:
	request.timeout = 5.0
	request.request_completed.connect(_received)
	add_child(request)


func refresh() -> void:
	updated.emit(State.LOADING, {})
	var endpoint := OS.get_environment("TAFANG_DAILY_CHALLENGE_URL")
	if endpoint.is_empty():
		endpoint = ProjectSettings.get_setting("daily_challenge/endpoint", "")
	if endpoint.strip_edges().is_empty() or request.request(endpoint) != OK:
		_offline(Config.today())


func _received(result: int, status: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var date := Config.today()
	if result != HTTPRequest.RESULT_SUCCESS:
		_offline(date)
		return
	var payload: Variant = JSON.parse_string(body.get_string_from_utf8())
	if status == 404 and typeof(payload) == TYPE_DICTIONARY and payload.get("error") == "no_schedule":
		if FileAccess.file_exists(CACHE_PATH):
			DirAccess.remove_absolute(CACHE_PATH)
		updated.emit(State.BUILT_IN, Garden.schedule(date))
		return
	var schedule := Config.parse(payload, date) if status == 200 else {}
	if schedule.is_empty():
		_offline(date)
		return
	var file := FileAccess.open(CACHE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(schedule))
		file.close()
	updated.emit(State.READY, schedule)


func _offline(date: String) -> void:
	var payload: Variant = null
	if FileAccess.file_exists(CACHE_PATH):
		payload = JSON.parse_string(FileAccess.get_file_as_string(CACHE_PATH))
	var schedule := Config.parse(payload, date)
	if schedule.is_empty():
		updated.emit(State.BUILT_IN, Garden.schedule(date))
	else:
		updated.emit(State.CACHED, schedule)

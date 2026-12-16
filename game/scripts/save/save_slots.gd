extends RefCounted

const Save := preload("res://scripts/save/campaign_save.gd")
const Daily := preload("res://scripts/save/daily_scores.gd")
const Rules := preload("res://scripts/save/rule_scores.gd")

var active := -1
var names: Dictionary = {}
var _root: String
var _index: String


func _init(root := "user://") -> void:
	_root = root
	_index = root.path_join("slots.cfg")
	var config := ConfigFile.new()
	if config.load(_index) == OK:
		names = config.get_value("slots", "names")
		active = config.get_value("slots", "active")
	else:
		for file in [Save.PATH, Daily.PATH, Rules.PATH]:
			if FileAccess.file_exists(path(file, 0)):
				names[0] = "原有存档"
				active = 0
				break


func path(file: String, id := active) -> String:
	var folder := _root if id <= 0 else _root.path_join("saves/%d" % id)
	return folder.path_join(file.get_file())


func next_id() -> int:
	return names.size() + 1 - int(names.has(0))


func create(title: String) -> bool:
	var id := next_id()
	if DirAccess.make_dir_recursive_absolute(path(Save.PATH, id).get_base_dir()) != OK:
		return false
	title = title.strip_edges()
	names[id] = title if not title.is_empty() else "蕉园 %02d" % id
	if select_slot(id):
		return true
	names.erase(id)
	return false


func select_slot(id: int) -> bool:
	var config := ConfigFile.new()
	config.set_value("slots", "names", names)
	config.set_value("slots", "active", id)
	var temp := _index + ".tmp"
	if config.save(temp) != OK or DirAccess.rename_absolute(temp, _index) != OK:
		return false
	active = id
	return true

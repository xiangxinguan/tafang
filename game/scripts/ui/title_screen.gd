extends Control

signal game_selected
signal resume_requested

const Air := preload("res://scripts/ui/garden_air.gd")
const Style := preload("res://scripts/ui/orchard_style.gd")
const Slots := preload("res://scripts/save/save_slots.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Data := preload("res://data/campaign.gd")
const JADE := Color("#133e35")
const RIM := Color("#d9ac5c")
const ROWS := 4

var slots: Slots
var save: Save
var _panel: Panel
var _notice: Label


func _ready() -> void:
	Air.background(self, Color("#12373324"))
	var logo := Style.label(self, "猴子塔防", Vector2(0, 141), 108, Color("#fff1b5"))
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.size.x = 1280
	logo.add_theme_color_override("font_outline_color", Color("#164e3d"))
	logo.add_theme_constant_override("outline_size", 18)
	logo.add_theme_color_override("font_shadow_color", Color("#103526a0"))
	logo.add_theme_constant_override("shadow_offset_y", 10)
	logo.add_theme_constant_override("shadow_outline_size", 14)
	var current := slots.active
	var y := 350
	if current >= 0:
		var card := Style.box(self, Rect2(380, y, 520, 109), JADE, 19, RIM, 5)
		_name(card, slots.names[current], Vector2(28, 15), 290)
		Style.label(card, _progress(save), Vector2(28, 59), 19, Style.GOLD)
		Style.button(card, "继续游戏", Rect2(319, 22, 180, 64), "green").pressed.connect(resume_requested.emit)
		y += 127
	var create := Style.button(self, "新游戏", Rect2(380, y, 250, 68), "green" if current < 0 else "")
	var load_game := Style.button(self, "读取存档", Rect2(650, y, 250, 68))
	for action in [create, load_game]:
		action.add_theme_font_size_override("font_size", 25)
	create.pressed.connect(_new_game)
	load_game.pressed.connect(_browse)


func _progress(data: Save) -> String:
	if not data.pending.is_empty():
		return "%s  ·  第 %d 波" % [Data.LEVELS[data.pending.level - 1].name, data.pending.wave + 1]
	if data.complete:
		return "战役已通关  ·  %d 星" % data.total_stars()
	return "第 %d 关  ·  %s" % [data.best + 1, Data.LEVELS[data.best].name]


func _name(parent: Control, title: String, at: Vector2, width: int) -> void:
	var label := Style.label(parent, title, at, 25)
	label.size.x = width
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


func _dialog(title: String, dimensions: Vector2) -> void:
	if is_instance_valid(_panel):
		var overlay := _panel.get_parent()
		remove_child(overlay)
		overlay.queue_free()
	_panel = Style.popup(self, dimensions)
	_panel.add_theme_stylebox_override("panel", Style.surface(JADE, 22, RIM, 8))
	Style.label(_panel, title, Vector2(33, 20), 34)
	_notice = Style.label(_panel, "", Vector2(210, 33), 18, Style.GOLD)
	var close := Style.button(_panel, "返回", Rect2(dimensions.x - 147, 19, 115, 54))
	close.pressed.connect(_panel.get_parent().queue_free)


func _new_game() -> void:
	_dialog("新游戏", Vector2(588, 322))
	Style.label(_panel, "存档名称", Vector2(36, 103), 21)
	var entry := LineEdit.new()
	entry.placeholder_text = "蕉园 %02d" % slots.next_id()
	entry.max_length = 10
	entry.position = Vector2(146, 88)
	entry.size = Vector2(406, 60)
	entry.add_theme_font_size_override("font_size", 24)
	var field := Style.surface(Color("#092b28"), 10, Color("#799b78"), 0)
	field.content_margin_left = 14
	field.content_margin_right = 14
	entry.add_theme_stylebox_override("normal", field)
	_panel.add_child(entry)
	Style.label(_panel, "留空使用默认名称，已有存档会保留。", Vector2(147, 159), 18, Color("#c8ddc1"))
	var start := Style.button(_panel, "开始游戏", Rect2(36, 218, 516, 68), "green")
	start.add_theme_font_size_override("font_size", 25)
	start.pressed.connect(func() -> void: _open(slots.create(entry.text)))
	entry.text_submitted.connect(func(value: String) -> void: _open(slots.create(value)))


func _open(ok: bool) -> void:
	if ok:
		game_selected.emit()
	else:
		_notice.text = "存档写入失败"


func _browse(page := 0) -> void:
	if slots.names.is_empty():
		_dialog("读取存档", Vector2(520, 278))
		Style.label(_panel, "还没有存档", Vector2(196, 108), 23)
		Style.button(_panel, "新游戏", Rect2(105, 183, 310, 62), "green").pressed.connect(_new_game)
		return
	_dialog("读取存档", Vector2(884, 622))
	var order := slots.names.keys()
	order.reverse()
	order.erase(slots.active)
	order.push_front(slots.active)
	for row in ROWS:
		var index: int = page * ROWS + row
		if index == order.size():
			break
		_row(order[index], 91 + row * 109)
	var pages := ceili(float(order.size()) / ROWS)
	Style.label(_panel, "共 %d 份存档" % order.size(), Vector2(36, 548), 20)
	if pages > 1:
		var prev := Style.button(_panel, "上一页", Rect2(479, 537, 125, 55))
		var next := Style.button(_panel, "下一页", Rect2(725, 537, 125, 55))
		prev.disabled = page == 0
		next.disabled = page + 1 == pages
		prev.pressed.connect(_browse.bind(page - 1))
		next.pressed.connect(_browse.bind(page + 1))
		Style.label(_panel, "%d / %d" % [page + 1, pages], Vector2(641, 550), 20)


func _row(id: int, y: int) -> void:
	var current := id == slots.active
	var data := save if current else Save.new(slots.path(Save.PATH, id))
	var row := Style.box(_panel, Rect2(33, y, 818, 96), Color("#215344") if current else Color("#0d302d"),
		14, RIM if current else Color("#416856"))
	var tag := "旧" if id == 0 else "%02d" % id
	Style.label(row, tag, Vector2(24, 29), 25, Style.GOLD)
	_name(row, slots.names[id], Vector2(91, 9), 307)
	Style.label(row, _progress(data), Vector2(91, 52), 19, Color("#d5e3c8"))
	Style.label(row, "通关  %d / %d" % [data.best, Data.LEVELS.size()], Vector2(413, 31), 20)
	Style.label(row, "★  %d" % data.total_stars(), Vector2(556, 30), 21, Style.GOLD)
	var load_game := Style.button(row, "继续游戏" if current else "读取", Rect2(650, 17, 146, 61),
		"green" if current else "")
	load_game.name = "Load%d" % id
	if current:
		load_game.pressed.connect(resume_requested.emit)
	else:
		load_game.pressed.connect(func() -> void: _open(slots.select_slot(id)))

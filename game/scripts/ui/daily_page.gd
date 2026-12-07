extends Control

signal return_requested
signal campaign_requested
signal play_requested(schedule: Dictionary)

const Style := preload("res://scripts/ui/orchard_style.gd")
const Data := preload("res://data/campaign.gd")
const Terrain := preload("res://scripts/ui/orchard_terrain.gd")
const Config := preload("res://scripts/services/daily_config.gd")
const Client := preload("res://scripts/services/daily_challenge_client.gd")
const Scores := preload("res://scripts/save/daily_scores.gd")
const Wallet := preload("res://scripts/save/orchard_wallet.gd")
const WaveList := preload("res://scripts/ui/daily_wave_list.gd")
const Medal := preload("res://scripts/ui/campaign_medal.gd")

class LockMark extends Node2D:
	func _draw() -> void:
		draw_circle(Vector2.ZERO, 22, Color("#6a4930"), true, -1, true)
		draw_arc(Vector2(0, -2), 7.5, PI, TAU, 20, Color("#ffe197"), 4.0, true)
		draw_rect(Rect2(-10, -3, 20, 15), Color("#ffd16f"))
		draw_circle(Vector2(0, 4), 2.5, Color("#6a4930"), true, -1, true)

var unlocked_through: int
var scores: Scores
var client := Client.new()
var header_date: Label
var body: Control
var card: Panel
var state := Client.State.LOADING


static func entry_on(parent: Control, area: Rect2) -> Button:
	var entry := Style.button(parent, "每日守园", area)
	for state_name in ["normal", "hover", "pressed"]:
		var fill := Color("#a36a37") if state_name == "hover" else Style.WOOD
		var wood := Style.surface(fill, 13, Style.EDGE, 5)
		wood.set_border_width_all(4)
		entry.add_theme_stylebox_override(state_name, wood)
	for state_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		entry.add_theme_color_override(state_name, Style.CREAM)
	var seal := Node2D.new()
	seal.position = Vector2(35, area.size.y * 0.5)
	seal.scale = Vector2.ONE * .57
	entry.add_child(seal)
	seal.add_child(Medal.new())
	return entry


func _ready() -> void:
	Style.box(self, Rect2(0, 0, 1280, 720), Color("#426e5b"))
	card = Style.popup(self, Vector2(1088, 624))
	Style.box(card, Rect2(29, 18, 316, 62), Color("#a65e2e"), 14, Style.EDGE, 4)
	Style.label(card, "每日守园", Vector2(48, 25), 42)
	header_date = Style.label(card, "", Vector2(390, 35), 25)
	Style.outline(header_date)
	Style.button(card, "返回主菜单", Rect2(881, 23, 176, 55)).pressed.connect(
		func() -> void: return_requested.emit())
	add_child(client)
	client.updated.connect(_render)
	client.refresh()


func _render(status: int, schedule: Dictionary) -> void:
	state = status
	header_date.text = "%s  上海" % Config.today()
	if body:
		card.remove_child(body)
		body.queue_free()
	body = Control.new()
	body.size = Vector2(1088, 624)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(body)
	if state == Client.State.LOADING:
		Style.box(body, Rect2(243, 202, 602, 150), Color("#975b2d"), 19, Style.EDGE, 6)
		Style.label(body, "正在查询今日排期…", Vector2(382, 250), 36)
	else:
		_show_schedule(schedule)


func _show_schedule(schedule: Dictionary) -> void:
	var level_id: int = schedule.level_id
	var level: Dictionary = Data.LEVELS[level_id - 1]
	var built_in := state == Client.State.BUILT_IN
	Style.box(body, Rect2(27, 99, 385, 412), Style.PAPER, 16, Style.EDGE, 3)
	Style.label(body, "今日地图 · %s" % level.name, Vector2(51, 120), 28, Style.INK)
	var map := Terrain.new()
	map.level_id = level_id
	map.route = PackedVector2Array(level.route)
	map.position = Vector2(53, 177)
	map.scale = Vector2.ONE * .345
	body.add_child(map)
	Style.label(body, "开局 %d 串香蕉 · %d 椰壳币" % [Data.BANANAS, schedule.initial_coins],
		Vector2(53, 378), 21, Style.INK)
	var best := scores.best(schedule.date, schedule.config_version, built_in)
	var record := "%d / %d 串" % [best, Data.BANANAS] if best > 0 else "尚未通关"
	Style.label(body, "今日最佳保蕉  %s" % record, Vector2(53, 429), 21, Style.INK)

	Style.box(body, Rect2(428, 99, 633, 412), Style.PAPER, 16, Style.EDGE, 3)
	Style.label(body, "守园目标", Vector2(449, 118), 26, Style.INK)
	Style.label(body, "守完全部波次，至少保住 1 串香蕉。", Vector2(449, 158), 22, Style.INK)
	Style.label(body, "通关 +%d 蕉园金币  ·  失守 +%d 蕉园金币" % [Wallet.WIN, Wallet.LOSS],
		Vector2(449, 195), 20, Color("#6a4b24"))
	Style.label(body, "来袭动物  ·  %d 波" % schedule.waves.size(), Vector2(449, 235), 22, Style.INK)
	var list := WaveList.new()
	list.waves = schedule.waves
	list.position = Vector2(448, 273)
	list.size = Vector2(602, 216)
	body.add_child(list)
	var source := "今日联机排期"
	if state == Client.State.CACHED:
		source = "离线 · 使用今日联机缓存"
	elif built_in:
		source = "内置排期 · 可离线游玩"
	Style.label(body, source, Vector2(53, 538), 22)
	if built_in or level_id <= unlocked_through:
		Style.label(body, "每日 00:00（上海时间）更换挑战", Vector2(53, 571), 18)
		Style.button(body, "开始今日挑战", Rect2(806, 533, 250, 63), "green").pressed.connect(
			func() -> void: play_requested.emit(schedule))
	else:
		var mark := LockMark.new()
		mark.position = Vector2(454, 562)
		body.add_child(mark)
		Style.label(body, "先通关第 %d 关" % (level_id - 1), Vector2(485, 545), 23)
		Style.button(body, "前往解锁", Rect2(806, 533, 250, 63), "green").pressed.connect(
			func() -> void: campaign_requested.emit())

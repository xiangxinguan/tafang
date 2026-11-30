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
	seal.position = Vector2(35, 35)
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
	Style.button(card, "返回首页", Rect2(881, 23, 176, 55)).pressed.connect(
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
	match state:
		Client.State.READY, Client.State.CACHED:
			_schedule(schedule)
		Client.State.LOADING:
			_message("正在查询今日排期")
		Client.State.NO_SCHEDULE:
			_message("今日暂无挑战")
		Client.State.OFFLINE_EMPTY:
			_message("离线 · 今日暂无缓存")
			Style.button(body, "进入普通战役", Rect2(413, 383, 262, 63), "green").pressed.connect(
				func() -> void: campaign_requested.emit())
		Client.State.ERROR:
			_message("排期查询失败")
			Style.button(body, "重新查询", Rect2(413, 383, 262, 63), "green").pressed.connect(client.refresh)


func _message(message: String) -> void:
	Style.box(body, Rect2(243, 202, 602, 150), Color("#975b2d"), 19, Style.EDGE, 6)
	var text := Style.label(body, message, Vector2(252, 250), 38)
	text.size.x = 584
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _schedule(schedule: Dictionary) -> void:
	var level_id: int = schedule.level_id
	var level: Dictionary = Data.LEVELS[level_id - 1]
	var available := level_id <= unlocked_through
	Style.box(body, Rect2(27, 99, 1034, 412), Style.PAPER, 16, Style.EDGE, 3)
	Style.label(body, "第 %d 关  %s" % [level_id, level.name], Vector2(52, 119), 30, Style.INK)
	var map := Terrain.new()
	map.level_id = level_id
	map.route = PackedVector2Array(level.route)
	map.position = Vector2(53, 177)
	map.scale = Vector2.ONE * .345
	body.add_child(map)
	Style.label(body, level.terrain, Vector2(53, 377), 20, Style.INK)
	Style.label(body, "初始椰壳币   %d" % schedule.initial_coins, Vector2(53, 416), 22, Style.INK)
	var best := scores.best(schedule.date, schedule.config_version)
	Style.label(body, "今日最佳保蕉   %s" % ("%d / 20 串" % best if best > 0 else "待通关"),
		Vector2(53, 456), 22, Style.INK)

	Style.label(body, "波次预览  ·  %d 波" % schedule.waves.size(), Vector2(421, 122), 25, Style.INK)
	var list := WaveList.new()
	list.waves = schedule.waves
	list.position = Vector2(421, 174)
	list.size = Vector2(620, 310)
	body.add_child(list)
	if state == Client.State.CACHED:
		Style.label(body, "离线 · 使用今日排期", Vector2(53, 551), 22, Style.CREAM)
	if available:
		Style.button(body, "开始挑战", Rect2(806, 533, 250, 63), "green").pressed.connect(
			func() -> void: play_requested.emit(schedule))
	else:
		var mark := LockMark.new()
		mark.position = Vector2(454, 562)
		body.add_child(mark)
		Style.label(body, "先通关第 %d 关" % (level_id - 1), Vector2(485, 545), 23)
		Style.button(body, "前往解锁", Rect2(806, 533, 250, 63), "green").pressed.connect(
			func() -> void: campaign_requested.emit())

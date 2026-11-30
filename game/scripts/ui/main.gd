extends Control

const Style := preload("res://scripts/ui/orchard_style.gd")
const BattleScreen := preload("res://scripts/ui/battle_screen.gd")
const Data := preload("res://data/campaign.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Island := preload("res://scripts/ui/campaign_island.gd")

var save := Save.new()
var current: Control


func _ready() -> void:
	get_window().title = "猴子塔防 · 方格布阵"
	theme = Style.THEME
	_home()


func _show(page: Control) -> void:
	if current != null:
		remove_child(current)
		current.queue_free()
	current = page
	current.size = size
	add_child(current)


func _background(page: Control, offset: float) -> void:
	Style.box(page, Rect2(0, 0, 1280, 720), Color("#416e61"))
	var island := Island.new()
	island.position.y = offset
	page.add_child(island)


func _home() -> void:
	var page := Control.new()
	_show(page)
	_background(page, 97)
	Style.box(page, Rect2(67, 129, 632, 468), Style.WOOD, 28, Style.EDGE, 9)
	var icon := TextureRect.new()
	icon.texture = preload("res://assets/icon.png")
	icon.position = Vector2(542, 168)
	icon.size = Vector2(111, 111)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(icon)
	Style.label(page, "猴子塔防", Vector2(108, 183), 77)
	Style.label(page, "布下猴塔，追回被偷走的香蕉。", Vector2(114, 309), 29)
	Style.button(page, "开始战役", Rect2(111, 421, 302, 70), "green").pressed.connect(_level_select)


func _level_select() -> void:
	var page := Control.new()
	_show(page)
	_background(page, 112)
	Style.label(page, "竹林战役", Vector2(61, 34), 51)
	Style.button(page, "返回首页", Rect2(1038, 43, 176, 55)).pressed.connect(_home)
	for i in Data.LEVELS.size():
		_level_card(page, i)
	if not save.pending.is_empty():
		var id: int = save.pending.level
		var summary := "继续  %s · 第 %d 波" % [Data.LEVELS[id - 1].name, int(save.pending.wave) + 1]
		Style.button(page, summary, Rect2(64, 636, 361, 59), "green") \
			.pressed.connect(func() -> void: _start(id, save.pending))
	if save.best >= 3:
		Style.label(page, "已解锁第 4 关 · 溪谷栈桥（后续开放）", Vector2(720, 648), 21)


func _level_card(page: Control, index: int) -> void:
	var info: Dictionary = Data.LEVELS[index]
	var unlocked := index <= save.best
	var at: Vector2 = Island.POSITIONS[index] + Vector2(0, 112)
	var pin := Style.button(page, str(index + 1), Rect2(at - Vector2(27, 27), Vector2(54, 54)), "green")
	pin.disabled = not unlocked
	pin.pressed.connect(_start.bind(index + 1, {}))
	var area := Rect2(at + Vector2(-123, 43), Vector2(246, 101))
	var card := Style.button(page, "", area)
	card.disabled = not unlocked
	card.pressed.connect(_start.bind(index + 1, {}))
	var heading := Style.label(card, info.name, Vector2(0, 11), 26, Style.INK)
	heading.size.x = 246
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var subtitle := "%s · %d 波" % [info.terrain, info.waves.size()]
	if index < save.best:
		subtitle = "已通关 · %d 波" % info.waves.size()
	elif not unlocked:
		subtitle = "通关第 %d 关后解锁" % index
	var detail := Style.label(card, subtitle, Vector2(0, 53), 18, Style.INK)
	detail.size.x = 246
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _start(id: int, snapshot: Dictionary) -> void:
	var screen := BattleScreen.new()
	screen.level_id = id
	screen.snapshot = snapshot
	screen.save = save
	screen.quit_requested.connect(_level_select)
	screen.replay_requested.connect(_start.bind(id, {}))
	screen.next_requested.connect(_start.bind(id + 1, {}))
	_show(screen)

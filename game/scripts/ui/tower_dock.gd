extends Control

signal pick(kind: String)
signal upgrade_requested
signal sell_requested
signal speed_requested(value: int)
signal action_requested

const Style := preload("res://scripts/ui/orchard_style.gd")
const Data := preload("res://data/campaign.gd")
const Art := preload("res://scripts/ui/orchard_art.gd")
const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Tactics := preload("res://data/tower_tactics.gd")
const TacticsPanel := preload("res://scripts/ui/tower_tactics_panel.gd")

class Portrait extends Node2D:
	var kind: String
	var locked := false
	var upgraded := false

	func _draw() -> void:
		var image := Art.texture("tower_cards", kind + ("_upgraded" if upgraded else ""))
		if image:
			var ink := Color("#554c42a8") if locked else Color.WHITE
			draw_circle(Vector2.ZERO, 26, Color("#e1a449") if upgraded else Color("#ae865a"), true, -1, true)
			draw_circle(Vector2.ZERO, 24.5, Color("#e4dfb7") if not locked else Color("#bfb9a7"), true, -1, true)
			draw_texture_rect(image, Rect2(-25, -25, 50, 50), false, ink)
		else:
			Art.monkey(self, kind, Vector2.ZERO)

var battle: Battle
var cards: Dictionary = {}
var prices: Dictionary = {}
var portraits: Dictionary[String, Portrait] = {}
var upgrade_button: Button
var sell_button: Button
var action: Button
var speed_buttons: Array[Button] = []
var heading: Label
var detail: Label
var note: Label
var tally: Label
var tactics_button: Button
var tactics: TacticsPanel
var command_button: Button
var _hovered := ""
var _placing := ""
var _selection := -1


func _ready() -> void:
	Style.box(self, Rect2(0, 0, 246, 672), Style.WOOD, 19, Style.EDGE, 6)
	for index in 7:
		Style.box(self, Rect2(9, 43 + index * 88, 228, 2), Color("#693f275b"))
	Style.box(self, Rect2(10, 12, 226, 155), Color("#a66e3c"), 12, Style.EDGE)
	heading = Style.label(self, battle.level.name, Vector2(23, 24), 25)
	detail = Style.label(self, "", Vector2(23, 63), 17)
	detail.size.x = 199
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note = Style.label(self, "", Vector2(23, 116), 15, Color("#ffe2ad"))
	note.size.x = 199
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	upgrade_button = Style.button(self, "升级", Rect2(18, 103, 101, 54), "", false)
	upgrade_button.add_theme_font_size_override("font_size", 17)
	upgrade_button.pressed.connect(func() -> void: upgrade_requested.emit())
	sell_button = Style.button(self, "出售", Rect2(126, 103, 101, 54), "", false)
	sell_button.add_theme_font_size_override("font_size", 17)
	sell_button.tooltip_text = "返还建造、升级和专精花费的 70%"
	sell_button.pressed.connect(func() -> void: sell_requested.emit())
	tactics_button = Style.button(self, "战术", Rect2(168, 18, 58, 40), "blue")
	tactics_button.name = "TacticsButton"
	tactics_button.tooltip_text = "选择攻击目标或培养分支"
	tactics_button.add_theme_font_size_override("font_size", 16)
	tactics_button.pressed.connect(_toggle_tactics)
	for index in Data.TOWERS.size():
		_add_card(index)
	tactics = TacticsPanel.new()
	tactics.battle = battle
	tactics.position = Vector2(11, 179)
	tactics.hide()
	add_child(tactics)
	tally = Style.label(self, "", Vector2(20, 518), 17)
	if battle.command_enabled:
		command_button = Style.button(self, "", Rect2(13, 542, 220, 38), "blue")
		command_button.name = "GardenCommand"
		command_button.add_theme_font_size_override("font_size", 15)
		command_button.add_theme_stylebox_override("disabled", Style.surface(Color("#384e53"), 8, Color("#263d41"), 1))
		command_button.add_theme_color_override("font_disabled_color", Color("#dcebee"))
		command_button.add_theme_constant_override("outline_size", 0)
		command_button.tooltip_text = "场上动物减速 50%，持续 4 秒。每守完 3 波恢复 1 次，最多存 2 次。"
		command_button.pressed.connect(battle.use_command)
	action = Style.button(self, "开始守园", Rect2(13, 585, 108, 64), "green", false)
	action.add_theme_font_size_override("font_size", 17)
	action.pressed.connect(func() -> void: action_requested.emit())
	for value in [1, 2]:
		var speed := Style.button(self, "%d×" % value, Rect2(128 + 55 * (value - 1), 585, 50, 64), "", false)
		speed.tooltip_text = "%d 倍速" % value
		speed.toggle_mode = true
		speed.add_theme_font_size_override("font_size", 19)
		speed.add_theme_stylebox_override("pressed", Style.surface(Color("#2d716d"), 10, Color("#193f42"), 2))
		speed.add_theme_color_override("font_pressed_color", Color("#fff5d8"))
		speed.pressed.connect(func() -> void: speed_requested.emit(value))
		speed_buttons.append(speed)


func _add_card(index: int) -> void:
	var kind: String = Data.TOWERS[index]
	var pos := Vector2(12 + (index % 2) * 113, 179 + floori(index / 2.0) * 111)
	var card := Style.button(self, "", Rect2(pos, Vector2(109, 104)))
	card.pressed.connect(func() -> void: pick.emit(kind))
	card.mouse_entered.connect(_preview_card.bind(kind))
	card.mouse_exited.connect(_preview_card.bind(""))
	var portrait := Portrait.new()
	portrait.position = Vector2(53, 30)
	portrait.kind = kind
	portraits[kind] = portrait
	portrait.locked = battle.level_id < Data.MONKEYS[kind].level
	card.add_child(portrait)
	_center_label(card, Data.MONKEYS[kind].name, 55, 17)
	prices[kind] = _center_label(card, "", 77, 15)
	cards[kind] = card


func _center_label(card: Button, title: String, y: int, px: int) -> Label:
	var label := Style.label(card, title, Vector2(0, y), px, Style.INK)
	label.size.x = card.size.x
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func refresh(kind: String, index: int) -> void:
	if index != _selection or kind != "" or battle.over or not battle.towers.has(index):
		_set_tactics_visible(false)
	_placing = kind
	_selection = index
	var full := battle.tower_limit_reached()
	for key: String in cards:
		var card: Button = cards[key]
		var portrait := portraits[key]
		var selected: Dictionary = battle.towers.get(index, {})
		var upper: bool = selected.get("kind") == key and selected.get("upgraded", false)
		if portrait.upgraded != upper:
			portrait.upgraded = upper
			portrait.queue_redraw()
		var label: Label = prices[key]
		var unlock: int = Data.MONKEYS[key].level
		var locked := battle.level_id < unlock
		var capped := key == "king" and battle.king_built
		card.disabled = locked or capped or battle.over or full
		card.modulate = Color("#b9afa2") if full else Color.WHITE
		card.self_modulate = Color("#c6ef82") if key == kind else Color.WHITE
		if full:
			label.text = "塔位已满"
			label.add_theme_color_override("font_color", Style.INK)
		elif locked:
			label.text = "第 %d 关开放" % unlock
		elif capped:
			label.text = "已达上限"
			label.add_theme_color_override("font_color", Style.INK)
		else:
			var cost: int = Data.MONKEYS[key].cost
			label.text = "%d 币" % cost
			label.add_theme_color_override("font_color", Color("#ae382c") if battle.coins < cost else Style.INK)
	_show_summary()
	if tactics.visible:
		tactics.refresh(index)
	if command_button:
		_refresh_command()
	action.disabled = battle.over or battle.active
	action.text = "守园中" if battle.active else "开始守园"
	if battle.countdown > 0:
		action.text = "下波 %d 秒" % ceili(battle.countdown)
	if battle.over:
		action.text = "战斗结束"
	for i in speed_buttons.size():
		speed_buttons[i].set_pressed_no_signal(battle.speed == i + 1)
		speed_buttons[i].disabled = battle.over
	tally.text = "已失窃 %d 串   ·   追回 %d 串" % [battle.escaped, battle.recovered]


func _toggle_tactics() -> void:
	_hovered = ""
	_set_tactics_visible(not tactics.visible)
	if tactics.visible:
		tactics.refresh(_selection)
	_show_summary()


func _set_tactics_visible(value: bool) -> void:
	if tactics.visible == value:
		return
	tactics.visible = value
	for card: Button in cards.values():
		card.visible = not value


func _refresh_command() -> void:
	command_button.disabled = not battle.can_use_command()
	var charges := "%d/%d" % [battle.command_charges, Tactics.COMMAND_MAX]
	if battle.command_left > 0.0:
		command_button.text = "号令生效中 · 剩余 %s" % charges
	elif battle.command_charges == 0:
		var waves := Tactics.COMMAND_REFILL_WAVES - battle.wave % Tactics.COMMAND_REFILL_WAVES
		command_button.text = "守园号令 %s · 还需 %d 波" % [charges, waves]
	else:
		command_button.text = "守园号令 %s · 减速 4 秒" % charges


func _preview_card(kind: String) -> void:
	_hovered = kind
	_show_summary()


func _show_summary() -> void:
	var preview := _hovered if not _hovered.is_empty() else _placing
	var placed := preview.is_empty() and battle.towers.has(_selection)
	upgrade_button.visible = placed
	sell_button.visible = placed
	tactics_button.visible = placed and not battle.over
	tactics_button.text = "返回" if tactics.visible else "战术"
	note.text = ""
	if not preview.is_empty():
		var stats: Dictionary = Data.MONKEYS[preview]
		heading.text = stats.name
		detail.text = stats.intro
		if battle.level_id < int(stats.level):
			note.text = "第 %d 关开放" % int(stats.level)
		elif battle.tower_limit_reached():
			note.text = "塔位已满"
		elif preview == "king" and battle.king_built:
			note.text = "每局限建一座"
		elif preview == _placing:
			note.text = "点高亮方格放置" if battle.can_build(preview) else "椰壳币不足"
		else:
			note.text = stats.detail
		return
	if not placed:
		heading.text = battle.level.name
		detail.text = "选择猴塔，再点空格"
		return
	var tower: Dictionary = battle.towers[_selection]
	var stats: Dictionary = Data.MONKEYS[tower.kind]
	heading.text = stats.name
	detail.text = stats.detail
	if tower.kind == "king" and tower.upgraded:
		var damage := Battle.Aim.Staff.damage_for(true, tower.get("specialization", &""))
		detail.text = "每0.4秒造成%d点伤害" % damage
	upgrade_button.text = "已升级" if tower.upgraded else "升级 %d" % int(stats.upgrade)
	upgrade_button.disabled = tower.upgraded or battle.over
	upgrade_button.modulate = Color("#e7bb98") if battle.coins < stats.upgrade else Color.WHITE
	sell_button.disabled = battle.over
	sell_button.text = "出售 +%d" % battle.sell_price(_selection)

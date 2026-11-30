extends Control

signal pick(kind: String)
signal upgrade_requested
signal sell_requested
signal preview_requested
signal action_requested

const Style := preload("res://scripts/ui/orchard_style.gd")
const Data := preload("res://data/campaign.gd")
const Art := preload("res://scripts/ui/orchard_art.gd")
const Battle := preload("res://scripts/battle/orchard_battle.gd")

class Portrait extends Node2D:
	var kind: String
	var locked := false

	func _draw() -> void:
		if locked:
			var shade := Color("#625c52")
			draw_circle(Vector2(-9, -14), 9, shade, true, -1, true)
			draw_circle(Vector2(-9, 14), 9, shade, true, -1, true)
			draw_circle(Vector2(-3, 0), 20, shade, true, -1, true)
			draw_circle(Vector2(8, 0), 13, shade, true, -1, true)
		elif kind == "crossbow":
			Art.monkey(self, kind, Vector2.ZERO)
		else:
			var image := Art.texture("towers", kind)
			if image:
				draw_texture_rect(image, Rect2(-38, -38, 76, 76), false)

var battle: Battle
var cards: Dictionary = {}
var prices: Dictionary = {}
var upgrade_button: Button
var sell_button: Button
var action: Button
var heading: Label
var detail: Label
var tally: Label


func _ready() -> void:
	Style.box(self, Rect2(0, 0, 246, 672), Style.WOOD, 19, Style.EDGE, 6)
	for index in 7:
		Style.box(self, Rect2(9, 43 + index * 88, 228, 2), Color("#693f275b"))
	Style.box(self, Rect2(10, 12, 226, 155), Color("#a66e3c"), 12, Style.EDGE)
	heading = Style.label(self, battle.level.name, Vector2(23, 24), 25)
	detail = Style.label(self, "选择猴塔，再点空格", Vector2(23, 66), 16)
	upgrade_button = Style.button(self, "升级", Rect2(18, 103, 101, 54))
	upgrade_button.add_theme_font_size_override("font_size", 17)
	upgrade_button.pressed.connect(func() -> void: upgrade_requested.emit())
	sell_button = Style.button(self, "出售", Rect2(126, 103, 101, 54))
	sell_button.add_theme_font_size_override("font_size", 17)
	sell_button.tooltip_text = "返还建造和升级花费的 70%"
	sell_button.pressed.connect(func() -> void: sell_requested.emit())
	for index in 4:
		_add_card(index)
	tally = Style.label(self, "", Vector2(20, 469), 18)
	var info := Style.button(self, "预告", Rect2(13, 585, 70, 64), "blue")
	info.pressed.connect(func() -> void: preview_requested.emit())
	action = Style.button(self, "开始守园", Rect2(91, 585, 142, 64), "green")
	action.pressed.connect(func() -> void: action_requested.emit())


func _add_card(index: int) -> void:
	var kind: String = Data.TOWERS[index] if index < Data.TOWERS.size() else "crossbow"
	var pos := Vector2(12 + (index % 2) * 113, 181 + floori(index / 2.0) * 131)
	var card := Style.button(self, "", Rect2(pos, Vector2(109, 122)))
	card.pressed.connect(func() -> void: pick.emit(kind))
	var portrait := Portrait.new()
	portrait.position = Vector2(53, 36)
	portrait.kind = kind
	portrait.locked = kind == "crossbow" or battle.level_id < Data.MONKEYS[kind].level
	card.add_child(portrait)
	var name: String = "穿甲弩猴" if kind == "crossbow" else Data.MONKEYS[kind].name
	_center_label(card, name, 66, 17)
	prices[kind] = _center_label(card, "", 91, 15)
	cards[kind] = card


func _center_label(card: Button, title: String, y: int, px: int) -> Label:
	var label := Style.label(card, title, Vector2(0, y), px, Style.INK)
	label.size.x = card.size.x
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func refresh(kind: String, index: int) -> void:
	for key: String in cards:
		var card: Button = cards[key]
		var label: Label = prices[key]
		var locked: bool = key == "crossbow" or battle.level_id < Data.MONKEYS[key].level
		card.disabled = locked or battle.over
		card.self_modulate = Color("#c6ef82") if key == kind else Color.WHITE
		if locked:
			label.text = "通关第 3 关" if key == "crossbow" else "通关第 1 关"
		else:
			var cost: int = Data.MONKEYS[key].cost
			label.text = "%d 币" % cost
			label.add_theme_color_override("font_color", Color("#ae382c") if battle.coins < cost else Style.INK)
	heading.text = battle.level.name
	detail.text = "选择猴塔，再点空格" if kind == "" else ("点亮起的格子放置" if battle.can_build(kind) else "椰壳币不足")
	upgrade_button.hide()
	sell_button.hide()
	if battle.towers.has(index):
		var tower: Dictionary = battle.towers[index]
		var stats: Dictionary = Data.MONKEYS[tower.kind]
		heading.text = stats.name
		detail.text = stats.detail
		upgrade_button.show()
		upgrade_button.text = "已升级" if tower.upgraded else "升级 %d" % int(stats.upgrade)
		upgrade_button.disabled = tower.upgraded or battle.coins < stats.upgrade or battle.over
		sell_button.show()
		sell_button.disabled = battle.over
		sell_button.text = "出售 +%d" % battle.sell_price(index)
	action.disabled = battle.over
	action.text = "%d× 速度" % battle.speed if battle.active else "开始守园"
	if battle.countdown > 0:
		action.text = "下波 %d 秒" % ceili(battle.countdown)
	tally.text = "已失窃 %d 串   ·   追回 %d 串" % [battle.escaped, battle.recovered]

extends RefCounted

const Data := preload("res://data/campaign.gd")
const Style := preload("res://scripts/ui/orchard_style.gd")
const Dock := preload("res://scripts/ui/tower_dock.gd")
const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Medal := preload("res://scripts/ui/campaign_medal.gd")


static func show_in(parent: Control, battle: Battle, won: bool, first: bool, save: Save,
		daily_best := -1) -> Panel:
	var card := Style.popup(parent, Vector2(650, 460))
	Style.label(card, "守园成功" if won else "蕉仓失守", Vector2(40, 28), 49)
	Style.label(card, "剩余 %d 串    追回 %d 串    椰壳币 %d" %
		[battle.bananas, battle.recovered, battle.coins], Vector2(42, 109), 23)
	var daily := daily_best >= 0
	var has_next := not daily and battle.level_id < Data.LEVELS.size()
	if first and has_next:
		_unlock(card, battle.level_id + 1)
	if daily:
		_score_badge(card, "每日挑战最佳成绩", "保住香蕉  %d / %d 串" % [daily_best, Data.BANANAS], won)
	elif won and not has_next:
		_campaign_clear(card, save.final_best, first)
	Style.button(card, "再玩一次", Rect2(40, 346, 175, 61)).name = "Replay"
	var leave := "返回每日守园" if daily else "返回选关"
	Style.button(card, leave, Rect2(232, 346, 210 if daily else 175, 61)).name = "Leave"
	if won and has_next:
		Style.button(card, "下一关", Rect2(424, 346, 185, 61), "green").name = "Next"
	return card


static func _campaign_clear(card: Control, best: int, first: bool) -> void:
	_score_badge(card, "全战役通关徽章", "末关历史最佳  %d / %d 串" % [best, Data.BANANAS], first)


static func _score_badge(card: Control, title: String, subtitle: String, celebrate: bool) -> void:
	Style.box(card, Rect2(40, 167, 570, 130), Style.PAPER, 13, Style.EDGE)
	Style.label(card, title, Vector2(61, 183), 27, Style.INK)
	Style.label(card, subtitle, Vector2(61, 233), 21, Style.INK)
	var medal := Medal.new()
	medal.position = Vector2(528, 228)
	card.add_child(medal)
	if not celebrate:
		medal.time = 1.85


static func _unlock(card: Control, next_level: int) -> void:
	Style.box(card, Rect2(40, 167, 570, 130), Style.PAPER, 13, Style.EDGE)
	Style.label(card, "新关卡 · " + Data.LEVELS[next_level - 1].name, Vector2(58, 183), 26, Style.INK)
	for kind: String in Data.TOWERS:
		if int(Data.MONKEYS[kind].level) == next_level:
			Style.label(card, "新猴塔 · " + Data.MONKEYS[kind].name, Vector2(58, 229), 22, Style.INK)
			var portrait := Dock.Portrait.new()
			portrait.kind = kind
			portrait.position = Vector2(544, 232)
			card.add_child(portrait)

extends Control

signal back_requested
signal play_requested(key: StringName)

const Rules := preload("res://data/rule_challenges.gd")
const Data := preload("res://data/campaign.gd")
const Scores := preload("res://scripts/save/rule_scores.gd")
const Wallet := preload("res://scripts/save/orchard_wallet.gd")
const Style := preload("res://scripts/ui/orchard_style.gd")
const Piece := preload("res://scripts/ui/warehouse_piece.gd")

var scores: Scores


func _ready() -> void:
	Style.box(self, Rect2(0, 0, 1280, 720), Color("#38544c"))
	Style.box(self, Rect2(58, 42, 1164, 636), Style.WOOD, 24, Style.EDGE, 7)
	Style.label(self, "规则挑战", Vector2(87, 65), 42)
	Style.label(self, "达成 +%d 蕉园金币  ·  未达成 +%d 蕉园金币" % [Wallet.WIN, Wallet.LOSS],
		Vector2(89, 113), 20)
	Style.button(self, "返回主菜单", Rect2(1015, 68, 170, 52)).pressed.connect(back_requested.emit)
	var index := 0
	for key: StringName in Rules.MODES:
		_card(key, 153 + index * 163)
		index += 1
	Style.label(self, "门牌可在「我的蕉园 → 蕉仓装饰 → 门牌」装备", Vector2(90, 640), 18)


func _card(key: StringName, y: int) -> void:
	var mode: Dictionary = Rules.MODES[key]
	var best := scores.best(key)
	var level: Dictionary = Data.LEVELS[int(mode.level) - 1]
	var card := Style.box(self, Rect2(88, y, 1100, 151), Style.PAPER, 14, Style.EDGE, 4)
	Style.label(card, mode.name, Vector2(20, 10), 30, Style.INK)
	Style.label(card, "%s · %d 波" % [level.name, level.waves.size()],
		Vector2(168, 19), 19, Color("#6a4b28"))
	var special: String = mode.rule
	if mode.limit > 0:
		special = special % mode.limit
	Style.label(card, "玩法   " + special, Vector2(22, 53), 20, Style.INK)
	Style.label(card, "目标   " + Rules.goal(key), Vector2(22, 84), 20, Style.INK)
	var record := "最佳保住 %d 串" % best.bananas
	if mode.recover > 0:
		record += " · 最佳追回 %d 串" % best.recovered
	var status := record if best.bananas > 0 else "暂无通关成绩"
	Style.label(card, status, Vector2(22, 116), 17, Color("#6a4b28"))

	var reward := Style.box(card, Rect2(670, 13, 244, 125), Color("#e8d7b6"), 10)
	var sample := Piece.new()
	sample.position = Vector2(52, 61)
	sample.scale = Vector2.ONE * 2.62
	sample.slot = &"plaque"
	sample.item = key
	reward.add_child(sample)
	Style.label(reward, "首次达成奖励", Vector2(105, 13), 18, Style.INK)
	Style.label(reward, mode.reward, Vector2(105, 40), 24, Style.INK)
	Style.label(reward, "额外 +%d 金币" % Wallet.CHALLENGE_FIRST, Vector2(105, 75), 18, Style.INK)

	var enter := Style.button(card, "开始挑战", Rect2(933, 47, 150, 56), "green")
	enter.pressed.connect(play_requested.emit.bind(key))
	if best.completed:
		Style.label(reward, "门牌已解锁", Vector2(105, 101), 15, Color("#3d652f"))

extends Control

signal back_requested
signal play_requested(key: StringName)

const Rules := preload("res://data/rule_challenges.gd")
const Scores := preload("res://scripts/save/rule_scores.gd")
const Style := preload("res://scripts/ui/orchard_style.gd")
const Piece := preload("res://scripts/ui/warehouse_piece.gd")

var scores: Scores


func _ready() -> void:
	Style.box(self, Rect2(0, 0, 1280, 720), Color("#38544c"))
	Style.box(self, Rect2(58, 42, 1164, 636), Style.WOOD, 24, Style.EDGE, 7)
	Style.outline(Style.label(self, "规则挑战", Vector2(87, 66), 48))
	Style.button(self, "返回首页", Rect2(1015, 67, 170, 55)).pressed.connect(back_requested.emit)
	var index := 0
	for key: StringName in Rules.MODES:
		_card(key, 156 + index * 157)
		index += 1


func _card(key: StringName, y: int) -> void:
	var mode: Dictionary = Rules.MODES[key]
	var best := scores.best(key)
	var card := Style.box(self, Rect2(88, y, 1100, 140), Style.PAPER, 14, Style.EDGE, 4)
	Style.label(card, mode.name, Vector2(24, 13), 30, Style.INK)
	Style.label(card, mode.goal, Vector2(24, 61), 22, Style.INK)
	var status := "已达成" if best.completed else "待达成"
	Style.label(card, "%s · 最佳保住 %d 串 · 最佳追回 %d 串" % [status, best.bananas, best.recovered],
		Vector2(24, 100), 18, Style.INK)
	var sample := Piece.new()
	sample.position = Vector2(670, 57)
	sample.scale = Vector2.ONE * 2.6
	sample.slot = &"plaque"
	sample.item = key
	card.add_child(sample)
	Style.label(card, mode.reward, Vector2(620, 98), 19, Style.INK)
	var enter := Style.button(card, "挑战" + String(mode.name), Rect2(823, 41, 245, 57), "green")
	enter.pressed.connect(play_requested.emit.bind(key))

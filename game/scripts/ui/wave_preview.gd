extends Panel

const Data := preload("res://data/campaign.gd")
const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Style := preload("res://scripts/ui/orchard_style.gd")

var detail: Label


func _ready() -> void:
	position = Vector2(24, 638)
	size = Vector2(968, 58)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", Style.surface(Style.PAPER, 13, Style.EDGE, 4))
	Style.label(self, "下波预告", Vector2(19, 14), 20, Style.INK)
	detail = Style.label(self, "", Vector2(130, 14), 19, Style.INK)


func refresh(battle: Battle) -> void:
	if battle.over:
		detail.text = "战斗已结束"
		return
	var next := battle.wave + int(battle.active)
	if next >= battle.level.waves.size():
		detail.text = "最后一波"
		return
	var counts: Array = battle.level.waves[next]
	var units: Array[String] = []
	for i in counts.size():
		if counts[i] > 0:
			var stats: Dictionary = Data.ENEMIES[Data.ANIMALS[i]]
			var part := "%s × %d" % [stats.name, counts[i]]
			if (i == 1 or i == 2) and next == 1 and battle.level_id == i + 1:
				part += "（%.1f 格/秒 · %d 串）" % [stats.speed, stats.carry]
			units.append(part)
	detail.add_theme_font_size_override("font_size", 16 if units.size() >= 4 else 19)
	detail.text = "第 %d 波   %s" % [next + 1, "   ·   ".join(units)]

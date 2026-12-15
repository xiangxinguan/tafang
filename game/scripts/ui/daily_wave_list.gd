extends ScrollContainer

const Data := preload("res://data/campaign.gd")
const Style := preload("res://scripts/ui/orchard_style.gd")
const Art := preload("res://scripts/ui/orchard_art.gd")

class AnimalMark extends Node2D:
	var kind: String

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 19, Color("#e5bf73"), true, -1, true)
		draw_circle(Vector2.ZERO, 16, Color("#f8dfa9"), true, -1, true)
		draw_texture_rect(Art.texture("animals", kind), Rect2(-21, -21, 42, 42), false)

var waves: Array


func _ready() -> void:
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	add_child(list)
	for i in waves.size():
		var row := Control.new()
		row.custom_minimum_size = Vector2(592, 73)
		list.add_child(row)
		Style.box(row, Rect2(0, 0, 591, 70), Color("#fbedce"), 12, Color("#b88a52"))
		Style.label(row, "%02d" % (i + 1), Vector2(14, 15), 29, Style.INK)
		var slot := 0
		for kind: String in Data.ANIMALS:
			if not waves[i].has(kind):
				continue
			var x := 57 + slot * 87
			var mark := AnimalMark.new()
			mark.kind = kind
			mark.position = Vector2(x + 17, 26)
			mark.scale = Vector2(.69, .69)
			row.add_child(mark)
			Style.label(row, "×%d" % waves[i][kind], Vector2(x + 34, 14), 17, Style.INK)
			Style.label(row, Data.ENEMIES[kind].name, Vector2(x, 45), 13, Style.INK)
			slot += 1

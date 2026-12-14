extends RefCounted

const Data := preload("res://data/campaign.gd")
const Style := preload("res://scripts/ui/orchard_style.gd")
const Terrain := preload("res://scripts/ui/orchard_terrain.gd")
const ANIMAL_PORTRAITS := {
	"mouse": preload("res://assets/animals/mouse.png"),
	"weasel": preload("res://assets/animals/weasel.png"),
	"beetle": preload("res://assets/animals/beetle.png"),
	"raccoon": preload("res://assets/animals/raccoon.png"),
	"fox": preload("res://assets/animals/fox.png"),
	"bear": preload("res://assets/animals/bear.png"),
}


static func show_in(parent: Control, id: int, unlocked: bool, enter: Callable, tier := 0,
		appearance: Dictionary = {}) -> void:
	var level: Dictionary = Data.LEVELS[id - 1]
	var card := Style.popup(parent, Vector2(762, 486))
	Style.label(card, "第 %d 关" % id, Vector2(32, 21), 34)
	Style.box(card, Rect2(32, 83, 484, 309), Style.PAPER, 13, Style.EDGE)
	var map := Terrain.new()
	map.position = Vector2(44, 95)
	map.scale = Vector2.ONE * .475
	map.level_id = id
	map.warehouse_tier = tier
	map.warehouse_appearance = appearance
	map.route = PackedVector2Array(level.route)
	card.add_child(map)
	var map_name := Style.label(card, level.name, Vector2(44, 352), 24, Style.INK)
	map_name.size.x = 460
	map_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_show_animals(card, Data.introduced_animals(id))

	if not unlocked:
		Style.label(card, "通关第 %d 关后开放" % (id - 1), Vector2(281, 427), 19)
	var close := Style.button(card, "返回地图", Rect2(32, 412, 178, 56))
	close.pressed.connect(card.get_parent().queue_free)
	var play := Style.button(card, "进入战斗", Rect2(554, 412, 176, 56), "green")
	play.disabled = not unlocked
	play.pressed.connect(enter)


static func _show_animals(card: Control, kinds: Array[String]) -> void:
	var panel := Style.box(card, Rect2(532, 83, 198, 309), Style.PAPER, 13, Style.EDGE)
	var title := Style.label(panel, "本关新增动物", Vector2(0, 16), 21, Style.INK)
	title.size.x = 198
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if kinds.is_empty():
		var label := Style.label(panel, "本关无新增动物", Vector2(0, 142), 18, Style.INK)
		label.size.x = 198
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		return
	var columns := mini(2, kinds.size())
	var rows := ceili(float(kinds.size()) / columns)
	var cell := Vector2(176.0 / columns, 238.0 / rows)
	for i in kinds.size():
		var column := i % columns
		var row := floori(float(i) / columns)
		var pos := Vector2(11 + cell.x * column, 56 + cell.y * row)
		var tile := Style.box(panel, Rect2(pos + Vector2(3, 3), cell - Vector2(6, 6)), Color("#e9d8b8"), 10)
		var span := minf(cell.x - 15, cell.y - 48)
		var image := TextureRect.new()
		image.texture = ANIMAL_PORTRAITS[kinds[i]]
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.size = Vector2.ONE * span
		image.position = Vector2((tile.size.x - span) * .5, (tile.size.y - span - 32) * .5)
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(image)
		var label := Style.label(tile, Data.ENEMIES[kinds[i]].name,
			Vector2(0, tile.size.y - (41 if columns == 1 else 28)), 22 if columns == 1 else 15, Style.INK)
		label.size.x = tile.size.x
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

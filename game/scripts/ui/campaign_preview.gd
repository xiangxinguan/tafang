extends RefCounted

const Data := preload("res://data/campaign.gd")
const Style := preload("res://scripts/ui/orchard_style.gd")
const Terrain := preload("res://scripts/ui/orchard_terrain.gd")
const Route := preload("res://data/battle_route.gd")
const Prep := preload("res://data/orchard_prep.gd")


static func show_in(parent: Control, id: int, unlocked: bool, enter: Callable, tier := 0,
		appearance: Dictionary = {}) -> void:
	var level: Dictionary = Data.LEVELS[id - 1]
	var card := Style.popup(parent, Vector2(720, 478))
	Style.label(card, "第 %d 关  %s" % [id, level.name], Vector2(33, 21), 34)
	Style.box(card, Rect2(33, 87, 654, 295), Style.PAPER, 13, Style.EDGE)
	var map := Terrain.new()
	map.position = Vector2(51, 123)
	map.scale = Vector2.ONE * .288
	map.level_id = id
	map.warehouse_tier = tier
	map.warehouse_appearance = appearance
	map.route = PackedVector2Array(level.route)
	card.add_child(map)
	Style.label(card, level.terrain, Vector2(51, 298), 21, Style.INK)
	var length := roundi(Route.length(Route.rounded(map.route)) / Data.GRID)
	Style.label(card, "约 %d 格 · %d 波 · %d 币" %
		[length, level.waves.size(), level.cash], Vector2(51, 327), 17, Style.INK)
	var capacity: int = Prep.CAPACITIES[tier]
	Style.label(card, "库存 %d 串 · 二星 %d · 三星 %d" %
		[capacity, Prep.silver_target(capacity), capacity], Vector2(51, 352), 16, Style.INK)

	Style.label(card, "出没动物", Vector2(355, 108), 22, Style.INK)
	var names: Array[String] = []
	for i in level.waves.back().size():
		names.append(Data.ENEMIES[Data.ANIMALS[i]].name)
	var lines: Array[String] = []
	for i in range(0, names.size(), 3):
		lines.append("、".join(names.slice(i, i + 3)))
	Style.label(card, "\n".join(lines), Vector2(355, 144), 18, Style.INK)
	Style.label(card, "本关可用猴塔", Vector2(355, 218), 22, Style.INK)
	for i in Data.TOWERS.size():
		var kind: String = Data.TOWERS[i]
		if int(Data.MONKEYS[kind].level) <= id:
			var x := 356 + (i % 3) * 104
			var y := 259 + (i / 3) * 46
			Style.box(card, Rect2(x, y, 97, 38), Color("#e3cb99"), 9, Style.EDGE)
			Style.label(card, Data.MONKEYS[kind].name, Vector2(x + 7, y + 7), 16, Style.INK)
	if not unlocked:
		Style.label(card, "通关第 %d 关后开放" % (id - 1), Vector2(271, 416), 19)
	var close := Style.button(card, "返回地图", Rect2(33, 404, 178, 56))
	close.pressed.connect(card.get_parent().queue_free)
	var play := Style.button(card, "进入战斗", Rect2(510, 404, 176, 56), "green")
	play.disabled = not unlocked
	play.pressed.connect(enter)

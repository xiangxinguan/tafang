extends Control

signal back_requested

const Prep := preload("res://data/orchard_prep.gd")
const Cosmetics := preload("res://data/orchard_cosmetics.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Style := preload("res://scripts/ui/orchard_style.gd")
const Preview := preload("res://scripts/ui/warehouse_preview.gd")
const Medal := preload("res://scripts/ui/campaign_medal.gd")
const Rules := preload("res://data/rule_challenges.gd")
const Scores := preload("res://scripts/save/rule_scores.gd")
const Piece := preload("res://scripts/ui/warehouse_piece.gd")

var save: Save
var rules: Scores
var preview := Preview.new()
var _options: Dictionary[StringName, OptionButton]
var _appearance_tab: Button
var _module_tab: Button
var _appearance_panel: Panel
var _module_panel: Panel


func _ready() -> void:
	Style.box(self, Rect2(0, 0, 1280, 720), Color("#38544c"))
	Style.box(self, Rect2(58, 42, 1164, 636), Style.WOOD, 24, Style.EDGE, 7)
	Style.outline(Style.label(self, "我的蕉园", Vector2(86, 66), 49))
	Style.button(self, "返回首页", Rect2(1013, 68, 174, 54)).pressed.connect(back_requested.emit)
	var tier := Prep.warehouse(save.best)
	Style.box(self, Rect2(86, 146, 474, 360), Style.EDGE, 11)
	preview.position = Vector2(92, 152)
	preview.size = Vector2(462, 348)
	preview.tier = tier
	add_child(preview)
	preview.barn.appearance = rules.appearance(save.appearance)
	Style.outline(Style.label(preview, Prep.WAREHOUSES[tier], Vector2(19, 21), 30))
	_show_rewards()
	_appearance_tab = Style.button(self, "外观装配", Rect2(588, 146, 154, 52))
	_module_tab = Style.button(self, "功能模块", Rect2(753, 146, 154, 52))
	_appearance_panel = Style.box(self, Rect2(588, 215, 600, 423), Style.PAPER, 17, Style.EDGE, 5)
	_module_panel = Style.box(self, Rect2(588, 215, 600, 423), Style.PAPER, 17, Style.EDGE, 5)
	_appearance_tab.pressed.connect(_show_modules.bind(false))
	_module_tab.pressed.connect(_show_modules.bind(true))
	_build_appearance()
	_build_modules()
	_show_modules(false)


func _show_rewards() -> void:
	var total := save.total_stars()
	var rewards := Style.box(self, Rect2(86, 521, 474, 117), Style.PAPER, 12, Style.EDGE, 3)
	Style.label(rewards, "累计 %d / 18 星" % total, Vector2(18, 9), 24, Style.INK)
	Style.label(rewards, Cosmetics.next_text(total), Vector2(18, 46), 18, Style.INK)
	for i in Cosmetics.REWARDS.size():
		var target: int = Cosmetics.REWARDS[i].stars
		var color := Color("#7a551f") if total >= target else Color("#826e57")
		Style.label(rewards, "%d★" % target, Vector2(19 + 63 * i, 79), 19, color)
	if total >= Cosmetics.threshold(&"campaign_badge"):
		var medal := Medal.new()
		medal.position = Vector2(422, 38)
		medal.scale = Vector2.ONE * .64
		medal.time = 1.85
		rewards.add_child(medal)


func _build_appearance() -> void:
	var index := 0
	for slot: StringName in Cosmetics.SLOTS:
		var group: Dictionary = Cosmetics.SLOTS[slot]
		var at := Vector2(23 + (index % 2) * 288, 17 + floori(index / 2.0) * 101)
		Style.label(_appearance_panel, group.name, at, 21, Style.INK)
		var select := OptionButton.new()
		select.name = slot
		select.position = at + Vector2(0, 30)
		select.custom_minimum_size = Vector2(263, 52)
		select.add_theme_font_size_override("font_size", 18)
		for state in ["normal", "hover", "pressed"]:
			var tone := Color("#e9d5aa") if state == "normal" else Color("#ffedc7")
			select.add_theme_stylebox_override(state, Style.surface(tone, 8, Style.WOOD, 0))
		for color in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			select.add_theme_color_override(color, Style.INK)
		select.add_item("原样")
		select.set_item_metadata(0, &"")
		for item: StringName in group.items:
			var limit := Cosmetics.threshold(item)
			var unlocked := save.total_stars() >= limit
			var title: String = group.items[item]
			select.add_item(title if unlocked else "%s  ·  %d 星" % [title, limit])
			select.set_item_metadata(select.item_count - 1, item)
			select.set_item_disabled(select.item_count - 1, not unlocked)
		if slot == &"plaque":
			for key: StringName in Rules.MODES:
				select.add_item(Rules.MODES[key].reward)
				select.set_item_metadata(select.item_count - 1, key)
				select.set_item_disabled(select.item_count - 1, not rules.best(key).completed)
		_appearance_panel.add_child(select)
		select.item_selected.connect(_equip.bind(slot))
		_options[slot] = select
		index += 1
	var moon := Style.button(_appearance_panel, "装备月夜蕉仓整套", Rect2(23, 336, 266, 55), "blue")
	moon.disabled = save.total_stars() < Cosmetics.threshold(&"campaign_badge")
	moon.tooltip_text = "累计 18 星解锁"
	moon.pressed.connect(func() -> void:
		if save.equip_moon():
			rules.equip_plaque(&"")
			_refresh_choices())
	var collected := 0
	for key: StringName in Rules.MODES:
		collected += int(rules.best(key).completed)
	Style.label(_appearance_panel, "挑战门牌  %d / 3" % collected, Vector2(326, 350), 21, Style.INK)
	var x := 350
	for key: StringName in Rules.MODES:
		var mark := Piece.new()
		mark.slot = &"plaque"
		mark.item = key
		mark.position = Vector2(x, 386)
		mark.modulate.a = 1.0 if rules.best(key).completed else .28
		_appearance_panel.add_child(mark)
		x += 58
	_refresh_choices()


func _equip(index: int, slot: StringName) -> void:
	var item: StringName = _options[slot].get_item_metadata(index)
	if slot == &"plaque" and Rules.MODES.has(item):
		rules.equip_plaque(item)
	elif save.equip_appearance(slot, item) and slot == &"plaque" and rules.plaque != &"":
		rules.equip_plaque(&"")
	preview.barn.appearance = rules.appearance(save.appearance)


func _refresh_choices() -> void:
	var look := rules.appearance(save.appearance)
	preview.barn.appearance = look
	for slot: StringName in _options:
		var select := _options[slot]
		for i in select.item_count:
			if select.get_item_metadata(i) == look.get(slot, &""):
				select.select(i)
				break


func _build_modules() -> void:
	var row := 24
	for key: StringName in Prep.MODULES:
		var item: Dictionary = Prep.MODULES[key]
		var heading: String = "%s  ·  %d 币" % [item.name, item.price] if save.best >= item.clear \
			else "%s  ·  首通第 %d 关开放" % [item.name, item.clear]
		Style.label(_module_panel, heading, Vector2(25, row), 24, Style.INK)
		var description := Style.label(_module_panel, item.detail, Vector2(25, row + 38), 18, Style.INK)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.size.x = 538
		row += 125


func _show_modules(value: bool) -> void:
	_module_panel.visible = value
	_appearance_panel.visible = not value
	_module_tab.self_modulate = Color("#d3e6a1") if value else Color.WHITE
	_appearance_tab.self_modulate = Color.WHITE if value else Color("#d3e6a1")

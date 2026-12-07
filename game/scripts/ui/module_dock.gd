extends Control

const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Prep := preload("res://data/orchard_prep.gd")
const Style := preload("res://scripts/ui/orchard_style.gd")

var battle: Battle
var _title: Label
var _detail: Label
var _options: Dictionary[StringName, Button]
var _hovered: StringName = &""


func _ready() -> void:
	position = Vector2(24, 646)
	size = Vector2(968, 52)
	Style.box(self, Rect2(Vector2.ZERO, size), Style.WOOD, 13, Style.EDGE, 4)
	_title = Style.label(self, "", Vector2(16, 14), 21)
	_detail = Style.label(self, "", Vector2(10, -21), 15)
	var x := 230
	for key: StringName in [&""] + Prep.MODULES.keys():
		if not battle.modules.available(key):
			continue
		var text := "卸下" if key == &"" else "%s  %d 币" % [Prep.MODULES[key].name, battle.modules.price(key)]
		var button := Style.button(self, text, Rect2(x, 1, 163, 51))
		button.pressed.connect(battle.equip_module.bind(key))
		if key != &"":
			button.tooltip_text = Prep.MODULES[key].detail
			button.mouse_entered.connect(_describe.bind(key))
			button.mouse_exited.connect(_describe.bind(&""))
		_options[key] = button
		x += 176
	battle.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var selection := battle.modules.selected
	_title.text = "战前模块  ·  选装 1 件"
	if _options.size() == 1:
		_title.text = "战前模块  ·  首通第 1 关后开放"
	elif battle.modules.locked or selection != &"":
		var equipped: String = "无" if selection == &"" else Prep.MODULES[selection].name
		var status := "模块已锁定" if battle.modules.locked else "已装配"
		_title.text = "%s  ·  %s" % [status, equipped]
	for key: StringName in _options:
		var button := _options[key]
		button.visible = _options.size() > 1 and not battle.modules.locked
		button.disabled = key == selection or battle.coins + battle.modules.price(selection) < battle.modules.price(key)
		button.self_modulate = Color("#d6eea5") if key == selection else Color.WHITE
	_refresh_detail()


func _describe(key: StringName) -> void:
	_hovered = key
	_refresh_detail()


func _refresh_detail() -> void:
	var key := battle.modules.selected if _hovered == &"" or battle.modules.locked else _hovered
	_detail.text = Prep.MODULES[key].detail if key != &"" else ""

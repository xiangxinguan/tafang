extends Control

signal changed

const Style := preload("res://scripts/ui/orchard_style.gd")
const Cosmetics := preload("res://data/orchard_cosmetics.gd")
const Rules := preload("res://data/rule_challenges.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Scores := preload("res://scripts/save/rule_scores.gd")
const Detail := preload("res://scripts/ui/ornament_detail.gd")
const Preview := preload("res://scripts/ui/warehouse_preview.gd")
const Stage := preload("res://scripts/ui/monkey_stage.gd")
const Accessory := preload("res://scripts/ui/monkey_accessory.gd")
const Prep := preload("res://data/orchard_prep.gd")

var save: Save
var rules: Scores
var preview: Preview
var stage: Stage
var _viewer_tools := Control.new()
var _lights: Array[Button] = []
var _forms: Array[Button] = []
var _detail := Detail.new()
var _slots := Control.new()
var _heading: Label
var _choices := OptionButton.new()
var _current: Label
var _status: Label
var _action: Button
var _bundle: Button
var _moon: Button
var _slot: StringName
var _monkeys := false


func _ready() -> void:
	_slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_slots)
	_detail.position = Vector2(334, 214)
	_detail.size = Vector2(242, 87)
	add_child(_detail)
	_heading = Style.label(self, "", Vector2(24, 14), 20, Style.INK)
	_choices.name = "CosmeticChoices"
	_choices.position = Vector2(24, 149)
	_choices.custom_minimum_size = Vector2(552, 58)
	_choices.add_theme_font_size_override("font_size", 22)
	for state in ["normal", "hover", "pressed"]:
		var fill := Color("#e8d5ac") if state == "normal" else Color("#ffedc7")
		var skin := Style.surface(fill, 9, Style.WOOD, 0)
		skin.content_margin_left = 14
		skin.content_margin_right = 14
		_choices.add_theme_stylebox_override(state, skin)
	for key in ["font_color", "font_hover_color", "font_pressed_color"]:
		_choices.add_theme_color_override(key, Style.INK)
	_choices.item_selected.connect(func(_index: int) -> void: _describe(true))
	add_child(_choices)
	_current = Style.label(self, "", Vector2(24, 222), 20, Style.INK)
	_status = Style.label(self, "", Vector2(24, 261), 19, Color("#69513c"))
	_action = Style.button(self, "", Rect2(24, 310, 255, 58), "green")
	_action.name = "BuyOrEquip"
	_action.pressed.connect(_apply)
	_bundle = Style.button(self, "", Rect2(298, 310, 278, 58), "blue")
	_bundle.name = "WarehouseSet"
	_bundle.pressed.connect(_apply_bundle)
	_moon = Style.button(self, "月夜整套 · 18 星", Rect2(298, 373, 278, 45))
	_moon.pressed.connect(_equip_moon)
	_build_tools()


func _build_tools() -> void:
	_viewer_tools.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_viewer_tools)
	for i in 2:
		var form := Style.button(_viewer_tools, ["基础形态", "升级形态"][i], Rect2(298 + i * 144, 310, 134, 55))
		form.pressed.connect(_try_form.bind(i == 1))
		_forms.append(form)
	var reset := Style.button(_viewer_tools, "视角复位", Rect2(24, 370, 255, 44))
	reset.pressed.connect(func() -> void: stage.reset_view())
	for i in 2:
		var light := Style.button(_viewer_tools, ["昼", "夜"][i], Rect2(298 + i * 144, 370, 134, 44))
		light.pressed.connect(preview.set_night.bind(i == 1))
		_lights.append(light)
	preview.night_changed.connect(_light)
	_light(false)


func _light(night: bool) -> void:
	_lights[0].self_modulate = Color.WHITE if night else Color("#d1eda1")
	_lights[1].self_modulate = Color("#a9bee9") if night else Color.WHITE


func _try_form(upgraded: bool) -> void:
	for i in 2:
		_forms[i].self_modulate = Color("#d3e6a1") if i == int(upgraded) else Color.WHITE
	var item := _candidate()
	stage.home_yaw = .30 if item in [&"king_plume", &"dart_feather", &"dart_knot"] else -.33
	stage.show_figure(_slot, upgraded, item, Cosmetics.tone(save.appearance, _slot))
	stage.reset_view()


func show_category(monkeys: bool) -> void:
	_monkeys = monkeys
	_viewer_tools.visible = monkeys
	_heading.text = "拖动旋转 · 滚轮或双指缩放 · 配件随猴塔进关" if monkeys else "选择仓库部位，再预览或购买装饰"
	for child in _slots.get_children():
		_slots.remove_child(child)
		child.queue_free()
	var group: Array = Cosmetics.MONKEY_SLOTS if monkeys else Cosmetics.WAREHOUSE_SLOTS
	for index in group.size():
		var slot: StringName = group[index]
		var pos := Vector2(24 + (index % 3) * 186, 47 + int(index >= 3) * 47)
		var select := Style.button(self, Cosmetics.SLOTS[slot].name, Rect2(pos, Vector2(174, 45)))
		select.pressed.connect(_open_slot.bind(slot))
		select.set_meta(&"slot", slot)
		select.reparent(_slots, false)
	_bundle.visible = not monkeys
	_moon.visible = not monkeys
	_open_slot(group[0])


func refresh() -> void:
	if _choices.item_count > 0:
		var candidate := _candidate()
		_open_slot(_slot, candidate, false)


func _open_slot(slot: StringName, candidate: StringName = &"", from_current := true) -> void:
	_slot = slot
	for child: Button in _slots.get_children():
		child.self_modulate = Color("#d3e6a1") if child.get_meta(&"slot") == slot else Color.WHITE
	var available: Dictionary = Cosmetics.SLOTS[slot].items
	_choices.clear()
	_add_option(&"", "原样")
	for item: StringName in available:
		_add_option(item, available[item])
	if slot == &"plaque":
		for key: StringName in Rules.MODES:
			_add_option(key, Rules.MODES[key].reward)
	var equipped := StringName(rules.appearance(save.appearance).get(slot, &""))
	var selected := equipped if from_current else candidate
	_choices.select(0)
	for i in _choices.item_count:
		if _choices.get_item_metadata(i) == selected:
			_choices.select(i)
			break
	_current.text = "已装备  %s" % _name(equipped)
	_describe(false)


func _add_option(item: StringName, title: String) -> void:
	var price := int(Cosmetics.PRICES.get(item, 0))
	if price > 0 and not save.owns(item):
		title += "  ·  %d 金币" % price
	_choices.add_item(title)
	_choices.set_item_metadata(_choices.item_count - 1, item)


func _candidate() -> StringName:
	return _choices.get_item_metadata(_choices.selected)


func _name(item: StringName) -> String:
	if item == &"":
		return "原样"
	if Rules.MODES.has(item):
		return Rules.MODES[item].reward
	return Cosmetics.SLOTS[_slot].items[item]


func _describe(animate: bool) -> void:
	var item := _candidate()
	var look := rules.appearance(save.appearance).duplicate()
	var equipped := StringName(look.get(_slot, &""))
	var owned: bool = rules.best(item).completed if Rules.MODES.has(item) else save.owns(item)
	var price := int(Cosmetics.PRICES.get(item, 0))
	_action.disabled = item == equipped
	_action.text = "已装备" if _action.disabled else "装备"
	_status.text = "可自由更换已拥有的外观"
	if not owned:
		if price > 0:
			_action.text = "购买并装备  %d" % price
			_action.disabled = save.wallet.balance < price
			_status.text = "售价 %d 蕉园金币" % price
			if _action.disabled:
				_status.text += "，还差 %d" % (price - save.wallet.balance)
		else:
			_action.text = "尚未解锁"
			_action.disabled = true
			_status.text = "累计 %d 星解锁" % Cosmetics.threshold(item)
			if Rules.MODES.has(item):
				_status.text = "首次达成「%s」取得门牌" % Rules.MODES[item].name
	var bundle := save.bamboo_set_price()
	_bundle.text = "苔竹套装 %d 金币" % bundle if bundle > 0 else "装备苔竹套装"
	_bundle.disabled = bundle > save.wallet.balance
	_moon.disabled = not save.owns(&"campaign_badge")
	if _monkeys:
		_detail.display_mesh(Accessory.mesh_for(item) if item != &"" else null)
		_try_form(stage.upgraded)
	else:
		_detail.display_trim(_slot, item)
		look[_slot] = item
		preview.barn.appearance = look
		preview.show_warehouse(Prep.WAREHOUSES[save.warehouse_tier], animate)


func _apply() -> void:
	var item := _candidate()
	var ok := false
	if Rules.MODES.has(item):
		ok = rules.equip_plaque(item)
	elif save.owns(item):
		ok = save.equip_appearance(_slot, item)
	else:
		ok = save.buy_appearance(_slot, item)
	if not ok:
		return
	if _slot == &"plaque" and not Rules.MODES.has(item):
		rules.equip_plaque(&"")
	changed.emit()
	_open_slot(_slot)


func _apply_bundle() -> void:
	if save.equip_bamboo_set():
		rules.equip_plaque(&"")
		changed.emit()
		_open_slot(_slot)


func _equip_moon() -> void:
	if save.equip_moon():
		rules.equip_plaque(&"")
		_open_slot(_slot)

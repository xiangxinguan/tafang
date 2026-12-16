extends Control

signal back_requested

const Style := preload("res://scripts/ui/orchard_style.gd")
const Air := preload("res://scripts/ui/garden_air.gd")
const Art := preload("res://scripts/ui/orchard_art.gd")
const Stage := preload("res://scripts/ui/monkey_stage.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Data := preload("res://data/campaign.gd")
const Looks := preload("res://data/orchard_cosmetics.gd")
const INK := Color("#2b3e32")
const TEAL := Color("#1b5446")
const GOLD := Color("#f0cb81")

var save: Save
var stage := Stage.new()
var slot: StringName
var item: StringName
var tone := 0
var upgraded := false
var _balance: Label
var _name: Label
var _intro: Label
var _stats: Label
var _detail: Label
var _apply: Button
var _rotate: Button
var _roster: Array[Button] = []
var _forms: Array[Button] = []
var _tones: Array[Button] = []
var _items: Array[Button] = []


func _ready() -> void:
	Air.background(self)
	Style.box(self, Rect2(32, 20, 1216, 68), Color("#163e34ef"), 17, GOLD, 4)
	Style.label(self, "猴塔图鉴", Vector2(58, 31), 31)
	Style.label(self, "拖动旋转视角  ·  滚轮或按钮缩放", Vector2(234, 42), 18, Color("#d1e9cd"))
	_balance = Style.label(self, "", Vector2(840, 38), 22, GOLD)
	Style.button(self, "返回主菜单", Rect2(1065, 29, 166, 50)).pressed.connect(back_requested.emit)
	_viewer()
	_options()
	_choose(&"dart")


func _viewer() -> void:
	stage.position = Vector2(29, 92)
	stage.size = Vector2(774, 474)
	add_child(stage)
	_rotate = Style.button(self, "自动旋转", Rect2(43, 153, 126, 52), "blue")
	_rotate.pressed.connect(func() -> void: stage.set_spinning(not stage.rotating))
	stage.rotation_changed.connect(func(on: bool) -> void: _rotate.text = "停止旋转" if on else "自动旋转")
	Style.button(self, "放大", Rect2(43, 218, 126, 52)).pressed.connect(stage.magnify.bind(1.20))
	Style.button(self, "缩小", Rect2(43, 283, 126, 52)).pressed.connect(stage.magnify.bind(1 / 1.20))
	Style.button(self, "视角复位", Rect2(43, 348, 126, 52)).pressed.connect(stage.reset_view)
	Style.button(self, "面部特写", Rect2(43, 413, 126, 52)).pressed.connect(stage.close_up)
	var demo := Style.button(self, "演示攻击", Rect2(628, 491, 149, 54), "blue")
	demo.pressed.connect(stage.demonstrate)
	var loading := Style.label(self, "正在加载高清模型…", Vector2(321, 306), 21, TEAL)
	stage.loading_changed.connect(func(busy: bool) -> void:
		loading.visible = busy
		demo.disabled = busy
	)
	for i in Data.TOWERS.size():
		var kind: String = Data.TOWERS[i]
		var button := Style.button(self, "", Rect2(32 + i * 128, 573, 118, 116))
		var portrait := TextureRect.new()
		portrait.mouse_filter = MOUSE_FILTER_IGNORE
		portrait.texture = Art.texture("tower_cards", kind)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.position = Vector2(24, 5)
		portrait.size = Vector2(70, 70)
		button.add_child(portrait)
		var title := Style.label(button, Data.MONKEYS[kind].name, Vector2(0, 78), 18, INK)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.size.x = 118
		button.name = kind
		button.pressed.connect(_choose.bind(StringName(kind)))
		_roster.append(button)


func _options() -> void:
	var panel := Style.box(self, Rect2(809, 108, 439, 581), Color("#fff2d9fa"), 19, Color("#906031"), 6)
	_name = Style.label(panel, "", Vector2(24, 14), 32, TEAL)
	_intro = Style.label(panel, "", Vector2(24, 64), 18, INK)
	for i in 2:
		var button := Style.button(panel, ["基础形态", "升级形态"][i], Rect2(23+i*202, 103, 189, 52))
		button.pressed.connect(_set_form.bind(i == 1))
		_forms.append(button)
	_stats = Style.label(panel, "", Vector2(24, 169), 18, Color("#76502e"))
	Style.box(panel, Rect2(24, 206, 389, 2), Color("#dcc69a"))
	Style.label(panel, "模型配色", Vector2(24, 218), 21, TEAL)
	Style.label(panel, "免费", Vector2(372, 221), 17, TEAL)
	for i in Looks.TONES.size():
		var button := Style.button(panel, Looks.TONES[i], Rect2(23+i*100, 258, 91, 50))
		button.pressed.connect(_set_tone.bind(i))
		_tones.append(button)
	Style.label(panel, "配件试戴", Vector2(24, 324), 21, TEAL)
	for i in 4:
		var button := Style.button(panel, "", Rect2(23+(i%2)*202, 364+floori(i/2.0)*59, 189, 51))
		button.pressed.connect(_try_item.bind(button))
		_items.append(button)
	_detail = Style.label(panel, "", Vector2(24, 481), 17, Color("#76502e"))
	_apply = Style.button(panel, "", Rect2(23, 513, 391, 53), "green")
	_apply.add_theme_color_override("font_disabled_color", Color("#526450"))
	_apply.add_theme_stylebox_override("disabled", Style.surface(Color("#e1e6cd"), 12, Color("#a9b58e"), 0))
	_apply.pressed.connect(_commit)


func _choose(kind: StringName) -> void:
	slot = kind
	item = StringName(save.appearance.get(slot, &""))
	tone = Looks.tone(save.appearance, slot)
	_name.text = Data.MONKEYS[slot].name
	_intro.text = Data.MONKEYS[slot].intro
	_stats.text = Data.MONKEYS[slot].detail
	if slot == &"king":
		_stats.text += " · 半径 1 → 1.25 格"
	var available: Dictionary = Looks.SLOTS[slot].items
	var options := [&""] + available.keys()
	for i in _items.size():
		var button := _items[i]
		button.visible = i < options.size()
		if button.visible:
			button.text = available.get(options[i], "无配件")
			button.set_meta(&"item", options[i])
	for button in _roster:
		_select(button, button.name == slot, true)
	_refresh()


func _set_form(improved: bool) -> void:
	upgraded = improved
	_refresh()


func _set_tone(index: int) -> void:
	tone = index
	_refresh()


func _try_item(button: Button) -> void:
	item = button.get_meta(&"item")
	_refresh()


func _select(button: Button, selected: bool, portrait := false) -> void:
	var ink := INK
	var base := Color("#fff8e7")
	var edge := Color("#bc9a68")
	if selected:
		base = Color("#fff1a6") if portrait else TEAL
		edge = Color("#ffae26") if portrait else Color("#0c362c")
		ink = INK if portrait else Color.WHITE
	for state in ["normal", "hover", "pressed"]:
		var fill := base.lightened(.08) if state == "hover" else base
		button.add_theme_stylebox_override(state, Style.surface(fill, 12, edge, 0))
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(key, ink)


func _refresh() -> void:
	stage.show_figure(slot, upgraded, item, tone)
	_balance.text = "蕉园金币   %d" % save.wallet.balance
	for button in _roster:
		var portrait := button.get_child(0) as TextureRect
		portrait.texture = Art.texture("tower_cards", String(button.name) + ("_upgraded" if upgraded else ""))
	for i in _forms.size():
		_select(_forms[i], i == int(upgraded))
	for i in _tones.size():
		_select(_tones[i], i == tone)
	for button in _items:
		if button.visible:
			_select(button, button.get_meta(&"item") == item)
	var same := tone == Looks.tone(save.appearance, slot) and item == StringName(save.appearance.get(slot, &""))
	_apply.disabled = same
	_apply.text = "已应用" if same else "应用外观"
	_detail.text = "配色与配件同时用于两种形态"
	if not save.owns(item):
		var price := int(Looks.PRICES.get(item, 0))
		_apply.disabled = price == 0 or save.wallet.balance < price
		if price == 0:
			_detail.text = "战役累计获得 %d 星后可装备" % Looks.threshold(item)
			_apply.text = "尚未解锁"
		else:
			_apply.text = "购买并应用  ·  %d 金币" % price
			_detail.text = "试戴免费，购买后永久拥有"
			if _apply.disabled:
				_detail.text = "还差 %d 金币，可通过签到或守园获得" % (price - save.wallet.balance)


func _commit() -> void:
	var ok := save.equip_appearance(slot, item, tone) if save.owns(item) else save.buy_appearance(slot, item, tone)
	if ok:
		_refresh()
		_detail.text = "已保存，进入战役即可看到新外观"
	else:
		_detail.text = "保存失败，请重试"


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back_requested.emit()

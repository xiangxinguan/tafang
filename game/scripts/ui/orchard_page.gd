extends Control

signal back_requested

const Prep := preload("res://data/orchard_prep.gd")
const Cosmetics := preload("res://data/orchard_cosmetics.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Style := preload("res://scripts/ui/orchard_style.gd")
const Preview := preload("res://scripts/ui/warehouse_preview.gd")
const Stage := preload("res://scripts/ui/monkey_stage.gd")
const Air := preload("res://scripts/ui/garden_air.gd")
const Medal := preload("res://scripts/ui/campaign_medal.gd")
const Scores := preload("res://scripts/save/rule_scores.gd")
const Wardrobe := preload("res://scripts/ui/orchard_wardrobe.gd")
const WalletDialog := preload("res://scripts/ui/orchard_wallet_dialog.gd")

var save: Save
var rules: Scores
var preview := Preview.new()
var _wardrobe := Wardrobe.new()
var _module_panel: Panel
var _warehouse_card: Panel
var _monkey_card: Panel
var _scenery: TextureRect
var _loading: Label
var _tabs: Array[Button] = []
var _gold: Button
var _capacity: Label
var _upgrade_hint: Label
var _strengthen: Button


func _ready() -> void:
	Style.box(self, Rect2(0, 0, 1280, 720), Color("#38544c"))
	Style.box(self, Rect2(58, 42, 1164, 636), Style.WOOD, 24, Style.EDGE, 7)
	Style.outline(Style.label(self, "我的蕉园", Vector2(86, 66), 49))
	Style.button(self, "返回主菜单", Rect2(1013, 68, 174, 54)).pressed.connect(back_requested.emit)
	_gold = Style.button(self, "", Rect2(799, 68, 196, 54), "blue")
	_gold.pressed.connect(func() -> void: WalletDialog.show_in(self, save))
	Style.box(self, Rect2(86, 146, 474, 284), Style.EDGE, 11)
	preview.position = Vector2(92, 152)
	preview.size = Vector2(462, 272)
	preview.tier = save.warehouse_tier
	add_child(preview)
	_build_upgrade()
	_build_fitting()
	preview.night_changed.connect(func(night: bool) -> void:
		_scenery.self_modulate = Color("#667eb3") if night else Color.WHITE)
	_show_rewards()
	for i in 3:
		var tab := Style.button(self, ["蕉仓装饰", "猴塔装饰", "功能模块"][i],
			Rect2(588 + i * 174, 146, 162, 52))
		tab.pressed.connect(_show_tab.bind(i))
		_tabs.append(tab)
	var paper := Style.box(self, Rect2(588, 215, 600, 423), Style.PAPER, 17, Style.EDGE, 5)
	_wardrobe.save = save
	_wardrobe.rules = rules
	_wardrobe.preview = preview
	paper.add_child(_wardrobe)
	_wardrobe.changed.connect(_refresh_balance)
	_module_panel = Style.box(self, Rect2(588, 215, 600, 423), Style.PAPER, 17, Style.EDGE, 5)
	_build_modules()
	_refresh_balance()
	_show_tab(0)


func _build_upgrade() -> void:
	_warehouse_card = Style.box(self, Rect2(86, 438, 474, 75), Style.PAPER, 12, Style.EDGE)
	_capacity = Style.label(_warehouse_card, "", Vector2(18, 8), 21, Style.INK)
	_upgrade_hint = Style.label(_warehouse_card, "", Vector2(18, 40), 15, Style.INK)
	_strengthen = Style.button(_warehouse_card, "", Rect2(249, 11, 209, 52), "green")
	_strengthen.name = "Strengthen"
	_strengthen.pressed.connect(_strengthen_warehouse)


func _build_fitting() -> void:
	_monkey_card = Style.box(self, Rect2(86, 146, 474, 367), Style.EDGE, 11)
	_scenery = TextureRect.new()
	_scenery.texture = Air.VALLEY
	_scenery.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_scenery.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_scenery.position = Vector2(6, 6)
	_scenery.size = _monkey_card.size - Vector2(12, 12)
	_monkey_card.add_child(_scenery)
	_loading = Style.label(_monkey_card, "正在加载高清模型…", Vector2(0, 165), 21, Color("#174438"))
	_loading.size.x = _monkey_card.size.x
	_loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _show_fitting(enabled: bool) -> void:
	preview.visible = not enabled
	_warehouse_card.visible = not enabled
	_monkey_card.visible = enabled
	if enabled and not _wardrobe.stage:
		var stage := Stage.new()
		stage.size = _scenery.size
		stage.loading_changed.connect(func(busy: bool) -> void: _loading.visible = busy)
		_scenery.add_child(stage)
		_wardrobe.stage = stage
	elif not enabled and _wardrobe.stage:
		_wardrobe.stage.queue_free()
		_wardrobe.stage = null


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


func _build_modules() -> void:
	Style.label(_module_panel, "首波前用本局椰壳币选装 · 每波至多触发一次", Vector2(24, 16), 18, Style.INK)
	var row := 57
	for key: StringName in Prep.MODULES:
		var item: Dictionary = Prep.MODULES[key]
		Style.box(_module_panel, Rect2(15, row, 570, 107), Color("#e8d5ac"), 9, Color("#bd9d73"))
		Style.label(_module_panel, "%s  ·  %d 币" % [item.name, item.price], Vector2(27, row + 9), 22, Style.INK)
		Style.label(_module_panel, "已开放" if save.best >= item.clear else "首通第 %d 关开放" % item.clear,
			Vector2(252, row + 12), 17, Color("#68523d"))
		var description := Style.label(_module_panel, "", Vector2(27, row + 45), 17, Style.INK)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.size.x = 424
		description.text = item.detail
		var demo := Style.button(_module_panel, "试演", Rect2(469, row + 26, 103, 53), "blue")
		demo.pressed.connect(_demonstrate.bind(key))
		row += 111


func _demonstrate(key: StringName) -> void:
	preview.demonstrate(key, Prep.MODULES[key].name)


func _strengthen_warehouse() -> void:
	if save.upgrade_warehouse():
		_refresh_balance()
		var tier := save.warehouse_tier
		preview.barn.tier = tier
		preview.barn.appearance = rules.appearance(save.appearance)
		preview.show_warehouse(Prep.WAREHOUSES[tier], true)


func _refresh_balance() -> void:
	_gold.text = "蕉园金币  %d" % save.wallet.balance
	if _wardrobe.is_visible_in_tree():
		_wardrobe.refresh()
	var tier := save.warehouse_tier
	_capacity.text = "蕉仓容量    %d 串" % Prep.CAPACITIES[tier]
	var next := tier + 1
	if next >= Prep.WAREHOUSES.size():
		_upgrade_hint.text = "新开战役按此容量满仓"
		_strengthen.text = "已升至最高级"
		_strengthen.disabled = true
		return
	var price: int = Prep.UPGRADE_PRICES[next]
	var locked := save.best < int(Prep.UPGRADE_CLEARS[next])
	_strengthen.disabled = locked or save.wallet.balance < price
	_upgrade_hint.text = "首通第 %d 关后可升级" % Prep.UPGRADE_CLEARS[next] if locked \
		else "升至 %d 串 · 新战役生效" % Prep.CAPACITIES[next]
	if not locked and save.wallet.balance < price:
		_upgrade_hint.text = "还差 %d 蕉园金币" % (price - save.wallet.balance)
	_strengthen.text = "%s  %d 金币" % [Prep.WAREHOUSES[next], price]


func _show_tab(index: int) -> void:
	_wardrobe.get_parent().visible = index != 2
	_module_panel.visible = index == 2
	_show_fitting(index == 1)
	for i in _tabs.size():
		_tabs[i].self_modulate = Color("#d3e6a1") if i == index else Color.WHITE
	if index == 2:
		preview.barn.appearance = rules.appearance(save.appearance)
		preview.show_warehouse(Prep.WAREHOUSES[save.warehouse_tier])
	else:
		_wardrobe.show_category(index == 1)

extends Control

const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Data := preload("res://data/campaign.gd")
const Tactics := preload("res://data/tower_tactics.gd")
const Style := preload("res://scripts/ui/orchard_style.gd")

var battle: Battle
var _slot := -1
var _priorities: Dictionary[StringName, Button]
var _branches: Dictionary[StringName, Button]
var _benefits: Dictionary[StringName, Label]
var _description: Label
var _training: Control
var _status: Label


func _ready() -> void:
	name = "TowerTactics"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Style.box(self, Rect2(0, 0, 224, 333), Style.PAPER, 14, Style.EDGE, 4)
	Style.label(self, "攻击目标", Vector2(12, 10), 20, Style.INK)
	var group := ButtonGroup.new()
	var index := 0
	for priority: StringName in Tactics.PRIORITIES:
		var info: Array = Tactics.PRIORITIES[priority]
		var x := 10 + 104 * (index % 2)
		var y := 42 + 45 * floori(index / 2.0)
		var button := Style.button(self, info[0], Rect2(x, y, 101, 41))
		button.name = priority
		button.tooltip_text = info[1]
		button.toggle_mode = true
		button.button_group = group
		button.add_theme_font_size_override("font_size", 16)
		button.add_theme_stylebox_override("pressed", Style.surface(Color("#2d716d"), 8, Color("#193f42"), 1))
		button.add_theme_color_override("font_pressed_color", Style.CREAM)
		button.pressed.connect(_target.bind(priority))
		_priorities[priority] = button
		index += 1
	_description = Style.label(self, "", Vector2(12, 137), 15, Style.INK)
	_description.size.x = 200
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_training = Control.new()
	_training.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_training)
	Style.box(_training, Rect2(11, 183, 202, 1), Color("#b48659"))
	Style.label(_training, "培养分支", Vector2(12, 190), 20, Style.INK)
	_add_branch(Tactics.POWER, 221)
	_add_branch(Tactics.CONTROL, 267)
	_status = Style.label(_training, "", Vector2(12, 314), 13, Style.INK)


func _add_branch(branch: StringName, y: int) -> void:
	var button := Style.button(_training, "", Rect2(10, y, 204, 43))
	button.name = branch
	button.pressed.connect(_specialize.bind(branch))
	_branches[branch] = button
	_benefits[branch] = Style.label(button, "", Vector2(9, 20), 13, Style.INK)
	_benefits[branch].size.x = 186
	_benefits[branch].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var title := Style.label(button, "", Vector2(5, 1), 15, Style.INK)
	title.name = "Title"
	title.size.x = 194
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func refresh(slot: int) -> void:
	_slot = slot
	var tower: Dictionary = battle.towers[slot]
	var priority: StringName = tower.get("priority", Tactics.RESCUE)
	for key: StringName in _priorities:
		_priorities[key].set_pressed_no_signal(key == priority)
	_description.text = Tactics.PRIORITIES[priority][1]
	_training.visible = battle.specializations_enabled
	if not _training.visible:
		return
	var branch: StringName = tower.get("specialization", &"")
	var price := Data.specialization_price(tower.kind)
	var can_train := battle.can_specialize(slot)
	for key: StringName in _branches:
		var button: Button = _branches[key]
		button.disabled = not can_train
		button.self_modulate = Color("#b9df8e") if key == branch else Color.WHITE
		var title := button.get_node("Title") as Label
		title.text = "%s  %s" % [Tactics.BRANCHES[key], "已选" if key == branch else "%d 币" % price]
	_benefits[Tactics.POWER].text = "基础伤害 +%d" % Tactics.bonus_damage(tower.kind)
	var slow_percent := 55 if tower.kind == "net" else 20
	_benefits[Tactics.CONTROL].text = "射程 +0.6 格 · 减速 %d%%" % slow_percent
	_status.text = "每座塔只能选一个专精"
	if branch != &"":
		_status.text = ""
	elif not tower.upgraded:
		_status.text = "先完成这座塔的基础升级"
	elif battle.coins < price:
		_status.text = "还差 %d 椰壳币" % (price - battle.coins)


func _target(priority: StringName) -> void:
	battle.set_priority(_slot, priority)


func _specialize(branch: StringName) -> void:
	if battle.specialize(_slot, branch):
		get_node("/root/AudioManager").ui(&"upgrade")

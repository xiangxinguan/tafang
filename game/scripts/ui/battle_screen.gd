extends Control

signal quit_requested
signal replay_requested
signal next_requested

const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Board := preload("res://scripts/ui/orchard_board.gd")
const Dock := preload("res://scripts/ui/tower_dock.gd")
const Data := preload("res://data/campaign.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Style := preload("res://scripts/ui/orchard_style.gd")
const Art := preload("res://scripts/ui/orchard_art.gd")

class HudIcon extends Node2D:
	var kind: String

	func _draw() -> void:
		Art.icon(self, kind, Vector2.ZERO, 20.0)

var level_id: int
var snapshot: Dictionary
var save: Save
var battle := Battle.new()
var board := Board.new()
var dock := Dock.new()
var pause_button: Button
var banana_hud: Label
var coins_hud: Label
var wave_hud: Label
var preview: Panel
var preview_text: Label
var modal: Panel
var chosen := ""
var slot := -1
var boss_mount: Control
var banana_pulse: Tween


func _ready() -> void:
	battle.setup(level_id, snapshot)
	add_child(battle)
	Style.box(self, Rect2(0, 0, 1280, 720), Color("#577a45"))
	_create_hud()
	var map := Control.new()
	map.position = Vector2(24, 88)
	map.size = Vector2(968, 536)
	map.clip_contents = true
	add_child(map)
	board.battle = battle
	map.add_child(board)
	map.gui_input.connect(_map_input)
	map.mouse_exited.connect(func() -> void: board.hovering = false)
	_landmark(map, "林口", battle.level.route[0] + Vector2(-25, -64))
	_landmark(map, "蕉仓", battle.level.route.back() + Vector2(-26, 38))

	dock.battle = battle
	dock.position = Vector2(1010, 23)
	add_child(dock)
	dock.pick.connect(_pick)
	dock.upgrade_requested.connect(func() -> void: battle.upgrade(slot))
	dock.sell_requested.connect(func() -> void: battle.sell(slot))
	dock.preview_requested.connect(func() -> void: preview.visible = not preview.visible)
	dock.action_requested.connect(_act)
	preview = Style.box(self, Rect2(24, 638, 968, 58), Style.PAPER, 13, Style.EDGE, 4)
	Style.label(preview, "下波预告", Vector2(19, 14), 20, Style.INK)
	preview_text = Style.label(preview, "", Vector2(130, 14), 19, Style.INK)
	battle.changed.connect(_refresh)
	battle.tower_sold.connect(func(_id: int) -> void:
		slot = -1
		board.select_slot(-1))
	battle.checkpoint.connect(save.snapshot)
	battle.settled.connect(_result)
	board.fx.delivered.connect(_pulse_bananas)
	_refresh()


func _create_hud() -> void:
	banana_hud = _value(Vector2(55, 32), "banana")
	coins_hud = _value(Vector2(252, 32), "coin")
	boss_mount = Control.new()
	boss_mount.position = Vector2(460, 22)
	boss_mount.size = Vector2(360, 51)
	boss_mount.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(boss_mount)
	wave_hud = _value(Vector2(783, 31))
	pause_button = Style.button(self, "Ⅱ", Rect2(931, 22, 59, 53), "blue")
	pause_button.tooltip_text = "暂停"
	pause_button.pressed.connect(_pause)


func _value(pos: Vector2, icon := "") -> Label:
	if icon != "":
		var pictogram := HudIcon.new()
		pictogram.kind = icon
		pictogram.position = pos
		add_child(pictogram)
		pos += Vector2(33, -18)
	var label := Style.label(self, "", pos, 29)
	Style.outline(label)
	return label


func _landmark(map: Control, value: String, pos: Vector2) -> void:
	Style.outline(Style.label(map, value, pos, 19))


func _pick(kind: String) -> void:
	chosen = "" if kind == chosen else kind
	slot = -1
	board.select_slot(-1)
	_refresh()


func _map_input(event: InputEvent) -> void:
	if modal or battle.over:
		return
	if event is InputEventMouseMotion:
		board.hovering = true
		board.pointer = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var point: Vector2 = event.position
		board.hovering = true
		board.pointer = point
		if chosen != "":
			slot = battle.build_tower(point, chosen)
			if slot >= 0:
				chosen = ""
		else:
			slot = battle.tower_at(point)
			if slot < 0:
				# The model's upper body extends above its ground tile.
				slot = battle.tower_at(point + Vector2(0, 23))
		board.select_slot(slot)
		_refresh()
		get_viewport().set_input_as_handled()


func _act() -> void:
	if battle.active:
		battle.speed = 3 - battle.speed
		_refresh()
	else:
		battle.start_wave()


func _refresh() -> void:
	banana_hud.text = "%d / %d" % [battle.bananas, Data.BANANAS]
	coins_hud.text = str(battle.coins)
	wave_hud.text = "波次 %d/%d" % [mini(battle.wave + 1, battle.level.waves.size()), battle.level.waves.size()]
	board.building = chosen != ""
	board.affordable = chosen != "" and battle.can_build(chosen)
	dock.refresh(chosen, slot)
	var next := battle.wave + int(battle.active)
	preview_text.add_theme_font_size_override("font_size", 16 if next == 1 and level_id == 3 else 19)
	if next >= battle.level.waves.size():
		preview_text.text = "最后一波"
		return
	var units: Array[String] = []
	var counts: Array = battle.level.waves[next]
	for i in counts.size():
		if counts[i] > 0:
			var stats: Dictionary = Data.ENEMIES[Data.ANIMALS[i]]
			var part := "%s × %d" % [stats.name, counts[i]]
			if i > 0 and next == 1:
				part += "（%.1f 格/秒 · %d 串）" % [stats.speed, stats.carry]
			units.append(part)
	preview_text.text = "第 %d 波   %s" % [next + 1, "   ·   ".join(units)]


func _pulse_bananas() -> void:
	if banana_pulse:
		banana_pulse.kill()
	banana_pulse = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	banana_hud.pivot_offset = banana_hud.size / 2
	banana_hud.scale = Vector2(1.16, 1.16)
	banana_pulse.tween_property(banana_hud, "scale", Vector2.ONE, 0.25)


func _pause() -> void:
	if modal != null or battle.over:
		return
	battle.pause(true)
	board.pause(true)
	if banana_pulse and banana_pulse.is_running():
		banana_pulse.pause()
	modal = Style.popup(self, Vector2(446, 320))
	Style.label(modal, "战斗暂停", Vector2(39, 31), 42)
	Style.button(modal, "继续战斗", Rect2(38, 124, 370, 61), "green").pressed.connect(_resume)
	Style.button(modal, "返回选关", Rect2(38, 208, 370, 61)).pressed.connect(func() -> void: quit_requested.emit())


func _resume() -> void:
	var shade := modal.get_parent()
	remove_child(shade)
	shade.queue_free()
	modal = null
	battle.pause(false)
	board.pause(false)
	if banana_pulse and banana_pulse.is_valid():
		banana_pulse.play()


func _notification(what: int) -> void:
	var backgrounded := what == MainLoop.NOTIFICATION_APPLICATION_PAUSED \
		or what == MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT
	if backgrounded and is_node_ready():
		_pause()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not battle.over:
		if modal:
			_resume()
		else:
			_pause()
		get_viewport().set_input_as_handled()


func _result(won: bool) -> void:
	var first := save.finish(level_id, won)
	pause_button.disabled = true
	await get_tree().create_timer(0.62).timeout
	modal = Style.popup(self, Vector2(650, 460))
	Style.label(modal, "守园成功" if won else "蕉仓失守", Vector2(40, 28), 49)
	Style.label(modal, "剩余 %d 串    追回 %d 串    椰壳币 %d" %
		[battle.bananas, battle.recovered, battle.coins], Vector2(42, 109), 23)
	if first:
		Style.box(modal, Rect2(40, 167, 570, 130), Style.PAPER, 13, Style.EDGE)
		var unlocked := ["", "竹溪浅滩", "石门竹坡", "溪谷栈桥"][level_id] as String
		Style.label(modal, "新关卡 · " + unlocked, Vector2(58, 183), 26, Style.INK)
		var new_tower := ["", "藤网猴", "", "穿甲弩猴"][level_id] as String
		if new_tower != "":
			var note := "（随第 4 关开放）" if level_id == 3 else ""
			Style.label(modal, "新猴塔 · " + new_tower + note, Vector2(58, 229), 22, Style.INK)
			var portrait := Dock.Portrait.new()
			portrait.kind = "net" if level_id == 1 else "crossbow"
			portrait.position = Vector2(544, 232)
			modal.add_child(portrait)
	var retry := Style.button(modal, "再玩一次", Rect2(40, 346, 175, 61))
	retry.pressed.connect(func() -> void: replay_requested.emit())
	var leave := Style.button(modal, "返回选关", Rect2(232, 346, 175, 61))
	leave.pressed.connect(func() -> void: quit_requested.emit())
	if won and level_id < Data.LEVELS.size():
		var next := Style.button(modal, "下一关", Rect2(424, 346, 185, 61), "green")
		next.pressed.connect(func() -> void: next_requested.emit())

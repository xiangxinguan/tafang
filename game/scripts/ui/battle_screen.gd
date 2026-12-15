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
const Result := preload("res://scripts/ui/battle_result.gd")
const DailyConfig := preload("res://scripts/services/daily_config.gd")
const DailyScores := preload("res://scripts/save/daily_scores.gd")
const Pause := preload("res://scripts/ui/battle_pause.gd")
const Mix := preload("res://scripts/audio/audio_manager.gd")
const Header := preload("res://scripts/ui/battle_header.gd")
const ModuleDock := preload("res://scripts/ui/module_dock.gd")
const RuleScores := preload("res://scripts/save/rule_scores.gd")
const Guide := preload("res://scripts/ui/first_run_guide.gd")
const SnowOverlay := preload("res://scripts/ui/snow_overlay.gd")

var level_id: int
var snapshot: Dictionary
var save: Save
var challenge: Dictionary = {}
var rule_id: StringName = &""
var rule_scores: RuleScores
var campaign: bool:
	get: return challenge.is_empty() and rule_id == &""
var daily_scores: DailyScores
var battle := Battle.new()
var board := Board.new()
var snow: SnowOverlay
var dock := Dock.new()
var header := Header.new()
var pause_button: Button:
	get: return header.pause_button
var modal: Panel
var chosen := ""
var slot := -1
var banana_pulse: Tween
@onready var mix := get_node("/root/AudioManager") as Mix


func _ready() -> void:
	battle.rule_id = rule_id
	battle.setup(level_id, snapshot, DailyConfig.battle_level(challenge), save.best if campaign else 0,
		save.warehouse_tier if campaign else 0)
	add_child(battle)
	header.level_id = level_id
	header.battle = battle
	header.has_boss = DailyConfig.uses_boss(challenge)
	header.daily = not challenge.is_empty()
	add_child(header)
	header.pause_requested.connect(_pause)
	var map := Control.new()
	map.position = Vector2(24, 88)
	map.size = Vector2(968, 536)
	map.clip_contents = true
	add_child(map)
	board.battle = battle
	board.warehouse_tier = battle.warehouse_tier
	if challenge.is_empty():
		board.appearance = rule_scores.appearance(save.appearance)
	map.add_child(board)
	map.gui_input.connect(_map_input)
	map.mouse_exited.connect(func() -> void: board.hovering = false)
	_landmark(map, "林口", battle.level.route[0] + Vector2(-25, -64))
	_landmark(map, "蕉仓", battle.level.route.back() + Vector2(-19, 40))

	if battle.command_enabled:
		snow = SnowOverlay.new()
		snow.battle = battle
		add_child(snow)
	dock.battle = battle
	dock.position = Vector2(1010, 23)
	add_child(dock)
	dock.pick.connect(_pick)
	dock.upgrade_requested.connect(_upgrade)
	dock.sell_requested.connect(func() -> void: battle.sell(slot))
	dock.action_requested.connect(battle.start_wave)
	dock.speed_requested.connect(_set_speed)
	battle.changed.connect(_refresh)
	battle.tower_sold.connect(func(_id: int) -> void:
		slot = -1
		board.select_slot(-1))
	if campaign:
		battle.checkpoint.connect(save.snapshot)
		var loadout := ModuleDock.new()
		loadout.battle = battle
		add_child(loadout)
	battle.settled.connect(_result)
	board.fx.delivered.connect(_pulse_bananas)
	if campaign and level_id == 1 and save.best == 0 and not save.tutorial_done:
		var guide := Guide.new()
		guide.battle = battle
		guide.dock = dock
		guide.fx = board.fx
		guide.save = save
		add_child(guide)
	_refresh()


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
		board.pointer = board.get_transform().affine_inverse() * event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var point: Vector2 = board.get_transform().affine_inverse() * event.position
		board.hovering = true
		board.pointer = point
		if chosen != "":
			slot = battle.build_tower(point, chosen)
			if slot >= 0:
				chosen = ""
				mix.ui(&"place")
			elif battle.space_free(point) and battle.coins < Data.MONKEYS[chosen].cost:
				mix.ui(&"unaffordable")
		else:
			slot = battle.tower_at(point)
			if slot < 0:
				# The model's upper body extends above its ground tile.
				slot = battle.tower_at(point + Vector2(0, 28))
		board.select_slot(slot)
		_refresh()
		get_viewport().set_input_as_handled()


func _upgrade() -> void:
	if battle.upgrade(slot):
		mix.ui(&"upgrade")
	elif not battle.paused and not battle.over:
		mix.ui(&"unaffordable")


func _set_speed(value: int) -> void:
	if battle.over or battle.paused:
		return
	if battle.speed != value:
		mix.ui(&"speed_1" if value == 1 else &"speed_2")
	battle.speed = value
	_refresh()


func _refresh() -> void:
	header.refresh()
	board.building = chosen != ""
	board.affordable = chosen != "" and battle.can_build(chosen)
	board.build_kind = chosen
	dock.refresh(chosen, slot)


func _pulse_bananas(_at: Vector2) -> void:
	if banana_pulse:
		banana_pulse.kill()
	banana_pulse = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	header.banana_hud.pivot_offset = header.banana_hud.size / 2
	header.banana_hud.scale = Vector2(1.16, 1.16)
	banana_pulse.tween_property(header.banana_hud, "scale", Vector2.ONE, 0.25)


func _pause() -> void:
	if modal != null or battle.over:
		return
	battle.pause(true)
	board.pause(true)
	if header.boss_bar:
		header.boss_bar.pause(true)
	if banana_pulse and banana_pulse.is_running():
		banana_pulse.pause()
	mix.ui(&"pause")
	modal = Pause.show_in(self, _leave_label(), _resume, quit_requested.emit, snow)


func _resume() -> void:
	var shade := modal.get_parent()
	remove_child(shade)
	shade.queue_free()
	modal = null
	battle.pause(false)
	board.pause(false)
	mix.ui(&"resume")
	if header.boss_bar:
		header.boss_bar.pause(false)
	if banana_pulse and banana_pulse.is_valid():
		banana_pulse.play()


func _notification(what: int) -> void:
	var backgrounded := what == MainLoop.NOTIFICATION_APPLICATION_PAUSED \
		or what == MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT
	if backgrounded and is_node_ready():
		_pause.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not battle.over:
		if modal:
			_resume()
		else:
			_pause()
		get_viewport().set_input_as_handled()


func _result(won: bool) -> void:
	var report := Result.record(battle, won, save, challenge, daily_scores, rule_scores)
	pause_button.disabled = true
	await get_tree().create_timer(0.62).timeout
	mix.result(report.passed, report.bonus, report.stars)
	modal = Result.show_in(self, battle, won, report, save, _leave_label())
	modal.get_node("Replay").pressed.connect(func() -> void: replay_requested.emit())
	modal.get_node("Leave").pressed.connect(func() -> void: quit_requested.emit())
	if modal.has_node("Next"):
		modal.get_node("Next").pressed.connect(func() -> void: next_requested.emit())


func _leave_label() -> String:
	if campaign:
		return "返回选关"
	return "返回规则挑战" if rule_id != &"" else "返回每日守园"

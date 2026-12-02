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
const Result := preload("res://scripts/ui/battle_result.gd")
const BossBar := preload("res://scripts/ui/boss_bar.gd")
const DailyConfig := preload("res://scripts/services/daily_config.gd")
const DailyScores := preload("res://scripts/save/daily_scores.gd")
const Pause := preload("res://scripts/ui/battle_pause.gd")
const Mix := preload("res://scripts/audio/audio_manager.gd")
const MAP_TONES := [Color("#435637"), Color("#2e5649"), Color("#504d39"),
	Color("#28534b"), Color("#3c5351"), Color("#263850")]

class HudIcon extends Node2D:
	var kind: String

	func _draw() -> void:
		Art.icon(self, kind, Vector2.ZERO, 20.0)

var level_id: int
var snapshot: Dictionary
var save: Save
var challenge: Dictionary = {}
var daily_scores: DailyScores
var battle := Battle.new()
var board := Board.new()
var dock := Dock.new()
var pause_button: Button
var banana_hud: Label
var coins_hud: Label
var wave_hud: Label
var modal: Panel
var chosen := ""
var slot := -1
var boss_mount: Control
var boss_bar: BossBar
var banana_pulse: Tween
@onready var mix := get_node("/root/AudioManager") as Mix


func _ready() -> void:
	battle.setup(level_id, snapshot, DailyConfig.battle_level(challenge))
	add_child(battle)
	_field_frame()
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
	dock.upgrade_requested.connect(_upgrade)
	dock.sell_requested.connect(func() -> void: battle.sell(slot))
	dock.action_requested.connect(battle.start_wave)
	dock.speed_requested.connect(_set_speed)
	battle.changed.connect(_refresh)
	battle.tower_sold.connect(func(_id: int) -> void:
		slot = -1
		board.select_slot(-1))
	if challenge.is_empty():
		battle.checkpoint.connect(save.snapshot)
	battle.settled.connect(_result)
	board.fx.delivered.connect(_pulse_bananas)
	_refresh()


func _field_frame() -> void:
	var palette := Gradient.new()
	var tone: Color = MAP_TONES[level_id - 1]
	palette.colors = PackedColorArray([tone, tone.darkened(0.55)])
	var backdrop := GradientTexture2D.new()
	backdrop.gradient = palette
	backdrop.fill_from = Vector2(0.31, 0.03)
	backdrop.fill_to = Vector2(0.78, 0.91)
	var matte := TextureRect.new()
	matte.texture = backdrop
	matte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	matte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(matte)
	Style.box(self, Rect2(17, 81, 982, 552), Color("#1c241c"), 7, tone.lightened(0.23), 7)


func _create_hud() -> void:
	banana_hud = _value(Vector2(55, 32), "banana")
	coins_hud = _value(Vector2(252, 32), "coin")
	boss_mount = Control.new()
	boss_mount.position = Vector2(425, 22)
	boss_mount.size = Vector2(360, 51)
	boss_mount.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(boss_mount)
	if level_id == Data.LEVELS.size() or DailyConfig.uses_boss(challenge):
		boss_bar = BossBar.new()
		boss_bar.battle = battle
		boss_mount.add_child(boss_bar)
	wave_hud = _value(Vector2(783, 31))
	pause_button = Style.button(self, "Ⅱ", Rect2(931, 22, 59, 53), "blue", false)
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
				mix.ui(&"place")
			elif battle.space_free(point) and battle.coins < Data.MONKEYS[chosen].cost:
				mix.ui(&"unaffordable")
		else:
			slot = battle.tower_at(point)
			if slot < 0:
				# The model's upper body extends above its ground tile.
				slot = battle.tower_at(point + Vector2(0, 23))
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
	banana_hud.text = "%d / %d" % [battle.bananas, Data.BANANAS]
	coins_hud.text = str(battle.coins)
	wave_hud.text = "波次 %d/%d" % [mini(battle.wave + 1, battle.level.waves.size()), battle.level.waves.size()]
	board.building = chosen != ""
	board.affordable = chosen != "" and battle.can_build(chosen)
	board.build_kind = chosen
	dock.refresh(chosen, slot)


func _pulse_bananas(_at: Vector2) -> void:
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
	if boss_bar:
		boss_bar.pause(true)
	if banana_pulse and banana_pulse.is_running():
		banana_pulse.pause()
	mix.ui(&"pause")
	modal = Pause.show_in(self, not challenge.is_empty(), _resume, quit_requested.emit)


func _resume() -> void:
	var shade := modal.get_parent()
	remove_child(shade)
	shade.queue_free()
	modal = null
	battle.pause(false)
	board.pause(false)
	mix.ui(&"resume")
	if boss_bar:
		boss_bar.pause(false)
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
	var first := challenge.is_empty() and save.finish(level_id, won, battle.bananas)
	var daily_best := -1
	var new_record := false
	if not challenge.is_empty():
		daily_best = daily_scores.best(challenge.date, challenge.config_version)
		if won and battle.bananas > daily_best:
			daily_best = daily_scores.record(challenge.date, challenge.config_version, battle.bananas)
			new_record = true
	pause_button.disabled = true
	await get_tree().create_timer(0.62).timeout
	mix.result(won, new_record or (first and level_id < Data.LEVELS.size()))
	modal = Result.show_in(self, battle, won, first, save, daily_best)
	modal.get_node("Replay").pressed.connect(func() -> void: replay_requested.emit())
	modal.get_node("Leave").pressed.connect(func() -> void: quit_requested.emit())
	if modal.has_node("Next"):
		modal.get_node("Next").pressed.connect(func() -> void: next_requested.emit())

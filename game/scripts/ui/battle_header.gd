extends Control

signal pause_requested

const Air := preload("res://scripts/ui/garden_air.gd")
const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Data := preload("res://data/campaign.gd")
const Style := preload("res://scripts/ui/orchard_style.gd")
const Art := preload("res://scripts/ui/orchard_art.gd")
const BossBar := preload("res://scripts/ui/boss_bar.gd")
const Rules := preload("res://data/rule_challenges.gd")
const MAP_TONES := [Color("#435637"), Color("#2e5649"), Color("#504d39"),
	Color("#28534b"), Color("#3c5351"), Color("#263850")]

class HudIcon extends Node2D:
	var kind: String

	func _draw() -> void:
		Art.icon(self, kind, Vector2.ZERO, 20.0)

var level_id: int
var has_boss := false
var daily := false
var battle: Battle
var pause_button: Button
var banana_hud: Label
var coins_hud: Label
var wave_hud: Label
var boss_mount: Control
var boss_bar: BossBar
var challenge_goal: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field_frame()
	_create_hud()


func _field_frame() -> void:
	var palette := Gradient.new()
	var tone: Color = MAP_TONES[level_id - 1]
	var grove := TextureRect.new()
	grove.texture = Air.VALLEY
	grove.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	grove.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grove.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grove)
	palette.colors = PackedColorArray([Color(tone.darkened(.29), .77), Color(tone.darkened(.44), .84)])
	var backdrop := GradientTexture2D.new()
	backdrop.gradient = palette
	backdrop.fill_from = Vector2(0.31, 0.03)
	backdrop.fill_to = Vector2(0.78, 0.91)
	var matte := TextureRect.new()
	matte.texture = backdrop
	matte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	matte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(matte)
	Style.box(self, Rect2(17, 81, 982, 552), Color("#1c241c"), 7, Color("#e5bd75"), 7)


func _create_hud() -> void:
	banana_hud = _value(Vector2(55, 32), "banana")
	coins_hud = _value(Vector2(252, 32), "coin")
	boss_mount = Control.new()
	boss_mount.position = Vector2(425, 22)
	boss_mount.size = Vector2(360, 51)
	boss_mount.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(boss_mount)
	if level_id == Data.LEVELS.size() or has_boss:
		boss_bar = BossBar.new()
		boss_bar.battle = battle
		boss_mount.add_child(boss_bar)
	if battle.rule_id in [&"mist", &"bridges"] or (daily and not boss_bar):
		challenge_goal = Style.label(boss_mount, "", Vector2(29, 8), 25)
		Style.outline(challenge_goal)
	wave_hud = _value(Vector2(783, 31))
	pause_button = Style.button(self, "Ⅱ", Rect2(931, 22, 59, 53), "blue", false)
	pause_button.tooltip_text = "暂停"
	pause_button.pressed.connect(pause_requested.emit)


func refresh() -> void:
	banana_hud.text = "%d / %d" % [battle.bananas, battle.capacity]
	coins_hud.text = str(battle.coins)
	wave_hud.text = "波次 %d/%d" % [mini(battle.wave + 1, battle.level.waves.size()), battle.level.waves.size()]
	if challenge_goal:
		match battle.rule_id:
			&"mist":
				challenge_goal.text = "已追回 %d / %d 串" % [battle.recovered, Rules.MODES.mist.recover]
			&"bridges":
				challenge_goal.text = "场上猴塔 %d / %d" % [battle.towers.size(), battle.tower_limit]
			_:
				challenge_goal.text = "每日守园"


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

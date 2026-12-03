extends Control

const Style := preload("res://scripts/ui/orchard_style.gd")
const Battle := preload("res://scripts/battle/orchard_battle.gd")
const FX := preload("res://scripts/ui/battle_fx.gd")
const Dock := preload("res://scripts/ui/tower_dock.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const TIPS := [
	"先在右侧选中竹镖猴。",
	"点地图上的高亮空格放置竹镖猴。",
	"开始守园，留意灰尾鼠取蕉后折返。",
	"击退背蕉的灰尾鼠，看香蕉飞回蕉仓。",
]

var battle: Battle
var dock: Dock
var fx: FX
var save: Save
var step := 0
var _text: Label


func _ready() -> void:
	name = "FirstRunGuide"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bubble := Style.box(self, Rect2(40, 106, 452, 54), Style.PAPER, 12, Style.EDGE, 4)
	_text = Style.label(bubble, "", Vector2(15, 13), 20, Style.INK)
	Style.button(self, "跳过教学", Rect2(832, 106, 145, 52), "blue").pressed.connect(_finish)
	dock.pick.connect(_picked)
	battle.tower_placed.connect(_placed)
	battle.cargo_taken.connect(_took)
	fx.delivered.connect(_delivered)
	if battle.wave > 0 or not battle.towers.is_empty():
		step = 2
	_show_step()


func _picked(kind: String) -> void:
	if step == 0 and kind == "dart":
		_advance()


func _placed(_kind: String) -> void:
	if step < 2:
		step = 2
		_show_step()


func _took(_at: Vector2, _amount: int) -> void:
	if step == 2:
		_advance()


func _delivered(_at: Vector2) -> void:
	if step == 3:
		_finish()


func _advance() -> void:
	step += 1
	_show_step()


func _show_step() -> void:
	_text.text = "%d / 4   %s" % [step + 1, TIPS[step]]
	get_node("/root/AudioManager").ui(&"guide_step")


func _finish() -> void:
	step = TIPS.size()
	save.complete_tutorial()
	get_node("/root/AudioManager").ui(&"guide_step")
	hide()
	queue_free()

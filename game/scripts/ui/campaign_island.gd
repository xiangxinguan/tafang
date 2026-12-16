extends Control

signal back_requested
signal play_requested(level: int, snapshot: Dictionary)

const Data := preload("res://data/campaign.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const Style := preload("res://scripts/ui/orchard_style.gd")
const Pin := preload("res://scripts/ui/campaign_pin.gd")
const Preview := preload("res://scripts/ui/campaign_preview.gd")
const Air := preload("res://scripts/ui/garden_air.gd")
const VALLEY := preload("res://assets/landscape/campaign_valley.png")
const JADE := Color("#10382fed")
const RIM := Color("#e5bc72")
const POSITIONS := [
	Vector2(242, 201), Vector2(609, 236), Vector2(999, 202),
	Vector2(1098, 481), Vector2(659, 442), Vector2(285, 490),
]
const BENDS := [
	[Vector2(354, 182), Vector2(422, 312)],
	[Vector2(790, 172), Vector2(839, 276)],
	[Vector2(1172, 205), Vector2(1246, 374)],
	[Vector2(960, 478), Vector2(910, 335)],
	[Vector2(549, 405), Vector2(447, 531)],
]

var save: Save
var appearance: Dictionary


func _ready() -> void:
	add_child(Air.new())
	var target := int(save.pending.get("level", save.best + 1))
	for i in Data.LEVELS.size():
		var pin := Pin.new()
		add_child(pin)
		pin.setup(i + 1, Data.LEVELS[i].name, POSITIONS[i], i <= save.best, i + 1 == target, save.stars(i + 1))
		pin.pressed.connect(_preview.bind(i + 1))
	_header()
	_progress(target)


func _header() -> void:
	var plaque := Style.box(self, Rect2(32, 24, 332, 78), JADE, 20, RIM, 5)
	var title := Style.label(plaque, "竹林溪谷战役", Vector2(0, 9), 39)
	title.size.x = plaque.size.x
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_outline_color", Color("#103020"))
	title.add_theme_constant_override("outline_size", 4)
	for x in [24, 308]:
		var diamond := Style.box(plaque, Rect2(x - 5, 34, 10, 10), RIM)
		diamond.pivot_offset = Vector2(5, 5)
		diamond.rotation = PI * .25
	Style.button(self, "返回主菜单", Rect2(1074, 25, 174, 56)).pressed.connect(back_requested.emit)


func _progress(target: int) -> void:
	var total := Data.LEVELS.size()
	var width := 576 if save.complete else 324
	var bar := Style.box(self, Rect2(34, 638, width, 58), JADE, 17, RIM, 4)
	Style.label(bar, "通关  %d / %d" % [save.best, total], Vector2(27, 11), 22)
	Style.box(bar, Rect2(161, 15, 2, 28), Color("#d6bc7866"))
	Style.label(bar, "★  %d / %d" % [save.total_stars(), total * 3], Vector2(184, 10), 23, Style.GOLD)
	if save.complete:
		Style.label(bar, "战役已通关 · 末关最佳 %d 串" % save.final_best, Vector2(318, 15), 18)
	if not save.pending.is_empty():
		var summary := "继续  %s · 第 %d 波" % [Data.LEVELS[target - 1].name, save.pending.wave + 1]
		var resume := Style.button(self, summary, Rect2(885, 628, 359, 66), "green")
		resume.pressed.connect(play_requested.emit.bind(target, save.pending))
	elif not save.complete:
		var go := Style.button(self, "前往  %s" % Data.LEVELS[target - 1].name, Rect2(975, 628, 269, 66), "green")
		go.pressed.connect(_preview.bind(target))


func _preview(id: int) -> void:
	Preview.show_in(self, id, id <= save.best + 1, play_requested.emit.bind(id, {}), save.warehouse_tier, appearance)


func _draw() -> void:
	draw_texture_rect(VALLEY, Rect2(0, 0, 1280, 720), false)
	for i in BENDS.size():
		var from: Vector2 = POSITIONS[i]
		var to: Vector2 = POSITIONS[i + 1]
		var curve := Curve2D.new()
		curve.add_point(from, Vector2.ZERO, BENDS[i][0] - from)
		curve.add_point(to, BENDS[i][1] - to)
		var length := curve.get_baked_length()
		var steps := roundi(length / 19)
		for part in range(1, steps):
			var at := curve.sample_baked(length * part / steps)
			draw_circle(at + Vector2.DOWN, 5.9, Color("#442d18bb"), true, -1, true)
			draw_circle(at, 4.1, Color("#ffe073") if i < save.best else Color("#fff5d6"), true, -1, true)

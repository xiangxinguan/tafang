extends Control

const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Animal := preload("res://scripts/battle/animal.gd")
const Style := preload("res://scripts/ui/orchard_style.gd")

const TRACK := Rect2(57, 24, 277, 21)
const SEGMENTS := 6

var battle: Battle
var boss: Animal
var health := 60
var maximum := 60
var title: Label
var slide: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	title = Style.label(self, "", Vector2(56, -7), 22)
	Style.outline(title)
	title.add_theme_constant_override("outline_size", 3)
	battle.animal_spawned.connect(_approach)
	battle.struck.connect(_hit)
	battle.changed.connect(_sync)
	hide()


func pause(value: bool) -> void:
	if slide and slide.is_valid():
		if value:
			slide.pause()
		else:
			slide.play()


func _approach(animal: Animal) -> void:
	if animal.kind != "bear":
		return
	boss = animal
	maximum = animal.stats.hp
	_hit(animal)
	position.y = -56
	show()
	slide = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	slide.tween_property(self, "position:y", 0.0, .32)


func _hit(animal: Animal) -> void:
	if animal == boss:
		health = animal.health
		title.text = "黑熊首领  %d/%d" % [health, maximum]
		queue_redraw()


func _sync() -> void:
	if boss and not battle.animals.has(boss):
		boss = null
		if slide and slide.is_running():
			slide.kill()
		slide = create_tween()
		slide.tween_interval(.24)
		slide.tween_property(self, "position:y", -56.0, .26).set_trans(Tween.TRANS_CUBIC)
		slide.tween_callback(hide)


func _draw() -> void:
	draw_style_box(Style.surface(Color("#302934"), 8, Color("#e2a55f"), 2), TRACK.grow(5))
	draw_rect(TRACK, Color("#734247"))
	var fill := TRACK.size.x * float(health) / float(maximum)
	for x in range(0, ceili(fill)):
		var color := Color("#e53d37").lerp(Color("#68df55"), x / TRACK.size.x)
		draw_line(TRACK.position + Vector2(x, 1), TRACK.position + Vector2(x, TRACK.size.y - 1), color)
	draw_line(TRACK.position, TRACK.position + Vector2(fill, 0), Color("#fff0c6"), 2, true)
	for i in range(1, SEGMENTS):
		var x := TRACK.position.x + TRACK.size.x * i / SEGMENTS
		draw_line(Vector2(x, 26), Vector2(x, 43), Color("#fffaeb"), 2, true)
	_badge()


func _badge() -> void:
	var center := Vector2(26, 25)
	var crest := PackedVector2Array()
	for i in 6:
		crest.append(center + Vector2.from_angle(TAU * i / 6.0) * 24)
	draw_colored_polygon(crest, Color("#e8ac60"))
	draw_circle(center, 19, Color("#5e3443"), true, -1, true)
	for x in [-7, 7]:
		draw_circle(center + Vector2(x, -7), 5, Color("#3c303d"), true, -1, true)
	draw_circle(center, 11, Color("#3c303d"), true, -1, true)
	draw_circle(center + Vector2(0, 3), 5, Color("#c28f72"), true, -1, true)
	for x in [-4, 4]:
		draw_circle(center + Vector2(x, -2), 1.5, Color("#ffe9a3"), true, -1, true)

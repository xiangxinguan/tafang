extends Node2D

const Data := preload("res://data/campaign.gd")
const Art := preload("res://scripts/ui/orchard_art.gd")
const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Terrain := preload("res://scripts/ui/orchard_terrain.gd")
const FX := preload("res://scripts/ui/battle_fx.gd")

var battle: Battle
var fx := FX.new()
var building := false
var selected := -1
var focus_at := Vector2.ZERO
var range_scale := 0.0


func _ready() -> void:
	var terrain := Terrain.new()
	terrain.level_id = battle.level_id
	terrain.route = PackedVector2Array(battle.level.route)
	terrain.show_behind_parent = true
	add_child(terrain)
	fx.battle = battle
	add_child(fx)


func _process(delta: float) -> void:
	if selected >= 0:
		focus_at = focus_at.lerp(battle.slots[selected], minf(delta * 18, 1.0))
	range_scale = move_toward(range_scale, 1.0 if selected >= 0 else 0.0, delta * 7)
	queue_redraw()


func select_slot(index: int) -> void:
	if selected == -1 and index >= 0:
		focus_at = battle.slots[index]
	selected = index


func pause(value: bool) -> void:
	set_process(not value)
	fx.set_process(not value)


func _draw() -> void:
	if range_scale > 0.0:
		var reach := 3.0 * Data.GRID * range_scale
		draw_circle(focus_at, reach, Color("#f8fff416"), true, -1, true)
		draw_arc(focus_at, reach, 0, TAU, 72, Color("#ffffffd9"), 2, true)
	for index in battle.slots.size():
		_draw_slot(index)
	for animal in battle.animals:
		_draw_animal(animal)


func _draw_slot(index: int) -> void:
	var at: Vector2 = battle.slots[index]
	var active := selected == index or (building and not battle.towers.has(index))
	draw_circle(at + Vector2(0, 5), 28, Color("#4d6048"), true, -1, true)
	draw_circle(at, 27, Color("#fff2ab") if active else Color("#bfab7b"), true, -1, true)
	draw_circle(at, 22, Color("#798b5a"), true, -1, true)
	if battle.towers.has(index):
		var tower: Dictionary = battle.towers[index]
		Art.monkey(self, tower.kind, at, fx.aim.get(index, -0.3), fx.kick(index), tower.upgraded)
	else:
		draw_line(at - Vector2(9, 0), at + Vector2(9, 0), Color("#fff2cc"), 3, true)
		draw_line(at - Vector2(0, 9), at + Vector2(0, 9), Color("#fff2cc"), 3, true)


func _draw_animal(animal: Battle.Animal) -> void:
	var ahead := clampf(animal.distance + (-3 if animal.returning else 3),
		0, battle.curve.get_baked_length())
	var direction := animal.position.direction_to(battle.curve.sample_baked(ahead))
	Art.animal(self, animal.kind, animal.position, direction, fx.flash(animal))
	var pos := animal.position
	if animal.slow_left > 0.0:
		draw_arc(pos, 21, 0, TAU, 30, Color("#a8f379"), 2.0, true)
		for x in [-9, 0, 9]:
			draw_line(pos + Vector2(x - 7, -12), pos + Vector2(x + 7, 12), Color("#8de470a0"), 1.5, true)
			draw_line(pos + Vector2(x + 7, -12), pos + Vector2(x - 7, 12), Color("#8de470a0"), 1.5, true)
	if animal.carrying > 0:
		var badge := pos + Vector2(0, -32 + sin(fx.clock * 8.0) * 3)
		draw_circle(badge, 18, Color("#ffe67545"), true, -1, true)
		Art.icon(self, "banana", badge, 14.0)
	var health := float(animal.health) / float(animal.stats.hp)
	draw_rect(Rect2(pos + Vector2(-15, 19), Vector2(30, 5)), Color("#413426"))
	draw_rect(Rect2(pos + Vector2(-14, 20), Vector2(28 * health, 3)), Color("#ffd76c"))

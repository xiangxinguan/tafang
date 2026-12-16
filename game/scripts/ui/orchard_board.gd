extends Node2D

const Data := preload("res://data/campaign.gd")
const Art := preload("res://scripts/ui/orchard_art.gd")
const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Terrain := preload("res://scripts/ui/orchard_terrain.gd")
const FX := preload("res://scripts/ui/battle_fx.gd")
const Cast := preload("res://scripts/ui/orchard_cast.gd")
const Ground := preload("res://data/build_ground.gd")
const Audio := preload("res://scripts/audio/battle_audio.gd")
const Tactics := preload("res://data/tower_tactics.gd")

var battle: Battle
var warehouse_tier := 0
var appearance: Dictionary = {}
var terrain := Terrain.new()
var fx := FX.new()
var audio := Audio.new()
var cast_layer := Cast.new()
var tiles := Node2D.new()
var indicators := Node2D.new()
var building := false:
	set(value):
		if building != value:
			building = value
			tiles.queue_redraw()
var affordable := true
var build_kind := ""
var hovering := false
var pointer := Vector2.ZERO
var selected := -1
var _tower_count := 0


func _ready() -> void:
	terrain.level_id = battle.level_id
	terrain.route = PackedVector2Array(battle.level.route)
	terrain.warehouse_tier = warehouse_tier
	terrain.warehouse_appearance = appearance
	terrain.show_behind_parent = true
	add_child(terrain)
	battle.module_triggered.connect(terrain.warehouse.trigger)
	battle.changed.connect(_refresh_module)
	_refresh_module()
	tiles.show_behind_parent = true
	add_child(tiles)
	tiles.draw.connect(_draw_tiles)
	_tower_count = battle.towers.size()
	battle.changed.connect(_refresh_grid)
	fx.battle = battle
	cast_layer.battle = battle
	cast_layer.appearance = appearance
	cast_layer.fx = fx
	add_child(cast_layer)
	add_child(indicators)
	indicators.draw.connect(_draw_indicators)
	add_child(fx)
	audio.battle = battle
	audio.fx = fx
	add_child(audio)


func _process(delta: float) -> void:
	position = fx.shake()
	cast_layer.sync(delta)
	queue_redraw()
	indicators.queue_redraw()


func select_slot(index: int) -> void:
	selected = index


func pause(value: bool) -> void:
	set_process(not value)
	fx.set_process(not value)
	audio.pause(value)
	terrain.warehouse.pause(value)
	terrain.air.set_process(not value)


func _refresh_module() -> void:
	terrain.warehouse.module = battle.modules.selected


func _refresh_grid() -> void:
	if _tower_count != battle.towers.size():
		_tower_count = battle.towers.size()
		tiles.queue_redraw()


func _draw_tiles() -> void:
	if not building:
		return
	for at: Vector2 in battle.ground.cells:
		var rect := Ground.square(at).grow(-1.5)
		var free := battle.ground.cells[at] == -1
		if free:
			tiles.draw_rect(rect, Color("#e3f5bd37"))
			tiles.draw_rect(rect, Color("#263b26be"), false, 2.8, true)
			tiles.draw_rect(rect, Color("#edf8cbec"), false, 1.2, true)


func _draw() -> void:
	for tower: Dictionary in battle.towers.values():
		_plinth(tower.position + Cast.FEET, tower.upgraded)
	for staff in battle.staves:
		if staff.age >= 0:
			var fade := 1.0 - smoothstep(staff.SPIN - .2, staff.SPIN, staff.age)
			var pulse := 1.0 - fmod(staff.age, staff.PERIOD) / staff.PERIOD
			draw_circle(staff.center, staff.radius, Color("#ffc54d", (.04 + pulse*.06)*fade), true, -1, true)
			draw_arc(staff.center, staff.radius, 0, TAU, 56, Color("#ffde88", .47*fade), 1.4, true)
	for animal in battle.animals:
		var pos := cast_layer.visual_position(animal)
		var radius := 32.0 if animal.kind == "bear" else 21.0
		_shadow(pos, radius)
		if animal.command_left > 0 and not battle.over:
			_frost(pos, radius + 4.0)
		draw_set_transform(pos, 0, Vector2(1, .45))
		if animal.slow_left > 0:
			draw_arc(Vector2.ZERO, radius, 0, TAU, 30, Color("#aff18d"), 2, true)
		if animal.command_left > 0 and not battle.over:
			draw_arc(Vector2.ZERO, radius + 4, 0, TAU * animal.command_left / Tactics.COMMAND_SECONDS,
				30, Color("#96eaff"), 3, true)
		draw_set_transform(Vector2.ZERO)
	if building and hovering:
		var at := Ground.center(pointer)
		var valid := affordable and battle.space_free(pointer)
		var tint := Color("#eaffbb") if valid else Color("#ff746c")
		var rect := Ground.square(at).grow(-2)
		if valid:
			_range(at, Data.tower_range(build_kind))
		draw_rect(rect, Color(tint, 0.30))
		draw_rect(rect, tint, false, 3, true)
		if valid:
			draw_arc(at, 12, 0, TAU, 24, Color("#eaf9ba"), 1.5, true)
			draw_circle(at, 2.3, Color("#fff9d1"), true, -1.0, true)
			var portrait := Art.texture("towers", build_kind)
			if portrait:
				draw_texture_rect(portrait, Rect2(at + Cast.FEET - Vector2(31, 58), Vector2(62, 62)), false,
					Color(1, 1, 1, 0.68))
		else:
			draw_line(at - Vector2(7,7), at + Vector2(7,7), tint, 3, true)
			draw_line(at - Vector2(7,-7), at + Vector2(7,-7), tint, 3, true)
	elif battle.towers.has(selected):
		var tower: Dictionary = battle.towers[selected]
		var at: Vector2 = tower.position
		_range(at, Data.tower_range(tower.kind, tower.get("specialization", &"")))
		draw_rect(Ground.square(at).grow(-2), Color("#fff2ac"), false, 2.5, true)


func _plinth(feet: Vector2, upgraded: bool) -> void:
	# A shallow jade base keeps the feet legible on foliage and moonlit rock.
	draw_set_transform(feet + Vector2.DOWN * 1.4, 0, Vector2(1, .48))
	draw_circle(Vector2(1, 4), 24, Color("#14272951"), true, -1, true)
	draw_circle(Vector2(0, 2), 22, Color("#203f3b"), true, -1, true)
	draw_circle(Vector2.ZERO, 22, Color("#ffce65") if upgraded else Color("#d7d49e"), true, -1, true)
	draw_circle(Vector2.ZERO, 20.6, Color("#366760") if upgraded else Color("#577665"), true, -1, true)
	draw_arc(Vector2.ZERO, 18.5, .12, PI-.12, 22, Color("#a3d7bc94"), 1, true)
	draw_circle(Vector2(0,-1), 14, Color("#172d29a2"), true, -1, true)
	if upgraded:
		for side: float in [-1.0,1.0]:
			draw_arc(Vector2.ZERO, 21.8, side*PI*.5-.68, side*PI*.5+.68,16,Color("#fff1ac"),2.2,true)
	draw_set_transform(Vector2.ZERO)


func _shadow(at: Vector2, radius: float) -> void:
	draw_set_transform(at + Vector2(1, 1), 0, Vector2(1, 0.47))
	draw_circle(Vector2.ZERO, radius, Color("#25302336"), true, -1, true)
	draw_circle(Vector2.ZERO, radius * 0.66, Color("#32362630"), true, -1, true)
	draw_set_transform(Vector2.ZERO)


func _range(at: Vector2, reach: float) -> void:
	draw_circle(at, reach, Color("#f8fff419"), true, -1, true)
	draw_arc(at, reach, 0, TAU, 96, Color("#f6ffcebe"), 1.7, true)


func _draw_indicators() -> void:
	for animal in battle.animals:
		var pos := cast_layer.visual_position(animal)
		if animal.carrying > 0:
			var top := float(Cast.Beast.GAIT[animal.kind][0]) * Cast.PIXELS * cos(Cast.TILT) + 10.0
			var label := pos - Vector2(6 if animal.carrying > 1 else 0, top)
			Art.icon(indicators, "banana", label, 14.0)
			if animal.carrying > 1:
				var font := ThemeDB.fallback_font
				var count := str(animal.carrying)
				var at := label + Vector2(8, 5)
				indicators.draw_string_outline(font, at, count, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color("#452615"))
				indicators.draw_string(font, at, count, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#fff2a0"))
		var health := float(animal.health) / float(animal.stats.hp)
		indicators.draw_rect(Rect2(pos + Vector2(-13, 12), Vector2(26, 4)), Color("#473928"))
		indicators.draw_rect(Rect2(pos + Vector2(-12, 13), Vector2(24 * health, 2)), Color("#ffe69a"))
	for tower: Dictionary in battle.towers.values():
		if tower.upgraded:
			var p: Vector2 = tower.position + Vector2(-23, 12)
			indicators.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*5, p+Vector2.RIGHT*4,
				p+Vector2.DOWN*5, p+Vector2.LEFT*4]), Color("#ffdb76"))


func _frost(pos: Vector2, radius: float) -> void:
	var span := Vector2(2.72, 1.23) * radius
	draw_texture_rect(preload("res://assets/snow/frost.svg"), Rect2(pos - span * .5, span), false)

extends Node2D

const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Animal := preload("res://scripts/battle/animal.gd")
const FX := preload("res://scripts/ui/battle_fx.gd")
const Mix := preload("res://scripts/audio/audio_manager.gd")
const Tracks := preload("res://scripts/audio/battle_tracks.gd")
const Voices := preload("res://scripts/audio/combat_voices.gd")
const WAVE_CUES := {
	Battle.WaveEvent.STARTED: &"wave_start",
	Battle.WaveEvent.ENDED: &"wave_end",
	Battle.WaveEvent.TICK: &"countdown",
}
const COMBAT := {
	&"dart_launch": preload("res://assets/audio/dart_launch.wav"),
	&"dart_impact": preload("res://assets/audio/dart_impact.wav"),
	&"coconut_launch": preload("res://assets/audio/coconut_launch.wav"),
	&"coconut_impact": preload("res://assets/audio/coconut_impact.wav"),
	&"net_launch": preload("res://assets/audio/net_launch.wav"),
	&"net_impact": preload("res://assets/audio/net_impact.wav"),
	&"crossbow_launch": preload("res://assets/audio/crossbow_launch.wav"),
	&"crossbow_impact": preload("res://assets/audio/crossbow_impact.wav"),
	&"drum_launch": preload("res://assets/audio/drum_launch.wav"),
	&"drum_impact": preload("res://assets/audio/drum_impact.wav"),
	&"king_swing": preload("res://assets/audio/king_swing.wav"),
	&"mouse_spawn": preload("res://assets/audio/mouse_spawn.wav"),
	&"mouse_hit": preload("res://assets/audio/mouse_hit.wav"),
	&"mouse_defeat": preload("res://assets/audio/mouse_defeat.wav"),
	&"weasel_spawn": preload("res://assets/audio/weasel_spawn.wav"),
	&"beetle_spawn": preload("res://assets/audio/beetle_spawn.wav"),
	&"beetle_hit": preload("res://assets/audio/beetle_hit.wav"),
	&"raccoon_spawn": preload("res://assets/audio/raccoon_spawn.wav"),
	&"fox_spawn": preload("res://assets/audio/fox_spawn.wav"),
	&"bear_entry": preload("res://assets/audio/bear_entry.wav"),
	&"bear_step": preload("res://assets/audio/bear_step.wav"),
	&"banana_taken": preload("res://assets/audio/banana_taken.wav"),
	&"banana_escaped": preload("res://assets/audio/banana_escaped.wav"),
	&"banana_returning": preload("res://assets/audio/banana_returning.wav"),
	&"banana_delivered": preload("res://assets/audio/banana_delivered.wav"),
	&"reward": preload("res://assets/audio/reward.wav"),
	&"module_lockbox": preload("res://assets/audio/module_lockbox.wav"),
	&"module_bell": preload("res://assets/audio/module_bell.wav"),
	&"module_cart": preload("res://assets/audio/module_cart.wav"),
	&"bear_charge": preload("res://assets/audio/bear_charge.wav"),
}

var battle: Battle
var fx: FX
var tracks := Tracks.new()
var voices := Voices.new()
var _bears: Dictionary[Animal, float]


func _ready() -> void:
	process_mode = PROCESS_MODE_PAUSABLE
	set_process(false)
	var mix := get_node("/root/AudioManager") as Mix
	battle.tower_sold.connect(func(_id: int) -> void: mix.ui(&"sell"))
	battle.wave_phase.connect(func(event: Battle.WaveEvent) -> void: mix.ui(WAVE_CUES[event]))
	var listener := AudioListener2D.new()
	listener.position = Vector2(484, 268)
	add_child(listener)
	listener.make_current()
	tracks.level_id = battle.level_id
	add_child(tracks)
	add_child(voices)
	battle.fired.connect(_fire)
	battle.bear_warned.connect(_play.bind(&"bear_charge"))
	battle.module_triggered.connect(func(key: StringName, at: Vector2) -> void:
		_play(at, StringName("module_" + String(key))))
	fx.projectiles.landed.connect(_landed)
	battle.animal_spawned.connect(_spawn)
	battle.settled.connect(func(won: bool) -> void:
		if not won:
			_bears.clear()
			tracks.boss_left()
			set_process(false))
	fx.animal_reacted.connect(_react)
	battle.cargo_taken.connect(func(at: Vector2, _amount: int) -> void: _play(at, &"banana_taken"))
	battle.cargo_escaped.connect(func(at: Vector2, _amount: int) -> void: _play(at, &"banana_escaped"))
	fx.return_started.connect(_play.bind(&"banana_returning"))
	fx.delivered.connect(_play.bind(&"banana_delivered"))
	fx.reward_shown.connect(func(at: Vector2) -> void: voices.play_cue(&"reward", COMBAT.reward, at, true))


func _fire(kind: String, at: Vector2, _attack: Dictionary, slot: int) -> void:
	var cue := &"king_swing" if kind == "king" else StringName(kind + "_launch")
	voices.play_cue(cue, COMBAT[cue], at, false, Voices.MIN_SPACING_MS, slot)


func _landed(kind: String, at: Vector2, slot: int) -> void:
	if kind == "king":
		return
	var cue := StringName(kind + "_impact")
	# Two hops may enter the same rendered frame. Each arrival needs its own cue.
	var spacing := 0 if kind == "drum" else Voices.MIN_SPACING_MS
	voices.play_cue(cue, COMBAT[cue], at, false, spacing, slot if kind == "coconut" else -1)


func _spawn(animal: Animal) -> void:
	if animal.kind == "bear":
		_play(animal.position, &"bear_entry")
		if _bears.is_empty():
			tracks.boss_entered()
		_bears[animal] = animal.distance
		set_process(true)
	else:
		var cue := StringName(animal.kind + "_spawn")
		voices.play_cue(cue, COMBAT[cue], animal.position, true, 280)


func _react(kind: String, at: Vector2, defeated: bool) -> void:
	if kind == "mouse":
		var cue := &"mouse_defeat" if defeated else &"mouse_hit"
		voices.play_cue(cue, COMBAT[cue], at, true, 90)
	elif kind == "beetle":
		voices.play_cue(&"beetle_hit", COMBAT.beetle_hit, at, true, 90)


func _process(_delta: float) -> void:
	for bear: Animal in _bears.keys():
		if not battle.animals.has(bear):
			if not fx.fading.has(bear):
				_bears.erase(bear)
		elif absf(bear.distance - _bears[bear]) >= 43:
			_bears[bear] = bear.distance
			voices.play_cue(&"bear_step", COMBAT.bear_step, bear.position, true, 170)
	if _bears.is_empty():
		tracks.boss_left()
		set_process(false)


func pause(value: bool) -> void:
	tracks.pause(value)
	voices.pause(value)
	set_process(not value and not _bears.is_empty())


func _play(at: Vector2, cue: StringName) -> void:
	voices.play_cue(cue, COMBAT[cue], at)

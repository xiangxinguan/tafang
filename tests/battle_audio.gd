extends SceneTree

const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Board := preload("res://scripts/ui/orchard_board.gd")
const Animal := preload("res://scripts/battle/animal.gd")
const Sounds := preload("res://scripts/audio/battle_audio.gd")
const Pool := preload("res://scripts/audio/combat_voices.gd")
const Main := preload("res://scenes/main.tscn")
const Daily := preload("res://scripts/services/daily_config.gd")

var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL ", description)


func run() -> void:
	menu_and_battle_music()
	var scores := {}
	for id in range(1, 7):
		var battle := Battle.new()
		battle.setup(id, {})
		var board := Board.new()
		board.battle = battle
		root.add_child(board)
		check(board.audio.tracks.ambience.stream.loop, "ambience loops in level %d" % id)
		check(board.audio.tracks.ambience.stream == board.audio.tracks.AMBIENCE[id - 1],
			"level %d has its own ambience" % id)
		var tracks := board.audio.tracks
		var score := tracks.music.stream as AudioStreamOggVorbis
		check(score != null and score.loop and score.get_length() > 30.0 and tracks.music.playing,
			"level %d plays a complete music loop" % id)
		check(score != null and not scores.has(score.resource_path) and tracks.music.bus == &"Music",
			"level %d has a distinct score routed through Music" % id)
		if score:
			scores[score.resource_path] = true
		battle.speed = 2
		tracks.pause(true)
		check(tracks.music.stream_paused, "level %d pauses score" % id)
		tracks.pause(false)
		check(not tracks.music.stream_paused and is_equal_approx(tracks.music.pitch_scale, 1.0),
			"level %d resumes at original tempo on 2x" % id)
		if id == 6:
			await boss_music(tracks)
			group_attacks(board)
			await density(board.audio.voices)
		tracks.music.stop()
		board.audio.tracks.ambience.stop()
		await create_timer(.08).timeout
		board.free()
		battle.free()
		await process_frame
	print("Battle audio: %d checks, %d failures" % [checks, failures])
	quit(int(failures > 0))


func menu_and_battle_music() -> void:
	var app = Main.instantiate()
	root.add_child(app)
	var menu: AudioStreamPlayer = app.mix._music
	var playback := menu.get_stream_playback()
	check(menu.playing and (menu.stream as AudioStreamOggVorbis).loop, "upbeat theme starts at home")
	app._level_select()
	check(menu.playing and menu.get_stream_playback() == playback, "select page preserves the menu theme")
	app._daily()
	check(menu.playing and menu.get_stream_playback() == playback, "daily lobby preserves the menu theme")
	app._start_daily({"date": Daily.today(), "level_id": 3, "initial_coins": 180,
		"config_version": 1, "waves": [{"mouse": 2}]})
	var map_music: AudioStreamPlayer = app.current.board.audio.tracks.music
	check(not menu.playing and map_music.stream.resource_path.ends_with("stone_music.ogg"),
		"daily battle switches to its actual map music")
	app._home()
	check(menu.playing and not map_music.playing, "leaving battle stops the map and restores the menu theme")
	app.free()
	menu.stop()


func boss_music(tracks: Node) -> void:
	tracks.boss_entered()
	await create_timer(1.20).timeout
	check(tracks.tension.playing and is_equal_approx(tracks.music.volume_linear, tracks.BOSS_SCORE_GAIN),
		"bear drums lower the map score")
	tracks.boss_left()
	await create_timer(.58).timeout
	check(not tracks.tension.playing and is_equal_approx(tracks.music.volume_linear, tracks.SCORE_GAIN),
		"map score returns when the bear leaves")


func group_attacks(board: Board) -> void:
	var battle := board.battle
	var pool := board.audio.voices
	var projectiles := board.fx.projectiles
	var animals: Array[Animal] = []
	for offset in [24, 70, 120]:
		animals.append(Animal.new("raccoon", Vector2(200 + offset, 130)))
	var attack := {"target": animals[0], "targets": animals, "radius": 192.0}
	var now := board.fx.clock
	var order := pool._order
	battle.fired.emit("coconut", Vector2(200, 200), attack, 0)
	check(pool._order == order, "windup precedes launch")
	projectiles.advance(now + .23)
	check(pool._order == order + 1, "one coconut launch")
	projectiles.advance(now + .50)
	check(pool._order == order + 2, "one explosion for three targets")
	projectiles.advance(now + .70)
	check(pool._order == order + 2, "explosion cannot repeat on subsequent frames")

	order = pool._order
	battle.fired.emit("drum", Vector2(200, 200), attack, 1)
	projectiles.advance(now + .20)
	check(pool._order == order + 1, "one drum strike before the hops")
	projectiles.advance(now + .70)
	check(pool._order == order + 4, "all three arrivals keep their cue in one rendered frame")

	order = pool._order
	battle.fired.emit("king", Vector2(200, 200), attack, 2)
	projectiles.advance(now + .80)
	check(pool._order == order + 1, "one complete king swing for three targets")


func density(pool: Pool) -> void:
	for voice in pool._voices:
		voice.stop()
	var launch: AudioStream = Sounds.COMBAT.dart_launch
	for id in Pool.REGULAR:
		pool.play_cue(&"dart_launch", launch, Vector2.ZERO, false, Pool.MIN_SPACING_MS, id + 100)
	check(pool._voices.size() == 28, "fixed combat voice capacity")
	var order := pool._order
	pool.play_cue(&"mouse_hit", Sounds.COMBAT.mouse_hit, Vector2.ZERO, true)
	check(pool._order == order, "incidental hit gives way to attacks in a full pool")
	for i in Pool.CRITICAL.size():
		var cue: StringName = Pool.CRITICAL[i]
		pool.play_cue(cue, Sounds.COMBAT[cue], Vector2(50, 100))
		var voice := pool._voices[Pool.REGULAR + i * Pool.RESERVED_PER_CUE]
		check(voice.playing and voice.stream == Sounds.COMBAT[cue] and voice.volume_db == 0.0,
			"reserved voice for " + cue)
	check(pool._voices[0].volume_db <= -7, "critical cue lowers active attack tails")
	order = pool._order
	for i in 2:
		pool.play_cue(&"dart_impact", Sounds.COMBAT.dart_impact, Vector2.ZERO)
	check(pool._order == order + 1, "same impact under 35 ms plays once")
	pool.pause(true)
	check(not pool._voices[Pool.REGULAR].can_process(), "a queued cue waits for resume")
	pool.pause(false)
	await create_timer(.05).timeout
	pool.pause(true)
	check(pool._voices[Pool.REGULAR].stream_paused, "pause reaches playing reserved combat voices")
	pool.pause(false)
	check(not pool._voices[Pool.REGULAR].stream_paused, "resume reaches reserved combat voices")
	pool.play_cue(&"dart_impact", Sounds.COMBAT.dart_impact, Vector2.ZERO)
	check(pool._order == order + 2, "impact can play after cooldown")

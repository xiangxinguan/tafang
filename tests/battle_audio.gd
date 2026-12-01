extends SceneTree

const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Board := preload("res://scripts/ui/orchard_board.gd")
const Animal := preload("res://scripts/battle/animal.gd")
const Sounds := preload("res://scripts/audio/battle_audio.gd")
const Pool := preload("res://scripts/audio/combat_voices.gd")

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
	for id in range(1, 7):
		var battle := Battle.new()
		battle.setup(id, {})
		var board := Board.new()
		board.battle = battle
		root.add_child(board)
		check(board.audio.tracks.ambience.stream.loop, "ambience loops in level %d" % id)
		check(board.audio.tracks.ambience.stream == board.audio.tracks.AMBIENCE[id - 1],
			"level %d has its own ambience" % id)
		if id == 6:
			group_attacks(board)
			await density(board.audio.voices)
		board.audio.tracks.ambience.stop()
		await create_timer(.08).timeout
		board.free()
		battle.free()
		await process_frame
	print("Battle audio: %d checks, %d failures" % [checks, failures])
	quit(int(failures > 0))


func group_attacks(board: Board) -> void:
	var battle := board.battle
	var pool := board.audio.voices
	var projectiles := board.fx.projectiles
	var animals: Array[Animal] = []
	for offset in [24, 70, 120]:
		animals.append(Animal.new("raccoon", Vector2(200 + offset, 130)))
	var attack := {"target": animals[0], "targets": animals, "radius": 192.0}
	var order := pool._order
	battle.fired.emit("coconut", Vector2(200, 200), attack, 0)
	check(pool._order == order + 1, "one coconut launch")
	projectiles.advance(.41)
	check(pool._order == order + 2, "one explosion for three targets")
	projectiles.advance(.7)
	check(pool._order == order + 2, "explosion cannot repeat on subsequent frames")

	order = pool._order
	battle.fired.emit("drum", Vector2(200, 200), attack, 1)
	check(pool._order == order + 1, "one drum strike before the hops")
	projectiles.advance(.7)
	check(pool._order == order + 4, "all three arrivals keep their cue in one rendered frame")

	order = pool._order
	battle.fired.emit("king", Vector2(200, 200), attack, 2)
	projectiles.advance(.8)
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

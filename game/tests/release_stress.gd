extends SceneTree

const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Board := preload("res://scripts/ui/orchard_board.gd")
const Pool := preload("res://scripts/audio/combat_voices.gd")
const CROWD := 40
const DURATION := 30_000

class Trial extends Battle:
	var timings: Array[float] = []
	var serial := 0
	var recording := false
	var snowfall := false

	func replenish() -> void:
		while animals.size() < CROWD:
			var kind: String = Data.ANIMALS[serial % 5]
			serial += 1
			var distance := 68.0 + fmod(serial * 37.0, _length - 324.0)
			var animal := Animal.new(kind, curve.sample_baked(distance))
			animal.distance = distance
			animal.previous_distance = distance
			animals.append(animal)
			animal_spawned.emit(animal)

	func _physics_process(delta: float) -> void:
		var started := Time.get_ticks_usec()
		super._physics_process(delta)
		if recording:
			timings.append((Time.get_ticks_usec() - started) / 1000.0)
		# Rotate finished actors out before the next render to sustain the crowd.
		for animal in animals.duplicate():
			if animal.distance > _length - 185.0:
				animals.erase(animal)
		replenish()
		if snowfall and command_left == 0:
			command_charges = 1
			use_command()


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	root.size = Vector2i(1440, 810)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var battle := Trial.new()
	battle.setup(6, {"coins": 4000})
	root.add_child(battle)
	var board := Board.new()
	board.battle = battle
	root.add_child(board)
	var options := OS.get_cmdline_user_args()
	battle.snowfall = "--snow" in options
	var snow: Control
	if battle.snowfall:
		snow = load("res://scripts/ui/snow_overlay.gd").new()
		snow.battle = battle
		if "--light" in options:
			snow.toggle_quality()
		root.add_child(snow)
	build_towers(battle)
	battle.replenish()
	battle.active = true
	battle.speed = 2
	battle.set_physics_process(true)
	await create_timer(1.0).timeout
	var voices := board.audio.voices
	var capacity := Pool.REGULAR + Pool.RESERVED_PER_CUE * Pool.CRITICAL.size()
	var start := Time.get_ticks_msec()
	var mark := Time.get_ticks_usec()
	var game_frames: Array[float] = []
	var peak_voices := 0
	var minimum_visible := 1000
	var starting_cues := voices._order
	battle.recording = true
	while Time.get_ticks_msec() - start < DURATION:
		await process_frame
		var now := Time.get_ticks_usec()
		game_frames.append((now - mark) / 1000.0)
		mark = now
		minimum_visible = mini(minimum_visible, mini(battle.animals.size(), board.cast_layer.wildlife.size()))
		var playing := 0
		for voice in voices._voices:
			playing += int(voice.playing)
		peak_voices = maxi(peak_voices, playing)
	var seconds := (Time.get_ticks_msec() - start) / 1000.0
	var cues_started := voices._order - starting_cues
	battle.recording = false
	battle.set_physics_process(false)
	print("Peak Godot static KiB=", OS.get_static_memory_peak_usage() / 1024,
		", mean frame ms=", seconds * 1000 / game_frames.size())
	var physics_p95 := percentile(battle.timings, .95)
	var physics_median := percentile(battle.timings, .5)
	var frame_p95 := percentile(game_frames, .95)
	var fps := game_frames.size() / seconds
	print("Crowd %.2fs, visible minimum=%d, towers=%d, frames=%d, mean FPS=%.1f, frame p95=%.3fms" %
		[seconds, minimum_visible, battle.towers.size(), game_frames.size(), fps, frame_p95])
	print("Battle physics ticks=%d, median=%.3fms, p95=%.3fms, voices peak=%d/%d, starts=%d" %
		[battle.timings.size(), physics_median, physics_p95, peak_voices, capacity, cues_started])
	var ok := (minimum_visible >= CROWD and fps >= 30 and physics_p95 < 16.67
		and voices._voices.size() == capacity and peak_voices <= capacity and cues_started > 0)
	if snow:
		snow.free()
	board.free()
	battle.free()
	await create_timer(.15).timeout
	print("Crowd stress: ", "PASS" if ok else "FAIL")
	quit(int(not ok))


func build_towers(battle: Battle) -> void:
	var kinds := ["dart", "coconut", "net", "crossbow", "drum", "king"]
	var spots := battle.ground.cells.keys()
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return score(battle.curve, a) > score(battle.curve, b))
	for i in 12:
		var kind: String = kinds[i % kinds.size()] if i != 11 else "dart"
		battle.upgrade(battle.build_tower(spots[i], kind))


func score(curve: Curve2D, at: Vector2) -> float:
	return -at.distance_squared_to(curve.get_closest_point(at))


func percentile(data: Array[float], p: float) -> float:
	data.sort()
	return data[mini(data.size() - 1, floori(data.size() * p))]

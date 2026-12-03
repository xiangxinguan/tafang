extends SceneTree

const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Save := preload("res://scripts/save/campaign_save.gd")
const PATH := "user://release_checkpoint_fixture.cfg"


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var writing := "write" in OS.get_cmdline_user_args()
	if writing:
		DirAccess.remove_absolute(PATH)
	var save := Save.new(PATH)
	var battle := Battle.new()
	var ok := prepare(save, battle) if writing else resume(save, battle)
	battle.free()
	print("Release save %s: %s" % ["write" if writing else "restart", "PASS" if ok else "FAIL"])
	if not writing:
		DirAccess.remove_absolute(PATH)
	quit(int(not ok))


func prepare(save: Save, battle: Battle) -> bool:
	save.finish(1, true, 20)
	battle.setup(2, {}, {}, save.best)
	battle.checkpoint.connect(save.snapshot)
	var start := battle.coins
	if not battle.equip_module(&"bell"):
		return false
	battle.start_wave()
	return battle.active and save.pending.module_locked and save.pending.coins == start - 40


func resume(save: Save, battle: Battle) -> bool:
	battle.setup(2, save.pending, {}, save.best)
	if battle.coins != 140 or battle.modules.selected != &"bell" or not battle.modules.locked:
		return false
	if battle.equip_module(&"lockbox"):
		return false
	battle.start_wave()
	var mouse := battle.animals[0]
	for _tick in 2200:
		battle._physics_process(1.0 / 60.0)
		if mouse.returning:
			break
	var works := mouse.returning and is_equal_approx(mouse.slow, .25) and battle.coins == 140
	save.finish(1, true, 15)
	return works and Save.new(PATH).stars(1) == 3

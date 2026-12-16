extends SceneTree

const Data := preload("res://data/campaign.gd")
const Battle := preload("res://scripts/battle/orchard_battle.gd")
const Board := preload("res://scripts/ui/orchard_board.gd")

var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr(message)


func _run() -> void:
	for kind: String in Data.TOWERS:
		_check_attack(kind)
		_check_attack(kind, true)
	await create_timer(.10).timeout
	print("Projectile motion: %d checks, %d failures" % [checks, failures])
	quit(int(failures > 0))


func _check_attack(kind: String, upgraded := false) -> void:
	var battle := Battle.new()
	battle.setup(6, {})
	root.add_child(battle)
	var board := Board.new()
	board.battle = battle
	root.add_child(board)
	board.pause(true)
	var anchor: Vector2 = battle.ground.cells.keys()[battle.ground.cells.size() >> 1]
	battle.coins = 500
	var id := battle.build_tower(anchor, kind)
	if id < 0:
		_check(false, kind + ": tower could not be built")
		board.free()
		battle.free()
		return
	if upgraded:
		_check(battle.upgrade(id), kind + ": tower could be upgraded before attack")
	var target := Battle.Animal.new("mouse", anchor + Vector2(100, 15))
	target.health = 1
	target.distance = 100.0
	battle.animals.append(target)
	if kind in ["drum", "king"]:
		battle.animals.append(Battle.Animal.new("mouse", anchor + Vector2(105, 40)))
		battle.animals.append(Battle.Animal.new("mouse", anchor + Vector2(125, 50)))
	battle._fire(id, battle.towers[id])
	var fx := board.fx
	var pending := fx.projectiles.flights
	if kind == "king":
		_check(target.health == 1 and battle.staves.size() == 1, "king damage waits for landing")
	else:
		_check(target.health == 0 and not battle.animals.has(target), kind + ": immediate battle resolution")
	_check(pending.size() == (3 if kind == "drum" else 1), kind + ": expected sequence")
	if pending.is_empty():
		board.free()
		battle.free()
		return
	var shot := pending[0]
	_check(shot.kind == kind and shot.target == target, kind + ": correct projectile and target")
	_check(shot.duration > 0 and (fx.hits.is_empty() if kind == "king" else fx.hits[0].time > fx.clock), kind + ": sparks wait for arrival")
	battle.speed = 2
	fx._process(shot.windup * .30)
	board.cast_layer.sync(1.0 / 60.0)
	var figure = board.cast_layer.monkeys[id]
	var rig: Skeleton3D = figure.motion.rig
	var arm := rig.find_bone("ElbowR")
	var palm := rig.find_bone("HandR")
	var posed := rig.get_bone_global_pose(palm).origin
	if kind == "crossbow":
		_check(figure.motion.bow.rotation.x > 1.0, "bow moved into the hands")
	_check(posed.distance_to(rig.get_bone_global_rest(palm).origin) > .28, kind + ": hand raised")
	_check(rig.get_bone_pose_rotation(arm) != Quaternion.IDENTITY, kind + ": elbow bent")
	_check(not shot.released and shot.model.position.distance_to(shot.grip) < .41,
		kind + ": held before release")
	fx._process((shot.starts - fx.clock) / 2.0)
	board.cast_layer.sync(.025)
	var release_point := shot.grip
	_check(shot.released and shot.enhanced == upgraded, kind + ": release on the attack clock")
	fx._process(shot.duration / 4.0)
	board.cast_layer.sync(1.0 / 60.0)
	_check(shot.model != null and shot.model.visible, kind + ": 3D projectile visible midflight")
	_check(board.cast_layer.wildlife.has(target), kind + ": target stays visible until impact")
	_check(shot.grip.is_equal_approx(release_point) and shot.model.position.distance_to(shot.grip) > .25,
		kind + ": free flight from the hand")
	if kind == "king":
		var skin := shot.model.get_child(0) as MeshInstance3D
		_check(skin.mesh == figure.weapon.mesh and skin.material_override == figure.weapon.material_override,
			"king uses the active character's textured prop")
	else:
		var form := "_upgraded" if upgraded else ""
		_check(shot.model.scene_file_path.ends_with("/projectiles/" + kind + form + ".glb"),
			kind + ": projectile matches the tower form")
	_check(Board.FX.Projectiles.Trails.TINT[kind] != Board.FX.Projectiles.Trails.AURA[kind], kind + ": different upgrade trail")
	_check(shot.trail.size() > 1, kind + ": trail follows the 3D object")
	if kind == "drum":
		_check(is_equal_approx(pending[1].starts, shot.arrives())
			and pending[1].previous == target, "thunder bead jumps from the last hit")
	elif kind == "king":
		var staff: Node3D = board.cast_layer.monkeys[id].weapon
		_check(staff != null and not staff.visible, "back staff hidden during throw")
	elif kind == "net":
		_check(shot.model.scale.x > 0.35, "mesh opened in flight")
	_check(is_equal_approx(fx.clock, shot.starts + shot.duration / 2.0), kind + ": double speed updates the timeline")
	_check(not fx.is_processing() and not board.is_processing(), kind + ": pause freezes rendering updates")
	fx._process(1.0)
	board.cast_layer.sync(1.0 / 60.0)
	_check(fx.attacks.is_empty() and rig.get_bone_global_pose(palm).origin.is_equal_approx(
		rig.get_bone_global_rest(palm).origin), kind + ": hands return to rest")
	if kind == "king":
		_check(pending.size() == 1 and shot.model.visible and shot.landing == battle.staves[0].center,
			"staff remains on the road after the monkey recovers")
		var center: Vector3 = shot.model.position
		var basis: Basis = shot.model.basis
		target.position += Vector2(120, 0)
		fx._process(.05)
		board.cast_layer.sync(.05)
		_check(shot.model.position == center and shot.model.basis != basis, "staff spins in place")
		battle.animals.clear()
		fx._process(.4)
		board.cast_layer.sync(.04)
	_check(fx.projectiles.flights.is_empty() and not board.cast_layer.wildlife.has(target),
		kind + ": expired projectile and defeated model are cleared")
	if kind == "crossbow":
		_check(figure.motion.bow.transform.is_equal_approx(Transform3D.IDENTITY), "bow stowed")
	if kind == "king":
		var staff: Node3D = board.cast_layer.monkeys[id].weapon
		_check(staff != null and staff.visible, "staff ready for another throw")
	board.free()
	battle.free()

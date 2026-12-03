extends RefCounted

const Rules := preload("res://data/rule_challenges.gd")
enum Phase { READY, WINDUP, RUSH, SPENT }

var phase := Phase.READY
var left := 0.0


func begin(health: int) -> bool:
	if phase != Phase.READY or health <= 0 or health > Rules.BEAR_HALF:
		return false
	phase = Phase.WINDUP
	left = Rules.WINDUP
	return true


func movement_time(delta: float, slow: float, slowed_for: float) -> float:
	var distance := 0.0
	while delta > 0.000001:
		var timed := phase == Phase.WINDUP or phase == Phase.RUSH
		var span := minf(delta, left) if timed else delta
		var pace := 1.0
		if phase == Phase.WINDUP:
			pace = 0.0
		elif phase == Phase.RUSH:
			pace = Rules.RUSH_SPEED
		distance += pace * (span - slow * minf(span, slowed_for))
		delta -= span
		slowed_for = maxf(0.0, slowed_for - span)
		if timed:
			left -= span
			if left <= 0.000001:
				phase = Phase.RUSH if phase == Phase.WINDUP else Phase.SPENT
				left = Rules.RUSH_TIME if phase == Phase.RUSH else 0.0
	return distance

class_name EnemyWander
extends RefCounted

enum State { WANDER, PAUSE, CHASE, WAIT }

class Step extends RefCounted:
	var position: Vector2
	var state: int
	var contact: bool


var state: int
var direction: Vector2 = Vector2.RIGHT
var remaining_seconds: float = 0.0
var _rng: RandomNumberGenerator
var _boss: bool
var _boss_engaged: bool = false
var _needs_wander: bool = false


func _init(rng: RandomNumberGenerator, boss: bool = false) -> void:
	_rng = rng
	_boss = boss
	if boss:
		state = State.WAIT
	else:
		state = State.WANDER
		_needs_wander = true


func advance(
	position: Vector2,
	marker_size: Vector2,
	player_center: Vector2,
	delta: float,
	bounds: Rect2,
	sight_distance: float,
	wander_speed: float,
	chase_speed: float,
	wander_min_seconds: float,
	wander_max_seconds: float,
	pause_seconds: float,
	contact_distance: float,
	grace_active: bool
) -> Step:
	var result: Step = Step.new()
	result.position = position
	result.state = state
	if grace_active:
		return result
	if not _boss and _needs_wander:
		_begin_wander(wander_min_seconds, wander_max_seconds)
	if delta <= 0.0:
		return result

	var marker_center: Vector2 = position + marker_size * 0.5
	if _boss:
		if marker_center.distance_to(player_center) <= sight_distance:
			_boss_engaged = true
		if not _boss_engaged:
			result.state = state
			return result
		state = State.CHASE
	elif marker_center.distance_to(player_center) <= sight_distance:
		state = State.CHASE
	elif state == State.CHASE:
		_begin_wander(wander_min_seconds, wander_max_seconds)

	if state == State.CHASE:
		result.position = position.move_toward(player_center - marker_size * 0.5, chase_speed * delta)
	else:
		result.position = _advance_wander(
			position, delta, wander_speed, wander_min_seconds, wander_max_seconds, pause_seconds
		)

	result.position = result.position.clamp(bounds.position, bounds.end)
	result.state = state
	var new_center: Vector2 = result.position + marker_size * 0.5
	result.contact = new_center.distance_to(player_center) <= contact_distance
	return result


func _advance_wander(
	position: Vector2, delta: float, speed: float,
	wander_min_seconds: float, wander_max_seconds: float, pause_seconds: float
) -> Vector2:
	var current_position: Vector2 = position
	var time_left: float = delta
	while time_left > 0.00001:
		if remaining_seconds <= 0.00001:
			_next_wander_state(wander_min_seconds, wander_max_seconds, pause_seconds)
		var slice: float = minf(time_left, remaining_seconds)
		if state == State.WANDER:
			current_position += direction * speed * slice
		remaining_seconds -= slice
		time_left -= slice
	if remaining_seconds <= 0.00001:
		_next_wander_state(wander_min_seconds, wander_max_seconds, pause_seconds)
	return current_position


func _next_wander_state(
	wander_min_seconds: float, wander_max_seconds: float, pause_seconds: float
) -> void:
	if state == State.WANDER:
		state = State.PAUSE
		remaining_seconds = pause_seconds
	else:
		_begin_wander(wander_min_seconds, wander_max_seconds)


func _begin_wander(wander_min_seconds: float, wander_max_seconds: float) -> void:
	state = State.WANDER
	direction = Vector2.from_angle(_rng.randf_range(0.0, TAU))
	remaining_seconds = _rng.randf_range(wander_min_seconds, wander_max_seconds)
	_needs_wander = false

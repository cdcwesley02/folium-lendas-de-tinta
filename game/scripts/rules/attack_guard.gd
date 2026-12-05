extends Node


class GuardState extends RefCounted:
	var _blocked_until_release: bool = false
	var _release_pending_frame: bool = false
	var _release_generation: int = 0

	func consume() -> void:
		_blocked_until_release = true
		_release_pending_frame = false
		_release_generation += 1

	func release() -> void:
		if _blocked_until_release:
			_blocked_until_release = false
			_release_pending_frame = true
			_release_generation += 1

	func observe(
		attack_pressed: bool, attack_released: bool, interface_handles_attack: bool, key_echo: bool = false
	) -> void:
		if attack_released:
			release()
		elif attack_pressed and not key_echo:
			if interface_handles_attack:
				consume()
			else:
				if _release_pending_frame:
					_release_pending_frame = false
					_release_generation += 1

	func after_physics_frame(generation: int) -> void:
		if _release_pending_frame and generation == _release_generation:
			_release_pending_frame = false

	func pending_release_generation() -> int:
		return _release_generation

	func has_pending_release() -> bool:
		return _release_pending_frame

	func is_blocked() -> bool:
		return _blocked_until_release or _release_pending_frame

	func can_read_attack(attack_just_pressed: bool) -> bool:
		return attack_just_pressed and not is_blocked()


var _state: GuardState = GuardState.new()
var _physics_clear_queued: bool = false


func _input(event: InputEvent) -> void:
	var key_echo: bool = event is InputEventKey and (event as InputEventKey).echo
	_state.observe(
		event.is_action_pressed("attack", false),
		event.is_action_released("attack"),
		_focused_control_handles_accept(),
		key_echo
	)


func _physics_process(_delta: float) -> void:
	if not _state.has_pending_release() or _physics_clear_queued:
		return
	_physics_clear_queued = true
	call_deferred("_clear_release_after_physics", _state.pending_release_generation())


func _clear_release_after_physics(generation: int) -> void:
	_state.after_physics_frame(generation)
	_physics_clear_queued = false


func consume_event(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).echo:
		return
	if event.is_action_pressed("attack", false):
		_state.consume()


func consume() -> void:
	_state.consume()


func is_blocked() -> bool:
	return _state.is_blocked()


func just_pressed() -> bool:
	return _state.can_read_attack(Input.is_action_just_pressed("attack"))


func is_pressed() -> bool:
	return not _state.is_blocked() and Input.is_action_pressed("attack")


func _focused_control_handles_accept() -> bool:
	var viewport: Viewport = get_viewport()
	if viewport == null:
		return false
	var focused: Control = viewport.gui_get_focus_owner()
	return focused != null and focused.is_visible_in_tree() and focused.focus_mode != Control.FOCUS_NONE

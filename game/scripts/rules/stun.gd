class_name Stun
extends RefCounted

var _remaining: float = 0.0


func apply(seconds: float) -> void:
	_remaining = maxf(_remaining, seconds)


func tick(delta: float) -> void:
	_remaining = maxf(_remaining - delta, 0.0)


func is_stunned() -> bool:
	return _remaining > 0.0


func remaining() -> float:
	return _remaining

class_name Ink
extends RefCounted

const ProfileScript = preload("res://scripts/rules/profile.gd")

static func drop(rng: RandomNumberGenerator, balance: RefCounted, boss: bool) -> int:
	if boss:
		return int(balance.get_value("ink.boss"))
	return rng.randi_range(int(balance.get_value("ink.common_min")), int(balance.get_value("ink.common_max")))

static func apply_loss(profile: ProfileScript, balance: RefCounted, room: int, position: Vector2) -> int:
	var lost: int = floori(float(profile.ink_wallet) * float(balance.get_value("ink.lost_on_death")))
	profile.ink_wallet -= lost
	profile.ink_puddle = {"room": room, "x": position.x, "y": position.y, "amount": lost} if lost > 0 else {}
	return lost

static func recover(profile: ProfileScript) -> int:
	if profile.ink_puddle.is_empty():
		return 0
	var amount: int = int(profile.ink_puddle["amount"])
	profile.ink_wallet += amount
	profile.ink_puddle.clear()
	return amount

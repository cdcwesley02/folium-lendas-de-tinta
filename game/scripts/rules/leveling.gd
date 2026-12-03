class_name Leveling
extends RefCounted

const ProfileScript = preload("res://scripts/rules/profile.gd")
const BalanceScript = preload("res://scripts/rules/balance.gd")

enum Upgrade { HP, CARD_POINTS, DAMAGE }


static func xp_to_next_level(current_level: int, balance: BalanceScript) -> int:
	var first_threshold: int = int(balance.get_value("level.xp_first"))
	var step: int = int(balance.get_value("level.xp_step"))
	return first_threshold + maxi(current_level - 1, 0) * step


static func award_xp(profile: ProfileScript, amount: int, balance: BalanceScript) -> Dictionary:
	var previous_level: int = profile.level
	var previous_xp: int = profile.xp
	var starting_threshold: int = xp_to_next_level(profile.level, balance)
	profile.xp += maxi(amount, 0)
	while profile.xp >= xp_to_next_level(profile.level, balance):
		profile.xp -= xp_to_next_level(profile.level, balance)
		profile.level += 1
		profile.pending_levels += 1
	return {
		"amount": maxi(amount, 0),
		"previous_level": previous_level,
		"previous_xp": previous_xp,
		"starting_threshold": starting_threshold,
		"levels_gained": profile.level - previous_level,
		"xp": profile.xp,
		"xp_to_next": xp_to_next_level(profile.level, balance),
	}


static func choose_upgrade(profile: ProfileScript, upgrade: int) -> bool:
	if profile.pending_levels <= 0:
		return false
	match upgrade:
		Upgrade.HP:
			profile.hp_upgrades += 1
		Upgrade.CARD_POINTS:
			profile.card_point_upgrades += 1
		Upgrade.DAMAGE:
			profile.damage_upgrades += 1
		_:
			return false
	profile.pending_levels -= 1
	return true

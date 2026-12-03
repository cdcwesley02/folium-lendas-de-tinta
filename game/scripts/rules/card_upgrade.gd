class_name CardUpgrade
extends RefCounted

const ProfileScript = preload("res://scripts/rules/profile.gd")

static func cost(current_number: int, balance: RefCounted) -> int:
	if current_number < 0 or current_number >= 9:
		return -1
	return (current_number + 1) * int(balance.get_value("upgrade.ink_per_number"))

static func apply(profile: ProfileScript, card_id: String, balance: RefCounted) -> bool:
	for index: int in range(profile.collection.size()):
		var card: Dictionary = profile.collection[index]
		if str(card["id"]) != card_id:
			continue
		var price: int = cost(int(card["number"]), balance)
		if price < 0 or profile.ink_wallet < price:
			return false
		profile.ink_wallet -= price
		profile.collection[index]["number"] = int(card["number"]) + 1
		return true
	return false

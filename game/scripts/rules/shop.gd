class_name Shop
extends RefCounted

const ProfileScript = preload("res://scripts/rules/profile.gd")

var stock: Array[int] = []

func _init(rng: RandomNumberGenerator, balance: RefCounted) -> void:
	for _offer: int in range(3):
		stock.append(rng.randi_range(int(balance.get_value("shop.combat_card_min")), int(balance.get_value("shop.combat_card_max"))))

func purchase(profile: ProfileScript, balance: RefCounted, stock_index: int) -> int:
	if stock_index < 0 or stock_index >= stock.size() or profile.domo_points < int(balance.get_value("shop.card_price")):
		return -1
	var number: int = stock[stock_index]
	if profile.add_card(number).is_empty():
		return -1
	profile.domo_points -= int(balance.get_value("shop.card_price"))
	stock.remove_at(stock_index)
	return number

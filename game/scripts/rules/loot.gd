class_name Loot
extends RefCounted

const ProfileScript = preload("res://scripts/rules/profile.gd")
const DoorCardScript = preload("res://scripts/rules/door_card.gd")
const DoorHandScript = preload("res://scripts/rules/door_hand.gd")

enum ChestColor { RED, GREEN, YELLOW }

static func open_box(rng: RandomNumberGenerator, balance: RefCounted, profile: ProfileScript, hand: DoorHandScript) -> Dictionary:
	var dp: int = rng.randi_range(int(balance.get_value("dp.box_min")), int(balance.get_value("dp.box_max")))
	profile.domo_points += dp
	var door_card: DoorCardScript
	if rng.randf() < float(balance.get_value("box.door_card_chance")):
		door_card = DoorCardScript.new(rng.randi_range(DoorCardScript.RoomType.TREASURE, DoorCardScript.RoomType.REST))
		hand.add(door_card)
	var combat_number: int = -1
	if rng.randf() < float(balance.get_value("box.combat_card_chance")):
		combat_number = rng.randi_range(int(balance.get_value("box.combat_card_min")), int(balance.get_value("box.combat_card_max")))
		profile.add_card(combat_number)
	return {"dp": dp, "door_card": door_card, "combat_number": combat_number}


static func roll_chest_color(rng: RandomNumberGenerator, balance: RefCounted) -> int:
	var red: int = int(balance.get_value("chest.red_weight"))
	var green: int = int(balance.get_value("chest.green_weight"))
	var yellow: int = int(balance.get_value("chest.yellow_weight"))
	var roll: int = rng.randi_range(1, red + green + yellow)
	if roll <= red:
		return ChestColor.RED
	if roll <= red + green:
		return ChestColor.GREEN
	return ChestColor.YELLOW


static func open_chest(
	rng: RandomNumberGenerator, balance: RefCounted, profile: ProfileScript,
	current_hp: float, max_hp: float, fixed_color: int = -1
) -> Dictionary:
	var color: int = roll_chest_color(rng, balance) if fixed_color < 0 else fixed_color
	var result: Dictionary = {"color": color, "dp": 0, "healing": 0.0, "combat_number": -1}
	match color:
		ChestColor.RED:
			var dp: int = rng.randi_range(int(balance.get_value("dp.chest_red_min")), int(balance.get_value("dp.chest_red_max")))
			profile.domo_points += dp
			result["dp"] = dp
		ChestColor.GREEN:
			result["healing"] = minf(float(balance.get_value("chest.green_heal")), maxf(max_hp - current_hp, 0.0))
		ChestColor.YELLOW:
			var number: int = rng.randi_range(int(balance.get_value("chest.combat_card_min")), int(balance.get_value("chest.combat_card_max")))
			profile.add_card(number)
			result["combat_number"] = number
	return result

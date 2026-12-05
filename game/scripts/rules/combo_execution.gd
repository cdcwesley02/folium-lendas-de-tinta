extends RefCounted
class_name ComboExecution


static func is_active(
	airborne_combo: bool,
	lingering_combo: bool,
	strike_animation: bool,
	battle_active: bool = true
) -> bool:
	return battle_active and (airborne_combo or lingering_combo or strike_animation)

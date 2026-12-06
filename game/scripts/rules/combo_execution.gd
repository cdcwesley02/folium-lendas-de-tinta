extends RefCounted
class_name ComboExecution


static func is_active(
	airborne_combo: bool,
	lingering_combo: bool,
	sequence_running: bool,
	battle_active: bool = true
) -> bool:
	return battle_active and (airborne_combo or lingering_combo or sequence_running)

class_name LevelUpPanel
extends Control

signal upgrade_chosen(upgrade: int)

const BalanceScript = preload("res://scripts/rules/balance.gd")
const LevelingScript = preload("res://scripts/rules/leveling.gd")

@onready var _hp: Button = $Center/Panel/Margin/Content/HP
@onready var _card_points: Button = $Center/Panel/Margin/Content/CardPoints
@onready var _damage: Button = $Center/Panel/Margin/Content/Damage


func _ready() -> void:
	_hp.pressed.connect(_choose.bind(LevelingScript.Upgrade.HP))
	_card_points.pressed.connect(_choose.bind(LevelingScript.Upgrade.CARD_POINTS))
	_damage.pressed.connect(_choose.bind(LevelingScript.Upgrade.DAMAGE))
	_hp.grab_focus()


func configure(balance: BalanceScript) -> void:
	_hp.text = "+%d HP máximo" % int(balance.get_value("player.hp_per_level"))
	_card_points.text = "+%d pontos de carta" % int(balance.get_value("player.card_points_per_level"))
	_damage.text = "+%d Dano" % int(balance.get_value("player.damage_per_level"))


func _choose(upgrade: int) -> void:
	upgrade_chosen.emit(upgrade)

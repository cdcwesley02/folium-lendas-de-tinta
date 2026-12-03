class_name ShopPanel
extends Control

const BalanceScript = preload("res://scripts/rules/balance.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")
const ShopScript = preload("res://scripts/rules/shop.gd")
const UpgradeScript = preload("res://scripts/rules/card_upgrade.gd")
const ExploreRunScript = preload("res://scripts/explore/explore_run.gd")

signal exited

var _shop: ShopScript
var _profile: ProfileScript
var _balance: BalanceScript
var _offers: VBoxContainer
var _shop_view: VBoxContainer
var _upgrade_view: VBoxContainer
var _cards: OptionButton
var _preview: Label
var _notice: Label
var _wallet: Label
var _exit_button: Button
var _upgrade_button: Button
var _improve_button: Button
var _return_button: Button
var _card_ids: Array[String] = []

func configure(shop: ShopScript, profile: ProfileScript, balance: BalanceScript) -> void:
	_shop = shop
	_profile = profile
	_balance = balance

func _ready() -> void:
	_build_ui()
	_refresh_offers(0)
	_refresh_cards()
	_cards.item_selected.connect(_update_upgrade_preview)
	_upgrade_button.pressed.connect(_upgrade_selected)
	_improve_button.pressed.connect(_show_upgrade_view)
	_return_button.pressed.connect(_show_shop_view)
	_exit_button.pressed.connect(_exit_shop)

func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var overlay: ColorRect = ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.02, 0.03, 0.05, 0.82)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	var center: CenterContainer = CenterContainer.new()
	center.name = "Center"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size = Vector2(760, 610)
	center.add_child(panel)
	var content: VBoxContainer = VBoxContainer.new()
	content.name = "Content"
	content.add_theme_constant_override("separation", 10)
	panel.add_child(content)
	var title: Label = Label.new()
	title.text = "Loja"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	content.add_child(title)
	_wallet = Label.new()
	_wallet.name = "Wallet"
	content.add_child(_wallet)
	_wallet.text = "DP: %d     Tinta: %d" % [_profile.domo_points, _profile.ink_wallet]
	var offer_title: Label = Label.new()
	offer_title.text = "Cartas de ataque (%d DP cada)" % int(_balance.get_value("shop.card_price"))
	offer_title.add_theme_font_size_override("font_size", 20)
	_shop_view = VBoxContainer.new()
	_shop_view.name = "ShopView"
	_shop_view.add_theme_constant_override("separation", 10)
	content.add_child(_shop_view)
	_shop_view.add_child(offer_title)
	_offers = VBoxContainer.new()
	_offers.name = "Offers"
	_shop_view.add_child(_offers)
	_improve_button = Button.new()
	_improve_button.name = "Improve"
	_improve_button.text = "Melhorar cartas"
	_shop_view.add_child(_improve_button)
	_upgrade_view = VBoxContainer.new()
	_upgrade_view.name = "UpgradeView"
	_upgrade_view.add_theme_constant_override("separation", 10)
	_upgrade_view.hide()
	content.add_child(_upgrade_view)
	var upgrade_title: Label = Label.new()
	upgrade_title.text = "Melhorar carta da colecao"
	upgrade_title.add_theme_font_size_override("font_size", 20)
	_upgrade_view.add_child(upgrade_title)
	_cards = OptionButton.new()
	_cards.name = "CardSelect"
	_cards.custom_minimum_size.x = 480
	_upgrade_view.add_child(_cards)
	_preview = Label.new()
	_preview.custom_minimum_size.y = 38
	_preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_upgrade_view.add_child(_preview)
	_upgrade_button = Button.new()
	_upgrade_button.text = "Melhorar"
	_upgrade_view.add_child(_upgrade_button)
	_return_button = Button.new()
	_return_button.name = "Return"
	_return_button.text = "Voltar a loja"
	_upgrade_view.add_child(_return_button)
	_notice = Label.new()
	_notice.custom_minimum_size.y = 30
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_notice)
	_exit_button = Button.new()
	_exit_button.name = "Exit"
	_exit_button.text = "Sair da loja"
	content.add_child(_exit_button)

func _refresh_offers(focus_index: int = -1) -> void:
	for child: Node in _offers.get_children():
		_offers.remove_child(child)
		child.queue_free()
	for index: int in range(_shop.stock.size()):
		var number: int = _shop.stock[index]
		var button: Button = Button.new()
		button.text = "Comprar carta %d — %d DP" % [number, int(_balance.get_value("shop.card_price"))]
		button.custom_minimum_size.y = 42
		button.pressed.connect(_buy_offer.bind(index))
		_offers.add_child(button)
	if focus_index >= 0 and _offers.get_child_count() > 0:
		var target_index: int = mini(focus_index, _offers.get_child_count() - 1)
		_focus(_offers.get_child(target_index) as Control)
	else:
		_focus(_improve_button)

func _refresh_cards() -> void:
	_cards.clear()
	_card_ids.clear()
	for card: Dictionary in _profile.collection:
		var card_id: String = str(card["id"])
		_card_ids.append(card_id)
		_cards.add_item("Carta %d   (%s)" % [int(card["number"]), card_id])
	if not _card_ids.is_empty():
		_cards.select(0)
	_update_upgrade_preview(0 if not _card_ids.is_empty() else -1)

func _buy_offer(index: int) -> void:
	var previous_collection: Array[Dictionary] = _profile.collection.duplicate(true)
	var previous_wallet: int = _profile.domo_points
	var previous_stock: Array[int] = _shop.stock.duplicate()
	var number: int = _shop.purchase(_profile, _balance, index)
	if number < 0:
		_notice.text = "DP insuficiente para comprar esta carta."
		if index >= 0 and index < _offers.get_child_count():
			_focus(_offers.get_child(index) as Control)
		return
	var save_error: Error = _profile.save()
	if save_error != OK:
		_profile.collection = previous_collection
		_profile.domo_points = previous_wallet
		_shop.stock = previous_stock
		_notice.text = "Falha ao salvar a compra: %s." % error_string(save_error)
		_refresh_offers(index)
		_refresh_cards()
		_wallet.text = "DP: %d     Tinta: %d" % [_profile.domo_points, _profile.ink_wallet]
		return
	ExploreRunScript.record_shop_purchase(number)
	_notice.text = "Carta %d adicionada a colecao." % number
	_refresh_offers(index)
	_refresh_cards()
	_wallet.text = "DP: %d     Tinta: %d" % [_profile.domo_points, _profile.ink_wallet]

func _update_upgrade_preview(index: int) -> void:
	if index < 0 or index >= _card_ids.size():
		_preview.text = "Selecione uma carta."
		_upgrade_button.disabled = true
		return
	var card_id: String = _card_ids[index]
	var number: int = _card_number(card_id)
	var price: int = UpgradeScript.cost(number, _balance)
	if price < 0:
		_preview.text = "Carta %d — nao pode ser melhorada." % number
		_upgrade_button.disabled = true
	else:
		_preview.text = "%d → %d, custa %d Tinta (saldo: %d)." % [number, number + 1, price, _profile.ink_wallet]
		_upgrade_button.disabled = _profile.ink_wallet < price

func _upgrade_selected() -> void:
	var index: int = _cards.selected
	if index < 0 or index >= _card_ids.size():
		return
	var card_id: String = _card_ids[index]
	var previous: int = _card_number(card_id)
	var previous_collection: Array[Dictionary] = _profile.collection.duplicate(true)
	var previous_wallet: int = _profile.ink_wallet
	if not UpgradeScript.apply(_profile, card_id, _balance):
		_notice.text = "Tinta insuficiente ou carta no nivel maximo."
		return
	var save_error: Error = _profile.save()
	if save_error != OK:
		_profile.collection = previous_collection
		_profile.ink_wallet = previous_wallet
		_notice.text = "Falha ao salvar a melhoria: %s." % error_string(save_error)
		_refresh_cards()
		_cards.select(index)
		_update_upgrade_preview(index)
		_focus(_upgrade_button)
		_wallet.text = "DP: %d     Tinta: %d" % [_profile.domo_points, _profile.ink_wallet]
		return
	ExploreRunScript.record_shop_upgrade(previous, previous + 1)
	_notice.text = "Carta melhorada."
	_refresh_cards()
	_cards.select(index)
	_update_upgrade_preview(index)
	_wallet.text = "DP: %d     Tinta: %d" % [_profile.domo_points, _profile.ink_wallet]
	_focus(_upgrade_button)


func _show_upgrade_view() -> void:
	_shop_view.hide()
	_upgrade_view.show()
	if _card_ids.is_empty():
		_focus(_return_button)
	else:
		_focus(_cards)


func _show_shop_view() -> void:
	_upgrade_view.hide()
	_shop_view.show()
	if _offers.get_child_count() > 0:
		_focus(_offers.get_child(0) as Control)
	else:
		_focus(_improve_button)


func _focus(control: Control) -> void:
	if is_instance_valid(control) and control.is_inside_tree():
		control.grab_focus()

func _card_number(card_id: String) -> int:
	for card: Dictionary in _profile.collection:
		if str(card["id"]) == card_id:
			return int(card["number"])
	return -1

func _exit_shop() -> void:
	exited.emit()
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _upgrade_view.visible:
			_show_shop_view()
		else:
			_exit_shop()

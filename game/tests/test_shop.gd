extends RefCounted

const ShopScript = preload("res://scripts/rules/shop.gd")
const BalanceScript = preload("res://scripts/rules/balance.gd")
const ProfileScript = preload("res://scripts/rules/profile.gd")
const ShopPanelScene: PackedScene = preload("res://scenes/explore/shop_panel.tscn")
const ExploreRunScript = preload("res://scripts/explore/explore_run.gd")
var _runner: SceneTree

func _init(runner: SceneTree) -> void:
	_runner = runner

func test_shop_stock_is_seeded_three_numbered_cards() -> void:
	var balance: BalanceScript = BalanceScript.new()
	var rng_a: RandomNumberGenerator = RandomNumberGenerator.new()
	rng_a.seed = 3301
	var rng_b: RandomNumberGenerator = RandomNumberGenerator.new()
	rng_b.seed = 3301
	var shop_a: ShopScript = ShopScript.new(rng_a, balance)
	var shop_b: ShopScript = ShopScript.new(rng_b, balance)
	_runner.assert_eq(shop_a.stock.size(), 3, "Estoque da loja tem tres cartas")
	_runner.assert_eq(shop_a.stock, shop_b.stock, "Semente fixa repete o estoque")
	for number: int in shop_a.stock:
		_runner.assert_true(number >= 1 and number <= 6, "Estoque tem cartas de 1 a 6")

func test_purchase_spends_dp_and_rejects_insufficient_balance() -> void:
	var balance: BalanceScript = BalanceScript.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 33
	var shop: ShopScript = ShopScript.new(rng, balance)
	var profile: ProfileScript = ProfileScript.new_default(balance)
	profile.domo_points = 60
	var before: int = profile.collection.size()
	var bought: int = shop.purchase(profile, balance, 0)
	_runner.assert_true(bought >= 1 and bought <= 6, "Compra a carta do primeiro espaco")
	_runner.assert_eq(profile.domo_points, 10, "Compra desconta 50 DP dos 60")
	_runner.assert_eq(profile.collection.size(), before + 1, "Carta comprada entra na colecao")
	_runner.assert_eq(shop.stock.size(), 2, "Compra remove uma oferta do estoque")
	profile.domo_points = 49
	var collection_before: int = profile.collection.size()
	_runner.assert_eq(shop.purchase(profile, balance, 0), -1, "Saldo 49 recusa compra")
	_runner.assert_eq(profile.domo_points, 49, "Compra recusada preserva DP")
	_runner.assert_eq(profile.collection.size(), collection_before, "Compra recusada nao altera colecao")

func test_shop_panel_builds_purchase_and_upgrade_controls() -> void:
	var balance: BalanceScript = BalanceScript.new()
	var profile: ProfileScript = ProfileScript.new_default(balance)
	profile.domo_points = 60
	profile.ink_wallet = 18
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3302
	var panel: Control = ShopPanelScene.instantiate() as Control
	panel.call("configure", ShopScript.new(rng, balance), profile, balance)
	panel.call("_ready")
	_runner.assert_true(panel.has_node("Center/Panel/Content/ShopView/Offers"), "Painel mostra ofertas de compra")
	_runner.assert_true(panel.has_node("Center/Panel/Content/ShopView/Improve"), "Menu de melhoria esta separado")
	_runner.assert_true(panel.has_node("Center/Panel/Content/UpgradeView/CardSelect"), "Menu separado permite selecionar carta")
	_runner.assert_true(panel.has_node("Center/Panel/Content/UpgradeView/Return"), "Menu de melhoria retorna a loja")
	_runner.assert_true(panel.has_node("Center/Panel/Content/Exit"), "Painel permite sair sem comprar")
	panel.free()

func test_failed_purchase_save_rolls_back_all_shop_changes() -> void:
	var balance: BalanceScript = BalanceScript.new()
	var profile: ProfileScript = ProfileScript.new_default(balance)
	profile.domo_points = 60
	profile.deck.append("invalid_card_id")
	var collection_before: Array[Dictionary] = profile.collection.duplicate(true)
	var run_cards_before: Array[String] = ExploreRunScript.run_cards.duplicate()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3310
	var shop: ShopScript = ShopScript.new(rng, balance)
	var stock_before: Array[int] = shop.stock.duplicate()
	var panel: Control = ShopPanelScene.instantiate() as Control
	panel.call("configure", shop, profile, balance)
	panel.call("_build_ui")
	panel.call("_refresh_offers", 0)
	panel.call("_refresh_cards")
	var offer_button: Button = panel.get_node("Center/Panel/Content/ShopView/Offers").get_child(0) as Button
	offer_button.pressed.emit()
	_runner.assert_eq(profile.domo_points, 60, "Falha ao salvar restaura saldo")
	_runner.assert_eq(profile.collection, collection_before, "Falha ao salvar restaura colecao")
	_runner.assert_eq(shop.stock, stock_before, "Falha ao salvar restaura estoque")
	_runner.assert_eq(ExploreRunScript.run_cards, run_cards_before, "Falha ao salvar nao registra ganho")
	panel.free()

func test_failed_upgrade_save_rolls_back_card_and_ink() -> void:
	var balance: BalanceScript = BalanceScript.new()
	var profile: ProfileScript = ProfileScript.new_default(balance)
	profile.collection[0]["number"] = 5
	profile.ink_wallet = 18
	profile.deck.append("invalid_card_id")
	var panel: Control = ShopPanelScene.instantiate() as Control
	panel.call("configure", ShopScript.new(RandomNumberGenerator.new(), balance), profile, balance)
	panel.call("_build_ui")
	panel.call("_refresh_cards")
	panel.call("_upgrade_selected")
	_runner.assert_eq(profile.collection[0]["number"], 5, "Falha ao salvar desfaz upgrade")
	_runner.assert_eq(profile.ink_wallet, 18, "Falha ao salvar devolve Tinta")
	panel.free()

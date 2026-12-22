extends Node
## crystal_shop.gd — a COMPRA POR DINHEIRO DE VERDADE (Google Play Billing,
## plugin oficial em addons/GodotGooglePlayBilling). Mora dentro do autoload
## Progression (`Progression.shop`). Fluxo: compra -> credita UMA vez por token
## (Progression.credit_purchase) -> consome na Play. O texto do preço vem do
## Google, já na moeda do jogador; nada de preço fixo aqui.
## ver docs/notas/shop__crystal_shop.md#cabecalho

const BillingClientScript := preload("res://addons/GodotGooglePlayBilling/BillingClient.gd")
## Sem tipo de propósito: o jogo não pode quebrar se a classe nova do tuning
## ainda não passou pela varredura do editor.
const TUNING = preload("res://tuning/crystal_shop_tuning.tres")
const SINGLETON := "GodotGooglePlayBilling"
const RETRY_DELAY := 5.0

## Preço, conexão ou compra pendente mudou — a tela repinta.
signal changed
## Cristais entraram no saldo (compra nova, não repetição).
signal bought(crystals: int)
## A compra não foi. `reason` vazio = o jogador cancelou (sem aviso).
signal failed(reason: String)

enum State { OFF, CONNECTING, READY, ERROR }

var state := State.OFF
## product_id -> preço formatado pelo Google ("R$ 9,99").
var _prices := {}
## Tokens pagos por boleto/Pix que ainda não compensaram.
var _pending := {}
var _billing = null
var _fake := false

func _ready() -> void:
	_fake = bool(TUNING.fake_in_editor) and OS.has_feature("editor")
	if _fake:
		var ids: PackedStringArray = TUNING.product_ids
		var fake: PackedStringArray = TUNING.fake_prices
		for i in ids.size():
			_prices[ids[i]] = fake[i] if i < fake.size() else "R$ ?"
		state = State.READY
		return
	# PC, web e APK instalado fora da Play: sem o plugin, a loja só avisa.
	if not Engine.has_singleton(SINGLETON):
		return
	_billing = BillingClientScript.new()
	add_child(_billing)
	_billing.connected.connect(_on_connected)
	_billing.disconnected.connect(_on_disconnected)
	_billing.connect_error.connect(_on_connect_error)
	_billing.query_product_details_response.connect(_on_product_details)
	_billing.query_purchases_response.connect(_on_purchases)
	_billing.on_purchase_updated.connect(_on_purchase_updated)
	_billing.consume_purchase_response.connect(_on_consumed)
	_start()
	# Account é autoload DEPOIS de Progression: só existe no próximo quadro.
	_hook_account.call_deferred()

## Existe loja NESTE aparelho? (false no PC/web/APK de fora da Play)
func available() -> bool:
	return _fake or _billing != null

func pending() -> bool:
	return not _pending.is_empty()

## Por que o botão de preço não vende agora ("" = vende): a tela mostra no botão.
func blocked_reason() -> String:
	if not available():
		return "SÓ NA PLAY"
	if state == State.ERROR:
		return "FORA DO AR"
	if state != State.READY:
		return "..."
	return ""

## Cristais do pacote; 0 = não é pacote desta loja.
func crystals_of(product_id: String) -> int:
	return int(TUNING.crystals_of(product_id))

## Texto do preço do pacote, ou "" enquanto o Google não respondeu.
func price_of(product_id: String) -> String:
	return str(_prices.get(product_id, ""))

## Cada pacote da loja, na ordem do tuning: {"id", "crystals", "price", "badge"}.
func packs() -> Array:
	var out := []
	var ids: PackedStringArray = TUNING.product_ids
	var badges: PackedStringArray = TUNING.badges
	for i in ids.size():
		out.append({"id": ids[i], "crystals": crystals_of(ids[i]), "price": price_of(ids[i]),
			"badge": badges[i] if i < badges.size() else ""})
	return out

## A tela abriu: tenta de novo o que falhou e confere compra que ficou no meio.
func refresh() -> void:
	if _billing == null:
		return
	if state == State.READY:
		_query()
	elif state != State.CONNECTING:
		_start()

## Abre a janela de pagamento do Google. O resultado chega por `bought`/`failed`.
func buy(product_id: String) -> void:
	if not Account.is_registered():
		failed.emit("CONTA")
		return
	if state != State.READY or price_of(product_id).is_empty():
		failed.emit("LOJA FORA DO AR")
		return
	if _fake:
		_credit("fake:%s:%d:%d" % [product_id, int(Time.get_unix_time_from_system()), randi()], crystals_of(product_id))
		return
	# Id da conta embaralhado: o Google usa pra pegar fraude, nunca vê o id real.
	_billing.set_obfuscated_account_id(Account.public_uid.sha256_text())
	var reply: Dictionary = _billing.purchase(product_id)
	var code := int(reply.get("response_code", BillingClientScript.BillingResponseCode.ERROR))
	if code == BillingClientScript.BillingResponseCode.OK:
		return
	if code == BillingClientScript.BillingResponseCode.ITEM_ALREADY_OWNED:
		_query_purchases() # compra velha sem consumir: termina ela primeiro
		return
	failed.emit("ERRO %d" % code)

func _start() -> void:
	state = State.CONNECTING
	changed.emit()
	_billing.start_connection()

func _hook_account() -> void:
	var account := get_node_or_null("/root/Account")
	if account != null:
		account.changed.connect(_on_account_changed)

## Compra que chegou sem conta ficou na Play esperando: entrou, termina agora.
func _on_account_changed() -> void:
	if state == State.READY and Account.is_registered():
		_query_purchases()

## Boleto/Pix pode compensar com o jogo em segundo plano.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and state == State.READY and _billing != null:
		_query_purchases()

func _on_connected() -> void:
	state = State.READY
	changed.emit()
	_query()

func _on_disconnected() -> void:
	state = State.CONNECTING
	changed.emit()
	get_tree().create_timer(RETRY_DELAY).timeout.connect(_start)

func _on_connect_error(code: int, message: String) -> void:
	state = State.ERROR
	changed.emit()
	push_warning("Loja: Play Billing não conectou (%d) %s" % [code, message])

func _query() -> void:
	_billing.query_product_details(TUNING.product_ids, BillingClientScript.ProductType.INAPP)
	_query_purchases()

func _query_purchases() -> void:
	_billing.query_purchases(BillingClientScript.ProductType.INAPP)

func _on_product_details(reply: Dictionary) -> void:
	if int(reply.get("response_code", -1)) != BillingClientScript.BillingResponseCode.OK:
		push_warning("Loja: preços não vieram (%s)" % str(reply.get("debug_message", "")))
		return
	for details in reply.get("product_details", []):
		var offers = details.get("one_time_purchase_offer_details_list")
		if offers is Array and not offers.is_empty():
			_prices[str(details.get("product_id", ""))] = str(offers[0].get("formatted_price", ""))
	changed.emit()

func _on_purchases(reply: Dictionary) -> void:
	if int(reply.get("response_code", -1)) != BillingClientScript.BillingResponseCode.OK:
		return
	for purchase in reply.get("purchases", []):
		_handle(purchase)

func _on_purchase_updated(reply: Dictionary) -> void:
	var code := int(reply.get("response_code", -1))
	if code == BillingClientScript.BillingResponseCode.OK:
		for purchase in reply.get("purchases", []):
			_handle(purchase)
	elif code == BillingClientScript.BillingResponseCode.USER_CANCELED:
		failed.emit("")
	elif code == BillingClientScript.BillingResponseCode.ITEM_ALREADY_OWNED:
		_query_purchases()
	else:
		failed.emit("ERRO %d" % code)

## Uma compra vinda da Play (nova, pendente ou que ficou sem consumir).
## ver docs/notas/shop__crystal_shop.md#handle
func _handle(purchase: Dictionary) -> void:
	var token := str(purchase.get("purchase_token", ""))
	var crystals := 0
	for id in purchase.get("product_ids", []):
		crystals += crystals_of(str(id))
	crystals *= maxi(1, int(purchase.get("quantity", 1)))
	if token.is_empty() or crystals <= 0:
		return # não é pacote desta loja: nunca consumir o que não é nosso
	var purchase_state := int(purchase.get("purchase_state", 0))
	if purchase_state == BillingClientScript.PurchaseState.PENDING:
		_pending[token] = true
		changed.emit()
	elif purchase_state == BillingClientScript.PurchaseState.PURCHASED:
		_pending.erase(token)
		# Sem conta o crédito morreria com o aparelho: fica na Play até entrar.
		if not Account.is_registered():
			changed.emit()
			return
		_credit(token, crystals)
		_billing.consume_purchase(token)

func _credit(token: String, crystals: int) -> void:
	if Progression.credit_purchase(token, crystals):
		bought.emit(crystals)
	changed.emit()

## Consumo falhou? A compra continua na Play e volta no próximo _query_purchases;
## o crédito não repete (o token já está no save).
func _on_consumed(reply: Dictionary) -> void:
	if int(reply.get("response_code", -1)) != BillingClientScript.BillingResponseCode.OK:
		push_warning("Loja: consumo falhou (%s)" % str(reply.get("debug_message", "")))

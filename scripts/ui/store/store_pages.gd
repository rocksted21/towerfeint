extends RefCounted
## store_pages.gd — o CONTEÚDO de cada aba da LOJA: título, nota do canto e a
## fileira de cartões. Não guarda estado: a tela chama de novo a cada mudança
## (compra, preço que chegou da Play, virada do dia).
## ver docs/notas/ui__store__store_pages.md#cabecalho

const StoreCards := preload("res://scripts/ui/store/store_cards.gd")
const BundleCatalog := preload("res://scripts/shop/bundle_catalog.gd")
const DailyDeals := preload("res://scripts/shop/daily_deals.gd")
const TUNING = preload("res://tuning/store_tuning.tres")

const FEATURED := "destaques"
const CRYSTALS := "cristais"
const BUNDLES := "pacotes"
const DEALS := "ofertas"

## {"title", "note", "cards"} da aba `tab`. `screen` recebe os toques.
static func build(tab: String, screen: Object) -> Dictionary:
	match tab:
		CRYSTALS:
			return _crystals(screen)
		BUNDLES:
			return _bundles(screen)
		DEALS:
			return _deals(screen)
	return _featured(screen)

## DESTAQUES: o pacote da semana (largo) + a oferta do dia + o maior pacote de cristais.
static func _featured(screen: Object) -> Dictionary:
	var cards := []
	var bundle := BundleCatalog.featured()
	if not bundle.is_empty():
		cards.append(StoreCards.bundle_wide(bundle, "PACOTE DA SEMANA", bundle_badge(),
			Callable(screen, "buy_bundle").bind(bundle)))
	var deals := DailyDeals.today()
	if not deals.is_empty():
		var item: Dictionary = deals[0]
		cards.append(StoreCards.deal(item, DailyDeals.price(item), "OFERTA DO DIA",
			Callable(screen, "buy_deal").bind(item)))
	var packs: Array = Progression.shop.packs()
	if not packs.is_empty():
		var last := packs.size() - 1
		cards.append(_pack_card(packs[last], last, true, screen))
	return {"title": "DESTAQUES", "note": "", "cards": cards}

static func _crystals(screen: Object) -> Dictionary:
	var cards := []
	var packs: Array = Progression.shop.packs()
	for i in packs.size():
		cards.append(_pack_card(packs[i], i, i == packs.size() - 1, screen))
	return {"title": "CRISTAIS", "note": crystals_note(), "cards": cards}

static func _bundles(screen: Object) -> Dictionary:
	var cards := []
	for bundle in BundleCatalog.all():
		cards.append(StoreCards.bundle_card(bundle, bundle_badge(),
			Callable(screen, "buy_bundle").bind(bundle), Callable(screen, "open_bundle").bind(bundle)))
	return {"title": "PACOTES DE HERÓI", "note": "", "cards": cards}

static func _deals(screen: Object) -> Dictionary:
	var cards := []
	for item in DailyDeals.today():
		cards.append(StoreCards.deal(item, DailyDeals.price(item), DailyDeals.discount_text(),
			Callable(screen, "buy_deal").bind(item)))
	return {"title": "OFERTAS DO DIA", "note": "RENOVA EM %s" % DailyDeals.time_left_text(), "cards": cards}

## O cartão de um pacote de cristais com o botão no estado certo da Play.
static func _pack_card(pack: Dictionary, index: int, highlight: bool, screen: Object) -> Control:
	var money := str(pack.get("price", ""))
	var blocked := str(Progression.shop.blocked_reason())
	var enabled := blocked == "" and money != ""
	if blocked != "":
		money = blocked
	elif money == "":
		money = "..."
	return StoreCards.crystal_pack(pack, index, money, enabled, highlight,
		Callable(screen, "buy_pack").bind(str(pack.get("id", ""))))

## A nota do canto da aba CRISTAIS: por que não dá pra comprar, ou o que está pendente.
static func crystals_note() -> String:
	if not Progression.shop.available():
		return "SÓ NA VERSÃO DA PLAY"
	if Progression.shop.pending():
		return "PAGAMENTO PENDENTE"
	return ""

static func bundle_badge() -> String:
	return "-%d%%" % roundi(float(TUNING.bundle_discount) * 100.0)

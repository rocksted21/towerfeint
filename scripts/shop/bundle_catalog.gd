extends RefCounted
## bundle_catalog.gd — os PACOTES DE HERÓI (aba PACOTES da LOJA): um tema por
## herói juntando skin do herói + núcleo + torres + AURA e hino exclusivos (os
## dois entram como EM BREVE até existirem). Preço = soma dos itens com o
## desconto do StoreTuning; quem já tem parte paga só o que falta.
## Hoje os itens são os mesmos da janela SKINS — skin exclusiva de pacote entra
## aqui quando a arte existir. ver docs/notas/shop__store.md#pacotes

const StoreItems := preload("res://scripts/shop/store_items.gd")
const DailyDeals := preload("res://scripts/shop/daily_deals.gd")
const TUNING = preload("res://tuning/store_tuning.tres")

const BUNDLES := [
	{"id": "zarak_glacial", "hero": "infernal", "label": "GLACIAL", "color": Color("9be4ff"),
	 "items": [
		{"kind": "heroi", "id": "gelo_negro"},
		{"kind": "nucleo", "id": "contrato"},
		{"kind": "torre", "slot": "melee_base", "id": "braseiro"},
		{"kind": "aura", "id": "glacial", "soon": true},
		{"kind": "hino", "id": "glacial", "soon": true},
	]},
	{"id": "gorlas_chefe", "hero": "orc", "label": "CHEFE", "color": Color("e8e0cd"),
	 "items": [
		{"kind": "heroi", "id": "chefe_de_guerra"},
		{"kind": "nucleo", "id": "bau"},
		{"kind": "torre", "slot": "melee_base", "id": "porrada"},
		{"kind": "aura", "id": "chefe", "soon": true},
		{"kind": "hino", "id": "chefe", "soon": true},
	]},
	{"id": "velara_condessa", "hero": "vampire", "label": "CONDESSA", "color": Color("f3e6c0"),
	 "items": [
		{"kind": "heroi", "id": "condessa"},
		{"kind": "nucleo", "id": "ampulheta"},
		{"kind": "torre", "slot": "melee_base", "id": "caixao_b"},
		{"kind": "torre", "slot": "especial", "id": "champanhe"},
		{"kind": "aura", "id": "condessa", "soon": true},
		{"kind": "hino", "id": "condessa", "soon": true},
	]},
	{"id": "lumali_mel", "hero": "slime", "label": "MEL", "color": Color("f2a83b"),
	 "items": [
		{"kind": "heroi", "id": "mel"},
		{"kind": "nucleo", "id": "gota"},
		{"kind": "torre", "slot": "melee_base", "id": "pote_b"},
		{"kind": "aura", "id": "mel", "soon": true},
		{"kind": "hino", "id": "mel", "soon": true},
	]},
]

static func all() -> Array:
	return BUNDLES

## Os itens com o herói do pacote preenchido (formato de StoreItems).
static func items(bundle: Dictionary) -> Array:
	var out := []
	for raw in bundle.get("items", []):
		var item: Dictionary = (raw as Dictionary).duplicate()
		item["hero"] = str(bundle.get("hero", ""))
		out.append(item)
	return out

## Só o que dá pra entregar hoje (sem o EM BREVE).
static func deliverable(bundle: Dictionary) -> Array:
	return items(bundle).filter(func(item: Dictionary) -> bool: return not StoreItems.soon(item))

## Quanto os itens custariam um a um na janela SKINS.
static func value(bundle: Dictionary) -> int:
	var total := 0
	for item in deliverable(bundle):
		total += StoreItems.price(item)
	return total

static func full_price(bundle: Dictionary) -> int:
	return StoreItems.round_price(value(bundle) * (1.0 - float(TUNING.bundle_discount)))

## Preço PRA ESTE JOGADOR: o que ele já tem sai da conta (desconto de repetido).
static func price_now(bundle: Dictionary) -> int:
	var total := value(bundle)
	if total <= 0:
		return 0
	var missing := 0
	for item in deliverable(bundle):
		if not StoreItems.owned(item):
			missing += StoreItems.price(item)
	if missing <= 0:
		return 0
	return StoreItems.round_price(full_price(bundle) * float(missing) / float(total))

## A marca de posse do PACOTE (o hino exclusivo, quando existir, vai pra quem tem).
static func marker(bundle: Dictionary) -> String:
	return "pacote:%s:%s" % [str(bundle.get("hero", "")), str(bundle.get("id", ""))]

static func owned(bundle: Dictionary) -> bool:
	return Progression.offer_marked(marker(bundle)) or price_now(bundle) <= 0

## O pacote do DESTAQUE: um por vez, trocando a cada `featured_days`.
static func featured() -> Dictionary:
	if BUNDLES.is_empty():
		return {}
	var turn := floori(float(DailyDeals.day_index()) / float(maxi(1, int(TUNING.featured_days))))
	return BUNDLES[posmod(turn, BUNDLES.size())]

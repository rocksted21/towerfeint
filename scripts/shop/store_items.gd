extends RefCounted
## store_items.gd — o ITEM da LOJA num formato só, pra pacote de herói e oferta
## do dia falarem a mesma língua: {"kind": "heroi"/"nucleo"/"torre"/"hino",
## "hero", "slot" (só torre), "id", "soon" (hino ainda sem música)}. Preço e
## nome vêm dos catálogos da janela SKINS — a LOJA não inventa preço de item.
## ver docs/notas/shop__store.md#item

const HeroSkins := preload("res://scripts/data/hero_skin_catalog.gd")
const CoreSkins := preload("res://scripts/data/core_skin_catalog.gd")
const TowerSkins := preload("res://scripts/data/tower_skin_catalog.gd")

const HERO := "heroi"
const CORE := "nucleo"
const TOWER := "torre"
const ANTHEM := "hino"
## Efeito em volta do herói (2026-09-25, ideia dele pro pacote) — ainda EM BREVE.
const AURA := "aura"
const KIND_LABELS := {"heroi": "HERÓI", "nucleo": "NÚCLEO", "torre": "TORRE", "aura": "AURA", "hino": "HINO"}

static func data(item: Dictionary) -> Dictionary:
	var hero := str(item.get("hero", ""))
	var id := str(item.get("id", ""))
	match str(item.get("kind", "")):
		HERO:
			return HeroSkins.data(hero, id)
		CORE:
			return CoreSkins.data(hero, id)
		TOWER:
			return TowerSkins.data(hero, str(item.get("slot", "")), id)
	return {}

## Preço de catálogo (o da janela SKINS). Hino EM BREVE não tem preço.
static func price(item: Dictionary) -> int:
	if soon(item):
		return 0
	return int(data(item).get("price", 0))

static func label(item: Dictionary) -> String:
	return str(data(item).get("label", str(item.get("id", "")).to_upper()))

static func color(item: Dictionary) -> Color:
	var c = data(item).get("color", UIKit.TINT_IDLE)
	return c if c is Color else UIKit.TINT_IDLE

static func kind_label(item: Dictionary) -> String:
	return str(KIND_LABELS.get(str(item.get("kind", "")), ""))

## Ainda não existe (hino exclusivo sem música): aparece, não cobra, não entrega.
static func soon(item: Dictionary) -> bool:
	return bool(item.get("soon", false))

static func owned(item: Dictionary) -> bool:
	return not soon(item) and Progression.offer_owned(item)

## Todo item PAGO da janela SKINS (herói, núcleo, torre) numa ordem fixa — a
## matéria-prima das ofertas do dia.
static func paid_pool() -> Array:
	var out := []
	for hero in MatchConfig.HERO_IDS:
		var hero_id := str(hero)
		for entry in HeroSkins.entries(hero_id):
			if int(entry.get("price", 0)) > 0:
				out.append({"kind": HERO, "hero": hero_id, "id": str(entry.get("id", ""))})
		for entry in CoreSkins.entries(hero_id):
			if int(entry.get("price", 0)) > 0:
				out.append({"kind": CORE, "hero": hero_id, "id": str(entry.get("id", ""))})
		for slot in TowerSkins.slots():
			for entry in TowerSkins.entries(hero_id, str(slot)):
				if int(entry.get("price", 0)) > 0:
					out.append({"kind": TOWER, "hero": hero_id, "slot": str(slot), "id": str(entry.get("id", ""))})
	return out

## Preço redondo (de 10 em 10), nunca abaixo de 10.
static func round_price(value: float) -> int:
	return maxi(10, int(round(value / 10.0)) * 10)

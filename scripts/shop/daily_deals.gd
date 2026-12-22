extends RefCounted
## daily_deals.gd — as OFERTAS DO DIA da LOJA: N itens da janela SKINS com
## desconto, sorteados pelo DIA (todo mundo vê os mesmos; trocam na hora do
## StoreTuning). Item comprado fica na vitrine como COMPRADO até virar o dia.
## ver docs/notas/shop__store.md#ofertas

const StoreItems := preload("res://scripts/shop/store_items.gd")
const TUNING = preload("res://tuning/store_tuning.tres")
const DAY := 86400

## Número do dia da loja (troca na hora do tuning, não à meia-noite UTC).
static func day_index() -> int:
	var shift := int(TUNING.deal_reset_hour_utc) * 3600
	return floori(float(int(Time.get_unix_time_from_system()) - shift) / float(DAY))

static func seconds_left() -> int:
	var shift := int(TUNING.deal_reset_hour_utc) * 3600
	var next_start := (day_index() + 1) * DAY + shift
	return maxi(0, next_start - int(Time.get_unix_time_from_system()))

## "17H 05MIN" — o relógio da aba OFERTAS.
static func time_left_text() -> String:
	var left := seconds_left()
	return "%dH %02dMIN" % [floori(left / 3600.0), floori((left % 3600) / 60.0)]

## Os itens de hoje: embaralha a lista fixa com a semente do dia e pega os N primeiros.
static func today() -> Array:
	var pool := StoreItems.paid_pool()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("ofertas:%d" % day_index())
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap = pool[i]
		pool[i] = pool[j]
		pool[j] = swap
	return pool.slice(0, mini(int(TUNING.deal_count), pool.size()))

static func price(item: Dictionary) -> int:
	return StoreItems.round_price(StoreItems.price(item) * (1.0 - float(TUNING.deal_discount)))

## "-30%" do selo do cartão.
static func discount_text() -> String:
	return "-%d%%" % roundi(float(TUNING.deal_discount) * 100.0)

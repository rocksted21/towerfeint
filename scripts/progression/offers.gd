extends RefCounted
## offers.gd — a compra da LOJA (pacote de herói, oferta do dia): cobra UMA vez
## em cristais e entrega vários cosméticos juntos, num save só. Item no formato
## de scripts/shop/store_items.gd. Posse é a mesma da janela SKINS — comprar
## aqui ou lá dá no mesmo.
## ver docs/notas/shop__store.md#compra

const TowerSkinCatalog := preload("res://scripts/data/tower_skin_catalog.gd")

var store: ProgressionStore
var cosmetics: ProgressionCosmetics

func _init(progression_store: ProgressionStore, progression_cosmetics: ProgressionCosmetics) -> void:
	store = progression_store
	cosmetics = progression_cosmetics

func owned(item: Dictionary) -> bool:
	var kind := str(item.get("kind", ""))
	var hero := str(item.get("hero", ""))
	var id := str(item.get("id", ""))
	if kind == "torre":
		if id == ProgressionCosmetics.DEFAULT_ID:
			return true
		var key := TowerSkinCatalog.skin_key(hero, str(item.get("slot", "")), id)
		return bool(store.owned_tower_skins.get(key, false))
	if kind == "heroi" or kind == "nucleo" or kind == "ultimate":
		return cosmetics.owned(kind, hero, id)
	return false

func marked(marker: String) -> bool:
	return bool(store.owned_cosmetics.get(marker, false))

## Cobra `price` e entrega todos os itens. `marker` (ex.: "pacote:infernal:
## zarak_glacial") fica na posse pra sempre. false = cristais não bastam.
func buy(items: Array, price: int, marker: String = "") -> bool:
	if price < 0 or store.tower_skin_shards < price:
		return false
	store.tower_skin_shards -= price
	for item in items:
		_grant(item)
	if marker != "":
		store.owned_cosmetics[marker] = true
	store.save_to_disk()
	return true

func _grant(item: Dictionary) -> void:
	var kind := str(item.get("kind", ""))
	var hero := str(item.get("hero", ""))
	var id := str(item.get("id", ""))
	if kind == "torre":
		store.owned_tower_skins[TowerSkinCatalog.skin_key(hero, str(item.get("slot", "")), id)] = true
	elif kind == "heroi" or kind == "nucleo" or kind == "ultimate":
		store.owned_cosmetics[ProgressionCosmetics.key(kind, hero, id)] = true

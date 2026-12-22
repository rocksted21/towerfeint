extends RefCounted
class_name ProgressionCosmetics
## cosmetics.gd — posse, escolha e compra dos cosméticos da janela SKINS
## (herói / núcleo / ultimate), num módulo só, pra Progression não inchar.
## A skin de TORRE tem os métodos próprios em Progression (já estava em campo
## quando isto nasceu) e compartilha só a moeda: os cristais.
## ver docs/notas/progression__cosmetics.md#cabecalho

const DEFAULT_ID := "padrao"

var store: ProgressionStore

func _init(progression_store: ProgressionStore) -> void:
	store = progression_store

static func key(kind: String, hero_id: String, id: String) -> String:
	return "%s:%s:%s" % [kind, hero_id, id]

static func slot_key(kind: String, hero_id: String) -> String:
	return "%s:%s" % [kind, hero_id]

func owned(kind: String, hero_id: String, id: String) -> bool:
	if id == DEFAULT_ID:
		return true
	# ULTIMATES LIBERADOS (2026-09-21): enquanto UltimateSkinCatalog.FREE_UNLOCK
	# estiver ligado, os ultimates de loja contam como comprados — em
	# posse E em equipar (set_selected passa por aqui). O teste está aqui, e
	# não só na fachada Progression, por causa disso.
	# ver docs/notas/progression__cosmetics.md#liberados
	if UltimateSkinCatalog.free_unlock(kind, id):
		return true
	return bool(store.owned_cosmetics.get(key(kind, hero_id, id), false))

## O equipado, ou "padrao" se a escolha gravada não é mais dele.
func selected(kind: String, hero_id: String) -> String:
	var chosen := str(store.chosen_cosmetics.get(slot_key(kind, hero_id), DEFAULT_ID))
	if not owned(kind, hero_id, chosen):
		return DEFAULT_ID
	# Opção removida/obsoleta de um save antigo não pode ficar equipada sem
	# cartão correspondente nem voltar a ser ativada em partida.
	if kind.begins_with("ultimate"):
		var index_text := kind.trim_prefix("ultimate")
		if not index_text.is_valid_int():
			return DEFAULT_ID
		if UltimateSkinCatalog.data(hero_id, int(index_text), chosen).is_empty():
			return DEFAULT_ID
	return chosen

func set_selected(kind: String, hero_id: String, id: String) -> bool:
	if not owned(kind, hero_id, id):
		return false
	store.chosen_cosmetics[slot_key(kind, hero_id)] = id
	store.save_to_disk()
	return true

## Desconta os cristais e marca a posse. `price` vem do catálogo de cada
## tipo — este módulo não sabe o que está vendendo, só cobra.
func buy(kind: String, hero_id: String, id: String, price: int) -> bool:
	if owned(kind, hero_id, id):
		return true
	if price <= 0 or store.tower_skin_shards < price:
		return false
	store.tower_skin_shards -= price
	store.owned_cosmetics[key(kind, hero_id, id)] = true
	store.save_to_disk()
	return true

extends RefCounted
class_name ProgressionCloudMerge
## progression_cloud_merge.gd — empacota o ProgressionStore num texto (pra
## nuvem) e junta o da nuvem com o do aparelho. Sem rede aqui; quem sobe e
## desce é progression_cloud.gd.
## ver docs/notas/progression__progression_cloud.md#regras

## Contadores: vale o MAIOR dos dois (progresso nunca anda pra trás).
const MAX_INTS := ["xp", "matches_played", "matches_won", "taught_matches"]
const MAX_MAPS := ["tower_builds", "hero_wins"]
## Conquistas: uma vez feito, feito.
const OR_BOOLS := ["tutorial_won"]
const UNION_LISTS := ["seen_unlocks", "seen_in_builds"]
const UNION_MAPS := ["owned_tower_skins", "owned_cosmetics"]
## Escolhas e saldo: vale o save MAIS NOVO inteiro.
const NEWEST := [
	"tower_skin_shards", "accept_beginners", "equipped_emotes",
	"chosen_ultimates", "chosen_anthems", "chosen_ultimate_music",
	"chosen_variants", "legacy_variants", "chosen_tower_aims",
	"chosen_tower_skins", "chosen_cosmetics",
]
## Compras de cristais na Play (token -> cristais): regra própria, ver _merge_purchases.
const PURCHASES := "crystal_purchases"

static func pack(store: ProgressionStore) -> String:
	var data := {"saved_at": store.saved_at}
	for field in MAX_INTS + MAX_MAPS + OR_BOOLS + UNION_LISTS + UNION_MAPS + NEWEST + [PURCHASES]:
		data[field] = store.get(field)
	return JSON.stringify(JSON.from_native(data))

## Texto da nuvem -> Dictionary. {} quando vazio ou estragado.
static func unpack(text: String) -> Dictionary:
	if text.strip_edges().is_empty():
		return {}
	var parsed = JSON.parse_string(text)
	if parsed == null:
		return {}
	var data = JSON.to_native(parsed)
	return data if data is Dictionary else {}

## Escreve no store a junção dele com `remote`. Devolve true se mudou algo.
## `prefer_remote`: o save daqui não é desta conta (convidado) — saldo e
## escolhas vêm da nuvem mesmo se o daqui for mais novo.
static func merge_into(store: ProgressionStore, remote: Dictionary, prefer_remote: bool = false) -> bool:
	if remote.is_empty():
		return false
	var before := pack(store)
	for field in MAX_INTS:
		store.set(field, maxi(int(store.get(field)), int(remote.get(field, 0))))
	for field in MAX_MAPS:
		var mine: Dictionary = store.get(field).duplicate()
		var theirs = remote.get(field, {})
		if theirs is Dictionary:
			for k in theirs:
				mine[str(k)] = maxi(int(mine.get(str(k), 0)), int(theirs[k]))
		store.set(field, mine)
	for field in OR_BOOLS:
		store.set(field, bool(store.get(field)) or bool(remote.get(field, false)))
	for field in UNION_LISTS:
		var mine := PackedStringArray(store.get(field))
		for id in PackedStringArray(remote.get(field, PackedStringArray())):
			if not mine.has(id):
				mine.append(id)
		store.set(field, mine)
	for field in UNION_MAPS:
		var mine: Dictionary = store.get(field).duplicate()
		var theirs = remote.get(field, {})
		if theirs is Dictionary:
			mine.merge(theirs, false)
		store.set(field, mine)
	var remote_wins := prefer_remote or int(remote.get("saved_at", 0)) > store.saved_at
	if remote_wins:
		for field in NEWEST:
			if remote.has(field):
				store.set(field, remote[field])
	_merge_purchases(store, remote, remote_wins, prefer_remote)
	return pack(store) != before

## O saldo que venceu (o mais novo) ganha as compras que ELE não tinha visto:
## cristal pago nunca some quando dois aparelhos brigam. Save de convidado ou de
## outra conta (prefer_remote) não traz compra nenhuma pra esta.
## ver docs/notas/progression__progression_cloud.md#compras
static func _merge_purchases(store: ProgressionStore, remote: Dictionary, remote_wins: bool, prefer_remote: bool) -> void:
	var theirs = remote.get(PURCHASES, {})
	if not theirs is Dictionary:
		theirs = {}
	if prefer_remote:
		store.crystal_purchases = (theirs as Dictionary).duplicate()
		return
	# Save de build ANTIGA (sem o livro de compras): o saldo dela desceu de uma
	# nuvem que já contava estas compras — somar de novo daria cristal em dobro.
	if not remote.has(PURCHASES):
		return
	var mine: Dictionary = store.crystal_purchases.duplicate()
	var loser: Dictionary = mine if remote_wins else theirs
	var winner: Dictionary = theirs if remote_wins else mine
	for token in loser:
		if not winner.has(token):
			store.tower_skin_shards += int(loser[token])
	mine.merge(theirs, false)
	store.crystal_purchases = mine

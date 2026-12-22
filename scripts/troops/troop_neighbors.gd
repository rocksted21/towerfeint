extends RefCounted
class_name TroopNeighbors
## troop_neighbors.gd — ÍNDICE DE VIZINHOS POR QUADRO (2026-09-17, item que a
## auditoria de FPS deixou pendente: "vaga 1x1 dentro de laços O(n²)").
##
## `_is_engaged`, `_troop_is_blocked`, `_has_open_combat_slot` e `_slot_taken`
## faziam `for other in game.troops` POR TROPA, POR QUADRO — e a vaga varria a
## lista de novo dentro do laço. Com 80 tropas o quadro batia em 80 ms.
## Aqui a lista é agrupada por time+lane e ORDENADA por x uma vez por quadro;
## cada pergunta lê só a janela de quem está dentro do alcance (busca binária).
## Mesmo padrão da tabela da escolta (TroopEscort._build_table).
##
## NÃO decide nada: devolve candidatos. Todo filtro da regra antiga
## (`_group_count`, `_direct_troop_combat_allowed`, distância) continua no
## chamador, então a resposta é a MESMA da varredura inteira.
## ver docs/notas/troops__troop_neighbors.md#cabecalho

const TUNING: TroopNeighborsTuning = preload("res://tuning/troop_neighbors_tuning.tres")

static var _gen := 0
static var _built_gen := -1
static var _built_size := -1
## "time:lane" -> [PackedFloat32Array xs ordenado, Array tropas na mesma ordem]
static var _columns: Dictionary = {}


## Chamado por TroopTargeting.begin_frame(): a lista ou as posições mudaram.
static func begin_frame() -> void:
	_gen += 1


static func active() -> bool:
	return TUNING.enabled


## As tropas do time `team` na lane `lane` com x dentro de `center` ± `span`.
## Vazio = ninguém por perto. O chamador ainda aplica os próprios filtros.
static func near_x(game: Node2D, team: String, lane: int, center: float, span: float) -> Array:
	if not TUNING.enabled:
		return game.troops
	if _built_gen != _gen or _built_size != game.troops.size():
		_build(game)
	var column: Variant = _columns.get(_key(team, lane), null)
	if column == null:
		return []
	var xs: PackedFloat32Array = column[0]
	# A folga cobre o que as tropas andam DEPOIS do índice ter sido montado.
	var reach: float = span + TUNING.pad_cols
	var from: int = xs.bsearch(center - reach, true)
	var to: int = xs.bsearch(center + reach, false)
	if from >= to:
		return []
	return (column[1] as Array).slice(from, to)


## Todas as tropas (qualquer time, qualquer lane) com x dentro de `center` ±
## `span`. É o que a separação de corpos quer: ela empurra sem olhar time nem
## lane, e o filtro dela é justamente uma faixa estreita de x.
static func near_x_all(game: Node2D, center: float, span: float) -> Array:
	if not TUNING.enabled:
		return game.troops
	if _built_gen != _gen or _built_size != game.troops.size():
		_build(game)
	var column: Variant = _columns.get(ALL_KEY, null)
	if column == null:
		return []
	var xs: PackedFloat32Array = column[0]
	var reach: float = span + TUNING.pad_cols
	var from: int = xs.bsearch(center - reach, true)
	var to: int = xs.bsearch(center + reach, false)
	if from >= to:
		return []
	return (column[1] as Array).slice(from, to)


## Chave da coluna que junta todo mundo (ver `near_x_all`).
const ALL_KEY := "*"


## O outro time de `troop` — o argumento que `near_x` quer pra buscar inimigo.
static func enemy_team(troop: Dictionary) -> String:
	return "red" if str(troop.get("team", "")) == "blue" else "blue"


## Carimbo do índice em `game.troops` (fora do retrato, ver NetMatch._SKIP_KEYS).
const INDEX_KEY := "_nb_index"
const INDEX_GEN_KEY := "_nb_gen"


## A posição de `troop` em `game.troops` neste quadro, ou -1 se ela não estava
## na lista quando o índice foi montado (nasceu no meio do quadro). Leitura
## pura: quem chama já passou por `near_x`, que é quem valida o quadro.
static func index_of(troop: Dictionary) -> int:
	if int(troop.get(INDEX_GEN_KEY, -1)) != _gen:
		return -1
	return int(troop.get(INDEX_KEY, -1))


static func _key(team: String, lane: int) -> String:
	return "%s:%d" % [team, lane]


static func _build(game: Node2D) -> void:
	_built_gen = _gen
	_built_size = game.troops.size()
	_columns.clear()
	var buckets: Dictionary = {}
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		troop[INDEX_KEY] = index
		troop[INDEX_GEN_KEY] = _gen
		var key := _key(str(troop.get("team", "")), int(troop.get("lane", -1)))
		var x := float(troop.get("x", 0.0))
		if not buckets.has(key):
			buckets[key] = []
		(buckets[key] as Array).append([x, troop])
		if not buckets.has(ALL_KEY):
			buckets[ALL_KEY] = []
		(buckets[ALL_KEY] as Array).append([x, troop])
	for key in buckets:
		var rows: Array = buckets[key]
		rows.sort_custom(func(first, second): return float(first[0]) < float(second[0]))
		var xs := PackedFloat32Array()
		xs.resize(rows.size())
		var list: Array = []
		list.resize(rows.size())
		for index in rows.size():
			xs[index] = float(rows[index][0])
			list[index] = rows[index][1]
		_columns[key] = [xs, list]


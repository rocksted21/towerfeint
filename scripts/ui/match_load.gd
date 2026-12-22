extends RefCounted
class_name MatchLoad
## match_load.gd — porta ÚNICA pra cena2.tscn (2026-09-10, música sob
## demanda). As telas que entram E saem da partida passam por
## scenes/ui/MatchLoading.tscn. Na entrada, ele esquece menu/seleção/BUILDS;
## na saída, espera a cena2 morrer e esquece a partida antes de abrir a tela
## seguinte. Isso impede que uma tela herde arte só porque a anterior a usou.
## ver docs/notas/ui__match_load.md#cabecalho

const LOADING_SCENE := "res://scenes/ui/MatchLoading.tscn"
const MATCH_SCENE := "res://scenes/cena2.tscn"
## Mapa ILHA (ver map_island.gd): mesma porta, outra cena. A chave de obra é
## LOCAL, então o online continua sempre na cena2 — senão host e cliente
## abririam mapas diferentes.
const ISLAND_SCENE := "res://scenes/cena_ilha.tscn"

static var _destination_scene := MATCH_SCENE
static var _entering_match := true
static var _releasing_previous_match := false

## A cena da partida desta vez. Mesmo padrão das outras chaves de obra (ver
## TroopPairing._compute_active): só contra a IA.
static func match_scene() -> String:
	if MatchDebug.island_map and MatchConfig.mode == MatchConfig.Mode.AI:
		return ISLAND_SCENE
	return MATCH_SCENE


static func abrir(tree: SceneTree) -> void:
	_destination_scene = match_scene()
	_entering_match = true
	# "Jogar novamente" e REINICIAR também saem de cena2. Eles entram na
	# mesma tela de loading, mas precisam executar a limpeza de PARTIDA antes
	# da preparação da próxima; HeroSelect/Title não têm esse passivo.
	var current := tree.current_scene
	_releasing_previous_match = current != null and current.has_method("set_match_paused")
	tree.change_scene_to_file(LOADING_SCENE)


static func sair(tree: SceneTree, destination_scene: String) -> void:
	if destination_scene.is_empty():
		push_warning("MatchLoad.sair recebeu destino vazio")
		return
	_destination_scene = destination_scene
	_entering_match = false
	_releasing_previous_match = true
	tree.change_scene_to_file(LOADING_SCENE)


static func entering_match() -> bool:
	return _entering_match


static func destination_scene() -> String:
	return _destination_scene


static func releasing_previous_match() -> bool:
	return _releasing_previous_match

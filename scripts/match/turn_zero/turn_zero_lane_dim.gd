extends RefCounted
class_name TurnZeroLaneDim
## turn_zero_lane_dim.gd — ESCURECE A LANE DE COMBATE durante o TURNO ZERO
## (2026-09-05, pedido do usuário: "pra ficar mais intuitivo, vamos escurecer
## as lanes de combate nesse turno, pra mostrar que é pra construir as torres
## no local certo").
## ver docs/notas/match__turn_zero__turn_zero_lane_dim.md#cabecalho

## Os nomes que a camada do chão de combate tem em cada cena de terreno.
## ver docs/notas/match__turn_zero__turn_zero_lane_dim.md#lane-layer-names
const LANE_LAYER_NAMES := [
	"chao claro",
	"chao_claro",
	"chao baixo",
	"chao_baixo",
	"chao_marrom",
	"CHAO CIMA",
]

## Os nós que TerrainArena cria pro chão (ver terrain_arena.build).
## ver docs/notas/match__turn_zero__turn_zero_lane_dim.md#terrain-nodes
const TERRAIN_NODES := [
	"ArenaBlue", "ArenaRed", "ArenaBlueAvental", "ArenaRedAvental",
	"ArenaMeioEsq", "ArenaMeioDir",
	"AdornoBlue", "AdornoRed",
	"TerrenoHeroiBlue", "TerrenoHeroiRed", "TerrenoHeroiBlueAvental", "TerrenoHeroiRedAvental",
]

var game: Node2D

## Camada de combate -> modulate original. Guardar o valor de ANTES (em vez de
## assumir Color.WHITE) é o que deixa o usuário pintar a camada com um tom
## próprio na cena sem este módulo apagar o trabalho dele na volta.
var _original := {}

var _tween: Tween = null


func _init(match_node: Node2D) -> void:
	game = match_node


## Manda o chão de combate pra sombra. Instantâneo: quando isto roda a tela de
## abertura ainda cobre o tabuleiro inteiro, então não há transição pra ver.
func apply(tint: Color) -> void:
	_kill_tween()
	for layer in _lane_layers():
		if not _original.has(layer):
			_original[layer] = layer.modulate
		layer.modulate = _original[layer] * tint


## Devolve o chão ao normal, acendendo em `seconds`. Chamado no fim da
## preparação (TurnZeroSystem._finish).
func release(seconds: float) -> void:
	_kill_tween()
	if _original.is_empty():
		return
	if seconds <= 0.0:
		_restore_now()
		return
	_tween = game.create_tween().set_parallel(true)
	for layer in _original.keys():
		if is_instance_valid(layer):
			_tween.tween_property(layer, "modulate", _original[layer], seconds)
	_tween.chain().tween_callback(func() -> void: _original.clear())


func _restore_now() -> void:
	for layer in _original.keys():
		if is_instance_valid(layer):
			layer.modulate = _original[layer]
	_original.clear()


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


func _lane_layers() -> Array[CanvasItem]:
	return collect_lane_layers(game)


## A MESMA busca, aberta pra quem mais precisar da lane de combate (desde 2026-09-08 o…
## ver docs/notas/match__turn_zero__turn_zero_lane_dim.md#collect-lane-layers
static func collect_lane_layers(match_node: Node) -> Array[CanvasItem]:
	var found: Array[CanvasItem] = []
	for terrain_name in TERRAIN_NODES:
		var terrain := match_node.get_node_or_null(NodePath(terrain_name)) as Node
		if terrain == null:
			continue
		_collect(terrain, found)
	return found


## Varredura recursiva: a camada procurada mora um ou dois níveis abaixo da
## raiz do terreno, e a profundidade varia por cena.
static func _collect(node: Node, into: Array[CanvasItem]) -> void:
	for child in node.get_children():
		if _is_lane_layer(child.name):
			var item := child as CanvasItem
			if item != null:
				into.append(item)
				# Não desce dentro dela: as trilhas são FILHAS do chão de
				# combate e já escurecem junto, por herança de modulate.
				continue
		_collect(child, into)


## Casamento por prefixo: "chao_claro" acha "chao_claro_COMBATE". Ver a nota em
## LANE_LAYER_NAMES pro porquê.
static func _is_lane_layer(node_name: StringName) -> bool:
	var n := str(node_name)
	for known in LANE_LAYER_NAMES:
		if n.begins_with(str(known)):
			return true
	return false

extends RefCounted
class_name OrcCavePath
## orc_cave_path.gd — a TRILHA que a tropa agarrada pela Entrada da Caverna
## (ver _orc_cave_pull_one em orc_tower.gd) percorre até sumir na portinha.
## Módulo próprio desde 2026-09-08: até aqui isto morava em orc_tower.gd, que
## já passava de 700 linhas, e a trilha era uma fileira de Area2D
## ("caminho"/"caminho2"/"caminho3"/"entrada") que o usuário posicionava um a
## ver docs/notas/towers__orc_cave_path.md#cabecalho

## Nó do avental de chão da cena da torre. Era um par ("terreno_sul"/
## "terreno_norte", um por zona do mapa) até o usuário apagar os dois e deixar
## um só, 2026-09-08 — "agora temos apenas 1 node, chama terreno".
const APRON_NAME := "terreno"


## Todas as trilhas desenhadas na cena desta torre, na ordem da árvore.
## ver docs/notas/towers__orc_cave_path.md#cave-paths
static func cave_paths(tower_node: Node2D) -> Array:
	if tower_node == null:
		return []
	var out: Array = []
	for root in [tower_node.get_node_or_null(APRON_NAME), tower_node]:
		if root == null:
			continue
		for child in (root as Node).get_children():
			var path := child as Path2D
			if path != null and path.curve != null and path.curve.point_count >= 2:
				out.append(path)
		if not out.is_empty():
			return out
	return out


## A trilha cujo PRIMEIRO ponto está mais perto de `from_world` — a tropa
## agarrada entra pelo lado dela, não dá a volta na caverna.
static func _nearest_path(tower_node: Node2D, from_world: Vector2) -> Path2D:
	var best: Path2D = null
	var best_distance := INF
	for path in cave_paths(tower_node):
		var p := path as Path2D
		var start: Vector2 = p.to_global(p.curve.get_point_position(0))
		var distance := start.distance_to(from_world)
		if distance < best_distance:
			best_distance = distance
			best = p
	return best


## Posição de MUNDO da portinha: o último ponto da primeira trilha.
## ver docs/notas/towers__orc_cave_path.md#mouth-position
static func mouth_position(tower_node: Node2D, fallback: Vector2) -> Vector2:
	var paths := cave_paths(tower_node)
	if paths.is_empty():
		return fallback
	var path := paths[0] as Path2D
	return path.to_global(path.curve.get_point_position(path.curve.point_count - 1))


static func _to_cell(game: Node2D, world: Vector2) -> Vector2:
	return (world - game.ORIGIN) / game.CELL


## A curva que a tropa vai percorrer, em espaço de CÉLULA: o ponto onde ela está agora…
## ver docs/notas/towers__orc_cave_path.md#pull-curve
static func pull_curve(game: Node2D, tower_node: Node2D, from_cell: Vector2, from_world: Vector2) -> Curve2D:
	var path := _nearest_path(tower_node, from_world)
	if path == null:
		return null
	var source := path.curve
	var xf := path.global_transform
	var curve := Curve2D.new()
	# ~1/20 de célula entre amostras: trilha bem lisa, custo irrisório (a curva
	# é montada uma vez por puxão).
	curve.bake_interval = 0.05
	var first: Vector2 = _to_cell(game, xf * source.get_point_position(0))
	var lead := first - from_cell
	# Alça de saída no ponto da tropa = 1/4 do caminho até a boca da trilha:
	# entra na curva fazendo a volta, sem cotovelo.
	var lead_out := Vector2.ZERO if lead.length() <= 0.001 else lead * 0.25
	curve.add_point(from_cell, Vector2.ZERO, lead_out)
	for i in source.point_count:
		curve.add_point(
			_to_cell(game, xf * source.get_point_position(i)),
			xf.basis_xform(source.get_point_in(i)) / game.CELL,
			xf.basis_xform(source.get_point_out(i)) / game.CELL,
		)
	return curve

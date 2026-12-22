extends RefCounted
class_name EliteVolley
## elite_volley.gd — SALVA CHEIA da elite (2026-09-28). A salva sempre sai com
## o teto do nível (teste atual: 2/4/6): primeiro um tiro por inimigo no alcance, o resto
## vira PONTO (Vector2) aleatório da própria lane. Quem atira decide o que
## fazer com cada item: Dictionary = tropa, Vector2 = chão.
## ver docs/notas/towers__elite_volley.md#cabecalho
const BASELINE := preload("res://tuning/tower_baseline_tuning.tres")


static func enabled() -> bool:
	return BASELINE.elite_full_volley


## Quantos tiros a salva tem neste nível (0 = sem teto → só os alvos).
static func size_for(core: TowerSystem, cell: Vector2i) -> int:
	return BASELINE.elite_max_targets(core._tower_level(cell))


## `targets` (tropas) completado com pontos aleatórios até o teto do nível.
static func fill(game: Node2D, core: TowerSystem, cell: Vector2i, targets: Array) -> Array:
	# Array SEM tipo: o que chega costuma ser Array[Dictionary], e o duplicate
	# dele recusaria o Vector2 do chão.
	var out: Array = []
	out.append_array(targets)
	if not enabled():
		return out
	var missing := size_for(core, cell) - out.size()
	if missing <= 0:
		return out
	var cells: Array[Vector2i] = core._built_tower_range_cells(cell)
	if cells.is_empty():
		return out
	for i in missing:
		out.append(random_point(game, cells))
	return out


## Um ponto qualquer dentro de uma célula sorteada (com folga dentro dela).
static func random_point(game: Node2D, cells: Array[Vector2i]) -> Vector2:
	var picked: Vector2i = cells[randi() % cells.size()]
	var jitter := Vector2(randf_range(-0.4, 0.4), randf_range(-0.4, 0.4)) * float(game.CELL)
	return game._cell_to_pos(picked) + jitter


## Uma célula sorteada do alcance (pra quem mira célula, como a Fornalha).
static func random_cell(core: TowerSystem, cell: Vector2i) -> Vector2i:
	var cells: Array[Vector2i] = core._built_tower_range_cells(cell)
	if cells.is_empty():
		return Vector2i(-1, -1)
	return cells[randi() % cells.size()]


## O tiro caiu no chão: `hit` roda pra cada inimigo vivo dentro do raio.
static func ground_hit(game: Node2D, owner: String, point: Vector2, hit: Callable) -> void:
	var radius := BASELINE.elite_ground_hit_radius * float(game.CELL)
	for troop in game.troops.duplicate():
		if str(troop.get("team", "")) == owner or game.troop_system._group_count(troop) <= 0:
			continue
		if str(troop.get("outro", "")) != "":
			continue
		if game.troop_system._troop_world_position(troop).distance_to(point) <= radius:
			hit.call(troop)

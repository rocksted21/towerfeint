extends RefCounted
class_name RitualTargeting
## ritual_targeting.gd — pedaço de ritual_system.gd (quebra de 2026-09-08):
## achar célula (onde o herói para pra construir/interromper), footprint da
## torre, e traduzir um clique em alvo de INTERROMPER.
var game: Node2D

func _init(match_node: Node2D) -> void:
	game = match_node

func _has_blue_project_at(cell: Vector2i) -> bool:
	return (not game.blue_project.is_empty() and game.blue_project.target == cell) or (not game.blue_paused_project.is_empty() and game.blue_paused_project.target == cell)

func _is_feint_target(cell: Vector2i, team: String) -> bool:
	# Blefe de CONSTRUÇÃO só vale no PRÓPRIO lado do time: azul constrói até
	# a coluna 4, vermelho a partir da 6.
	var own_build_side: bool = game.in_build_zone_x(cell.x, team)
	return _has_enemy_project_at(cell, team) or (game.towers.has(cell) and game.towers[cell] != team) or (game.towers.get(cell, "") == team and game.tower_system._tower_level(cell) < 3) or (own_build_side and game.tower_system._is_tower_cell(cell) and not game.towers.has(cell) and not game.tower_footprint_owner.has(cell))

## Traduz a célula CLICADA no alvo real de um INTERROMPER, ou (-1,-1) se não dá pra…
## ver docs/notas/rituals__ritual_targeting.md#interrupt-target-for-cell
func interrupt_target_for_cell(cell: Vector2i, team: String) -> Vector2i:
	if _has_enemy_project_at(cell, team):
		return cell
	var enemy := "red" if team == "blue" else "blue"
	if cell != game._hero_cell(enemy):
		return Vector2i(-1, -1)
	return interrupt_default_target(team)

## O ÚNICO ritual do inimigo que dá pra cancelar agora — (-1,-1) quando não há nenhum.
## ver docs/notas/rituals__ritual_targeting.md#interrupt-default-target
func interrupt_default_target(team: String) -> Vector2i:
	var enemy := "red" if team == "blue" else "blue"
	for project in [game.ritual_system._project(enemy), game.ritual_system._paused_project(enemy)]:
		if project.is_empty() or str(project.get("type", "")) == "interrupt":
			continue
		return project.target
	return Vector2i(-1, -1)

func _has_enemy_project_at(cell: Vector2i, team: String) -> bool:
	var enemy: Dictionary = game.red_project if team == "blue" else game.blue_project
	var enemy_paused: Dictionary = game.red_paused_project if team == "blue" else game.blue_paused_project
	return (not enemy.is_empty() and enemy.target == cell and enemy.type != "interrupt") or (not enemy_paused.is_empty() and enemy_paused.target == cell and enemy_paused.type != "interrupt")

## `target` normalmente é a célula-âncora (topo-esquerda) do footprint.
## ver docs/notas/rituals__ritual_targeting.md#hero-near
func _hero_near(team: String, target: Vector2i, slot: String = "", reach: int = 1) -> bool:
	var hero: Vector2i = game._hero_cell(team)
	for cell in _footprint_cells_for_target(target, slot):
		if hero == cell:
			return true
		if reach <= 1:
			if hero.distance_squared_to(cell) == 1:
				return true
		elif absi(hero.x - cell.x) <= reach and absi(hero.y - cell.y) <= reach:
			return true
	return false

## Onde o herói para pra INTERROMPER quando dá pra ficar UM DO LADO DO OUTRO com o…
## ver docs/notas/rituals__ritual_targeting.md#find-interrupt-duel-cell
func _find_interrupt_duel_cell(team: String, order: Dictionary) -> Vector2i:
	var enemy := "red" if team == "blue" else "blue"
	var footprint := _order_footprint_cells(order)
	if footprint.is_empty():
		return Vector2i(-1, -1)
	var footprint_set := {}
	for c in footprint:
		footprint_set[c] = true
	var enemy_cell: Vector2i = game._hero_cell(enemy)
	# O inimigo tem que estar mesmo plantado no ritual. Se ele ainda está a
	# caminho (ou é um ritual pausado, sem ninguém ali), "ao lado dele" não
	# quer dizer nada — cai no caminho do flanco da torre.
	if not _within_reach(enemy_cell, footprint, 2):
		return Vector2i(-1, -1)
	var home_dir: int = -1 if team == "blue" else 1
	var target: Vector2i = order.get("target", Vector2i(-1, -1))
	var best := Vector2i(-1, -1)
	var best_score := 1.0e20
	var column_tuning: RitualColumnTuning = game.ritual_system.COLUMN_TUNING
	for side in [home_dir, -home_dir]:
		for step in range(1, column_tuning.duel_max_steps + 1):
			var cell := Vector2i(enemy_cell.x + side * step, enemy_cell.y)
			if footprint_set.has(cell):
				continue
			if not game._valid_cell(cell) or _cell_reserved_by_other_hero(cell, team):
				continue
			if not _within_reach(cell, footprint, 2):
				continue
			var score := float(step) * column_tuning.duel_step_cost
			if side != home_dir:
				score += column_tuning.duel_wrong_side_cost
			score += game.ritual_system.RitualColumn.stand_cost(game, team, cell, footprint, target)
			if score < best_score:
				best_score = score
				best = cell
	return best

## `cell` encosta em alguma parte do corpo da torre dentro de `reach`? Mesma
## régua de _hero_near, mas sobre uma célula qualquer.
func _within_reach(cell: Vector2i, footprint: Array[Vector2i], reach: int) -> bool:
	for body in footprint:
		if absi(cell.x - body.x) <= reach and absi(cell.y - body.y) <= reach:
			return true
	return false

func _find_interrupt_stand_cell(team: String, order: Dictionary) -> Vector2i:
	# SEMPRE DE LADO (2026-09-17): um do lado do outro primeiro, senão o
	# flanco da torre (até 2 passos, em cima de torre vizinha se preciso).
	# Não existe mais interromper por cima nem por baixo — sem célula
	# lateral, a ordem não é aceita (order_planning/ai_brain já tratam).
	# ver docs/notas/rituals__ritual_targeting.md#find-interrupt-stand-cell
	var duel := _find_interrupt_duel_cell(team, order)
	if duel != Vector2i(-1, -1):
		return duel
	return _find_interrupt_side_cell(team, order)

## Coluna central (grade) de um conjunto de células de footprint.
func _footprint_center_x(footprint: Array[Vector2i]) -> float:
	if footprint.is_empty():
		return 0.0
	var min_x := 9999
	var max_x := -9999
	for cell in footprint:
		min_x = mini(min_x, cell.x)
		max_x = maxi(max_x, cell.x)
	return (float(min_x) + float(max_x)) * 0.5

func _footprint_cells_for_target(target: Vector2i, slot: String = "") -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell in game.tower_footprint_owner:
		if game.tower_footprint_owner[cell] == target:
			cells.append(cell)
	if not cells.is_empty():
		return cells
	if not slot.is_empty():
		return game.tower_system._tower_footprint_cells(target, slot)
	cells.append(target)
	return cells

func _order_requires_adjacent_cell(order: Dictionary) -> bool:
	return order.has("target") and order.type in ["tower", "feint", "upgrade", "resume", "capture", "profane", "feint_capture", "feint_profane", "feint_upgrade", "interrupt", "hero_anthem", "sell", "feint_sell", "send", "feint_send", "assault"]

## Todas as células que compõem a torre daquela ordem: pra uma construção nova, o…
## ver docs/notas/rituals__ritual_targeting.md#order-footprint-cells
func _order_footprint_cells(order: Dictionary) -> Array[Vector2i]:
	# "tower" e o FEINT DE CONSTRUÇÃO (type "feint" COM slot) caem no
	# footprint do arquétipo ancorado no alvo — os dois plantam num espaço
	# vazio, sem torre registrada.
	if order.type == "tower" or (order.type == "feint" and not str(order.get("slot", "")).is_empty()):
		return game.tower_system._tower_footprint_cells(order.target, str(order.get("slot", "")))
	# INTERROMPER: o corpo que importa é o do RITUAL DA VÍTIMA, não o da ordem — ela só…
	# ver docs/notas/rituals__ritual_targeting.md#bloco-6
	if order.type == "interrupt":
		for victim in ["blue", "red"]:
			var ritual: Dictionary = game.ritual_system._project(victim)
			if not ritual.is_empty() and ritual.get("target", Vector2i(-1, -1)) == order.target:
				return _footprint_cells_for_target(order.target, str(ritual.get("slot", "")))
	var owned: Array[Vector2i] = []
	for cell in game.tower_footprint_owner:
		if game.tower_footprint_owner[cell] == order.target:
			owned.append(cell)
	if owned.is_empty():
		owned.append(order.target)
	return owned

## A CÉLULA DE ONDE ELE SAIU (ver `stand_cell` em ritual_orders.start_project).
## ver docs/notas/rituals__ritual_targeting.md#stand-cell-for-order
func _stand_cell_for_order(team: String, order: Dictionary) -> Vector2i:
	if str(order.get("type", "")) != "resume":
		return Vector2i(-1, -1)
	var paused: Dictionary = game.ritual_system._paused_project(team)
	if paused.is_empty() or paused.get("target", Vector2i(-1, -1)) != order.get("target", Vector2i(-2, -2)):
		return Vector2i(-1, -1)
	var cell: Vector2i = paused.get("stand_cell", Vector2i(-1, -1))
	if cell == Vector2i(-1, -1) or not game._valid_cell(cell):
		return Vector2i(-1, -1)
	if game.towers.has(cell) or game.tower_footprint_owner.has(cell) or _cell_reserved_by_other_hero(cell, team):
		return Vector2i(-1, -1)
	# O footprint é o do RITUAL PAUSADO, não o da ordem de retomar: uma torre
	# ainda por erguer não está em tower_footprint_owner, e é o `slot`
	# guardado no projeto que diz o tamanho dela.
	var footprint := _order_footprint_cells({
		"type": str(paused.get("type", "resume")),
		"target": paused.target,
		"slot": str(paused.get("slot", "")),
	})
	# Pode ter CRESCIDO enquanto ele esteve fora (evolução, torre nova
	# colada): se a célula virou corpo de torre, ou deixou de encostar nela,
	# não serve.
	var touches := false
	for body_cell in footprint:
		if cell == body_cell:
			return Vector2i(-1, -1)
		if cell.distance_squared_to(body_cell) == 1:
			touches = true
	return cell if touches else Vector2i(-1, -1)

func _find_free_adjacent_cell(team: String, order: Dictionary) -> Vector2i:
	# O ritual acontece ao lado da torre, nunca embaixo dela.
	# ver docs/notas/rituals__ritual_targeting.md#footprint
	var footprint := _order_footprint_cells(order)
	var footprint_set := {}
	for cell in footprint:
		footprint_set[cell] = true
	var target: Vector2i = order.get("target", Vector2i(-1, -1))
	var center_x := _footprint_center_x(footprint)
	var best := Vector2i(-1, -1)
	var best_score := 1.0e20
	var column_tuning: RitualColumnTuning = game.ritual_system.COLUMN_TUNING
	var neutral_capture: bool = target == game.neutral_tower_cell and str(order.get("type", "")) in ["capture", "feint_capture"]
	var preferred_x: float = center_x
	if neutral_capture:
		# A forja fica entre as duas bases. Alinha a interação no seu eixo;
		# sem este peso, a célula livre mais próxima pode ser a torre rival.
		# Se ambos disputam, a reserva do outro herói faz o segundo escolher
		# a célula vertical livre mais próxima desse mesmo eixo.
		preferred_x = center_x
	for body_cell in footprint:
		for cell in [body_cell + Vector2i.LEFT, body_cell + Vector2i.RIGHT, body_cell + Vector2i.UP, body_cell + Vector2i.DOWN]:
			if footprint_set.has(cell):
				continue
			# Torre vizinha e lane entram na disputa: quem cobra é stand_cost
			# (tower_cell_cost / lane_cell_cost), e a célula livre do platô
			# ganha sempre que existir.
			if not game._valid_cell(cell) or _cell_reserved_by_other_hero(cell, team):
				continue
			# Heróis não podem ocupar uma torre (em especial a torre inimiga
			# encostada na forja neutra).
			if game.towers.has(cell) or game.tower_footprint_owner.has(cell):
				continue
			var score := absf(float(cell.x) - center_x) * column_tuning.side_cell_cost + float(game._hero_cell(team).distance_squared_to(cell))
			if neutral_capture:
				score += absf(float(cell.x) - preferred_x) * 10000.0
				# Prefere ficar abaixo da construção central, mantendo a mesma
				# posição de referência quando dois jogadores chegam à disputa.
				if cell.y < body_cell.y:
					score += 100.0
			score += game.ritual_system.RitualColumn.stand_cost(game, team, cell, footprint, target)
			if score < best_score:
				best = cell
				best_score = score
	return best

## Célula livre no FLANCO da torre, preferindo o lado de onde o herói vem — assim a…
## ver docs/notas/rituals__ritual_targeting.md#find-interrupt-side-cell
func _find_interrupt_side_cell(team: String, order: Dictionary) -> Vector2i:
	var footprint := _order_footprint_cells(order)
	var footprint_set := {}
	for c in footprint:
		footprint_set[c] = true
	var target: Vector2i = order.get("target", Vector2i(-1, -1))
	var hero_cell: Vector2i = game._hero_cell(team)
	var best := Vector2i(-1, -1)
	var best_score := 1.0e20
	var column_tuning: RitualColumnTuning = game.ritual_system.COLUMN_TUNING
	for body_cell in footprint:
		# Até 2 passos pro lado (reach 2 de _resolve_interrupt_order): o
		# passo 2 livre ganha da torre vizinha no passo 1 porque
		# tower_cell_cost >> duel_step_cost.
		for step in range(1, 3):
			for side in [-1, 1]:
				var cell := body_cell + Vector2i(side * step, 0)
				if footprint_set.has(cell):
					continue
				if not game._valid_cell(cell) or _cell_reserved_by_other_hero(cell, team):
					continue
				# X pesa 10x: primeiro o LADO certo (o de onde ele vem), e só
				# depois, entre as células daquele lado, a fileira mais perto.
				var score := float(absi(hero_cell.x - cell.x)) * 10.0 + float(absi(hero_cell.y - cell.y))
				score += float(step - 1) * column_tuning.duel_step_cost
				score += game.ritual_system.RitualColumn.stand_cost(game, team, cell, footprint, target)
				if score < best_score:
					best = cell
					best_score = score
	return best

func _cell_reserved_by_other_hero(cell: Vector2i, team: String) -> bool:
	var other_team := "red" if team == "blue" else "blue"
	var path: Array[Vector2i] = game.red_path if other_team == "red" else game.blue_path
	var other_position: Vector2i = game._hero_cell(other_team)
	if not path.is_empty():
		other_position = path.back()
	return cell == other_position

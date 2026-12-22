extends RefCounted
## coach_ai_mirror.gd — na partida guiada a IA ergue a torre na MESMA metade do
## campo que o jogador, pra tropa dela cruzar com a dele e o novato ver o
## combate (pedido do usuário 2026-09-23). Vale enquanto a aula não acabou;
## depois a IA volta a escolher a fileira sozinha.
## Lido por RitualAI._ai_tower_build_forced_rows (IA fácil e difícil passam por lá).


## As fileiras de pé em que a IA pode construir agora. Vazio = sem restrição.
## A fileira mais perto da torre do jogador vem primeiro.
static func forced_rows(game) -> Array[int]:
	var rows: Array[int] = []
	if game == null or not MatchConfig.first_match_coached:
		return rows
	var coach = game.first_match_coach
	if coach == null or coach.coach_finished():
		return rows
	var cell := _player_tower_cell(game)
	if cell.y < 0:
		return rows
	var sorted: Array = game.tower_rows.duplicate()
	sorted.sort()
	if sorted.size() < 4:
		return rows
	# Zona NORTE = as duas fileiras de cima (mesma régua do build_call_plaque).
	var north_edge := int(sorted[1])
	var north := cell.y <= north_edge
	for row in sorted:
		if (int(row) <= north_edge) == north:
			rows.append(int(row))
	rows.sort_custom(func(a: int, b: int) -> bool:
		return absi(a - cell.y) < absi(b - cell.y))
	return rows


## A torre do jogador que a IA espelha: a ordem desta virada primeiro (a IA
## decide no commit, antes da ordem azul ser consumida), senão a obra em
## andamento, senão a 1ª torre já erguida.
static func _player_tower_cell(game) -> Vector2i:
	var team: String = game._local_build_team()
	var pools: Array = [game.queued_order]
	if team == "blue":
		pools.append_array([game.blue_active, game.blue_project])
	else:
		pools.append_array([game.red_active, game.red_project])
	for order in pools:
		if order.is_empty() or str(order.get("type", "")) != "tower":
			continue
		var target = order.get("target", Vector2i(-1, -1))
		if target is Vector2i and target.y >= 0:
			return target
	for cell in game.towers:
		if game.towers[cell] == team and cell != game.neutral_tower_cell:
			return cell
	return Vector2i(-1, -1)

extends RefCounted
class_name AIBrain
## ai_brain.gd — a IA da dificuldade DIFÍCIL (2026-08-30).
## ver docs/notas/rituals__ai_brain.md#cabecalho

var game: Node2D

const RecordingScript := preload("res://scripts/rituals/recording_script.gd")

# ─── TEMPERAMENTO ──────────────────────────────────────────────────────────…
# ver docs/notas/rituals__ai_brain.md#aggression
var aggression := 1.0
var patience := 1.0
var noise := 0.10

# ─── MEMÓRIA CURTA (expira sozinha em poucas viradas — NÃO é estatística
# acumulada, ver o comentário grande lá em cima) ────────────────────────────
var last_feint_beat := -99
var last_feint_target := Vector2i(-1, -1)
var last_wave_beat := -99
var last_action_type := ""
## Leituras públicas do adversário: quando ele morde um ritual vermelho, a IA
## fica mais disposta a oferecer outra isca nas próximas viradas.
var player_interrupts_seen := 0
var last_player_interrupt_beat := -99

## O alvo (e a virada) do último ritual REAL dela que foi cancelado.
## ver docs/notas/rituals__ai_brain.md#last-interrupted-target
var last_interrupted_target := Vector2i(-1, -1)
var last_interrupted_beat := -99
## Só pra depuração/status: o que ela estava esperando comprar quando decidiu
## guardar a virada.
var saving_for := ""

## Prioridade mínima pra ela LARGAR um ritual já em andamento e sair pra fazer outra…
## ver docs/notas/rituals__ai_brain.md#commitment-base
const COMMITMENT_BASE := 58.0
const COMMITMENT_PER_TICK := 22.0

## Nota mínima pra um blefe entrar na lista (ver _add_feint_options).
## ver docs/notas/rituals__ai_brain.md#feint-min-score
const FEINT_MIN_SCORE := 20.0

## Nota mínima pra uma WAVE entrar na lista.
## ver docs/notas/rituals__ai_brain.md#wave-min-score
const WAVE_MIN_SCORE := 26.0

func _init(match_node: Node2D) -> void:
	game = match_node
	aggression = randf_range(0.85, 1.20)
	patience = randf_range(0.80, 1.20)
	noise = randf_range(0.07, 0.14)


# ═══════════════════════════════════════════════════════════════════════════
#  ENTRADA PRINCIPAL
# ═══════════════════════════════════════════════════════════════════════════

## Chamada por ritual_system._choose_enemy_order quando a dificuldade é
## DIFÍCIL. Devolve a ordem escolhida, ou {} pra passar a vez (guardando ouro).
func choose_order() -> Dictionary:
	var board: Dictionary = _read_board()
	var options: Array[Dictionary] = []
	_add_build_options(options, board)
	_add_upgrade_options(options, board)
	_add_capture_options(options, board)
	# PROFANAR não faz mais parte da partida. O módulo antigo ainda existe para
	# compatibilidade de saves/rede, mas o PC não o considera nem o blefa.
	_add_send_options(options, board)
	_add_sell_options(options, board)
	_add_interrupt_options(options, board)
	# WAVE saiu do repertório da IA (pedido do usuário 2026-08-30): não é uma ação que o…
	# ver docs/notas/rituals__ai_brain.md#bloco-7
	_add_event_options(options, board)
	# Blefe entra por último de propósito: ele COPIA o melhor lance real dela
	# (ver _add_feint_options) — uma mentira só convence se for exatamente a
	# jogada que ela faria de verdade agora.
	_add_feint_options(options, board)
	if options.is_empty():
		return {}
	# Ruído por cima da nota crua: duas situações idênticas não devolvem sempre
	# a mesma jogada, e lances de nota parecida se revezam sozinhos.
	for option in options:
		option["score"] = float(option["score"]) * (1.0 + randf_range(-noise, noise))
	options.sort_custom(func(a, b): return float(a["score"]) > float(b["score"]))
	# Ela está no meio de um ritual? Então o novo lance precisa valer mais do
	# que terminar o que já começou.
	var floor_score: float = _commitment(board)
	var casting: bool = not game.red_project.is_empty()
	var best_affordable: Dictionary = {}
	var best_future: Dictionary = {}
	for option in options:
		var cost: int = int(option["cost"])
		var order_type: String = str(option["order"].get("type", ""))
		if casting and not _allowed_while_casting(order_type):
			continue
		# WAVE não tira o herói do lugar (ver ritual_system._begin_order: ela resolve na hora…
		# ver docs/notas/rituals__ai_brain.md#toll
		var toll: float = 0.0 if order_type == "wave" else floor_score
		if float(option["score"]) < toll:
			continue
		if cost <= int(board["gold"]):
			if best_affordable.is_empty() and _order_is_placeable(option["order"]):
				best_affordable = option
		elif best_future.is_empty():
			best_future = option
		if not best_affordable.is_empty() and not best_future.is_empty():
			break
	if best_affordable.is_empty():
		return {}
	if not best_future.is_empty() and _worth_saving(best_affordable, best_future, board):
		saving_for = str(best_future.get("tag", ""))
		return {}
	saving_for = ""
	var chosen: Dictionary = best_affordable["order"]
	last_action_type = str(chosen.get("type", ""))
	if last_action_type == "tower":
		game.red_last_tower_action = "build"
	elif last_action_type == "upgrade":
		game.red_last_tower_action = "upgrade"
	if last_action_type == "wave":
		last_wave_beat = int(game.beat)
	if str(last_action_type).begins_with("feint"):
		last_feint_beat = int(game.beat)
		last_feint_target = chosen.get("target", Vector2i(-1, -1))
	return chosen


## Vale mais esperar? Só quando falta POUCO (a conta é em viradas de renda) e o lance…
## ver docs/notas/rituals__ai_brain.md#worth-saving
func _worth_saving(affordable: Dictionary, future: Dictionary, board: Dictionary) -> bool:
	var missing: int = int(future["cost"]) - int(board["gold"])
	var income: int = maxi(int(board["income"]), 1)
	var waits: int = int(ceil(float(missing) / float(income)))
	if waits > 3:
		return false
	if float(board["danger"]) > 0.55:
		return false
	var discount: float = pow(0.76, float(waits))
	return float(future["score"]) * discount * patience > float(affordable["score"]) * 1.06


## Nota mínima pra ela abandonar/pausar o ritual que já está canalizando. Sem
## ritual em andamento, é 0 (qualquer lance serve).
func _commitment(board: Dictionary) -> float:
	var project: Dictionary = game.red_project
	if project.is_empty():
		return 0.0
	return COMMITMENT_BASE + COMMITMENT_PER_TICK * float(project.get("progress", 0.0))


## Que tipo de lance pode tirar o herói de um ritual JÁ EM ANDAMENTO.
## ver docs/notas/rituals__ai_brain.md#allowed-while-casting
func _allowed_while_casting(order_type: String) -> bool:
	return order_type == "interrupt" or order_type == "move" or order_type == "wave"


## A ordem cabe fisicamente? Ritual precisa de uma célula livre colada no alvo;
## sem isso _begin_order devolve false, o ouro é estornado e a virada é
## queimada num "SEM ESPAÇO". Filtrar aqui é mais barato que pagar pra ver.
func _order_is_placeable(order: Dictionary) -> bool:
	var ritual: RitualSystem = game.ritual_system
	if str(order.get("type", "")) == "interrupt":
		return ritual._find_interrupt_stand_cell("red", order) != Vector2i(-1, -1)
	if not ritual._order_requires_adjacent_cell(order):
		return true
	return ritual._find_free_adjacent_cell("red", order) != Vector2i(-1, -1)


# ═══════════════════════════════════════════════════════════════════════════ CRENÇAS…
# ver docs/notas/rituals__ai_brain.md#bloco-11

## Chance assumida de blefe no ritual azul. Ir ao baú com um projeto vivo é
## prova pública de que ele é real: FeintLock impede essa saída para blefes.
func bluff_belief() -> float:
	# MENTIR fora: toda obra é de verdade (ver game.feint_off).
	if game.feint_off():
		return 0.0
	var chest = game.ult_chest
	if chest != null and chest.live() and bool(chest.claims.get("blue", false)) and not game.blue_project.is_empty():
		return 0.0
	return 0.22

## Chance do jogador morder um ritual vermelho. Carga disponível e mordidas
## anteriores são informação visível na mesa, não leitura de ordem secreta.
func interrupt_rate() -> float:
	var rate := 0.12
	if game.interrupt_charges != null and game.interrupt_charges.can_spend("blue"):
		rate = 0.38
	if int(game.beat) - last_player_interrupt_beat <= 7:
		rate += 0.16
	rate += minf(float(player_interrupts_seen) * 0.035, 0.14)
	return clampf(rate, 0.08, 0.72)


## Chamada pelo ritual_system quando é ELA (não o azul) quem acaba de ser interrompida…
## ver docs/notas/rituals__ai_brain.md#note-own-ritual-interrupted
func note_own_ritual_interrupted(target: Vector2i) -> void:
	last_interrupted_target = target
	last_interrupted_beat = int(game.beat)
	player_interrupts_seen += 1
	last_player_interrupt_beat = int(game.beat)

## O alvo já levou um INTERROMPER dela há pouco?
## ver docs/notas/rituals__ai_brain.md#recently-interrupted-here
func _recently_interrupted_here(target: Vector2i) -> bool:
	return target == last_interrupted_target and int(game.beat) - last_interrupted_beat <= 6


# ═══════════════════════════════════════════════════════════════════════════
#  LEITURA DO TABULEIRO
# ═══════════════════════════════════════════════════════════════════════════

func _read_board() -> Dictionary:
	var front: Dictionary = _front_stats()
	var my_towers: Array[Vector2i] = []
	var enemy_towers: Array[Vector2i] = []
	for cell in game.towers:
		var owner: String = str(game.towers[cell])
		if owner == "red":
			my_towers.append(cell)
		elif owner == "blue":
			enemy_towers.append(cell)
	var income: int = int(game.TURN_INCOME)
	if not bool(game.wide_central_lane):
		income += int(game.AI_INCOME_BONUS)
	return {
		"gold": _spendable_gold(),
		"enemy_gold": int(game.blue_gold),
		"income": income,
		"beat": int(game.beat),
		"my_towers": my_towers,
		"enemy_towers": enemy_towers,
		# clampf porque as duas notas que leem isto multiplicam por (1 - razão):
		# um núcleo acima do máximo (partida de teste, evento futuro que cure)
		# viraria número negativo gigante e desligaria ações de pressão em silêncio.
		"my_core": clampf(float(game.red_core) / float(game.CORE_MAX_HP), 0.0, 1.0),
		"enemy_core": clampf(float(game.blue_core) / float(game.CORE_MAX_HP), 0.0, 1.0),
		# 0 = nenhuma tropa azul saiu de casa, 1 = elas estão encostando no
		# núcleo vermelho.
		"danger": float(front["danger"]),
		# O espelho: o quanto o exército DELA já avançou no campo inimigo.
		"push": float(front["push"]),
		"body_delta": int(front["body_delta"]),
		"red_bodies": int(front["red_bodies"]),
		"blue_bodies": int(front["blue_bodies"]),
		"blue_view": _blue_public_project(),
	}


## Ouro que ela pode COMPROMETER agora. Mesma regra da IA fácil (ver
## ritual_system._ai_spendable_gold): o custo de um INTERROMPER pendente já está
## prometido e não pode ser reoferecido a outra ordem.
func _spendable_gold() -> int:
	return game.ritual_system._ai_spendable_gold()


## Onde estão os corpos e até onde cada lado já empurrou. Azul marcha pro x
## crescente (núcleo vermelho em x >= COLS), vermelho pro x decrescente
## (núcleo azul em x < 0) — ver TroopMovement._move_troops.
func _front_stats() -> Dictionary:
	var blue_front := 0.0
	var red_front := float(game.COLS)
	var blue_bodies := 0
	var red_bodies := 0
	for troop in game.troops:
		var members: int = int(game.troop_system._group_count(troop))
		if members <= 0:
			continue
		var pos_x: float = float(troop.get("x", 0.0))
		if str(troop.get("team", "")) == "blue":
			blue_bodies += members
			blue_front = maxf(blue_front, pos_x)
		else:
			red_bodies += members
			red_front = minf(red_front, pos_x)
	return {
		"danger": clampf(blue_front / float(game.COLS), 0.0, 1.0),
		"push": clampf(1.0 - red_front / float(game.COLS), 0.0, 1.0),
		"body_delta": red_bodies - blue_bodies,
		"red_bodies": red_bodies,
		"blue_bodies": blue_bodies,
	}


## O ritual azul COMO O JOGO MOSTRA — ver a "regra de jogo limpo" no topo.
## ver docs/notas/rituals__ai_brain.md#blue-public-project
func _blue_public_project() -> Dictionary:
	var project: Dictionary = game.blue_project
	if project.is_empty():
		return {}
	var raw: String = str(project.get("type", ""))
	var public_type := raw
	if raw == "feint":
		public_type = "tower"
	elif raw.begins_with("feint_"):
		public_type = raw.substr(6)
	return {
		"type": public_type,
		"target": project.get("target", Vector2i(-1, -1)),
		"progress": float(project.get("progress", 0.0)),
		"slot": str(project.get("slot", "")),
		"contest_winner": bool(project.get("contest_winner", false)),
	}


## O quanto a fileira `row` (a linha que a torre MIRA, ver game.tower_feeder_row)
## alimenta o lado do campo que está pegando fogo. 0.5 = tanto faz, 1.0 = é
## exatamente ali que a briga está.
func _row_need(row: int) -> float:
	if bool(game.wide_central_lane):
		# Norte é QUALQUER fileira acima do campo — a zona tem duas.
		var north := row < int(game.FIELD_LANE)
		var top_pressure := float(game.tower_system._ai_field_half_pressure(true))
		var bottom_pressure := float(game.tower_system._ai_field_half_pressure(false))
		var total := top_pressure + bottom_pressure
		if total <= 0.0:
			return 0.5
		return (top_pressure if north else bottom_pressure) / total
	var pool: Array = game.tower_system._tower_reinforcement_lane_pool(row)
	if pool.is_empty():
		return 0.5
	var pressure := float(game.tower_system._ai_lane_pressure(int(pool[0])))
	return clampf(0.5 + pressure / 8.0, 0.0, 1.0)


## As linhas de zona que ela pode mirar ao construir neste mapa. No mapa de
## lanes largas são as duas zonas (norte/sul); no clássico as duas linhas
## coladas ao centro, mais a linha de cada flanco que o mapa tenha aberto.
func _buildable_foot_rows() -> Array[int]:
	var test_rows: Array[int] = game.ritual_ai._ai_tower_build_forced_rows()
	if not test_rows.is_empty():
		return test_rows
	var rows: Array[int] = []
	if bool(game.wide_central_lane):
		# As 4 fileiras, não as 2 de dentro: cada uma alimenta uma faixa
		# própria do campo (ver scripts/troops/march_band.gd).
		for row in game.tower_rows:
			rows.append(int(row))
		return rows
	rows.append(2)
	rows.append(5)
	if bool(game.footer_lane_active):
		rows.append(int(game.FOOTER_FEEDER_ROW))
	if bool(game.top_lane_active):
		rows.append(int(game.TOP_FEEDER_ROW))
	return rows


# ═══════════════════════════════════════════════════════════════════════════
#  OS LANCES E SUAS NOTAS
# ═══════════════════════════════════════════════════════════════════════════

## CONSTRUIR. Uma opção por (arquétipo x zona) que couber.
## ver docs/notas/rituals__ai_brain.md#add-build-options
func _add_build_options(options: Array[Dictionary], board: Dictionary) -> void:
	if not game.ritual_ai._ai_tower_build_allowed_this_turn():
		return
	var owned: int = int(board["my_towers"].size())
	var owned_slots: Dictionary = {}
	# Quantas torres ela JÁ TEM de cada arquétipo — diferente de `owned` (o total…
	# ver docs/notas/rituals__ai_brain.md#slot-counts
	var slot_counts: Dictionary = {}
	for cell in board["my_towers"]:
		var owned_slot: String = game.tower_system._tower_slot(cell)
		owned_slots[owned_slot] = true
		slot_counts[owned_slot] = int(slot_counts.get(owned_slot, 0)) + 1
	var build_rows: Array[int] = _buildable_foot_rows()
	# 1ª TORRE SORTEADA: sem torre no chão, a fileira não lê a pressão (que no
	# 1º turno é só a tropa da torre inicial do jogador). ver RitualAI.opening_row
	var opening_row: int = -1
	if owned == 0 and game.ritual_ai._ai_tower_build_forced_rows().is_empty():
		opening_row = game.ritual_ai.opening_row(build_rows)
	var fullest_row_count := 0
	for row in build_rows:
		fullest_row_count = maxi(fullest_row_count, game.tower_system._row_tower_count("red", row))
	for slot in ["melee_base", "melee_especial", "alcance", "especial"]:
		if not game.ritual_ai._ai_tower_slot_allowed(slot):
			continue
		var cost: int = int(game.tower_system._tower_cost_for_slot(slot))
		for foot_row in build_rows:
			var forced: Array = [foot_row]
			var anchor: Vector2i = game.tower_system._find_ai_tower_anchor(slot, forced)
			if anchor.x < 0:
				continue
			# _find_ai_tower_anchor deixa a linha mirada em game.ai_tower_feeder_row;
			# lê AGORA, porque a próxima chamada do laço já sobrescreve.
			var feeder_row: int = int(game.ai_tower_feeder_row)
			var score := 52.0
			if owned < 2:
				score += 30.0
			elif owned < 4:
				score += 14.0
			else:
				score -= 7.0 * float(owned - 4)
			if not owned_slots.has(slot):
				score += 9.0
			else:
				# Cada CÓPIA a mais do mesmo arquétipo rende cada vez menos — a 2ª melee_base ainda…
				# ver docs/notas/rituals__ai_brain.md#bloco-17
				score -= 20.0 * float(slot_counts.get(slot, 0))
			# Alcance/especial são caras e lentas de pagar: só depois que a
			# economia engrenou elas valem mais que uma melee a mais no chão.
			if (slot == "alcance" or slot == "especial") and int(board["beat"]) < 8:
				score -= 13.0
			if opening_row >= 0:
				score += 40.0 if foot_row == opening_row else 0.0
			else:
				score += 26.0 * (_row_need(feeder_row) - 0.5)
			# Espalha construções pelas lanes antes de empilhar torres na mesma
			# fileira. A pressão continua influenciando, mas com margem suficiente
			# para evitar que o desempate aleatório concentre tudo em uma lane.
			var row_towers: int = game.tower_system._row_tower_count("red", feeder_row)
			score += 35.0 * float(fullest_row_count - row_towers)
			score += 20.0 * float(board["danger"])
			score -= 0.35 * float(cost - 30)
			if last_action_type == "tower":
				score -= 5.0
			# O jogador acabou de interromper bem aqui: insistir na CÉLULA
			# EXATA é o padrão mais fácil de explorar (planta o herói do lado
			# e nunca mais sai). Ela ainda constrói — só não NESTE quadrado.
			if _recently_interrupted_here(anchor):
				score -= 45.0
			options.append({
				"score": score,
				"cost": cost,
				"tag": "construir %s" % slot,
				"order": {
					"type": "tower",
					"target": anchor,
					"cost": cost,
					"slot": slot,
					"feeder_row": feeder_row,
				},
			})


## EVOLUIR. Uma opção por torre vermelha abaixo do nível 3. Ela prefere subir a
## torre que está no lado quente do campo, e evita aprofundar enquanto o
## tabuleiro dela ainda está vazio (espalhar primeiro vale mais).
func _add_upgrade_options(options: Array[Dictionary], board: Dictionary) -> void:
	if MatchDebug.ai_attack_defense_only:
		return
	if game.ritual_ai._elite_porrada_test_active() and not game.ritual_ai._ai_tower_build_allowed_this_turn():
		return
	var owned: int = int(board["my_towers"].size())
	for cell in board["my_towers"]:
		# O Altar central sobe de nível sozinho em turnos fixos (ver
		# game.NEUTRAL_TOWER_EVOLVE_BEATS) — pagar upgrade nele seria jogar
		# ouro fora.
		if cell == game.neutral_tower_cell:
			continue
		var level: int = int(game.tower_system._tower_level(cell))
		if level >= 3:
			continue
		var cost: int = int(game.tower_system._tower_upgrade_cost(cell))
		var feeder_row: int = int(game.tower_feeder_row.get(cell, cell.y))
		# Base subiu de 46 pra 58 e o corte por tabuleiro ainda vazio (`owned < 3`) ficou…
		# ver docs/notas/rituals__ai_brain.md#score
		var score := 58.0
		score += 8.0 * float(3 - level)
		score += 22.0 * (_row_need(feeder_row) - 0.5)
		if owned < 3:
			score -= 12.0
		elif owned >= 5:
			score += 12.0
		score += 12.0 * float(board["danger"])
		score -= 0.30 * float(cost - 35)
		if last_action_type == "upgrade":
			score -= 8.0
		if _recently_interrupted_here(cell):
			score -= 45.0
		options.append({
			"score": score,
			"cost": cost,
			"tag": "evoluir",
			"order": {"type": "upgrade", "target": cell, "cost": cost},
		})


## CAPTURAR. Vale pelo Altar em si (bônus de marcha na lane inteira, escalando
## com o nível dele) e por tirá-lo da mão do jogador quando ele já o tomou.
func _add_capture_options(options: Array[Dictionary], board: Dictionary) -> void:
	var blue_view: Dictionary = board["blue_view"]
	# Quem acabou de vencer o leilão tem direito de concluir o que ganhou —
	# mesma regra da IA fácil.
	if bool(blue_view.get("contest_winner", false)):
		return
	for cell in game.towers:
		if not game.tower_system._is_capturable_tower(cell, "red"):
			continue
		var level: int = int(game.tower_system._tower_level(cell))
		var score := 56.0
		score += 11.0 * float(level - 1)
		if str(game.towers[cell]) == "blue":
			score += 24.0
		score += 14.0 * float(board["push"])
		# O azul está canalizando algo nessa mesma célula: dá leilão. Ela só
		# entra se tiver cofre pra brigar.
		if blue_view.get("target", Vector2i(-1, -1)) == cell:
			score += 8.0 if int(board["gold"]) > int(board["enemy_gold"]) else -16.0
		if _recently_interrupted_here(cell):
			score -= 45.0
		options.append({
			"score": score,
			"cost": int(game.CAPTURE_COST),
			"tag": "capturar altar",
			"order": {"type": "capture", "target": cell, "cost": int(game.CAPTURE_COST)},
		})


## ENVIAR TORRE. É uma jogada de conversão: uma torre já forte deixa de gerar
## reforço para atravessar com a leva. A IA só a oferece quando já tem base
## suficiente, o campo está pendendo para o ataque e não abandona uma defesa
## urgente nem o Ultimate que ainda pode precisar para segurar a casa.
func _add_send_options(options: Array[Dictionary], board: Dictionary) -> void:
	if game.tower_march == null:
		return
	# ENVIAR saiu do anel (2026-09-28): o jogador não tem, a IA também não.
	if game.board_ring != null and not game.board_ring.send_offered():
		return
	var owned: int = int(board["my_towers"].size())
	if owned < 3 or float(board["danger"]) > 0.62:
		return
	var ultimate_ready: bool = game.hero_ultimate_system != null and game.hero_ultimate_system.is_ready("red")
	for cell in board["my_towers"]:
		if not game.tower_march.can_send(cell, "red"):
			continue
		var level: int = int(game.tower_system._tower_level(cell))
		var feeder_row: int = int(game.tower_feeder_row.get(cell, cell.y))
		var score := 26.0
		score += 16.0 * float(level - 1)
		score += 26.0 * float(board["push"])
		score += 7.0 * float(maxi(int(board["red_bodies"]), 0))
		score += 16.0 * (_row_need(feeder_row) - 0.5)
		score += 16.0 * (1.0 - float(board["enemy_core"]))
		# Enquanto ainda pode baixar o herói em campo, mandar a torre é uma
		# escolha deliberada (e bloqueia o Ultimate), não o reflexo padrão.
		if ultimate_ready:
			score -= 24.0
		if owned <= 3:
			score -= 14.0
		if last_action_type == "send":
			score -= 28.0
		if _recently_interrupted_here(cell):
			score -= 32.0
		options.append({
			"score": score,
			"cost": game.tower_march.send_cost(cell),
			"tag": "enviar torre",
			"order": {"type": "send", "target": cell, "cost": game.tower_march.send_cost(cell)},
		})


## VENDER TORRE. Não é botão de pânico: só desmonta uma torre própria pouco
## necessária para abrir caixa para a próxima construção/defesa. Assim ela usa
## a economia nova sem desmontar a linha que acabou de precisar dela.
func _add_sell_options(options: Array[Dictionary], board: Dictionary) -> void:
	var owned: int = int(board["my_towers"].size())
	if owned < 3 or float(board["danger"]) > 0.35:
		return
	var cheapest_build: int = _cheapest_build_cost()
	for cell in board["my_towers"]:
		if not TowerSell.can_sell(game, cell, "red"):
			continue
		var refund: int = TowerSell.refund_for(game, cell)
		# Sem alcançar pelo menos uma torre nova, vender agora é só enfraquecer
		# a própria renda.
		if int(board["gold"]) + refund < cheapest_build:
			continue
		var level: int = int(game.tower_system._tower_level(cell))
		var feeder_row: int = int(game.tower_feeder_row.get(cell, cell.y))
		var score := 12.0 + 0.34 * float(refund)
		score += 26.0 * (0.5 - _row_need(feeder_row))
		if owned >= 5:
			score += 12.0
		score -= 20.0 * float(level - 1)
		if last_action_type == "sell":
			score -= 30.0
		if _recently_interrupted_here(cell):
			score -= 28.0
		options.append({
			"score": score,
			"cost": 0,
			"tag": "vender torre",
			"order": {"type": "sell", "target": cell, "cost": 0},
		})


func _cheapest_build_cost() -> int:
	var cheapest := 999999
	for slot in ["melee_base", "melee_especial", "alcance", "especial"]:
		if game.ritual_ai._ai_tower_slot_allowed(slot):
			cheapest = mini(cheapest, int(game.tower_system._tower_cost_for_slot(slot)))
	return cheapest if cheapest < 999999 else 0


## INTERROMPER. A conta é de aposta, não de prioridade: ela estima o que o ritual azul…
## ver docs/notas/rituals__ai_brain.md#add-interrupt-options
func _add_interrupt_options(options: Array[Dictionary], board: Dictionary) -> void:
	# HERÓI EM CAMPO: o INTERROMPER dorme (ver hero_field.gd).
	if game.hero_field_on():
		return
	# Chave de obra (Opções → DEBUG), ver match_debug.gd.
	if MatchDebug.ai_never_interrupts:
		return
	# ROTEIRO DE GRAVAÇÃO: só o RecordingScript morde (via AIInterruptWatch).
	if RecordingScript.active():
		return
	# MORDIDA DA AULA: só o AIInterruptWatch morde, com espera (2026-09-26 —
	# pelo cérebro ela saía no mesmo quadro do MENTIR).
	if game.first_match_coach != null and game.first_match_coach.force_ai_interrupt():
		return
	# SEM CARGA, SEM CANCELAMENTO (2026-09-06).
	# ver docs/notas/rituals__ai_brain.md#bloco-23
	if game.interrupt_charges != null and not game.interrupt_charges.can_spend("red"):
		# PARTIDA DE ENSINO: sem carga a opção nem chegava a ser CRIADA, e aí o
		# placar 9999 do `forced` lá embaixo não tinha em que pegar. O boneco
		# não é um jogador, é o professor de apoio — ganha a carga pra a lição
		# fechar (mesmo espírito dos +5/+30 no cofre do novato).
		if game.first_match_coach != null and game.first_match_coach.force_ai_interrupt():
			game.interrupt_charges._grant("red", 1)
		else:
			return
	var blue_view: Dictionary = board["blue_view"]
	if blue_view.is_empty():
		return
	if bool(blue_view.get("contest_winner", false)):
		return
	# Já tem um INTERROMPER a caminho: o ouro dele está reservado (ver
	# _spendable_gold) e um segundo não teria alvo diferente pra cancelar.
	if not game.ritual_system._pending_interrupt("red").is_empty():
		return
	var target: Vector2i = blue_view.get("target", Vector2i(-1, -1))
	if target.x < 0:
		return
	var public_type: String = str(blue_view.get("type", ""))
	var estimated: float = _estimated_ritual_cost(public_type, target, str(blue_view.get("slot", "")))
	var denial := 0.0
	match public_type:
		"capture":
			denial = 26.0 if target == game.neutral_tower_cell else 14.0
		"tower":
			denial = 16.0 + 20.0 * (_row_need(target.y) - 0.5)
		"upgrade":
			denial = 14.0
		_:
			denial = 10.0
	var bluff: float = bluff_belief()
	# O QUE CANCELAR CUSTA PRA ELA (2026-09-06): desde as CARGAS DE INTERROMPER (ver…
	# ver docs/notas/rituals__ai_brain.md#spend
	var spend: float = _interrupt_spend_value()
	var swing: float = estimated - spend + denial
	# Morder um blefe hoje custa MAIS do que a carga gasta: o blefador ganha uma carga em…
	# ver docs/notas/rituals__ai_brain.md#ct
	var ct: InterruptChargeTuning = _charge_tuning()
	var bite_cost: float = spend + float(ct.feint_bite_reward + ct.feint_bite_penalty) * float(ct.ai_charge_value_gold)
	var expected: float = (1.0 - bluff) * swing - bluff * bite_cost
	# GUIA DA PRIMEIRA PARTIDA: na lição do MENTIR a IA TEM que morder — sem a
	# mordida o novato nunca vê o atordoamento, que é o desfecho da lição (ver
	# FirstMatchCoach.force_ai_interrupt).
	var forced: bool = game.first_match_coach != null and game.first_match_coach.force_ai_interrupt()
	options.append({
		"score": 9999.0 if forced else 28.0 + expected * 1.15,
		# `expected` cru viaja junto desde 2026-09-06: o INTERROMPER REATIVO (ver…
		# ver docs/notas/rituals__ai_brain.md#bloco-26
		"expected": expected,
		# `cost` continua sendo OURO — é o que _spendable_gold compara. Com
		# carga na mão ele é 0, e é isso mesmo: a partir de 2026-09-06 cancelar
		# não disputa mais o ouro que ela usaria pra construir.
		"cost": _interrupt_gold_cost(),
		"tag": "interromper %s" % public_type,
		"order": {"type": "interrupt", "target": target, "cost": _interrupt_gold_cost()},
	})

## ─── AS TRÊS PERGUNTAS SOBRE CARGA QUE A IA FAZ (2026-09-06) ─── Ficam juntas aqui…
## ver docs/notas/rituals__ai_brain.md#charge-tuning
func _charge_tuning() -> InterruptChargeTuning:
	return game.interrupt_charges.tuning

## O que sai do bolso dela num cancelamento, em escala de OURO (a escala em que
## todas as opções são comparadas). Com o sistema desligado, o preço de tabela.
func _interrupt_spend_value() -> float:
	var ammo: InterruptCharges = game.interrupt_charges
	if ammo == null or not ammo.tuning.enabled:
		return float(game.INTERRUPT_COST)
	if ammo.charges("red") > 0:
		return float(ammo.tuning.ai_charge_value_gold)
	# Sem carga: só a válvula de ouro responde, e aí o custo é ouro de verdade.
	return float(ammo.gold_cost("red"))

func _interrupt_gold_cost() -> int:
	var ammo: InterruptCharges = game.interrupt_charges
	return ammo.gold_cost("red") if ammo != null else int(game.INTERRUPT_COST)


## ─────────── INTERROMPER REATIVO: A DECISÃO DENTRO DO COMBATE ───────────…
## ver docs/notas/rituals__ai_brain.md#reactive-interrupt-option
func reactive_interrupt_option() -> Dictionary:
	var board: Dictionary = _read_board()
	var options: Array[Dictionary] = []
	_add_interrupt_options(options, board)
	if options.is_empty():
		return {}
	var option: Dictionary = options[0]
	# Mesmo ruído do caminho normal: duas partidas iguais não devolvem sempre a
	# mesma leitura, e um placar em cima da linha se reveza sozinho.
	option["score"] = float(option["score"]) * (1.0 + randf_range(-noise, noise))
	# Interromper usa `pending_interrupt`: o ritual próprio fica congelado e o
	# herói volta para ele depois. Portanto, não cobra o pedágio de abandono
	# da lista normal — inclusive enquanto a IA está construindo uma torre.
	if float(option.get("score", 0.0)) <= 0.0:
		return {}
	if not _order_is_placeable(option.get("order", {})):
		return {}
	if _spendable_gold() < int(option.get("cost", 0)):
		return {}
	return option


## Quanto o jogador provavelmente pagou pelo ritual que está na tela. Usa a
## mesma tabela de preços que ele paga — nada de informação escondida.
func _estimated_ritual_cost(public_type: String, target: Vector2i, slot: String) -> float:
	match public_type:
		"tower":
			if slot != "":
				return float(game.tower_system._tower_cost_for_slot(slot))
			return 35.0
		"upgrade":
			if game.towers.has(target):
				return float(game.tower_system._tower_upgrade_cost(target))
			return 40.0
		"capture":
			return float(game.CAPTURE_COST)
	return 30.0


## WAVE. Três corpos entram na hora, sem ritual e sem o herói sair do lugar.
## ver docs/notas/rituals__ai_brain.md#add-wave-options
func _add_wave_options(options: Array[Dictionary], board: Dictionary) -> void:
	# NÃO manda pela FAIXA DE VIRADA (ver comeback_lane_system.gd): lá a leva não é wave…
	# ver docs/notas/rituals__ai_brain.md#lane
	var lane: int = int(game.FIELD_LANE) if bool(game.wide_central_lane) else _neediest_lane()
	var score := 22.0
	score += 46.0 * float(board["danger"])
	score += 30.0 * (1.0 - float(board["enemy_core"])) * aggression
	if int(board["body_delta"]) < -2:
		score += 14.0
	if int(board["beat"]) < 5:
		score -= 14.0
	# WAVE é a única ação que ela pode disparar sem tirar o herói do ritual (ver…
	# ver docs/notas/rituals__ai_brain.md#bloco-32
	if int(game.beat) - last_wave_beat <= 3:
		score -= 30.0
	if score < WAVE_MIN_SCORE:
		return
	options.append({
		"score": score,
		"cost": int(game.WAVE_COST),
		"tag": "wave",
		"order": {"type": "wave", "lane": lane, "cost": int(game.WAVE_COST)},
	})


## A lane em que ela está mais atrás em corpos (mapa clássico). No mapa de
## lanes largas não existe escolha — o campo é um só.
func _neediest_lane() -> int:
	var best: int = int(game.troop_lanes[0]) if not game.troop_lanes.is_empty() else 4
	var best_pressure: int = -999
	for lane in game.troop_lanes:
		var pressure: int = int(game.tower_system._ai_lane_pressure(int(lane)))
		if pressure > best_pressure:
			best_pressure = pressure
			best = int(lane)
	return best


## RELÍQUIA / CÉLULA DE ATRIBUTO.
## ver docs/notas/rituals__ai_brain.md#add-event-options
func _add_event_options(options: Array[Dictionary], board: Dictionary) -> void:
	if game.map_event.is_empty():
		return
	var cell: Vector2i = game.map_event.get("cell", Vector2i(-1, -1))
	if cell.x < 0:
		return
	# Já está do lado: não precisa de ordem nenhuma, o evento resolve sozinho.
	var hero: Vector2i = game._hero_cell("red")
	if absi(hero.x - cell.x) + absi(hero.y - cell.y) <= 1:
		return
	var prize: Dictionary = game.map_event.get("prize", {})
	var score := 40.0
	if BlackoutShield.is_shield(prize):
		# GERADOR (ver blackout_shield.gd): não é prêmio, é DEFESA — vale o tanto de torre…
		# ver docs/notas/rituals__ai_brain.md#bloco-34
		score = 34.0 + 9.0 * float(_own_tower_count()) + 22.0 * float(board["danger"])
	elif prize.has("attribute"):
		var attr: String = str(prize["attribute"].get("attr", ""))
		score = 92.0 if attr == "forca" else 78.0
	elif prize.has("wave_count"):
		score = 48.0 + 24.0 * float(board["danger"])
	elif prize.has("gold"):
		score = 30.0 + 0.8 * float(prize.get("gold", 0))
	elif prize.has("tower_level"):
		score = 60.0
	options.append({
		"score": score,
		"cost": 0,
		"tag": "buscar evento",
		"order": {"type": "move", "target": cell, "cost": 0},
	})


## Torres que a IA tem de pé AGORA (a Forja neutra não conta enquanto não for
## dela). É a régua do valor do GERADOR do apagão nas duas funções acima: o
## evento devolve exatamente um turno de tiro dessas torres.
func _own_tower_count() -> int:
	var total := 0
	for cell in game.towers:
		if str(game.towers[cell]) == "red":
			total += 1
	return total


## BLEFE. Custa 10 e não constrói nada — o que ele compra é a chance de o jogador…
## ver docs/notas/rituals__ai_brain.md#add-feint-options
func _add_feint_options(options: Array[Dictionary], board: Dictionary) -> void:
	# MENTIR fora (ver game.feint_off).
	if game.feint_off():
		return
	# Piso de caixa: cada opção de blefe abaixo carrega o próprio preço (o da
	# ação fingida, ver FeintStake.of) e é conferida de novo por _add_option —
	# aqui só se pergunta se ela tem o MÍNIMO pra blefar qualquer coisa.
	var cost: int = FeintStake.floor_stake(game)
	if int(board["gold"]) < cost:
		return
	# TUTORIAL (a partida inteira): a IA nunca blefa — o INTERROMPER do jogador
	# sempre acerta obra de verdade, e blefe dela de pé travaria a mordida (FeintLock).
	if MatchConfig.first_match_coached:
		return
	if not RecordingScript.ai_may_bluff():
		return
	var bite: float = interrupt_rate()
	# O QUE ELA GANHA SE ELE MORDER (reescrito em 2026-09-06 com as CARGAS DE…
	# ver docs/notas/rituals__ai_brain.md#ct-2
	var ct: InterruptChargeTuning = _charge_tuning()
	var bite_gain: float = float(ct.ai_charge_value_gold) * float(1 + ct.feint_bite_reward) + 10.0
	var payoff: float = bite * bite_gain - float(cost)
	var base: float = 34.0 + payoff * 2.0 * aggression
	# Carga azul na mesa é o melhor momento para uma mentira: ela não revela a
	# ordem do jogador, só torna a ameaça de INTERROMPER real.
	if game.interrupt_charges != null and game.interrupt_charges.can_spend("blue"):
		base += 12.0
	if int(game.beat) - last_player_interrupt_beat <= 7:
		base += 10.0
	# Blefe repetido é blefe morto: quem blefou na virada retrasada não engana ninguém…
	# ver docs/notas/rituals__ai_brain.md#bloco-37
	if int(game.beat) - last_feint_beat <= 2:
		base -= 34.0
	# Blefar contra quem não PODE morder não engana ninguém — a isca só vale
	# quando o outro tem com o que mordê-la. Era o ouro dele; desde 2026-09-06 é
	# a carga dele (o ouro parou de ser o portão do INTERROMPER).
	if not game.interrupt_charges.can_spend("blue"):
		base -= 48.0
	# Freio de desenvolvimento: com o tabuleiro dela ainda vazio, os 10 do blefe são uma…
	# ver docs/notas/rituals__ai_brain.md#bloco-38
	if int(board["my_towers"].size()) < 2:
		base -= 14.0
	if base <= 0.0:
		return
	# CÓPIA da lista antes de mexer nela: o laço abaixo APPENDA em `options`, e iterar o…
	# ver docs/notas/rituals__ai_brain.md#real-options
	var real_options: Array[Dictionary] = options.duplicate()
	real_options.sort_custom(func(a, b): return float(a["score"]) > float(b["score"]))
	var mirrored := 0
	for option in real_options:
		if mirrored >= 3:
			break
		var feint_order: Dictionary = _feint_of(option["order"])
		if feint_order.is_empty():
			continue
		mirrored += 1
		# Quanto melhor era o lance copiado, mais crível é a mentira.
		var score: float = base + 0.38 * float(option["score"])
		if feint_order.get("target", Vector2i(-1, -1)) == last_feint_target:
			score -= 26.0
		# Piso: blefar não pode ser o "vou fazer alguma coisa porque estou sem
		# ouro pra fazer o que importa". Abaixo disto ela prefere guardar a
		# virada — ver _worth_saving.
		if score < FEINT_MIN_SCORE:
			continue
		options.append({
			"score": score,
			# Cada feint precisa passar pelo mesmo portão de ouro do lance que
			# imita. Antes o piso de 10 podia escolher uma mentira de torre cara
			# que a resolução rejeitava por falta de caixa.
			"cost": int(feint_order.get("cost", cost)),
			"tag": "blefe (%s)" % str(option.get("tag", "")),
			"order": feint_order,
		})


## Converte um lance real na ordem de blefe correspondente, ou {} pro que não
## tem versão blefável (wave, mover, interromper). Espelha exatamente os ramos
## de game._plan_at, só que do lado vermelho.
func _feint_of(order: Dictionary) -> Dictionary:
	# A APOSTA (2026-09-07, ver scripts/match/feint_stake.gd): o blefe custa o preço da…
	# ver docs/notas/rituals__ai_brain.md#target
	var target: Vector2i = order["target"]
	match str(order.get("type", "")):
		"tower":
			var slot: String = str(order.get("slot", "melee_base"))
			return {
				"type": "feint",
				"target": target,
				"cost": FeintStake.of(game, "feint", target, slot),
				"slot": slot,
				"feeder_row": order.get("feeder_row", int(target.y)),
			}
		"upgrade":
			return {"type": "feint_upgrade", "target": target, "cost": FeintStake.of(game, "feint_upgrade", target)}
		"capture":
			return {"type": "feint_capture", "target": target, "cost": FeintStake.of(game, "feint_capture", target)}
		"sell":
			return {"type": "feint_sell", "target": target, "cost": FeintStake.of(game, "feint_sell", target)}
		"send":
			return {"type": "feint_send", "target": target, "cost": FeintStake.of(game, "feint_send", target)}
	return {}


# ═══════════════════════════════════════════════════════════════════════════
#  LEILÕES
# ═══════════════════════════════════════════════════════════════════════════

## Lance no leilão de TORRE (dois rituais na mesma célula, ver…
## ver docs/notas/rituals__ai_brain.md#contest-bid
func contest_bid() -> int:
	var target: Vector2i = game.capture_contest.get("target", Vector2i(-1, -1))
	var value := 34.0
	if target == game.neutral_tower_cell:
		value = 48.0 + 9.0 * float(game.tower_system._tower_level(target) - 1)
	var project: Dictionary = game.red_project
	if not project.is_empty():
		# O que ela já investiu neste ritual entra na conta: perder o leilão
		# apaga o cast dela junto.
		value += 0.5 * float(project.get("cost", 0))
	value *= aggression
	var bid: int = int(round(value * randf_range(0.45, 0.90)))
	# Mesma grade de 5 do jogador (ver game.snap_ai_bid).
	return game.snap_ai_bid(bid, int(game.red_gold))


## Lance no leilão de RELÍQUIA/CÉLULA (ver map_event_system._open_contest).
## ver docs/notas/rituals__ai_brain.md#event-bid
func event_bid(price: int) -> int:
	var prize: Dictionary = game.map_event.get("prize", {})
	var value := 20.0
	if BlackoutShield.is_shield(prize):
		value = 14.0 + 5.0 * float(_own_tower_count())
	elif prize.has("attribute"):
		var attr: String = str(prize["attribute"].get("attr", ""))
		value = 52.0 if attr == "forca" else 40.0
	elif prize.has("wave_count"):
		value = 28.0
	elif prize.has("gold"):
		value = float(prize.get("gold", 0)) * 0.9
	elif prize.has("tower_level"):
		value = 34.0
	var board: Dictionary = _read_board()
	value *= 1.0 + 0.4 * float(board["danger"])
	value *= aggression
	var bid: int = int(round(value * randf_range(0.50, 0.95)))
	# Mesma grade de 5 do jogador (ver game.snap_ai_bid). `price` é sempre 0
	# hoje (ver PRIZES), então o snap nunca o fura.
	return game.snap_ai_bid(maxi(bid, price), int(game.red_gold))

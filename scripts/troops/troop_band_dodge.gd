extends RefCounted
class_name TroopBandDodge
## troop_band_dodge.gd — A VAGA DE BRIGA e o DESVIO DE FAIXA (2026-09-14,
## pedido do usuário: "não tem motivo da tropa ficar ali parada atrás sem
## brigar e sem andar. A tropa TEM QUE ANDAR, TEM QUE ACHAR UM DESVIO DO QUE
## TEM NA FRENTE, E ANDAR — temos 4 grids e não estamos usando").
##
## Regra: cada inimigo tem uma vaga DIRETA (TUNING.engage_slots, 1 por padrão)
## para a linha de frente e uma vaga separada para apoio de `alcance`. Assim,
## o primeiro ranged pode fazer 2x1 com o melee, mas o segundo não estaciona na
## mesma luta: ele perde a vaga de apoio, escorrega pro lado e passa reto.
## Com o campo partido em DUAS faixas (ver march_band.gd) cada uma ficou duas
## vezes mais gorda, e é essa largura que dá o corredor da ultrapassagem.
## ver docs/notas/troops__troop_band_dodge.md#cabecalho
const TUNING: TroopBandDodgeTuning = preload("res://tuning/troop_band_dodge_tuning.tres")
const WinRush = preload("res://scripts/troops/troop_win_rush.gd")
## A leitura de bloqueador/vaga é decisão de marcha, não física contínua. O
## deslocamento lateral continua por frame, mas a busca quadrática roda a 5 Hz.
const DECISION_RESCAN_SECONDS := 0.2
## Mesmo raio usado pela separação física das tropas comuns; manter a mesma
## medida aqui impede que a posição 2x1 seja escolhida dentro de outro corpo.
const TROOP_BODY_RADIUS_PIXELS := 12.0

## DOBRA-BRIGA: quando a vaga direta já tem dono, a elite continua podendo
## entrar como segunda unidade, mas não deve caminhar para o mesmo pixel. O
## plano abaixo é escolhido no mesmo rescan da vaga e seguido por quadro com um
## passo O(1). Assim a variante continua sendo 2x1 sem reintroduzir a manobra
## genérica de flanco (nem o stun dependente da ordem das tropas).
const DOBRA_TARGET_KEY := "dobra_briga_target_ref"
const DOBRA_GOAL_OFFSET_KEY := "dobra_briga_goal_offset"
const DOBRA_BACK_DISTANCE_KEY := "dobra_briga_back_distance"
const DOBRA_SIDE_CLEARANCE_PIXELS := 4.0
const DOBRA_BACK_MIN_DISTANCE := 0.62

## As DUAS alturas de marcha (0..1), de cima pra baixo. São as MESMAS que a
## torre alimenta (ver march_band.gd) — desviar é mudar de faixa, não sair da
## grade. Só a ELITE usa esta lista: quem anda na coleira desvia DENTRO da
## própria faixa (ver _candidate_bands).
static func band_heights() -> Array[float]:
	var out: Array[float] = []
	for band in MarchBand.all_bands():
		out.append(float(band))
	return out


## Só vale no campo único, onde as duas faixas existem (ver [[project_cena2_campo_unico]]).
## Tropa em lane clássica, corredor ou intro fica com o comportamento de sempre.
static func active(game: Node2D, troop: Dictionary) -> bool:
	# Herói fazendo SKILL não desvia — fica plantado (ver troop_reach.gd#direct-troop-combat).
	return TUNING.enabled and bool(game.wide_central_lane) \
		and int(troop.get("lane", -1)) == int(game.FIELD_LANE) \
		and not troop.has("hero_skill")


## Está no meio de um desvio? Quem está não bate (ver TroopTargeting.
## _attack_target_index) e não para (ver TroopMovement._move_troops).
static func dodging(troop: Dictionary) -> bool:
	return troop.has("dodge_band")


## Ritmo de quem contorna: o do .tres, ou o antigo se o GM desligou o DESVIO RÁPIDO.
static func speed_mult() -> float:
	return TUNING.gm_old_speed_mult if MatchDebug.dodge_slow() else TUNING.dodge_speed_mult


static func clear(troop: Dictionary) -> void:
	_clear_motion(troop)
	_clear_dobra_motion(troop)
	troop.erase("_dodge_decision_next_scan_at")
	troop.erase("_dodge_decision_blocked")
	troop.erase("_dodge_decision_blocker")


static func _clear_motion(troop: Dictionary) -> void:
	troop.erase("dodge_band")
	troop.erase("dodge_repick_at")
	troop.erase("combat_overtake")
	troop.erase("combat_overtake_target")


static func _clear_dobra_motion(troop: Dictionary) -> void:
	troop.erase(DOBRA_TARGET_KEY)
	troop.erase(DOBRA_GOAL_OFFSET_KEY)
	troop.erase(DOBRA_BACK_DISTANCE_KEY)


## Decide a posição da DOBRA-BRIGA. Retorna -1 quando a variante deve cair no
## desvio normal, 0 quando deve seguir reto e 1 enquanto está se posicionando.
## A parte cara só roda quando `_dodge_decision_next_scan_at` vence.
static func _tick_dobra_briga(game: Node2D, ts, troop: Dictionary, delta: float) -> int:
	var now: float = float(game.animation_clock)
	var cached_target: Variant = troop.get(DOBRA_TARGET_KEY, {})
	if cached_target is Dictionary and not (cached_target as Dictionary).is_empty():
		var target: Dictionary = cached_target
		if now < float(troop.get("_dodge_decision_next_scan_at", -1.0)):
			if ts._group_count(target) <= 0:
				clear(troop)
				return -1
			# Chegar ao ponto reservado é uma condição O(1). A vaga completa
			# continua sendo revalidada pelo combate no início do golpe; não
			# repetimos `_slot_taken` a cada frame só para liberar a pose.
			if ts._combat_distance(troop, target) <= ts._troop_attack_reach(troop):
				clear(troop)
				return 0
			_steer_dobra_briga(game, ts, troop, target, delta)
			return 1

	var blocker := _enemy_ahead(game, ts, troop)
	if blocker.is_empty() or not _slot_taken(game, ts, troop, blocker, 1):
		clear(troop)
		return -1
	# Já existem os dois postos diretos: a variante não cria um terceiro. Nesse
	# caso o desvio comum assume e leva a tropa para outra altura.
	var direct_capacity := TUNING.engage_slots + 1
	if _slot_taken(game, ts, troop, blocker, direct_capacity):
		clear(troop)
		return -1

	var plan := _choose_dobra_position(game, ts, troop, blocker)
	_cache_decision(game, troop, true, blocker)
	troop[DOBRA_TARGET_KEY] = blocker
	troop[DOBRA_GOAL_OFFSET_KEY] = float(plan.get("offset", blocker.get("wide_offset", 0.5)))
	troop[DOBRA_BACK_DISTANCE_KEY] = float(plan.get("back_distance", 0.0))
	# `dodge_band` faz o restante do movimento tratar a tropa como uma rota
	# própria: a atração normal não puxa o corpo de volta para cima do alvo.
	troop["dodge_band"] = float(troop[DOBRA_GOAL_OFFSET_KEY])
	TroopBodyCorridor.open(game, troop)
	_steer_dobra_briga(game, ts, troop, blocker, delta)
	return 1


## Escolhe primeiro um dos dois lados do alvo. Se ambos não couberem no grid
## dele, a posição reserva é atrás do inimigo, no eixo da marcha.
static func _choose_dobra_position(game: Node2D, ts, troop: Dictionary, target: Dictionary) -> Dictionary:
	var span: float = maxf(float(game._lane_row_span(int(troop.get("lane", 0)))), 1.0)
	var cell: float = maxf(float(game.CELL), 1.0)
	var target_offset := clampf(float(target.get("wide_offset", 0.5)), 0.0, 1.0)
	var target_radius := float(target.get("separation_radius_px", TROOP_BODY_RADIUS_PIXELS))
	var side_delta := (TROOP_BODY_RADIUS_PIXELS + target_radius + DOBRA_SIDE_CLEARANCE_PIXELS) / (cell * span)
	# O inimigo também pode ser uma elite e já ter atravessado de grid. Para
	# não usar a `home_band` antiga dela e escolher um lado fora da metade atual,
	# calcula os limites a partir da altura viva do alvo.
	var target_bounds_probe: Dictionary = target.duplicate()
	target_bounds_probe["home_band"] = target_offset
	var bounds := TroopBandLock.movement_bounds(game, target_bounds_probe)
	var mine_offset := clampf(float(troop.get("wide_offset", 0.5)), 0.0, 1.0)
	var forward := 1.0 if str(troop.get("team", "")) == "blue" else -1.0
	var first_side := 1.0 if mine_offset <= target_offset else -1.0
	if is_equal_approx(mine_offset, target_offset):
		first_side = -1.0 if float(troop.get("converge_jitter", 0.0)) < 0.0 else 1.0
	for side in [first_side, -first_side]:
		var candidate := target_offset + float(side) * side_delta
		if candidate < bounds.x or candidate > bounds.y:
			continue
		if _dobra_position_open(game, ts, troop, candidate, float(target.x), span, cell):
			return {"offset": candidate, "back_distance": 0.0}

	var required_distance := (TROOP_BODY_RADIUS_PIXELS + target_radius + DOBRA_SIDE_CLEARANCE_PIXELS) / cell
	var back_distance := maxf(DOBRA_BACK_MIN_DISTANCE, required_distance)
	var attack_reach := float(ts._troop_attack_reach(troop))
	back_distance = minf(back_distance, maxf(attack_reach - 0.08, required_distance))
	var board_room := (float(game.COLS) - float(target.x)) if forward > 0.0 else float(target.x)
	back_distance = minf(back_distance, maxf(board_room, 0.0))
	# Atrás também é um corpo físico, não apenas um destino no eixo X. A
	# decisão é barata o bastante para tentar até dois pontos mais distantes no
	# mesmo scan; no quadro seguinte só seguimos o ponto escolhido em O(1).
	for extra_distance in [0.0, 0.28, 0.56]:
		var candidate_distance := minf(back_distance + float(extra_distance), maxf(board_room, 0.0))
		if candidate_distance <= 0.0:
			continue
		var candidate_x := float(target.x) + forward * candidate_distance
		if _dobra_position_open(game, ts, troop, target_offset, candidate_x, span, cell):
			return {"offset": target_offset, "back_distance": candidate_distance}
	return {"offset": target_offset, "back_distance": back_distance}


static func _dobra_position_open(game: Node2D, ts, troop: Dictionary, goal_offset: float, goal_x: float, span: float, cell: float) -> bool:
	for other in game.troops:
		if is_same(other, troop) or ts._group_count(other) <= 0:
			continue
		if int(other.get("lane", -1)) != int(troop.get("lane", -1)):
			continue
		# O alvo é o corpo que a posição está contornando; a distância dele já
		# foi reservada por `side_delta`/`required_distance`.
		var dx_pixels := absf(goal_x - float(other.get("x", 0.0))) * cell
		var dy_pixels := absf(goal_offset - float(other.get("wide_offset", 0.5))) * span * cell
		var distance := sqrt(dx_pixels * dx_pixels + dy_pixels * dy_pixels)
		var other_radius := float(other.get("separation_radius_px", TROOP_BODY_RADIUS_PIXELS))
		var required := TROOP_BODY_RADIUS_PIXELS + other_radius + DOBRA_SIDE_CLEARANCE_PIXELS
		if distance < required:
			return false
	return true


static func _steer_dobra_briga(game: Node2D, ts, troop: Dictionary, target: Dictionary, delta: float) -> void:
	var span: float = maxf(float(game._lane_row_span(int(troop.get("lane", 0)))), 1.0)
	var forward := 1.0 if str(troop.get("team", "")) == "blue" else -1.0
	var back_distance := float(troop.get(DOBRA_BACK_DISTANCE_KEY, 0.0))
	var goal_x := clampf(float(target.x) + forward * back_distance, 0.0, float(game.COLS))
	var goal_offset := clampf(float(troop.get(DOBRA_GOAL_OFFSET_KEY, target.get("wide_offset", 0.5))), 0.0, 1.0)
	var current := Vector2(float(troop.x), float(troop.get("wide_offset", 0.5)) * span)
	var goal := Vector2(goal_x, goal_offset * span)
	var move_speed: float = float(ts._troop_stats(troop).get("move_speed", game.TROOP_SPEED)) * float(troop.get("move_speed_scale", 1.0)) * float(ts._hero_velocity_scale(str(troop.team)))
	var moved := current.move_toward(goal, move_speed * delta)
	troop.x = moved.x
	troop["wide_offset"] = TroopBandLock.clamp_to_home(game, ts, troop, moved.y / span)


## Chamado por quadro no laço da marcha. A decisão de buscar bloqueador/vaga
## é limitada a 5 Hz; quando desviando, a trajetória ainda avança por quadro.
## Devolve true enquanto a tropa está desviando.
static func tick(game: Node2D, ts, troop: Dictionary, delta: float) -> bool:
	if not active(game, troop):
		clear(troop)
		return false
	if bool(troop.get("variant_dobra_briga", false)):
		var dobra_result := _tick_dobra_briga(game, ts, troop, delta)
		if dobra_result >= 0:
			return dobra_result > 0
	var now: float = float(game.animation_clock)
	if troop.has("_dodge_decision_next_scan_at") and now < float(troop["_dodge_decision_next_scan_at"]):
		if not bool(troop.get("_dodge_decision_blocked", false)):
			_clear_motion(troop)
			return false
		# A pose de desvio depende da posição e continua andando a cada frame; só
		# a decisão cara de procurar outra tropa/vaga fica em 5 Hz.
		_steer(game, troop, delta)
		return true
	var blocker := _enemy_ahead(game, ts, troop)
	# Caminho livre, ou a vaga é MINHA: briga normal, como sempre foi.
	var slot_limit := TUNING.engage_slots + (1 if bool(troop.get("variant_dobra_briga", false)) else 0)
	if blocker.is_empty() or not _slot_taken(game, ts, troop, blocker, slot_limit):
		_cache_decision(game, troop, false, blocker)
		# A PORRADA BASE nao faz manobra lateral contra um inimigo. Ela chega
		# reta na vaga frontal; se a vaga estiver ocupada, o bloco abaixo libera
		# a passagem, e se nao estiver, o alcance/combat resolve o 1x1.
		if not blocker.is_empty() and ts._troop_slot_of_type(str(troop.get("type", ""))) == "melee_base":
			_clear_motion(troop)
			return false
		_clear_motion(troop)
		return false
	_cache_decision(game, troop, true, blocker)
	# O slot 1x1 está ocupado: esta tropa toma emprestado o corredor físico da
	# própria metade para passar pelo combate sem mudar sua identidade de grid.
	# O empréstimo tem prazo e é renovado enquanto a manobra durar (2026-09-17,
	# ver TroopBodyCorridor): terminada a passagem, o trilho volta.
	TroopBodyCorridor.open(game, troop)
	if not troop.has("dodge_band") or game.animation_clock >= float(troop.get("dodge_repick_at", 0.0)):
		# A ELITE não foge do entupimento: ela atravessa pra COMPRAR briga
		# (GAME_DESIGN §19.2). O resto procura a altura mais vazia dentro da
		# própria faixa.
		troop["dodge_band"] = _elite_band(game, ts, troop) if TroopBandLock.free_roams(game, troop, ts) else _freest_band(game, ts, troop)
		troop["dodge_repick_at"] = float(game.animation_clock) + TUNING.repick_seconds
	_steer(game, troop, delta)
	return true


static func _cache_decision(game: Node2D, troop: Dictionary, blocked: bool, blocker: Dictionary) -> void:
	troop["_dodge_decision_blocked"] = blocked
	troop["_dodge_decision_blocker"] = blocker
	var now: float = float(game.animation_clock)
	troop["_dodge_decision_next_scan_at"] = TroopAttackStagger.next_scan_at(now, troop, DECISION_RESCAN_SECONDS, "dodge")

## O inimigo que vem na minha frente, NA MINHA FAIXA, dentro do lookahead —
## o que eu enxergo antes de encostar nele.
static func _enemy_ahead(game: Node2D, ts, troop: Dictionary) -> Dictionary:
	var forward := 1.0 if str(troop.get("team", "")) == "blue" else -1.0
	var mine_x := float(troop.get("x", 0.0))
	var best: Dictionary = {}
	var best_ahead := INF
	# Com PAREAMENTO a briga já está decidida a `pair_range_cols`: o desvio enxerga até lá.
	var lookahead: float = maxf(TUNING.lookahead_cols, ts.pairing.TUNING.pair_range_cols) if ts.pairing.active() else TUNING.lookahead_cols
	for other in TroopNeighbors.near_x(game, TroopNeighbors.enemy_team(troop), int(troop.get("lane", -1)), mine_x, lookahead):
		if other.team == troop.team or ts._group_count(other) <= 0:
			continue
		if str(other.get("outro", "")) != "":
			continue
		var ahead := (float(other.x) - mine_x) * forward
		if ahead <= 0.0 or ahead > lookahead or ahead >= best_ahead:
			continue
		if not TroopBandLock.same_grid(game, troop, other, ts):
			continue
		best = other
		best_ahead = ahead
	return best


## A vaga já está tomada? Conta quantos aliados meus estão MAIS PERTO deste
## inimigo do que eu: a partir de `engage_slots`, a briga é deles e eu passo.
static func _slot_taken(game: Node2D, ts, troop: Dictionary, enemy: Dictionary, slot_limit: int = -1, grid_indices: Array = [], enemy_index: int = -1) -> bool:
	# ARRANCADA: enquanto corre, toda vaga é "de outro" — passa ao lado e não para.
	if game != null and WinRush.skips_fights(troop, float(game.animation_clock)):
		return true
	# O DONO nunca perde a própria vaga (mesma regra da mira, 2026-09-17).
	# ver docs/notas/troops__troop_band_dodge.md#dono-da-vaga
	if _owns_slot(game, ts, troop, enemy):
		return false
	# PAREAMENTO: quem tem par (ou encara um inimigo pareado) já sabe a resposta
	# sem medir ninguém. ver docs/notas/troops__troop_pairing.md#vaga
	if ts != null:
		var verdict: int = ts.pairing.verdict(troop, enemy)
		if verdict != ts.pairing.UNDECIDED:
			return verdict == ts.pairing.SLOT_TAKEN
	# `alcance` e `especial` têm uma vaga de APOIO independente da vaga direta.
	# Um melee não pode expulsar o ranged/especial do suporte, e o suporte não
	# pode ocupar a vaga do melee. O suporte é sempre 1 por luta, mesmo que uma
	# variante aumente a capacidade da vaga direta. ver
	# docs/notas/troops__troop_band_dodge.md#especial-vira-suporte
	var troop_slot: String = ts._troop_slot_of_type(str(troop.get("type", "")))
	var support_slot: bool = troop_slot == "alcance" or troop_slot == "especial"
	var capacity := 1 if support_slot else (TUNING.engage_slots if slot_limit < 0 else slot_limit)
	var mine: float = ts._combat_distance(troop, enemy)
	var enemy_x := float(enemy.get("x", 0.0))
	var taken := 0
	# `_direct_troop_combat_allowed(other, enemy)` recalculava a grid do inimigo
	# para cada aliado. Nesta rotina o inimigo é fixo: lê a lane/grid dele uma vez
	# e compara cada aliado diretamente, mantendo exatamente o mesmo filtro.
	var same_grid_only: bool = bool(game.wide_central_lane)
	var enemy_lane: int = int(enemy.get("lane", -1))
	var has_grid_cache: bool = same_grid_only and grid_indices.size() == game.troops.size() and enemy_index >= 0 and enemy_index < grid_indices.size()
	var enemy_grid: int = int(grid_indices[enemy_index]) if has_grid_cache else (TroopBandLock.grid_index(game, enemy, ts) if same_grid_only else -1)
	# A escolta é uma propriedade da tropa que está reivindicando a vaga, não de
	# cada aliado examinado. Calcular o posto uma vez evita repetir uma varredura
	# + sort de `TroopEscort.plan_for()` dentro deste laço.
	var escort_ward: Dictionary = {}
	if TroopEscort.active(game, ts, troop):
		var escort_plan: Dictionary = TroopEscort.plan_for(game, ts, troop)
		if not escort_plan.is_empty():
			escort_ward = escort_plan.get("ward", {})
	# NÃO dá pra janelar este laço pelo x: os ramos de TRAVA (combat_target_lock,
	# attack_locked_enemy) contam ANTES da peneira de x, então um
	# aliado travado neste inimigo ocupa a vaga mesmo de longe — cortá-lo da
	# janela virava 2x1. ver docs/notas/troops__troop_neighbors.md#vaga
	for other_index in game.troops.size():
		var other: Dictionary = game.troops[other_index]
		if is_same(other, troop) or other.team != troop.team or ts._group_count(other) <= 0:
			continue
		var other_is_support: bool = ts._troop_slot_of_type(str(other.get("type", ""))) == "alcance"
		if other_is_support != support_slot:
			continue
		# O guarda designado pode apoiar o melee que protege. Para os demais
		# alcances, a presença deste aliado continua ocupando a vaga.
		if not escort_ward.is_empty() and is_same(escort_ward, other):
			continue
		# Corpo a corpo com PAR em outro inimigo não segura a vaga deste.
		if not support_slot and ts.pairing.active():
			var mate: Dictionary = ts.pairing.partner(other)
			if not mate.is_empty() and not is_same(mate, enemy):
				continue
		# O filtro de grid que importa é entre o ALIADO e o INIMIGO. A lane é
		# sempre obrigatória; no campo largo a grid do inimigo já foi calculada
		# acima, então só a do aliado precisa ser lida neste laço.
		if int(other.get("lane", -1)) != enemy_lane:
			continue
		if same_grid_only and (int(grid_indices[other_index]) if has_grid_cache else TroopBandLock.grid_index(game, other, ts)) != enemy_grid:
			continue
		# Dono persistente da vaga da PORRADA base: nao troca com outro aliado
		# quando os dois se mexem alguns pixels durante a animacao do combate.
		var combat_lock: Variant = other.get("combat_target_lock", {})
		if combat_lock is Dictionary and not combat_lock.is_empty() and is_same(combat_lock, enemy):
			taken += 1
			if taken >= capacity:
				if ts.combat.debug_probe != null:
					ts.combat.debug_probe.note_slot_blocked(troop, other, mine, ts._combat_distance(other, enemy))
				return true
			continue
		# Uma tropa que JA iniciou o golpe continua ocupando a vaga ate o
		# impacto. Nao podemos recalcular a posse apenas pela distancia atual:
		# alguns pixels de separacao/alinhamento faziam a tropa de tras tomar a
		# mesma vaga no quadro seguinte e criavam o 2x1 observado no debug.
		var locked_enemy: Variant = other.get("attack_locked_enemy", {})
		var impact_pending: bool = float(other.get("attack_impact_at", -1.0)) >= float(game.animation_clock)
		if impact_pending and locked_enemy is Dictionary and not locked_enemy.is_empty() and (is_same(locked_enemy, enemy) or (locked_enemy.has("combat_debug_id") and locked_enemy.get("combat_debug_id") == enemy.get("combat_debug_id"))):
			taken += 1
			if taken >= capacity:
				if ts.combat.debug_probe != null:
					ts.combat.debug_probe.note_slot_blocked(troop, other, mine, ts._combat_distance(other, enemy))
				return true
			continue
		# Peneira barata no eixo x antes da raiz quadrada — mesma ideia do
		# TroopReach._out_of_reach_x.
		if absf(float(other.x) - enemy_x) > TUNING.lookahead_cols:
			continue
		var theirs: float = ts._combat_distance(other, enemy)
		if theirs > ts.combat.reach._troop_attack_reach(other):
			continue
		if theirs > mine + 0.001:
			continue
		# Distâncias iguais eram a brecha do 2x1: nenhuma tropa era
		# considerada "mais próxima" e as duas reivindicavam o inimigo. O
		# desempate estável pela ordem da fila garante uma única vaga.
		if is_equal_approx(theirs, mine):
			var my_index: int = TroopNeighbors.index_of(troop)
			if my_index < 0:
				for candidate_index in game.troops.size():
					if is_same(game.troops[candidate_index], troop):
						my_index = candidate_index
						break
			if my_index >= 0 and other_index >= my_index:
				continue
		taken += 1
		if taken >= capacity:
			if ts.combat.debug_probe != null:
				ts.combat.debug_probe.note_slot_blocked(troop, other, mine, theirs)
			return true
	return false


## Já é minha: trava persistente ou golpe com impacto pendente.
static func _owns_slot(game: Node2D, ts, troop: Dictionary, enemy: Dictionary) -> bool:
	var lock: Variant = troop.get("combat_target_lock", {})
	if lock is Dictionary and not lock.is_empty() and is_same(lock, enemy):
		return true
	var swing: Variant = troop.get("attack_locked_enemy", {})
	if swing is Dictionary and not swing.is_empty() and is_same(swing, enemy) \
			and float(troop.get("attack_impact_at", -1.0)) >= float(game.animation_clock):
		return true
	return false


## A faixa da briga mais perto que ainda tem VAGA, em qualquer altura do
## campo — a leitura da elite. Sem nenhuma vaga livre por perto ela cai na
## regra normal e procura espaço vazio.
static func _elite_band(game: Node2D, ts, troop: Dictionary) -> float:
	var forward := 1.0 if str(troop.get("team", "")) == "blue" else -1.0
	var mine_x := float(troop.get("x", 0.0))
	var mine_band := float(troop.get("wide_offset", 0.5))
	var best_distance := INF
	var chosen := -1.0
	for other in game.troops:
		if other.team == troop.team or ts._group_count(other) <= 0:
			continue
		if str(other.get("outro", "")) != "":
			continue
		if int(other.get("lane", -1)) != int(troop.get("lane", -1)):
			continue
		var ahead := (float(other.x) - mine_x) * forward
		# Ela atravessa pra frente e pros lados, nunca volta a partida inteira
		# pra trás atrás de uma vaga.
		if ahead < -TUNING.lookahead_cols or ahead > TUNING.elite_hunt_cols:
			continue
		var band := TroopBandLock.band_of(game, other, ts)
		# Briga na minha própria altura não é travessia: ou eu já perdi essa
		# vaga, ou ela seria resolvida sem sair do lugar.
		if absf(band - mine_band) <= TUNING.band_half_width:
			continue
		if _slot_taken(game, ts, troop, other):
			continue
		var distance := absf(ahead)
		if distance >= best_distance:
			continue
		best_distance = distance
		chosen = band
	return chosen if chosen >= 0.0 else _freest_band(game, ts, troop)


## Qual das alturas candidatas está mais vazia à minha frente. Inimigo pesa 1, aliado
## pesa `ally_weight` (é ele que faz a leva se espalhar em vez de empilhar na
## mesma faixa livre), e o desempate é pela faixa mais perto da minha altura.
static func _freest_band(game: Node2D, ts, troop: Dictionary) -> float:
	var forward := 1.0 if str(troop.get("team", "")) == "blue" else -1.0
	var mine_x := float(troop.get("x", 0.0))
	var mine_band := float(troop.get("wide_offset", 0.5))
	var preferred_side := -1.0 if float(troop.get("converge_jitter", 0.0)) < 0.0 else 1.0
	var best_band := mine_band
	var best_score := INF
	for band in _candidate_bands(game, ts, troop):
		var score := 0.0
		for other in game.troops:
			if is_same(other, troop) or ts._group_count(other) <= 0:
				continue
			var ahead := (float(other.x) - mine_x) * forward
			if ahead <= 0.0 or ahead > TUNING.lookahead_cols:
				continue
			if absf(float(other.get("wide_offset", 0.5)) - band) > TUNING.band_half_width:
				continue
			score += 1.0 if other.team != troop.team else TUNING.ally_weight
		# Desempate: um tico de custo por sair de perto de onde eu já estou.
		score += absf(band - mine_band) * 0.25
		# Se a leva toda está empatada, divide para os dois lados de forma
		# estável, sem sorteio nem nova varredura.
		if signf(band - mine_band) != preferred_side:
			score += 0.05
		if score < best_score:
			best_score = score
			best_band = band
	return best_band


## Pra onde ela PODE desviar. Na coleira (ver TroopBandLock) o desvio acontece
## dentro do próprio grid — as duas beiradas e o meio dele. Com duas faixas
## essas beiradas ficaram longe o bastante (mais que TroopPathing.
## CONVERGE_MAX_ROWS) pra tropa passar ao lado da briga sem comprar outra, que
## é o ponto: ela segue pro núcleo em vez de parar na fila. A elite também
## permanece nesse grid enquanto `elite_ignores_lock` estiver desligado.
static func _candidate_bands(game: Node2D, ts, troop: Dictionary) -> Array[float]:
	if not TroopBandLock.locks(game, troop, ts):
		return band_heights()
	var bounds := TroopBandLock.movement_bounds(game, troop)
	var center := clampf(TroopBandLock.home(troop), bounds.x, bounds.y)
	return [
		bounds.x,
		center,
		bounds.y,
	]


## Escorrega a altura rumo à faixa escolhida. Mesma unidade do sidestep de
## aliado (fileiras por segundo dividido pela altura da lane).
static func _steer(game: Node2D, troop: Dictionary, delta: float) -> void:
	var target := float(troop.get("dodge_band", 0.5))
	target = TroopBandLock.clamp_to_home(game, null, troop, target)
	var mine := float(troop.get("wide_offset", 0.5))
	var span: float = maxf(float(game._lane_row_span(int(troop.get("lane", 0)))), 1.0)
	var step := TUNING.change_rows_per_second * delta / span
	if absf(target - mine) <= step:
		troop["wide_offset"] = target
		return
	troop["wide_offset"] = TroopBandLock.clamp_to_home(game, null, troop, mine + signf(target - mine) * step)

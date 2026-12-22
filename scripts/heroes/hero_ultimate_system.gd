extends RefCounted
class_name HeroUltimateSystem
## hero_ultimate_system.gd — motor genérico do ULTIMATE de herói (5º slot do
## dock esquerdo, LeftDock/Slot_HeroSkill em MatchHUD.tscn). SUBSTITUI o
## antigo RECUAR (escudo de 1 virada + tropas recuam 1 casa) — pedido do
## usuário 2026-08-31: "esse nome merda de recuar"/"eu quero algo visual...
## o próprio herói entrando em ação... vamos fazer história com esse jogo
## ver docs/notas/heroes__hero_ultimate_system.md#cabecalho
var game: Node2D
## Direção de cena (câmera/tremor/tarjas/faixa) — ver hero_ultimate_stage.gd.
var stage: HeroUltimateStage
## FILA REATIVA — o segundo ultimate clicado durante a apresentação do
## primeiro (ver scripts/heroes/hero_ultimate_queue.gd).
var queue: HeroUltimateQueue
## ULT REPETIDO (09-29): do 2º em diante, balão e descida sem cena (hero_ultimate_repeat.gd).
const Repeat = preload("res://scripts/heroes/hero_ultimate_repeat.gd")
const ActionLocks = preload("res://scripts/match/action_locks.gd")
var repeat
## ULT GRÁTIS do nv4 (10-01): o presente sem mana (hero_ultimate_gift.gd, ver free_now).
const Gift = preload("res://scripts/heroes/hero_ultimate_gift.gd")
var gift

func _init(match_node: Node2D) -> void:
	game = match_node
	stage = HeroUltimateStage.new(match_node)
	queue = HeroUltimateQueue.new(match_node)
	repeat = Repeat.new(match_node)
	gift = Gift.new(match_node)

## UM USO POR PARTIDA, LIBERADO O JOGO INTEIRO (pedido do usuário 2026-09-06: "1 uso…
## ver docs/notas/heroes__hero_ultimate_system.md#button-title
const BUTTON_TITLE := "ULTIMATE"
## Núcleo da IA a partir do qual ela passa a tratar a entrada do herói como
## defesa urgente. Antes era 10, quando o Ultimate ainda apagava a lane; como
## agora ele vira uma unidade em campo, ela precisa baixar o herói antes.
const AI_ULTIMATE_CORE_HP := 18.0
## FUNCIONA PROS DOIS TIMES desde 2026-09-03 (pedido do usuário: "eh pra ele ter o…
## ver docs/notas/heroes__hero_ultimate_system.md#button-icon
const BUTTON_ICON := "res://ui/icones/shield.png"

## Onde o herói entra: o COMEÇO da lane dele (pedido do usuário: "o herói vai sempre…
## ver docs/notas/heroes__hero_ultimate_system.md#entry-column
const ENTRY_COLUMN := 1
## Enquanto o golpe rola, todo inimigo que já está ATRÁS do herói (entre ele e o…
## ver docs/notas/heroes__hero_ultimate_system.md#hold-margin-cells
const HOLD_MARGIN_CELLS := 0.5
## Prazo do "preso", renovado todo frame enquanto o golpe roda.
## ver docs/notas/heroes__hero_ultimate_system.md#hold-refresh-seconds
const HOLD_REFRESH_SECONDS := 0.35
## Duração do congelamento da chegada (ver ritual_system._begin_dramatic_freeze e…
## ver docs/notas/heroes__hero_ultimate_system.md#freeze-seconds
const FREEZE_SECONDS := 1.7

## ─────────────────── O GOLPE CAI NO QUADRO E NA BATIDA ───────────────────…
## ver docs/notas/heroes__hero_ultimate_system.md#swingclock
const SwingClock := preload("res://scripts/heroes/hero_swing_clock.gd")
const BEAT_TUNING: HeroUltimateBeatTuning = preload("res://tuning/hero_ultimate_beat_tuning.tres")
## O GOLPE ANTIGO está DESLIGADO por padrão (2026-09-18) — o ultimate virou a
## entrada do herói em campo e só. As receitas continuam no projeto pra virar
## item de LOJA. Ver hero_lane_unit_tuning.gd#golpe-antigo.
const LANE_TUNING: HeroLaneUnitTuning = preload("res://tuning/hero_lane_unit_tuning.tres")
## Coluna mais avançada em que o golpe ainda causa dano — METADE do tabuleiro…
## ver docs/notas/heroes__hero_ultimate_system.md#cols-half
const COLS_HALF := 6.0  # metade do tabuleiro de 13 (era 5.0 com 11)
const MAX_STRIKE_COLUMN := COLS_HALF

# ─── espelho de geometria (2026-09-03, ultimate pro vermelho) ─── Tudo abaixo mede o…
# ver docs/notas/heroes__hero_ultimate_system.md#bloco-10

## +1 = anda/mira rumo a x CRESCENTE (azul, em direção ao núcleo vermelho); -1 =…
## ver docs/notas/heroes__hero_ultimate_system.md#forward-dir
func _forward_dir(team: String) -> float:
	return 1.0 if team == "blue" else -1.0

## O time DAS TROPAS-ALVO — o oposto de quem está usando o golpe.
func _enemy_team(team: String) -> String:
	return "red" if team == "blue" else "blue"

## Coluna-limite ABSOLUTA do golpe de `team` — meio-campo medido a partir da PRÓPRIA…
## ver docs/notas/heroes__hero_ultimate_system.md#strike-limit-col
func _strike_limit_col(team: String) -> float:
	return MAX_STRIKE_COLUMN if team == "blue" else float(game.COLS - 1) - MAX_STRIKE_COLUMN

## Esta posição já passou do teto de meio-campo pro golpe de `team`? Testa pro
## lado certo conforme quem está atacando (azul: além é `>`; vermelho: além é
## `<`, porque o limite dele fica mais perto de x=0).
func _beyond_strike_limit(team: String, troop_x: float) -> bool:
	var limit := _strike_limit_col(team)
	return troop_x > limit if team == "blue" else troop_x < limit

## Alcance VERTICAL do golpe, em fileiras. Na lane larga (cena2) as tropas
## escorregam entre as fileiras centrais, então "mesma lane" não basta pra
## saber se alguém está ao alcance do braço dele.
const ROW_REACH := 2.4
## Quanto tempo a câmera fica em cima dele depois do último golpe.
const OUTRO_SECONDS := 0.9
## Estocada do golpe (ver hero_draw_offset): o empurrãozinho pra frente no
## frame do impacto.
const LUNGE_SECONDS := 0.24
const LUNGE_PIXELS := 6.0
## Intervalo entre um clone do rastro e o próximo (ver hero_ultimate_echo.gd e
## wants_echo). Mesmo espaçamento do eco de fúria da tropa — mais junto vira
## mancha sólida, mais espaçado vira piscada em vez de rastro.
const ECHO_INTERVAL := 0.075
## Quanto tempo o herói segue em pose de ATAQUE depois de um golpe.
## ver docs/notas/heroes__hero_ultimate_system.md#last-swing-seconds
const LAST_SWING_SECONDS := 0.5
## Quanto dura a CHEGADA do herói (queda ou materialização, ver ENTRY_DROP de cada…
## ver docs/notas/heroes__hero_ultimate_system.md#entry-move-seconds
const ENTRY_MOVE_SECONDS := 0.46

## Já gastou o único uso? (ver BUTTON_TITLE pro porquê de isto ser a trava
## inteira — MatchUI lê daqui pro contador 1/1 do botão.)
func is_used(team: String) -> bool:
	if unlimited():
		return false
	return game.blue_hero_ultimate_used if team == "blue" else game.red_hero_ultimate_used

## ULT SEM LIMITE (09-29): só com preço em mana, senão viraria spam grátis.
## ver docs/notas/match__hero_mana.md#ult-sem-limite
func unlimited() -> bool:
	return mana_cost() > 0 and bool(game.hero_mana.tuning.get("ultimate_unlimited"))

## USOS EXTRAS do BAÚ DA ULTIMATE (2026-09-23, ver UltChest). Com bônus o uso
## natural nunca está gasto: o baú recarrega primeiro e só depois empilha.
var bonus_uses := {"blue": 0, "red": 0}

## Quantos ULTIMATES ainda restam (o selo do botão mostra).
func uses_left(team: String) -> int:
	return (0 if is_used(team) else 1) + int(bonus_uses.get(team, 0))

## O baú pagou: devolve o uso gasto, ou empilha um a mais.
func grant_extra_use(team: String, amount: int = 1) -> void:
	for _i in amount:
		if is_used(team):
			if team == "blue":
				game.blue_hero_ultimate_used = false
			else:
				game.red_hero_ultimate_used = false
		else:
			bonus_uses[team] = int(bonus_uses.get(team, 0)) + 1

func is_armed(team: String) -> bool:
	return game.blue_hero_ultimate_armed if team == "blue" else game.red_hero_ultimate_armed

## ENVIAR TORRE é um compromisso: enquanto a torre enviada continuar viva em
## campo, o time não pode usar a Ultimate. A limpeza aqui cobre qualquer saída
## da torre, inclusive morte da tropa-sombra do TowerMarch e venda/desmanche.
func tower_blocks_ultimate(team: String) -> bool:
	var stale_cells: Array[Vector2i] = []
	for raw_cell in game.hero_ultimate_tower_locks.keys():
		var cell: Vector2i = raw_cell
		var owner := str(game.hero_ultimate_tower_locks[raw_cell])
		if not game.towers.has(cell) or str(game.towers.get(cell, "")) != owner:
			stale_cells.append(cell)
	for cell in stale_cells:
		game.hero_ultimate_tower_locks.erase(cell)
	for raw_cell in game.hero_ultimate_tower_locks.keys():
		if str(game.hero_ultimate_tower_locks[raw_cell]) == team:
			return true
	return false

## Pronto = ainda tenho o uso e não tem outro show rolando. Só isso — ver
## BUTTON_TITLE. (O `hero_ultimate_active.is_empty()` não é uma trava de
## design, é o motor: dois shows ao mesmo tempo brigariam pela câmera.)
func is_ready(team: String) -> bool:
	if is_used(team) or is_armed(team):
		return false
	if not mana_ok(team):
		return false
	# DEFESA EM PESSOA travada: o último segundo é só da defesa (ver tower_guard.gd).
	if game.tower_health != null and game.tower_health.guard != null and game.tower_health.guard.locked(team):
		return false
	if tower_blocks_ultimate(team):
		return false
	# TRAVA 09-30: atacando torre ou com a DEFESA armada, sem ULT (ver action_locks.gd).
	if ActionLocks.ult_blocked(game, team):
		return false
	# Herói já na lane (ULT anterior ou skill): o deploy recusaria e a mana sumiria.
	if not game.hero_field_on() and game.hero_lane_unit != null and game.hero_lane_unit.deployed(team):
		return false
	# A FILA (2026-09-18): o show do OUTRO time não trava mais o botão — ele é
	# justamente a janela pra responder. O que continua travado é o meu próprio
	# show e uma resposta já guardada (um card de cada vez).
	# ver docs/notas/heroes__hero_ultimate_system.md#is-ready
	if game.hero_ultimate_active.is_empty():
		return true
	return queue.window_open(team) and not queue.has_pending()

## Preço em mana (09-29: 5 = barra cheia), além do uso único. 0 = mana desligada.
## ver docs/notas/heroes__hero_ultimate_system.md#mana
func mana_cost() -> int:
	var mana = game.hero_mana
	if mana == null or not mana.tuning.enabled:
		return 0
	var cost: Variant = mana.tuning.get("ultimate_cost")
	return maxi(int(cost), 0) if cost != null else 0

func mana_ok(team: String) -> bool:
	var cost := mana_cost()
	return cost <= 0 or free_now(team) or game.hero_mana.has(team, cost)

## ULT GRÁTIS do nv4 (10-01): o próximo ULT deste time sai sem mana? (carta escreve GRÁTIS)
## ver docs/notas/heroes__hero_ultimate_gift.md
func free_now(team: String) -> bool:
	return mana_cost() > 0 and gift != null and gift.ready(team)

## Linha do LEVEL UP no nível do presente ("" fora dele, ou sem preço em mana pra perdoar).
func free_unlock_text(level: int) -> String:
	return gift.unlock_text(level) if mana_cost() > 0 and gift != null else ""

## FORA DA TELA DE PREPARAÇÃO (Turno Zero) — pedido do usuário 2026-09-06: "remova ele…
## ver docs/notas/heroes__hero_ultimate_system.md#in-preparation
func in_preparation() -> bool:
	return game.turn_zero_system != null and game.turn_zero_system.holding_time()

## Pode acender/aceitar clique AGORA? O Ultimate só pode ser ativado durante o
## combate e começa imediatamente ao clicar.
## ver docs/notas/heroes__hero_ultimate_system.md#is-available
func is_available(team: String) -> bool:
	if in_preparation():
		return false
	# CLIENTE ONLINE (09-29): acende pelo que o retrato garante; o host decide.
	# ver docs/notas/heroes__hero_ultimate_system.md#cliente
	if game.net_match != null and game.net_match.is_client():
		return _client_available(team)
	if game.turn_phase != null and not game.turn_phase.can_use_ultimate(team):
		return false
	return is_ready(team)

## CLIENTE: quando saiu o pedido (tempo de parede); -1 = nenhum no ar.
var _client_sent_ms := -1
const CLIENT_SENT_HOLD_MS := 1500

func _client_available(team: String) -> bool:
	if _client_sent_ms >= 0:
		# Pedido no ar: apagada até o host mostrar o golpe (ou 1,5 s sem show nenhum).
		var waited: bool = Time.get_ticks_msec() - _client_sent_ms >= CLIENT_SENT_HOLD_MS
		if is_showing(team) or (waited and game.hero_ultimate_active.is_empty()):
			_client_sent_ms = -1
		else:
			return false
	if game.game_over or is_used(team) or is_armed(team) or not mana_ok(team) or is_showing(team):
		return false
	# O host recusa com o herói já na lane ou indo defender (is_ready): o retrato mostra os dois.
	if game.hero_lane_unit != null and game.hero_lane_unit.deployed(team):
		return false
	if game.tower_health != null and game.tower_health.guard != null and game.tower_health.guard.locked(team):
		return false
	if ActionLocks.ult_blocked(game, team):
		return false
	if not game.capture_contest.is_empty() or game.combat_phase == null or not game.combat_phase.live():
		return false
	return game.hero_stun == null or not game.hero_stun.stunned(team)

## Tem golpe rolando pra este time AGORA? Lido por ritual_system pra não
## arrastar o herói de volta pro cantinho no meio do show (era o "ele só anda
## pro norte e volta pra posição base" que o usuário viu em 2026-08-31).
func is_showing(team: String) -> bool:
	return not game.hero_ultimate_active.is_empty() and str(game.hero_ultimate_active.get("team", "")) == team

## Quantas tropas MEMBROS inimigas de `team` estão nas lanes onde o ultimate
## pode cair (ver _center_lanes — no campo único é a faixa larga inteira, no
## clássico as duas rotas do miolo). Conta membros de grupo, não Dictionaries.
func _enemy_bodies_in_lane(team: String) -> int:
	var enemy := _enemy_team(team)
	var lanes := _center_lanes()
	var total := 0
	for troop in game.troops:
		if str(troop.get("team", "")) != enemy:
			continue
		if int(troop.get("lane", -1)) not in lanes:
			continue
		total += game.troop_system._group_count(troop)
	return total

## A IA deve chamar o herói quando ele consegue defender uma frente real ou
## converter pressão em ataque. Ultimate não entra no repertório de feint:
## ele é público, imediato e só pode acontecer uma vez.
const AI_ULTIMATE_MIN_ENEMY_BODIES := 2

func ai_wants_ultimate(team: String) -> bool:
	if not is_available(team):
		return false
	var enemy := _enemy_team(team)
	var enemy_bodies := 0
	var friendly_bodies := 0
	var threat := 0.0
	for troop in game.troops:
		if int(troop.get("lane", -1)) not in _center_lanes():
			continue
		var count: int = game.troop_system._group_count(troop)
		if count <= 0:
			continue
		if str(troop.get("team", "")) == enemy:
			enemy_bodies += count
			var x: float = float(troop.get("x", 0.0))
			# Progresso rumo ao meu núcleo: cresce na direção correta para os
			# dois times e pesa a tropa que já está perto de marcar.
			var progress: float = x / float(maxi(game.COLS - 1, 1)) if team == "red" else 1.0 - x / float(maxi(game.COLS - 1, 1))
			threat += float(count) * (1.0 + 2.0 * clampf(progress, 0.0, 1.0))
		else:
			friendly_bodies += count
	if enemy_bodies < AI_ULTIMATE_MIN_ENEMY_BODIES:
		return false
	# ULT GRÁTIS (nv4): de graça não se guarda — sai já, com inimigo na lane.
	if free_now(team):
		return true
	var core: int = game.blue_core if team == "blue" else game.red_core
	var urgent_defense: bool = float(core) <= AI_ULTIMATE_CORE_HP and threat >= 3.0
	var losing_front: bool = threat >= 6.0 and friendly_bodies < enemy_bodies
	# O herói também pode converter uma boa marcha em pressão decisiva, mas só
	# depois que o rival já tomou dano e há escolta para ele não descer sozinho.
	var enemy_core: int = game.red_core if team == "blue" else game.blue_core
	var closing_push: bool = enemy_core <= 12 and friendly_bodies >= enemy_bodies and friendly_bodies >= 3
	return urgent_defense or losing_front or closing_push

## Índice do golpe escolhido no loadout (ver HeroUltimates.LOADOUT) pro herói de…
## ver docs/notas/heroes__hero_ultimate_system.md#ultimate-index-for-team
func _ultimate_index_for_team(team: String) -> int:
	return MatchConfig.player_ultimate_index if team == "blue" else MatchConfig.ai_ultimate_index

## Nome do golpe do herói de `team` (fixo a partida inteira) — lido em
## MatchUI._make_ui pro NameLabel do botão de cada lado, e de novo aqui pra
## faixa que estoura na tela.
func button_label(team: String) -> String:
	var default_name := HeroUltimates.name_for(game._hero_id_for_team(team), _ultimate_index_for_team(team))
	# Comprou um ultimate na loja? O card e o botão mostram O NOME DELE (ver
	# HeroUltimateMode.label): é assim que o adversário sabe o que está vindo.
	return HeroUltimateMode.label(team, default_name)

## Ícone do botão do herói de `team` (ver MatchUI._make_ui) — pedido do usuário…
## ver docs/notas/heroes__hero_ultimate_system.md#button-icon-2
func button_icon(team: String) -> String:
	var hero_id: String = game._hero_id_for_team(team)
	if hero_id.is_empty():
		return BUTTON_ICON
	var path := "res://ui/icones/botoes_ui/%s/ultimate.png" % hero_id
	return path if ResourceLoader.exists(path) else BUTTON_ICON

## Clique no botão. Só aceita durante o combate, com o uso ainda disponível.
## `_local_build_team()` decide de quem é o clique —
## sempre "blue" fora de online, "red" só quando isto é mesmo o cliente.
## `band`: a lane que a carta escolheu (card_lane_pick.gd); -1 = a mais ameaçada.
func _try_ultimate(band: float = -1.0) -> void:
	if game.game_over or not game.capture_contest.is_empty():
		return
	var team: String = game._local_build_team()
	# `is_available` e não `is_ready`: durante a PREPARAÇÃO o botão nem está na tela (ver…
	# ver docs/notas/heroes__hero_ultimate_system.md#bloco-21
	if not is_available(team):
		return
	# A LANE VOLTOU A SER ESCOLHA (09-29): a carta pergunta e chega aqui com ela.
	# Sem escolha (botão antigo, IA, fila) segue a mais ameaçada.
	# ver docs/notas/heroes__hero_ultimate_system.md#clicou-ultou
	game.tower_system._clear_tower_ghost()
	game.selected_action = ""
	game.pending_tower_slot = ""
	fire(team, band)


## O OK DA MIRA SELOU. Daqui pra frente é o caminho de sempre: no cliente
## online a faixa viaja com a ordem e quem dispara é o host.
## ver docs/notas/heroes__hero_ultimate_system.md#fire
func fire(team: String, band: float) -> void:
	if not is_available(team):
		return
	if game.net_match != null and game.net_match.is_client():
		# Não arma o flag: o retrato seguinte apagava e a carta sumia e voltava acesa.
		_client_sent_ms = Time.get_ticks_msec()
		game.net_match.client_send_hero_ultimate(band)
		game.status = "%s enviado ao host." % button_label(team)
		AudioManager.play_ui("Clique")
		return
	accept(team, band)
	AudioManager.play_ui("Clique")


## FILA OU AGORA — o único ponto que decide isso, pros dois caminhos (o clique
## local e a ordem que chega do cliente online). Com show do adversário
## rolando, o golpe entra na fila e sobe quando a cena dele baixar.
## ver docs/notas/heroes__hero_ultimate_system.md#accept
func accept(team: String, band: float) -> bool:
	if queue.push(team, band):
		game.status = "%s na fila." % button_label(team)
		return true
	return _activate_now(team, band)


## Começa durante o combate, substituindo qualquer ação de herói em andamento
## do mesmo jeito que a ordem de Ultimate substituía no commit da virada.
func _activate_now(team: String, band: float = -1.0) -> bool:
	if not is_available(team):
		return false
	# HERÓI EM CAMPO: a obra sobe sozinha, o ultimate não a larga (ver hero_field.gd).
	if not game.hero_field_on():
		game.ritual_orders.maybe_abandon_departed_project(team, {"type": "hero_ultimate"})
	game.ritual_orders.clear_active_order(team)
	var reveal := {"type": "hero_ultimate", "cost": 0}
	if team == "blue":
		game.blue_revealed = reveal
	else:
		game.red_revealed = reveal
	_begin(team, band)
	return true

# ─── escolha de onde o show acontece ───

## A lane MAIS AMEAÇADA — não a mais cheia.
## ver docs/notas/heroes__hero_ultimate_system.md#pick-threat-lane
func _pick_threat_lane(team: String) -> int:
	var enemy := _enemy_team(team)
	var candidates := _center_lanes()
	var best_lane: int = int(candidates[0])
	var best_score := -1.0
	for lane in candidates:
		var score := 0.0
		for troop in game.troops:
			if str(troop.get("team", "")) != enemy or int(troop.get("lane", -1)) != int(lane):
				continue
			var count: int = game.troop_system._group_count(troop)
			if count <= 0:
				continue
			var troop_x: float = float(troop.get("x", 0.0))
			# Progresso rumo ao MEU núcleo: pro azul isso cresce quando x BAIXA (o vermelho vem…
			# ver docs/notas/heroes__hero_ultimate_system.md#progress
			var progress: float = troop_x if team == "red" else (float(game.COLS) - troop_x)
			score += float(count) * maxf(progress, 1.0)
		if score > best_score:
			best_score = score
			best_lane = int(lane)
	return best_lane

## Lanes em que o ultimate PODE acontecer: só as do miolo do tabuleiro (2026-08-31…
## ver docs/notas/heroes__hero_ultimate_system.md#center-lanes
func _center_lanes() -> Array:
	if game.wide_central_lane:
		return [game.FIELD_LANE]
	return game.CENTRAL_LANES

## Em que FILEIRA (float) o herói pousa.
## ver docs/notas/heroes__hero_ultimate_system.md#entry-row
func _entry_row(lane: int) -> float:
	if game.wide_central_lane:
		return float(game.FIELD_LANE) + float(game.FIELD_SPAN) * 0.5
	return float(lane)

## Quem está ao alcance do golpe AGORA — reconsultado a cada golpe, porque os golpes…
## ver docs/notas/heroes__hero_ultimate_system.md#targets-in-reach
func _targets_in_reach(state: Dictionary, radius: float) -> Array:
	var col: float = float(state.col)
	var row: float = float(state.row)
	var lane: int = int(state.lane)
	var team: String = str(state.team)
	var enemy: String = str(state.get("enemy_team", _enemy_team(team)))
	var result: Array = []
	for troop in game.troops:
		if str(troop.get("team", "")) != enemy or int(troop.get("lane", -1)) != lane:
			continue
		if game.troop_system._group_count(troop) <= 0:
			continue
		var troop_x: float = float(troop.get("x", 0.0))
		# Teto de meio-campo, ANTES do alcance da receita: nada além da metade
		# do mapa leva golpe, nem que o braço do herói chegue lá.
		if _beyond_strike_limit(team, troop_x):
			continue
		if absf(troop_x - col) > radius:
			continue
		# SÓ A FAIXA ESCOLHIDA (2026-09-18): quem marcha na outra metade do
		# campo não leva golpe nenhum, nem que esteja ao alcance do braço. É
		# este recorte o nerf — antes o golpe limpava a lane inteira.
		if not HeroUltimateBand.contains(troop, float(state.get("band", 0.0))):
			continue
		if absf(game._troop_visual_row(troop) - row) > ROW_REACH:
			continue
		result.append(troop)
	return result

# ─── ciclo de vida do golpe ───

## Chamado pela ordem da virada (ver ritual_system._begin_order, case "hero_ultimate").
## ver docs/notas/heroes__hero_ultimate_system.md#begin
func _begin(team: String, band: float = -1.0) -> void:
	if team != "blue" and team != "red":
		return
	# HERÓI EM CAMPO: sai da faixa na hora; o fim do show o devolve (ver hero_field.gd).
	if game.hero_field_on() and game.hero_lane_unit != null:
		game.hero_lane_unit.retire(team)
	# A MANA sai junto com o uso (09-29, ver mana_cost) — menos no ULT GRÁTIS do nv4 (10-01).
	if free_now(team):
		gift.spend(team)
	elif mana_cost() > 0 and game.hero_mana != null:
		game.hero_mana.spend(team, mana_cost())
	# Uso EXTRA do baú sai primeiro: o natural continua de pé (ver bonus_uses).
	var spent_bonus: bool = int(bonus_uses.get(team, 0)) > 0
	if spent_bonus:
		bonus_uses[team] = int(bonus_uses[team]) - 1
	if team == "blue":
		game.blue_hero_ultimate_used = not spent_bonus
		game.blue_hero_ultimate_armed = false
	else:
		game.red_hero_ultimate_used = not spent_bonus
		game.red_hero_ultimate_armed = false
	# Maestro sai da casa atual. A encenação antiga mudava a célula para a
	# entrada junto ao núcleo antes do deploy e acrescentava uma segunda ida.
	if HeroUltimateMode.for_team(team) == HeroUltimateMode.MAESTRO:
		if band < 0.0:
			band = HeroUltimateBand.threat_band(game, team)
		var maestro_path: Array[Vector2i] = []
		if team == "blue":
			game.blue_path = maestro_path
		else:
			game.red_path = maestro_path
		_maestro_show(team)
		if game.hero_lane_unit != null:
			game.hero_lane_unit.deploy(team, band, HeroUltimateMode.MAESTRO)
		game.status = "%s: %s!" % [game._team_name(team), button_label(team)]
		return
	# ULT REPETIDO: sem card/música/tela parada — balão e ele desce andando da casa.
	if repeat.wants_quiet(team):
		if band < 0.0:
			band = HeroUltimateBand.threat_band(game, team)
		repeat.announce(team)
		var no_path: Array[Vector2i] = []
		if team == "blue":
			game.blue_path = no_path
		else:
			game.red_path = no_path
		if game.hero_lane_unit != null:
			game.hero_lane_unit.deploy(team, band, HeroUltimateMode.NORMAL, true)
		game.status = "%s: %s!" % [game._team_name(team), button_label(team)]
		return
	repeat.note_full_show(team)
	var hero_id: String = game._hero_id_for_team(team)
	var ultimate_index := _ultimate_index_for_team(team)
	# Grito do ult (ver HeroAnthems.ultimate_track_of / MusicManager.
	# ver docs/notas/heroes__hero_ultimate_system.md#bloco-30
	AudioManager.set_blackout_filter(false)
	# A música do golpe pode ter sido TROCADA por um hino na janela de BUILDS
	# (2026-09-10, ver HeroAnthems.ultimate_music_track_for). A troca é local:
	# só o time deste aparelho ouve a escolha dele; o do outro lado toca a
	# faixa de fábrica.
	var ultimate_track := HeroAnthems.ultimate_track_of(hero_id)
	if team == game._local_build_team():
		ultimate_track = HeroAnthems.ultimate_music_track_for(hero_id)
	MusicManager.begin_ultimate_stinger(ultimate_track)
	# Instanciada 1x aqui e guardada no estado (não é static — mesmo padrão de
	# troop_abilities._troop_behavior/TROOP_BEHAVIORS: `.new()` a partir do
	# GDScript pré-carregado, chama método de INSTÂNCIA depois).
	var script: GDScript = HeroUltimates.script_for(hero_id, ultimate_index)
	var recipe = script.new()
	var lane: int = int(_center_lanes()[0])
	# A FAIXA (2026-09-18, ver HeroUltimateBand): o golpe cai numa metade do
	# campo, não na lane inteira. Sem escolha do jogador (IA, ou faixa fora do
	# intervalo) vale a mais ameaçada — a mesma conta que escolhia a lane.
	if band < 0.0:
		band = HeroUltimateBand.threat_band(game, team)
	var dir := _forward_dir(team)
	# ENTRY_COLUMN espelhado: o vermelho entra perto da PRÓPRIA base
	# (x=COLS-1), nunca da alheia — mesma lógica de "nascer na porta pra
	# defender de verdade" que já valia pro azul.
	var col := float(ENTRY_COLUMN) if team == "blue" else float(game.COLS - 1 - ENTRY_COLUMN)
	var row := HeroUltimateBand.row_of(game, band)
	# A célula INTEIRA continua existindo (game.blue_cell/red_cell é Vector2i e o resto…
	# ver docs/notas/heroes__hero_ultimate_system.md#cell
	var cell := _rounded_cell(col, row)
	if team == "blue":
		game.blue_cell = cell
	else:
		game.red_cell = cell
	# Corta qualquer caminho que o herói ainda estivesse andando (ex.: a caminho de…
	# ver docs/notas/heroes__hero_ultimate_system.md#empty-path
	var empty_path: Array[Vector2i] = []
	if team == "blue":
		game.blue_path = empty_path
	else:
		game.red_path = empty_path
	game.hero_ultimate_active = {
		"hero": hero_id,
		# ÍNDICE do golpe escolhido (loadout, ver HeroUltimates.LOADOUT) — junto com `hero` é…
		# ver docs/notas/heroes__hero_ultimate_system.md#bloco-33
		"ultimate_index": ultimate_index,
		"recipe": recipe,
		"team": team,
		# Time DAS TROPAS-ALVO — guardado aqui pra _targets_in_reach/
		# _hold_the_line/_has_enemy_ahead/targets_behind não precisarem
		# recalcular (e pras receitas poderem ler direto se um dia precisarem).
		"enemy_team": _enemy_team(team),
		# Sentido de marcha/mira: +1 = x crescente (azul, rumo ao núcleo vermelho), -1 = x…
		# ver docs/notas/heroes__hero_ultimate_system.md#bloco-34
		"dir": dir,
		"lane": lane,
		# A FAIXA escolhida (0..1 dentro da lane larga). É o recorte de TODO o
		# alcance do golpe (ver _targets_in_reach/_hold_the_line) e a faixa em
		# que ele fica de tropa quando a cena baixa (ver _finish).
		"band": band,
		# Posição CONTÍNUA do herói (coluna/fileira em unidades de grid, não pixel).
		# ver docs/notas/heroes__hero_ultimate_system.md#bloco-35
		"col": col,
		"row": row,
		"cell": cell,
		"phase": "entry",
		"clock": 0.0,
		"tick": 0,
		# Instante (no relógio do golpe) em que o PRÓXIMO golpe começa, e em que instante o…
		# ver docs/notas/heroes__hero_ultimate_system.md#bloco-36
		"next_swing_at": 0.0,
		"swing_at": -1.0,
		"end_at": 0.0,
		# Quanto dura a chegada DESTE golpe (a intro da música do herói, ou o FREEZE_SECONDS…
		# ver docs/notas/heroes__hero_ultimate_system.md#bloco-37
		"entry_seconds": _entry_seconds(hero_id),
		# Quando o CARTÃO sai e o herói pousa. Igual à abertura na maioria dos
		# heróis; na Lumali é bem antes, e o que sobra é ela andando e plantando
		# com o mundo ainda parado (ver HeroUltimateBeatTuning.card_seconds_of).
		"card_seconds": _card_seconds(hero_id),
		# Até onde ele pode chegar andando (ver _advance).
		"col_limit": col,
		# Progresso 1→0 da estocada do golpe e instante (no relógio do golpe)
		# em que ele para de socar (ver hero_is_striking).
		"lunge": 0.0,
		"attack_until": 0.0,
		"echo_at": 0.0,
		# Herói olhando pro PRÓPRIO núcleo em vez de pro inimigo. Só o fecho de
		# uma receita liga isto (ver OrcUltimate.on_finish) — ver
		# hero_faces_back.
		"facing_back": false,
	}
	# SAQUE: o baú já salta do herói rival quando o ultimate começa, durante a
	# apresentação. As coordenadas seguem no retrato para o cliente reproduzir o voo.
	if HeroUltimateMode.for_team(team) == HeroUltimateMode.LOOTER and game.hero_lane_unit != null:
		var chest_flight: Dictionary = game.hero_lane_unit.looter.prepare_ultimate(team, band)
		for key in chest_flight:
			game.hero_ultimate_active[key] = chest_flight[key]
	# Foco na posição CONTÍNUA (e não em _cell_to_pos(cell)): no campo único a
	# fileira dele é 3,5, e mirar a célula arredondada deixaria a câmera meia
	# casa fora do herói já na abertura da cena.
	stage.open(
		button_label(team),
		HeroUltimates.band_color(hero_id, ultimate_index),
		HeroUltimateFx.hero_pos(game, game.hero_ultimate_active),
		hero_id,
		float(game.hero_ultimate_active.card_seconds)
	)
	game.ritual_system._begin_dramatic_freeze(cell, false, "", float(game.hero_ultimate_active.entry_seconds), "ultimate")
	# CARGA: o que a receita quiser fazer AINDA COM O MUNDO PARADO, entre o cartão sair e…
	# ver docs/notas/heroes__hero_ultimate_system.md#bloco-38
	if LANE_TUNING.legacy_strikes_enabled and recipe.has_method("on_charge"):
		recipe.call("on_charge", game, game.hero_ultimate_active)
	# SEM A RISADA (2026-09-07, pedido do usuário: "tire esse efeito sonoro de uma risada…
	# ver docs/notas/heroes__hero_ultimate_system.md#bloco-39
	game.status = "%s: %s!" % [game._team_name(team), button_label(team)]

## Chamado todo frame por game._process, DEPOIS do corte por congelamento — ou seja…
## ver docs/notas/heroes__hero_ultimate_system.md#process-ticks
func _process_ticks(delta: float) -> void:
	if game.hero_ultimate_active.is_empty():
		return
	var state: Dictionary = game.hero_ultimate_active
	var recipe = state.recipe
	if recipe == null:
		_finish(state)
		return
	state.lunge = maxf(float(state.lunge) - delta / LUNGE_SECONDS, 0.0)
	# Fora do `match` de propósito: a lane fica travada em TODA fase em que o mundo anda…
	# ver docs/notas/heroes__hero_ultimate_system.md#bloco-41
	if LANE_TUNING.legacy_strikes_enabled:
		_hold_the_line(state)
	match str(state.phase):
		"entry":
			_open_show(state, recipe)
		"strike":
			state.clock = float(state.clock) + delta
			_advance(state, recipe, delta)
			_run_strikes(state, recipe)
		"outro":
			state.clock = float(state.clock) + delta
			if float(state.clock) >= OUTRO_SECONDS:
				_finish(state)

## Primeiro frame com o mundo andando de novo: a tela acabou de descongelar, a câmera…
## ver docs/notas/heroes__hero_ultimate_system.md#open-show
func _open_show(state: Dictionary, recipe) -> void:
	state.phase = "strike"
	state.clock = 0.0
	state.next_swing_at = _first_swing_at(state, recipe)
	state.swing_at = -1.0
	var team: String = str(state.team)
	var dir: float = float(state.get("dir", 1.0))
	var raw_limit: float = float(state.col) + dir * float(recipe.ADVANCE_CELLS)
	# Teto do passeio: no máximo ADVANCE_CELLS à frente de onde ele pousou, e nunca além…
	# ver docs/notas/heroes__hero_ultimate_system.md#bloco-43
	state.col_limit = minf(raw_limit, _strike_limit_col(team)) if team == "blue" else maxf(raw_limit, _strike_limit_col(team))
	stage.settle()
	# O ÚLTIMO GANCHO DA RECEITA (2026-09-18): com o golpe antigo desligado ele
	# também não roda. Era o que ainda aparecia em jogo — o anel, a onda de
	# choque, o tremor e o som da chegada da Velara. Pedido: "eu quero ela
	# somente como tropa".
	if LANE_TUNING.legacy_strikes_enabled:
		recipe.on_entry(game, state)

## ─────────────────────── O COMPASSO DO GOLPE ─────────────────────── Quatro contas…
## ver docs/notas/heroes__hero_ultimate_system.md#bloco-44

## O tipo de ARTE do herói do golpe. É o mesmo id do herói ("orc", "vampire"…)
## que MatchConfig.player_hero guarda e que match_renderer._draw_hero usa pra
## escolher a folha — por isso serve direto de chave pro SwingClock.
func _hero_art_type(state: Dictionary) -> String:
	return str(state.hero)

## Quanto dura a CHEGADA: até a batida forte da música do herói, se ele já estiver…
## ver docs/notas/heroes__hero_ultimate_system.md#entry-seconds
func _entry_seconds(hero_id: String) -> float:
	var downbeat: float = BEAT_TUNING.downbeat_of(hero_id)
	if downbeat <= 0.0:
		return FREEZE_SECONDS
	# Sem o golpe antigo o mundo solta quando o CARTÃO sai (Lumali: 2,11 e não 4,21).
	# ver docs/notas/heroes__hero_ultimate_system.md#sem-espera-no-pouso
	var card: float = BEAT_TUNING.card_seconds_of(hero_id)
	if not LANE_TUNING.legacy_strikes_enabled and card > 0.0:
		downbeat = minf(downbeat, card)
	return MusicManager.ULTIMATE_SILENCE_WAIT_SECONDS + downbeat

## Segundos de um golpe pro outro: a batida da música, ou o TICK_INTERVAL da receita…
## ver docs/notas/heroes__hero_ultimate_system.md#card-seconds
func _card_seconds(hero_id: String) -> float:
	var card: float = BEAT_TUNING.card_seconds_of(hero_id)
	if card <= 0.0:
		return _entry_seconds(hero_id)
	return MusicManager.ULTIMATE_SILENCE_WAIT_SECONDS + card


func _swing_interval(state: Dictionary, recipe) -> float:
	var beat: float = BEAT_TUNING.beat_of(str(state.hero))
	return beat if beat > 0.0 else float(recipe.TICK_INTERVAL)

## Do começo do golpe até o machado encostar (quadro do contato ÷ fps).
func _impact_delay(state: Dictionary) -> float:
	return SwingClock.impact_delay(game, _hero_art_type(state), game.SPRITE_FPS)

## Quando o PRIMEIRO golpe começa, contado do instante em que o mundo volta a andar (=…
## ver docs/notas/heroes__hero_ultimate_system.md#first-swing-at
func _first_swing_at(state: Dictionary, recipe) -> float:
	var hero_id: String = str(state.hero)
	var beat: float = BEAT_TUNING.beat_of(hero_id)
	if beat <= 0.0:
		return float(recipe.LEAD_IN)
	# O primeiro CONTATO cai em `downbeat + lead_in_beats` da música; o relógio do golpe…
	# ver docs/notas/heroes__hero_ultimate_system.md#target
	var target: float = BEAT_TUNING.downbeat_of(hero_id) + beat * BEAT_TUNING.lead_in_beats_of(hero_id)
	var first_impact: float = maxf(target - float(state.get("entry_seconds", 0.0)) + MusicManager.ULTIMATE_SILENCE_WAIT_SECONDS, 0.0)
	return maxf(first_impact - _impact_delay(state), 0.0)

## CLIENTE ONLINE: anda com o relógio do golpe entre dois retratos do host (ver…
## ver docs/notas/heroes__hero_ultimate_system.md#client-advance-clock
func client_advance_clock(delta: float) -> void:
	if game.hero_ultimate_active.is_empty():
		return
	var state: Dictionary = game.hero_ultimate_active
	if str(state.phase) != "strike":
		return
	state.clock = float(state.clock) + delta


## QUE QUADRO DA FOLHA DE ATAQUE DESENHAR AGORA — lido por match_renderer._draw_hero.
## ver docs/notas/heroes__hero_ultimate_system.md#swing-pose-frame
func swing_pose_frame(character_type: String) -> int:
	if game.hero_ultimate_active.is_empty():
		return -1
	var state: Dictionary = game.hero_ultimate_active
	if str(state.phase) != "strike":
		return -1
	var swing_at: float = float(state.get("swing_at", -1.0))
	# Entre um golpe e o outro ele fica no primeiro quadro (arma em posição),
	# nunca de volta no laço solto — o laço é o que fazia a folha deslizar por
	# cima da cadência e tirar o estouro de cima do machado.
	if swing_at < 0.0:
		return 0
	return SwingClock.pose_frame(game, character_type, float(state.clock) - swing_at, game.SPRITE_FPS)

func _run_strikes(state: Dictionary, recipe) -> void:
	# SÓ A CHEGADA (2026-09-18, pedido do usuário: "deixe apenas ela chegando lá
	# e lutando junto com a tropa"). Ele pousa, segura a pose um instante e a
	# cena baixa — quem briga a partir daí é a TROPA dele (HeroLaneUnit), não a
	# receita. `run_tick`/`on_finish`/`on_charge` ficam guardados pra LOJA.
	# ver docs/notas/heroes__hero_ultimate_system.md#so-a-chegada
	if not LANE_TUNING.legacy_strikes_enabled:
		# Direto pra faixa, sem o "outro" de 0,9s (era a câmera do golpe antigo).
		# ver docs/notas/heroes__hero_ultimate_system.md#sem-espera-no-pouso
		if float(state.clock) >= LANE_TUNING.landing_hold_seconds:
			_finish(state)
		return
	var tick: int = int(state.tick)
	var total: int = int(recipe.TICK_COUNT)
	if tick >= total:
		if float(state.clock) >= float(state.end_at):
			# A cena NÃO baixa aqui: a câmera segura mais OUTRO_SECONDS em cima dele (é _finish…
			# ver docs/notas/heroes__hero_ultimate_system.md#bloco-51
			state.lunge = 1.0
			recipe.on_finish(game, state)
			state.phase = "outro"
			state.clock = 0.0
		return
	var clock: float = float(state.clock)
	# ① O BRAÇO SOBE. O golpe COMEÇA aqui: a folha de ataque sai do primeiro
	# quadro (ver swing_pose_frame) e no mundo não acontece nada ainda.
	if float(state.swing_at) < 0.0:
		if clock < float(state.next_swing_at):
			return
		# Ancorado no instante AGENDADO, não no `clock` deste frame: a 60 fps
		# cada golpe herdaria até 16ms de atraso, e cinco golpes empilhando isso
		# já saem visivelmente da batida da música.
		state.swing_at = float(state.next_swing_at)
		# Pose de ataque garantida pelo gesto INTEIRO (contato + recuperação), com piso de…
		# ver docs/notas/heroes__hero_ultimate_system.md#bloco-52
		state.attack_until = float(state.swing_at) + maxf(
			SwingClock.swing_seconds(game, _hero_art_type(state), game.SPRITE_FPS),
			_impact_delay(state) + LAST_SWING_SECONDS
		)
		return
	# ② O CONTATO. O efeito e o dano só saem quando a animação ENTRA no quadro
	# anotado em impact_frames.gd (Gorlas: o 7º de 9) — é isto que faz o estouro
	# nascer junto do machado em vez de antes ou depois dele.
	if clock < float(state.swing_at) + _impact_delay(state):
		return
	recipe.run_tick(game, state, _targets_in_reach(state, float(recipe.RADIUS_CELLS)), tick)
	# Uma varrida só de cadáver por golpe, aqui e não dentro de cada receita —
	# elas não precisam lembrar disso, e chamar 4x no mesmo frame é desperdício.
	game.tower_system._purge_dead_troops()
	state.tick = tick + 1
	state.lunge = 1.0
	# O relógio do próximo golpe sai do AGENDADO, nunca de `clock`: assim os
	# cinco golpes ficam na grade da música do começo ao fim.
	state.next_swing_at = float(state.next_swing_at) + _swing_interval(state, recipe)
	state.swing_at = -1.0
	if int(state.tick) >= total:
		state.end_at = clock + float(recipe.TAIL)

## Prende no lugar quem JÁ PASSOU do herói.
## ver docs/notas/heroes__hero_ultimate_system.md#hold-the-line
func _hold_the_line(state: Dictionary) -> void:
	var col: float = float(state.col)
	var lane: int = int(state.lane)
	var enemy: String = str(state.get("enemy_team", _enemy_team(str(state.team))))
	var dir: float = float(state.get("dir", 1.0))
	for troop in game.troops:
		if str(troop.get("team", "")) != enemy or int(troop.get("lane", -1)) != lane:
			continue
		if game.troop_system._group_count(troop) <= 0:
			continue
		# "já passou" o herói rumo ao MEU núcleo: pro azul é x MENOR (mais perto do próprio…
		# ver docs/notas/heroes__hero_ultimate_system.md#bloco-54
		if (float(troop.get("x", 0.0)) - col) * dir > HOLD_MARGIN_CELLS:
			continue
		# Só quem está na faixa dele — ver _targets_in_reach.
		if not HeroUltimateBand.contains(troop, float(state.get("band", 0.0))):
			continue
		game.troop_system._apply_status(troop, "preso", HOLD_REFRESH_SECONDS)

## O avanço pela lane, agora CONTÍNUO (2026-08-31, pedido do usuário: "que acha da…
## ver docs/notas/heroes__hero_ultimate_system.md#advance
func _advance(state: Dictionary, recipe, delta: float) -> void:
	# Sem o golpe antigo ele não passeia: pousou, pousou. O deslocamento dele
	# passa a ser a marcha da TROPA, depois que a cena baixa.
	if not LANE_TUNING.legacy_strikes_enabled:
		return
	var col: float = float(state.col)
	var limit: float = float(state.col_limit)
	var dir: float = float(state.get("dir", 1.0))
	# "ainda não chegou no limite" também espelha: azul anda até col>=limit
	# (limit é um TETO); vermelho anda até col<=limit (limit é um PISO,
	# porque ele desce em x).
	var reached_limit: bool = (col >= limit) if dir > 0.0 else (col <= limit)
	if reached_limit or not _has_enemy_ahead(state):
		return
	var span: float = maxf(float(recipe.TICK_COUNT) * _swing_interval(state, recipe), 0.1)
	var speed: float = float(recipe.ADVANCE_CELLS) / span
	state.col = (minf(col + speed * delta, limit)) if dir > 0.0 else (maxf(col - speed * delta, limit))
	var next := _rounded_cell(float(state.col), float(state.row))
	if next != state.cell:
		state.cell = next
		if str(state.team) == "blue":
			game.blue_cell = next
		else:
			game.red_cell = next
		AudioManager.play_hero_step()
	stage.set_focus(HeroUltimateFx.hero_pos(game, state))

## A célula INTEIRA que corresponde à posição contínua — presa dentro do
## tabuleiro pra nenhum arredondamento cuspir game.blue_cell pra fora dele.
func _rounded_cell(col: float, row: float) -> Vector2i:
	return Vector2i(
		clampi(int(round(col)), 0, game.COLS - 1),
		clampi(int(round(row)), 0, game.ROWS - 1)
	)

## Sobrou inimigo vivo ADIANTE do herói nesta lane? (meia célula de folga pra
## não contar quem está praticamente em cima dele). Ver _advance.
func _has_enemy_ahead(state: Dictionary) -> bool:
	var col: float = float(state.col)
	var lane: int = int(state.lane)
	var team: String = str(state.team)
	var enemy: String = str(state.get("enemy_team", _enemy_team(team)))
	var dir: float = float(state.get("dir", 1.0))
	for troop in game.troops:
		if str(troop.get("team", "")) != enemy or int(troop.get("lane", -1)) != lane:
			continue
		if game.troop_system._group_count(troop) <= 0:
			continue
		var troop_x: float = float(troop.get("x", 0.0))
		# Quem já está além do meio-campo não conta: ele não vai atrás (o dano
		# nem alcança lá, ver _strike_limit_col/_beyond_strike_limit).
		if _beyond_strike_limit(team, troop_x):
			continue
		if not HeroUltimateBand.contains(troop, float(state.get("band", 0.0))):
			continue
		if (troop_x - col) * dir > 0.5:
			return true
	return false

func _finish(state: Dictionary) -> void:
	var team := str(state.get("team", ""))
	var band: float = float(state.get("band", 0.0))
	stage.close()
	# Cada ultimate só pode ser usado uma vez na partida. Depois do último
	# quadro, a receita solta as PackedScenes que trouxe sob demanda; nós de
	# efeito que ainda estejam terminando preservam suas próprias referências.
	var recipe = state.get("recipe")
	if recipe != null and recipe.has_method("release_art"):
		recipe.call("release_art")
	game.hero_ultimate_active = {}
	# O HERÓI FICA. A cena baixa e ele NÃO volta pro platô: vira uma unidade de
	# combate na faixa que o jogador escolheu (ver HeroLaneUnit) — é o
	# redesenho de 2026-09-18, "o herói entra realmente ali no campo de
	# batalha, vira mais uma tropa... tropa nível 4".
	var mode := HeroUltimateMode.for_team(team)
	if game.hero_lane_unit != null and (team == "blue" or team == "red"):
		# A entrada pode ser a normal ou uma comprada em SKINS > ULTIMATE (ver
		# HeroUltimateMode). Cada item recusa sozinho quando não dá pra valer,
		# e aí a marcha de sempre volta.
		game.hero_lane_unit.deploy(team, band, mode, true)
	# A RESPOSTA ENTRA AGORA (ver HeroUltimateQueue.release): um card de cada
	# vez, e o segundo só existe porque foi clicado durante o primeiro.
	queue.release()
	# A interrupção clicada durante o show só entra agora. O callback é a
	# autoridade do fim real da animação; não há timer aproximado nem corrida
	# com a fase de combate.
	if team == "blue" or team == "red":
		game.ritual_system._resolve_interrupt_after_ultimate(team)
	# Devolve o abafador do apagão, se ele ainda estiver valendo (ver _begin).
	if int(game.arcane_blackout_beats) > 0:
		AudioManager.set_blackout_filter(true)
	# NÃO chama MusicManager.end_ultimate_stinger() aqui — pedido do usuário 2026-09-02…
	# ver docs/notas/heroes__hero_ultimate_system.md#bloco-56

# ─── encenação e desenho ───

## Um frame de encenação (câmera/tremor/tarjas/faixa). Chamada por
## game._process ANTES do corte por congelamento, ao contrário de
## _process_ticks — a cena da entrada acontece justamente com o mundo parado.
func stage_process() -> void:
	# Cena do Maestro não tem hero_ultimate_active pra fechar: baixa quando a tela solta.
	if _maestro_stage_open and game.freeze_until_ms == 0:
		_maestro_stage_open = false
		stage.close()
	stage.process()

## CARD + TELA PARADA do Maestro (10-03): a entrada imediata de 10-02 pulava os
## dois. Ele continua saindo da casa (deploy) — só anda quando a tela solta.
var _maestro_stage_open := false
func _maestro_show(team: String) -> void:
	var hero_id: String = game._hero_id_for_team(team)
	var index := _ultimate_index_for_team(team)
	var cell: Vector2i = game.blue_cell if team == "blue" else game.red_cell
	AudioManager.set_blackout_filter(false)
	var track := HeroAnthems.ultimate_track_of(hero_id)
	if team == game._local_build_team():
		track = HeroAnthems.ultimate_music_track_for(hero_id)
	MusicManager.begin_ultimate_stinger(track)
	var card_seconds := _card_seconds(hero_id)
	stage.open(button_label(team), HeroUltimates.band_color(hero_id, index), game._cell_to_pos(cell), hero_id, card_seconds)
	_maestro_stage_open = true
	game.ritual_system._begin_dramatic_freeze(cell, false, "", card_seconds, "ultimate")

## Deslocamento em PIXEL do sprite do herói durante o golpe (ver…
## ver docs/notas/heroes__hero_ultimate_system.md#hero-draw-offset
func hero_draw_offset() -> Vector2:
	if game.hero_ultimate_active.is_empty():
		return Vector2.ZERO
	var state: Dictionary = game.hero_ultimate_active
	var recipe = state.recipe
	if recipe == null:
		return Vector2.ZERO
	if str(state.phase) == "entry":
		var landing := Vector2(
			(float(state.col) - float(state.cell.x)) * game.CELL,
			(float(state.row) - float(state.cell.y)) * game.CELL
		)
		var drop: float = float(recipe.ENTRY_DROP)
		if drop <= 0.0:
			return landing
		# Ele fica PENDURADO no ar em cima da lane enquanto a faixa entra e a câmera fecha, e…
		# ver docs/notas/heroes__hero_ultimate_system.md#t
		var t: float = _entry_progress()
		return landing - Vector2(0.0, drop * (1.0 - t * t))
	# A DIFERENÇA entre onde ele está de verdade (col/row contínuos) e a célula inteira…
	# ver docs/notas/heroes__hero_ultimate_system.md#cell-2
	var cell: Vector2i = state.cell
	var free_move := Vector2(
		(float(state.col) - float(cell.x)) * game.CELL,
		(float(state.row) - float(cell.y)) * game.CELL
	)
	# sin(t * PI/2): a estocada é MÁXIMA no frame do golpe e volta suavizando —
	# o contrário (crescer depois do impacto) leria como o herói se ajeitando
	# atrasado, não como a força saindo dele.
	var lunge: float = sin(float(state.lunge) * PI * 0.5)
	return free_move + Vector2(LUNGE_PIXELS * lunge, -3.0 * lunge)

## 0 → 1 no fim da pausa da chegada.
## ver docs/notas/heroes__hero_ultimate_system.md#entry-progress
func _entry_progress() -> float:
	var state: Dictionary = game.hero_ultimate_active
	# O POUSO acontece no fim do CARTÃO, não no fim da abertura: na Lumali os
	# dois são coisas diferentes (ela pousa e ainda anda dois segundos com o
	# mundo parado). Nos outros três os dois valores são o mesmo número.
	var land_at: float = float(state.get("card_seconds", state.get("entry_seconds", FREEZE_SECONDS)))
	var remaining: float = maxf(land_at - stage.age(), 0.0)
	# A QUEDA dura UMA BATIDA no herói já casado com a música: ele solta no
	# pulso anterior e encosta no chão no downbeat, então a descida inteira é
	# um tempo do compasso em vez de um número solto.
	var fall: float = BEAT_TUNING.beat_of(str(state.get("hero", "")))
	if fall <= 0.0:
		fall = ENTRY_MOVE_SECONDS
	return clampf(1.0 - remaining / fall, 0.0, 1.0)

## O herói está de fato GOLPEANDO agora?
## ver docs/notas/heroes__hero_ultimate_system.md#hero-is-striking
func hero_is_striking() -> bool:
	if game.hero_ultimate_active.is_empty():
		return false
	# Sem o golpe antigo ele NUNCA soca: a apresentação é ele chegando. A pose
	# de ataque no pouso era o resto que sobrava do ultimate velho.
	if not LANE_TUNING.legacy_strikes_enabled:
		return false
	var state: Dictionary = game.hero_ultimate_active
	var phase := str(state.phase)
	if phase == "entry":
		return true
	# SAÍDA DE CENA: só o tempo do golpe de fecho (ver o ramo on_finish em
	# _run_strikes) — depois dele o herói fica plantado até a cena baixar.
	if phase == "outro":
		return float(state.clock) < LAST_SWING_SECONDS
	if phase != "strike":
		return false
	return float(state.clock) < float(state.attack_until)

## Quem ficou pra TRÁS do herói nesta lane — exatamente o pelotão que _hold_the_line…
## ver docs/notas/heroes__hero_ultimate_system.md#targets-behind
func targets_behind(state: Dictionary) -> Array:
	var col: float = float(state.col)
	var lane: int = int(state.lane)
	var enemy: String = str(state.get("enemy_team", _enemy_team(str(state.team))))
	var dir: float = float(state.get("dir", 1.0))
	var result: Array = []
	for troop in game.troops:
		if str(troop.get("team", "")) != enemy or int(troop.get("lane", -1)) != lane:
			continue
		if game.troop_system._group_count(troop) <= 0:
			continue
		# Mesmo espelho de _hold_the_line — este é o MESMO pelotão que ela
		# está segurando.
		if (float(troop.get("x", 0.0)) - col) * dir > HOLD_MARGIN_CELLS:
			continue
		result.append(troop)
	return result

## O herói está virado pro próprio núcleo (e não pro inimigo)? Lido por
## match_renderer._draw_hero pra espelhar o sprite. Ligado por quem quiser no
## `state` — hoje só o fecho do Orc, que vira e descarrega pra trás.
func hero_faces_back() -> bool:
	if game.hero_ultimate_active.is_empty():
		return false
	return bool(game.hero_ultimate_active.get("facing_back", false))

## Hora de soltar mais um clone do rastro?
## ver docs/notas/heroes__hero_ultimate_system.md#wants-echo
func wants_echo() -> bool:
	if not hero_is_striking() or str(game.hero_ultimate_active.phase) != "strike":
		return false
	var state: Dictionary = game.hero_ultimate_active
	var now: float = game.animation_clock
	if now < float(state.echo_at):
		return false
	state.echo_at = now + ECHO_INTERVAL
	return true

## Cor de assinatura do herói do golpe em andamento — usada pelo rastro (ver
## hero_ultimate_echo.spawn). Vazio fora do golpe nunca acontece: quem chama
## já checou wants_echo().
func hero_color() -> Color:
	if game.hero_ultimate_active.is_empty():
		return Color.WHITE
	return HeroUltimates.color_for(str(game.hero_ultimate_active.hero))

## O quanto o sprite dele cresce durante o golpe — o "herói entrando em ação" do…
## ver docs/notas/heroes__hero_ultimate_system.md#hero-draw-scale
func hero_draw_scale() -> float:
	if game.hero_ultimate_active.is_empty():
		return 1.0
	var state: Dictionary = game.hero_ultimate_active
	var recipe = state.recipe
	if recipe == null:
		return 1.0
	var scale: float = float(recipe.HERO_SCALE)
	# Herói de ENTRY_DROP zero não cai: ele SE MATERIALIZA (o Infernal acende no lugar…
	# ver docs/notas/heroes__hero_ultimate_system.md#bloco-65
	if str(state.phase) == "entry" and float(recipe.ENTRY_DROP) <= 0.0:
		return scale * lerpf(0.35, 1.0, _entry_progress())
	# INTRO DA MÚSICA: pendurado no ar esperando o downbeat, ele PULSA em cada batida da…
	# ver docs/notas/heroes__hero_ultimate_system.md#bloco-66
	if str(state.phase) == "entry":
		return scale * (1.0 + 0.07 * _entry_beat_pulse(state))
	return scale


## 1 no estalo de cada batida da intro, caindo pra 0 até a próxima.
## ver docs/notas/heroes__hero_ultimate_system.md#entry-beat-pulse
func _entry_beat_pulse(state: Dictionary) -> float:
	var beat: float = BEAT_TUNING.beat_of(str(state.get("hero", "")))
	if beat <= 0.0:
		return 0.0
	var landing: float = float(state.get("entry_seconds", FREEZE_SECONDS))
	var to_landing: float = maxf(landing - stage.age(), 0.0)
	# Fração que falta pra PRÓXIMA batida: vale ~1 logo DEPOIS de uma batida e vai a 0…
	# ver docs/notas/heroes__hero_ultimate_system.md#phase-left
	var phase_left: float = fmod(to_landing, beat) / beat
	return clampf((phase_left - 0.75) / 0.25, 0.0, 1.0)

extends RefCounted
class_name TowerArcaneEvents
## tower_arcane_events.gd — pedaço de tower_system.gd (quebra de 2026-09-09):
## o que o TABULEIRO faz com as torres sozinho, sem ninguém mandar. O relógio
## das torres caladas (profanada/apagada), a imunidade pós-captura, o APAGÃO
## TOTAL inteiro (telegrafia, entrada, duração, saída), o SURTO ARCANO
## (telegrafia, escolha de alvos, cacho) e a evolução automática da torre
## ver docs/notas/towers__tower_arcane_events.md#cabecalho
const LevelUpStage = preload("res://scripts/towers/tower_level_up_stage.gd")
var game: Node2D
var core: TowerSystem

func _init(match_node: Node2D, tower_system: TowerSystem) -> void:
	game = match_node
	core = tower_system

func _tick_disabled_towers() -> void:
	for cell in game.disabled_towers.keys():
		var remaining := int(game.disabled_towers[cell]) - 1
		if remaining <= 0:
			game.disabled_towers.erase(cell)
			game.disabled_tower_span.erase(cell)
			game.ritual_system._show_floating_alert("TORRE REATIVADA!", game.NEUTRAL, cell)
		else:
			game.disabled_towers[cell] = remaining

## Decai a proteção anti-captura (ver game.capture_immune_towers /
## _is_capturable_tower). Chamada de game._start_beat junto de
## _tick_disabled_towers — mesmo formato de contagem "batidas restantes".
func _tick_capture_immunity() -> void:
	for cell in game.capture_immune_towers.keys():
		var remaining := int(game.capture_immune_towers[cell]) - 1
		if remaining <= 0:
			game.capture_immune_towers.erase(cell)
		else:
			game.capture_immune_towers[cell] = remaining

## EVENTOS ARCANOS + AUTOEVOLUÇÃO DO ALTAR.
## ver docs/notas/towers__tower_arcane_events.md#tick-arcane-events
func _tick_arcane_events() -> void:
	# A evolução da Forja também roda no modo simplificado de 20 turnos.
	_tick_neutral_tower_evolve()
	if MatchConfig.simplified_run():
		return
	# 1) BLACKOUT em vigor: consome um turno do silêncio. Ao acabar, o som volta
	# ao normal (o filtro de agudos entra junto com o apagão, ver _tick_blackout).
	if game.arcane_blackout_beats > 0:
		game.arcane_blackout_beats -= 1
		if game.arcane_blackout_beats <= 0:
			AudioManager.set_blackout_filter(false)
			# A imunidade do GERADOR vale só pro apagão que acabou de passar
			# (ver blackout_shield.gd): o próximo tem que ser disputado de novo.
			game.blackout_shield.clear_immunity()
	# 2) CONTADOR DO APAGÃO TOTAL.
	# ver docs/notas/towers__tower_arcane_events.md#bloco-3
	_tick_blackout()

## O apagão é O EVENTO do mapa (2026-08-30, pedido do usuário: "precisamos fazer desse…
## ver docs/notas/towers__tower_arcane_events.md#tick-blackout
func _tick_blackout() -> void:
	# UM EVENTO POR RUN (2026-09-03, turno zero): o apagão só existe na partida em que o…
	# ver docs/notas/towers__tower_arcane_events.md#drawn
	var drawn := str(game.turn_zero_event_id)
	if drawn != TurnZeroSystem.LEGACY_ALL and drawn != "apagao":
		return
	# JÁ ZEROU E ESTÁ ESPERANDO O GERADOR DECIDIR (ver game.blackout_deploy_ pending /…
	# ver docs/notas/towers__tower_arcane_events.md#bloco-6
	if game.blackout_deploy_pending:
		return
	var next_left: int = game.blackout_turns_left - 1
	# As duas viradas em que o apagão TOMA A PALAVRA: a chegada do marcador (= aviso, já…
	# ver docs/notas/towers__tower_arcane_events.md#announces
	var announces: bool = next_left <= game.BLACKOUT_WARNING_TURNS
	var chest_spawn_due: bool = game.ult_chest != null and game.ult_chest.spawn_due_this_beat()
	# O GERADOR (blackout_shield.gd) é o único evento de mapa que NÃO disputa o palco com…
	# ver docs/notas/towers__tower_arcane_events.md#stage-busy
	var stage_busy: bool = (not game.map_event.is_empty() and not game.blackout_shield.is_open()) \
		or game.event_stage_beat == game.beat or chest_spawn_due
	if announces and stage_busy:
		# Palco ocupado — relíquia/célula acesa no tabuleiro, ou a Forja subindo de nível…
		# ver docs/notas/towers__tower_arcane_events.md#bloco-9
		return
	game.blackout_turns_left = next_left
	# CHEGADA DO EVENTO (2026-09-04, reescrito: a antiga janela de 3 viradas de aviso…
	# ver docs/notas/towers__tower_arcane_events.md#bloco-10
	if game.blackout_turns_left == game.BLACKOUT_WARNING_TURNS:
		game.event_stage_beat = game.beat
		AudioManager.play_ui("Reliquia")
		# Sem aviso flutuante: quem diz o que é agora é a janela de chegada, e quem diz ONDE…
		# ver docs/notas/towers__tower_arcane_events.md#bloco-11
		game.blackout_shield.spawn(game.blackout_cell)
		game.status = game.blackout_shield.warning_status(game._apagao_silence_beats())
		# CHEGADA DE EVENTO (2026-09-07, ver scripts/events/event_stage.gd): cartaz "TURNO NN…
		# ver docs/notas/towers__tower_arcane_events.md#bloco-12
		if game.event_stage.begin(BlackoutShield.PRIZE, game.blackout_cell):
			return
		game.ritual_system._begin_dramatic_freeze(game.blackout_cell, false, "", MapEventSystem.EVENT_FREEZE_SECONDS, "event")
		return
	if game.blackout_turns_left > 0:
		return
	# CONTAGEM ZEROU. Ainda NÃO dispara aqui (2026-09-05, ver o comentário grande em…
	# ver docs/notas/towers__tower_arcane_events.md#bloco-13
	game.blackout_deploy_pending = true

## Solta o apagão que _tick_blackout deixou pendente — chamada mais tarde na MESMA…
## ver docs/notas/towers__tower_arcane_events.md#deploy-blackout-if-due
func _deploy_blackout_if_due() -> void:
	if not game.blackout_deploy_pending:
		return
	# Se o apagão já estava pendente, também espera o turno do baú para não
	# disparar os dois eventos juntos.
	if game.ult_chest != null and game.ult_chest.spawn_due_this_beat():
		return
	# A decisão do gerador já está tomada quando `won_by` existe; o marcador
	# permanece no mapa só até o herói chegar, mas a caminhada não pode atrasar
	# o apagão. Só esperamos uma disputa que ainda não revelou o vencedor.
	if bool(game.map_event.get("contest_pending", false)):
		return
	if not game.capture_contest.is_empty() and bool(game.capture_contest.get("map_event", false)):
		return
	game.blackout_deploy_pending = false
	game.arcane_blackout_beats = game._apagao_silence_beats()
	game.arcane_blackout_total_beats = game.arcane_blackout_beats
	game.blackout_flash = 1.0
	# Gancho da trilha calma -> agressiva (pedido do usuário 2026-09-02): em vez de…
	# ver docs/notas/towers__tower_arcane_events.md#bloco-15
	# FIM POR VIRADA ligado (2026-09-16): o degrau é em viradas, não em relógio.
	if game.match_time_limit != null and game.match_time_limit.turn_limit_active():
		MusicManager.enter_aggressive_phase_if_due_beat(int(game.beat))
	else:
		MusicManager.enter_aggressive_phase_if_due(game._match_elapsed_seconds())
	game.blackout_turns_left = game.BLACKOUT_CYCLE_TURNS
	game.event_stage_beat = game.beat
	# Quem religou o gerador já está gravado em game.blackout_immune_team a esta altura…
	# ver docs/notas/towers__tower_arcane_events.md#bloco-16
	if game.blackout_immune_team.is_empty():
		game.status = "APAGÃO TOTAL: %d turnos sem tiro nos dois lados." % int(game.arcane_blackout_beats)
	else:
		game.status = "APAGÃO TOTAL: %d turnos — só %s atira." % [int(game.arcane_blackout_beats), game._team_name(game.blackout_immune_team)]
	# O momento em si: zumbido + congelamento com zoom/P&B no centro do tabuleiro (o…
	# ver docs/notas/towers__tower_arcane_events.md#bloco-17
	AudioManager.play_ui("CancelarZumbido")
	# Corte de agudos enquanto o apagão dura (ideia do usuário 2026-08-30: "cortar as…
	# ver docs/notas/towers__tower_arcane_events.md#bloco-18
	AudioManager.set_blackout_filter(true)
	# SEM PLACA E SEM ZOOM no instante do apagão (2026-09-07, 2ª passada).
	# ver docs/notas/towers__tower_arcane_events.md#is-arcane-event-beat

func _is_arcane_event_beat(b: int) -> bool:
	return b >= game.ARCANE_EVENT_FIRST_BEAT and b % game.ARCANE_EVENT_INTERVAL == 0

func _is_surto_beat(b: int) -> bool:
	return b % (game.ARCANE_EVENT_INTERVAL * 2) == 0

func _tick_neutral_tower_evolve() -> void:
	var cell: Vector2i = game.neutral_tower_cell
	if not game.towers.has(cell):
		return
	var level := core.state._tower_level(cell)
	if level >= int(game.NEUTRAL_TOWER_MAX_LEVEL):
		return
	# A agenda é fixa (5, 9 e 14). O while também recupera um turno pulado
	# por tutorial/debug sem deixar a Forja presa em um nível intermediário.
	var evolved_level := level
	while evolved_level < int(game.NEUTRAL_TOWER_MAX_LEVEL):
		var idx := evolved_level - 1
		if idx < 0 or idx >= game.NEUTRAL_TOWER_EVOLVE_BEATS.size():
			break
		if game.beat < int(game.NEUTRAL_TOWER_EVOLVE_BEATS[idx]):
			break
		evolved_level += 1
	if evolved_level == level:
		return
	# A agenda fixa da Forja tem prioridade sobre eventos visuais ativos.
	game.tower_levels[cell] = evolved_level
	core.nodes._sync_tower_node(cell)
	# Destaque curto (pedido do usuário 2026-08-29): "Forja Nível N" com o N piscando…
	# ver docs/notas/towers__tower_arcane_events.md#foot
	var foot: Vector2i = core._tower_foot_cell(cell, core.state._tower_slot(cell), evolved_level)
	game.ritual_system._show_floating_alert("Forja Nível %d" % evolved_level, game.GOLD, foot, false, 0.0, true, false, true)
	# PALCO PRÓPRIO (2026-09-24): 2s parado, P&B menos a Forja, e a conclusão
	# da virada espera (ver BeatCycle.start_beat / TowerLevelUpStage).
	LevelUpStage.begin(game, cell)
	# Palco tomado nesta virada: nenhuma relíquia/célula nasce por cima (pedido do…
	# ver docs/notas/towers__tower_arcane_events.md#bloco-22
	game.event_stage_beat = game.beat

func _trigger_surto_arcano() -> void:
	var targets: Array = game.arcane_surto_pending.duplicate() if not game.arcane_surto_pending.is_empty() else _surto_targets()
	game.arcane_surto_pending.clear()
	var sealed_any := false
	for target in targets:
		for cluster_cell in _surto_cluster(target):
			# A torre pode ter sido capturada/destruída entre o aviso e agora —
			# só sela o que ainda é torre construída de fato.
			if not game.towers.has(cluster_cell) or game.captured_towers.has(cluster_cell) or cluster_cell == game.neutral_tower_cell:
				continue
			game.disabled_towers[cluster_cell] = game.SURTO_PROFANE_BEATS
			game.disabled_tower_span[cluster_cell] = game.SURTO_PROFANE_BEATS
			sealed_any = true
		game.ritual_system._show_floating_alert("SURTO ARCANO", game.GOLD, target)
	if sealed_any:
		game.status = "SURTO ARCANO: a torre mais forte de cada lado e as vizinhas ficam seladas por %d turnos." % game.SURTO_PROFANE_BEATS

func _telegraph_surto() -> void:
	game.arcane_surto_pending = _surto_targets()
	if game.arcane_surto_pending.is_empty():
		return
	for target in game.arcane_surto_pending:
		game.ritual_system._show_floating_alert("SURTO ARCANO no próximo turno", game.GOLD, target)
	game.status = "SURTO ARCANO na próxima virada: a torre mais forte de cada lado + vizinhas serão seladas."

## As torres (uma por lado) que o Surto vai selar.
## ver docs/notas/towers__tower_arcane_events.md#surto-targets
func _surto_targets() -> Array:
	var out: Array = []
	for team in ["blue", "red"]:
		var best := Vector2i(-1, -1)
		var best_level := -1
		var best_center_dist := 999.0
		for cell in game.towers:
			if str(game.towers[cell]) != team or game.captured_towers.has(cell) or cell == game.neutral_tower_cell:
				continue
			var level := core.state._tower_level(cell)
			var center_dist: float = absf(float(cell.x) - float(game.neutral_tower_cell.x))
			if level > best_level or (level == best_level and center_dist < best_center_dist):
				best = cell
				best_level = level
				best_center_dist = center_dist
		if best.x >= 0:
			out.append(best)
	return out

## Torre alvo + toda torre construída cuja âncora está a 1 grid dela (as 8 ao
## redor). A neutra central nunca entra.
func _surto_cluster(target: Vector2i) -> Array:
	var out: Array = [target]
	for cell in game.towers:
		if cell == target or cell == game.neutral_tower_cell or game.captured_towers.has(cell):
			continue
		if absi(cell.x - target.x) <= 1 and absi(cell.y - target.y) <= 1:
			out.append(cell)
	return out

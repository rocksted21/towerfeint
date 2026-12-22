class_name BeatCycle
extends RefCounted

## O CICLO DA VIRADA — extraído de arcane_feint_match.gd em 2026-09-06 (ver
## REFACTOR_NOTES.md). Só mudou de arquivo: começar a virada, revelar/selar as
## ordens dos dois lados, avançar projetos e depositar renda. `arcane_feint_
## match.gd` guarda repasses de 1 linha (`_start_beat` etc.) porque os testes e
## os comentários do projeto inteiro apontam pra `game._start_beat`.
## ver docs/notas/match__beat_cycle.md#cabecalho

var game: Node2D
## 1 ESPECIAL POR HERÓI (2026-09-28): a segunda morre no commit, dos dois lados.
const SpecialTowerCap = preload("res://scripts/towers/special_tower_cap.gd")
const ActionLocks = preload("res://scripts/match/action_locks.gd")
## SEM OURO (2026-10-01): a ordem que morre sem ouro treme o painel (ver gold_flow_fx.gd).
const SideHud = preload("res://scripts/ui/side_resources_hud.gd")

func _init(match_node: Node2D) -> void:
	game = match_node

## Checa novamente no commit: a célula pode ter sido reservada enquanto a
## ordem aguardava ouro ou a próxima virada.
func _build_order_has_space(order: Dictionary) -> bool:
	var order_type := str(order.get("type", ""))
	if order_type != "tower" and not (order_type == "feint" and order.has("slot")):
		return true
	var target: Vector2i = order.get("target", Vector2i(-1, -1))
	var slot := str(order.get("slot", game.tower_system._tower_slot(target)))
	return game.tower_system._is_tower_footprint_free(target, slot)

func _discard_order_for_occupied_build_grid(team: String) -> void:
	game.status = "SEM ESPAÇO: o grid dessa torre já está reservado por outra construção."
	if team == "blue":
		game.queued_order = {}
		game.order_sealed = false
		game.tower_system._clear_tower_ghost()

## ver arcane_feint_match_notes.md → _consume_blue_queued_order
func consume_blue_queued_order() -> Dictionary:
	if not game.capture_contest.is_empty() or game.queued_order.is_empty() or not game.order_sealed:
		return {}
	# Venda proibida morre ANTES das portas que deixam ordens aguardando.
	if TowerSell.refuse_order_during_attack(game, game.queued_order, "blue"):
		game.queued_order = {}
		game.order_sealed = false
		return {"blocked": true, "status": game.status}
	if not SpecialTowerCap.allows_order(game, "blue", game.queued_order):
		game.status = "Só 1 torre especial por herói."
		game.ritual_contest._show_floating_alert("SÓ 1 ESPECIAL", game.GOLD, game.queued_order.get("target", Vector2i(-1, -1)))
		game.queued_order = {}
		game.order_sealed = false
		game.tower_system._clear_tower_ghost()
		return {"blocked": false, "status": game.status}
	## ver arcane_feint_match_notes.md → nota-134-trava-de-fronteira-de-virada-rem
	game.queued_order.erase("sealed_beat")
	var blue_project: Dictionary = game.ritual_system._project("blue")
	var blue_project_is_peaceful: bool = not blue_project.is_empty() and (blue_project.type == "tower" or blue_project.type == "upgrade")
	## ver arcane_feint_match_notes.md → queued_targets_current_project
	var queued_targets_current_project: bool = not blue_project.is_empty() and game.queued_order.get("target", Vector2i(-1, -1)) == blue_project.get("target", Vector2i(-2, -2))
	var queued_is_peaceful: bool = game.queued_order.type == "tower" or game.queued_order.type == "upgrade" or (game.queued_order.type == "feint_upgrade" and queued_targets_current_project)
	# HERÓI NA LANE ou BATENDO NA TORRE (trava 09-30): a ordem fica guardada até ele largar.
	if ActionLocks.orders_wait(game, "blue") and game.queued_order.type != "hero_ultimate":
		return {}
	if not _build_order_has_space(game.queued_order):
		_discard_order_for_occupied_build_grid("blue")
		return {"blocked": false, "status": game.status}
	var blue_free_for_new_order: bool = (game.blue_active.is_empty() and not (blue_project_is_peaceful and queued_is_peaceful)) or game.queued_order.type == "hero_ultimate"
	if not blue_free_for_new_order:
		return {}
	# ORDEM PRÉ-MARCADA (pedido do usuário 2026-08-31): sem ouro suficiente AGORA, a…
	# ver docs/notas/match__beat_cycle.md#bloco-2
	if not GoldLedger.can_pay(game, "blue", game.queued_order):
		if not MatchConfig.SCHEDULED_ORDERS_ENABLED and not MatchConfig.can_schedule_without_gold(str(game.queued_order.get("type", ""))):
			game.status = "Ouro insuficiente para essa ação."
			SideHud.refuse_gold(game, "blue", int(game.queued_order.get("cost", 0)) - game.blue_gold)
			game.queued_order = {}
			game.order_sealed = false
			game.tower_system._clear_tower_ghost()
			return {"blocked": false, "status": game.status}
		game.status = "ORDEM PRÉ-MARCADA (aguardando ouro %d/%d): %s" % [game.blue_gold, int(game.queued_order.cost), game.ritual_system._order_label(game.queued_order)]
		return {}
	# A primeira torre também pode ser escolhida numa partida sem Turno Zero
	# (por exemplo, enquanto os eventos ainda estão bloqueados). Mantém o mesmo
	# atalho de abertura: torre pronta, sem caminhada/canalização no turno 1.
	if game.ritual_progress._complete_initial_tower("blue", game.queued_order):
		_spawn_initial_tower_reinforcement(game.queued_order)
		game.queued_order = {}
		game.order_sealed = false
		return {"blocked": false, "instant_tower": true, "status": game.status}
	if game.queued_order.type == "tower" or (game.queued_order.type == "feint" and game.queued_order.has("slot")):
		## ver arcane_feint_match_notes.md → nota-136-blefe-de-constru-o-com-slot-ver
		game.tower_system._clear_tower_ghost()
	# QUEM É COBRADO AGORA quem decide é o cofre único (GoldLedger.
	# is_billed_now): INTERROMPER nunca, e o BLEFE não mais desde 2026-09-07 —
	# ele só precisa CABER no cofre, não sair dele.
	if GoldLedger.is_billed_now(game, game.queued_order):
		game.blue_gold -= int(game.queued_order.cost)
	game.blue_active = game.queued_order.duplicate()
	game.blue_revealed = game.queued_order.duplicate()
	## ver arcane_feint_match_notes.md → result
	var result: Dictionary = {"blocked": false, "status": game.status}
	if not game.ritual_system._begin_order(game.blue_active, "blue"):
		if GoldLedger.is_billed_now(game, game.queued_order):
			game.blue_gold += int(game.queued_order.cost)
		if str(game.queued_order.get("type", "")) == "hero_ultimate":
			game.blue_hero_ultimate_armed = false
		game.blue_revealed = {}
		result = {"blocked": true, "status": game.status}
	elif str(game.blue_active.get("type", "")) == "hero_anthem" and game.economy != null:
		game.economy.note_anthem_used()
	game.queued_order = {}
	game.order_sealed = false
	return result

const LevelUpStage = preload("res://scripts/towers/tower_level_up_stage.gd")
var _level_up_hold := false

func start_beat() -> void:
	# Barreira de fim da virada anterior: mortes podem ter deixado efeitos
	# deferred durante o último frame (divisão, explosão, reanimação ou cabeça
	# de Vampiro). Resolve tudo antes de incrementar `beat` e abrir a nova
	# janela de decisão.
	game.troop_system._resolve_pending_end_of_turn_effects()
	game.troop_system._resolve_decapitations()
	game.beat += 1
	# O combate da virada anterior fechou (ver CombatPhase): daqui até
	# commit_orders o relógio antigo de beat_left volta a mandar.
	game.combat_phase.end_combat()
	# A intenção do 2x sobrevive à virada; o MatchUIHud aplica a velocidade
	# apenas durante o combate e volta a 1x na janela de decisão.
	# O ANÚNCIO da virada não é disparado daqui: quem o vê é a MatchBeatFlight, olhando a…
	# ver docs/notas/match__beat_cycle.md#bloco-3
	AudioManager.play_beat_start()
	## ver arcane_feint_match_notes.md → nota-138-aten-o-o-dep-sito-do-turno-n-o-a
	game.tower_system._tick_disabled_towers()
	game.tower_system._tick_capture_immunity()
	# Lápide do Vampiro (nerf 2026-09-08): invoca 1x por virada, fora do
	# relógio contínuo genérico (ver TowerCombat._vampire_grave_beat_fire).
	game.tower_system._vampire_grave_beat_fire()
	# Escudo de Pedra e afins (ver "stone_shield_level" em troop_registry.gd):
	# especiais de nível alto renovam a carga de escudo consumível a cada virada.
	game.troop_system._grant_level_beat_shields()
	# EVENTOS ARCANOS (Surto / Apagão) + autoevolução do Altar central — logo
	# depois do tick do selo, porque o Surto reusa game.disabled_towers.
	game.tower_system._tick_arcane_events()
	# LEVEL UP DA FORJA tem palco próprio (2026-09-24): a conclusão (torre
	# nascendo/evoluindo, relíquia, janela) só roda quando ele acabar — ver
	# resume_after_level_up, chamado pelo match_loop no descongelamento.
	if LevelUpStage.active(game):
		_level_up_hold = true
		game.beat_resolve_pending = true
		return
	_resolve_beat_start()

## O palco do level up acabou: roda o resto do start_beat que ficou esperando.
func resume_after_level_up() -> void:
	if not _level_up_hold or game.freeze_until_ms > 0:
		return
	_level_up_hold = false
	game.beat_resolve_pending = false
	_resolve_beat_start()

func level_up_holding() -> bool:
	return _level_up_hold

## Segunda metade do start_beat: relíquia, ordens chegando, conclusão, janela.
func _resolve_beat_start() -> void:
	## ver arcane_feint_match_notes.md → nota-139-rel-quia-antes-de-tudo-nesta-vir
	if not MatchConfig.simplified_run():
		game.map_event_system.on_beat_start()
	# Músico do HINO (ver hero_anthem_system.on_beat_start) — fica só o turno
	# em que foi castado, some sozinho no início deste próximo.
	game.hero_anthem_system.on_beat_start()
	# _spawn_base_reinforcements() desligado — pedido do usuário 2026-08-22:
	# tropa de menos no começo, exército sai só de torre construída. Núcleo
	# sem torre nenhuma agora fica mudo até o jogador construir a primeira.
	game.ritual_system._execute_arrived_order("blue")
	game.ritual_system._execute_arrived_order("red")
	# Leilão só é ABERTO dentro de ritual_system._advance_projects, bem mais abaixo…
	# ver docs/notas/match__beat_cycle.md#bloco-4
	if not game.capture_contest.is_empty():
		## ver arcane_feint_match_notes.md → nota-140-leil-o-de-rel-quia-e-leil-o-de-t
		if bool(game.capture_contest.get("map_event", false)):
			game.map_event_system.resolve_contest()
		else:
			game.ritual_system._resolve_capture_contest()
	## ver arcane_feint_match_notes.md → nota-141-1-conclus-o-2026-09-06
	conclude_beat()
	# BAÚ DA ULTIMATE: resolve com o combate fechado e a obra já avançada.
	if game.ult_chest != null:
		game.ult_chest.on_combat_end()
	# FAIXA DE VIRADA: o aviso entra AQUI, antes da janela de decisão (ver
	# ComebackLaneSystem.announce_at_beat_start). Com ele de pé, a revelação
	# abaixo não abre (dual_confirm_kind cheio) e cai no reveal_pending_pause,
	# que a reabre quando o aviso e a câmera terminarem (match_loop).
	game.comeback_lane_system.announce_at_beat_start()
	## ver arcane_feint_match_notes.md → nota-142-aqui-a-virada-se-parte-em-duas
	if game.reveal_phase._begin_order_reveal():
		game.beat_resolve_pending = true
		return
	## ver arcane_feint_match_notes.md → nota-143-n-o-conseguiu-come-ar-a-revela-o CHEGADA…
	## ver docs/notas/match__beat_cycle.md#bloco-5
	if (game.freeze_until_ms > 0 and game.freeze_kind in ["event", "tower_level_up", "dash", "cancel", "auction", "chest"]) or not game.dual_confirm_kind.is_empty() or (game.event_stage != null and game.event_stage.holding_time()):
		game.reveal_pending_pause = true
		game.beat_resolve_pending = true
		return
	commit_orders()

## ver arcane_feint_match_notes.md → _commit_orders
func commit_orders() -> void:
	## ver arcane_feint_match_notes.md → nota-145-a-virada-deixou-de-estar-penden
	game.beat_resolve_pending = false
	# A LEVA DAS TORRES, primeira coisa depois da janela fechar.
	# ver docs/notas/match__beat_cycle.md#spawn-beat-wave
	spawn_beat_wave()
	## ver arcane_feint_match_notes.md → enemy_order
	var enemy_order: Dictionary = {}
	if game.capture_contest.is_empty():
		# PARTIDA DE ENSINO: o boneco do veterano joga sozinho (ANTI-TROLL) — o
		# host ignora a ordem que veio do cliente e roda a IA de sempre. Ver
		# scripts/ui/first_match/teaching_puppet.gd.
		if TeachingPuppet.active(game):
			enemy_order = TeachingPuppet.enemy_order(game)
		else:
			enemy_order = game.net_match.host_enemy_order() if (game.net_match != null and game.net_match.is_host()) else game.ritual_system._choose_enemy_order()
	game.blue_revealed = {}
	game.red_revealed = {}
	var order_blocked_by_space := false
	var no_space_status := ""
	## ver arcane_feint_match_notes.md → blue_consume
	var blue_consume: Dictionary = consume_blue_queued_order()
	if bool(blue_consume.get("blocked", false)):
		order_blocked_by_space = true
		no_space_status = str(blue_consume.status)
	# A mordida da aula só pode ser montada DEPOIS de consumir a ordem azul:
	# antes disso o Feint ainda está apenas em queued_order e não existe um
	# `blue_project` para o INTERROMPER mirar. Escolher o vermelho antes desse
	# ponto fazia a IA selar uma torre normal e deixava a lição depender de uma
	# janela posterior do watcher — justamente a corrida que fazia o novato
	# mentir e o boneco não morder.
	# (2026-09-26) A mordida da aula saiu daqui: no commit ela saía no mesmo
	# quadro do MENTIR. Quem morde é o AIInterruptWatch, com espera.
	# O CAIXA DO VERMELHO, conferido AQUI e não só lá na escolha (2026-09-07, ver…
	# ver docs/notas/match__beat_cycle.md#bloco-6
	if start_red_order(enemy_order) == "blocked":
		order_blocked_by_space = true
		no_space_status = game.status
	## ver arcane_feint_match_notes.md → nota-148-eventos-de-mapa-c-lula-rel-quia
	game.map_event_system.on_orders_committed()
	game.tower_system._deploy_blackout_if_due()
	# Texto de estado da virada — mudou de dono junto com o resto: era escrito
	# em _resolve_beat_tail, que rodava DEPOIS da janela. Agora quem sabe se
	# alguma ordem entrou é este ponto.
	if order_blocked_by_space:
		game.status = no_space_status
	elif game.blue_active.is_empty() and game.red_active.is_empty():
		game.status = "VIRADA %02d: nenhuma ordem nova." % game.beat
	else:
		game.status = "VIRADA %02d: ordens em execução." % game.beat
	# Drenagem imediata: sem ela o processamento normal da fila pode ser
	# bloqueado pelo freeze do primeiro combate e empurrar a primeira tropa
	# para a virada seguinte. O delta zero preserva os atrasos de formação dos
	# irmãos e das torres; só as entradas já vencidas entram agora. Fica DEPOIS
	# das ordens: venda selada nesta janela corta a leva da torre (TowerSell.being_sold).
	game.troop_system._process_troop_spawn_queue(0.0)
	# O COMBATE SEM RELÓGIO arma aqui (ver CombatPhase.begin_combat): daqui
	# até a última tropa cair, o herói fica plantado castando o ritual.
	game.combat_phase.begin_combat()
	game.reveal_phase.begin_combat_intro()

## A ordem do VERMELHO entra em execução (IA, cliente online ou boneco da aula).
## Sai do commit_orders pra valer também no SÓ COMBATE (ver live_orders.gd).
## "started", "blocked" (não coube no tabuleiro) ou "" (vazia/sem caixa).
func start_red_order(enemy_order: Dictionary) -> String:
	if TowerSell.refuse_order_during_attack(game, enemy_order, "red"):
		return "blocked"
	if enemy_order.is_empty() or not GoldLedger.can_pay(game, "red", enemy_order):
		return ""
	if not SpecialTowerCap.allows_order(game, "red", enemy_order):
		return ""
	# HERÓI NA LANE ou BATENDO NA TORRE (trava 09-30): sem ordem nova até ele largar.
	if ActionLocks.orders_wait(game, "red") and str(enemy_order.get("type", "")) != "hero_ultimate":
		return ""
	if not _build_order_has_space(enemy_order):
		_discard_order_for_occupied_build_grid("red")
		return "blocked"
	# A IA só paga quando a ordem realmente entra em execução. Interromper
	# permanece uma exceção: seu custo só é cobrado ao cancelar um ritual.
	if game.ritual_progress._complete_initial_tower("red", enemy_order):
		_spawn_initial_tower_reinforcement(enemy_order)
		game.red_revealed = {}
		return "started"
	if GoldLedger.is_billed_now(game, enemy_order):
		game.red_gold -= int(enemy_order.get("cost", 0))
	game.red_active = enemy_order
	game.red_revealed = enemy_order.duplicate()
	# A ordem vermelha também mantém o cenário intacto enquanto está
	# agendada. O `Adornos_sair` só é removido quando a torre nasce em
	# tower_nodes._sync_tower_node(), evitando revelar o próximo movimento.
	if not game.ritual_system._begin_order(game.red_active, "red"):
		if GoldLedger.is_billed_now(game, enemy_order):
			game.red_gold += int(enemy_order.get("cost", 0))
		game.red_revealed = {}
		return "blocked"
	if str(game.red_active.get("type", "")) == "hero_anthem" and game.economy != null:
		game.economy.note_anthem_used()
	return "started"

## A leva normal acontece antes do commit das ordens. Quando a primeira torre
## entra pelo atalho instantâneo da abertura, ela precisa receber a mesma leva
## imediatamente; limitar o pedido à célula evita duplicar as torres antigas.
func _spawn_initial_tower_reinforcement(order: Dictionary) -> void:
	var target: Vector2i = order.get("target", Vector2i(-1, -1))
	if target.x < 0 or not game.towers.has(target):
		return
	game.tower_system._spawn_tower_reinforcements([target])
	game.troop_system._process_troop_spawn_queue(0.0)

## time -> virada em que a leva já foi despejada. commit_orders tem dois
## caminhos de entrada (start_beat quando não há revelação, e match_loop quando
## a revelação fecha); o carimbo garante UMA leva por virada mesmo que um dia
## apareça um terceiro.
var _spawned_beat := -1

## A LEVA DAS TORRES (2026-09-14, movida pra cá).
## ver docs/notas/match__beat_cycle.md#spawn-beat-wave
func spawn_beat_wave() -> void:
	if _spawned_beat == int(game.beat):
		return
	_spawned_beat = int(game.beat)
	# JUNTAR: resolve os dois times ANTES do laço de torres, que roda por célula
	# (ver WaveHold.begin_beat). Quem segurou não despeja nada nesta virada.
	if game.wave_hold != null:
		game.wave_hold.begin_beat()
	game.tower_system._spawn_tower_reinforcements()
	# ENVIAR TORRE: a torre de saída marcha junto com a leva (ver TowerMarch).
	game.tower_march.launch_leaving()
	# A drenagem imediata da fila mudou pro fim de commit_orders (2026-09-26):
	# lá as ordens já selaram e a torre À VENDA some da leva antes de nascer.


## ver arcane_feint_match_notes.md → _conclude_beat
func conclude_beat() -> void:
	game.beat_resolve_pending = false
	if game.capture_contest.is_empty():
		## ver arcane_feint_match_notes.md → nota-150-ordens-que-j-est-o-ao-lado-do-al
		if game.ritual_system._advance_projects() and not game.contest_intro_shown:
			game.match_ui._show_contest_intro()
	# A LEVA DAS TORRES SAIU DAQUI EM 2026-09-14 — agora nasce no começo de
	# commit_orders, ou seja DEPOIS da janela de decisão (ver spawn_beat_wave).
	# A RENDA fica: o jogador precisa decidir com o ouro desta virada na mão.
	## ver arcane_feint_match_notes.md → nota-152-renda-na-conclus-o-ou-seja-antes
	# PREPARAR da virada passada cai AQUI, antes da renda: o GUARDAR rende sobre
	# o que ficou guardado (ver scripts/heroes/base/hero_prepare.gd).
	if game.hero_prepare != null:
		game.hero_prepare.on_conclusion()
	game._deposit_turn_income()
	# RECARGA DAS CARGAS DE INTERROMPER, colada na renda de propósito: as duas são…
	# ver docs/notas/match__beat_cycle.md#bloco-7
	game.interrupt_charges.on_beat_start(game.beat)

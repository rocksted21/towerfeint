extends RefCounted
class_name FirstMatchCoach
## first_match_coach.gd — a GUIA DA PRIMEIRA PARTIDA (2026-09-09). Esta é a
## única experiência guiada: a camada lê o estado local, acende dicas e mantém
## o ensino compatível com AI e ONLINE.
##
## Nasce em TODA partida (padrão do jogo). A PLACA "RITUAL DE TORRE" substituiu
## o antigo aviso de texto da preparação (ver turn_zero_screen, PrepSub
## removido) e é uma dica visual também na partida normal. O que é EXCLUSIVO do novato
## (MatchConfig.first_match_coached) fica atrás de flag: hoje, esconder o MENTIR
## até o jogo ensinar INTERROMPER (ver feint_suppressed / _feint_unlocked).
## ver docs/notas/ui__first_match__first_match_coach.md#cabecalho

const TUNING: FirstMatchCoachTuning = preload("res://tuning/first_match_coach_tuning.tres")
const CoreHitbox = preload("res://scripts/match/core_hitbox.gd")
const VisualTheme = preload("res://scripts/data/visual_theme.gd")
const TutorialDecisionClock = preload("res://scripts/ui/first_match/tutorial_decision_clock.gd")
const NetSurrender = preload("res://scripts/net/net_surrender.gd")
## Plaquinha, carga da aula e IA didática do CORE (2026-09-25).
const CoreLesson = preload("res://scripts/ui/first_match/coach_core_lesson.gd")
## ABERTURA DE TODA PARTIDA: filminho + setona na zona até os dois erguerem a 1ª torre.
const MatchStartCall = preload("res://scripts/ui/first_match/match_start_call.gd")
const INTERRUPT_LESSON_MIN_PROGRESS := 0.60
## Cartões que param o mundo com o holofote numa plaquinha (2026-09-25).
const PLATE_STAGES := ["charge_mine", "charge_foe", "feint_bitten", "read_plate"]

var game: Node2D
var layer: CanvasLayer
var _plaque: BuildCallPlaque

## BEAT 2 aposentado — o jogador já ergueu (ou mandou erguer) a primeira torre.
## Uma vez true, nunca volta: a placa não reaparece no resto da partida.
var _built := false

## O MENTIR já foi apresentado? Só vira true DEPOIS que o jogo ensina
## INTERROMPER (beat futuro) — antes disso o novato não sabe que o oponente
## pode cancelar o ritual dele, então blefar não faz sentido nenhum. Fora do
## modo novato isto é ignorado (ver feint_suppressed).
var _feint_unlocked := false
## O jogador já apertou MENTIR nesta etapa. Fica true mesmo quando o clique na
## célula limpa `selected_action` para abrir o menu de aposta.
var _feint_started := false

## AULA DO OURO — dispara UMA vez quando o ouro do jogador CAI pela 1ª compra de
## torre. Chama atenção pra plaquinha do herói (o número que acabou de girar no
## caça-níquel É o ouro dela). Ver scripts/ui/first_match/gold_lesson_overlay.gd.
var _gold_seen := -1
var _gold_lesson_ms := 0
var _gold_lesson_done := false
## O ouro ANTES e DEPOIS da 1ª compra — o holofote gira do primeiro pro segundo
## pra a pessoa VER o gasto acontecer (pedido do usuário 2026-09-09: "não to
## conseguindo ver que gastou o gold").
var _gold_lesson_from := 0
var _gold_lesson_to := 0

## AULA DA FASE DE COMBATE (2026-09-09) — em ETAPAS, porque nos playtests com
## amigos ninguem entendeu esta fase: ficavam tentando erguer torre com o dock
## travado. A aula comeca no PRIMEIRO combate, logo que a preparacao acaba (era
## um turno depois na 1a versao — o usuario pediu o anterior).
##
##   "spawn" — MUNDO PARADO (ver holding_time / match_loop): cada torre erguida
##             gera uma tropa sua, e ela tem que atacar o NUCLEO INIMIGO. Uma
##             seta pulsando aponta o nucleo (ver core_arrow_marker.gd).
##   "watch" — solta o mundo: "veja o ritual do oponente".
##   "gold"  — SO NA VIRADA SEGUINTE (pedido do usuario: a renda nao e desta
##             virada): a moeda + game.TURN_INCOME por virada.
##
## INTERROMPER e ULTIMATE ficam pras proximas partes.
var _combat_stage := ""
var _combat_stage_ms := 0
## turn_phase.deciding() no quadro anterior — a borda que leva pra etapa do ouro.
var _was_deciding := false
## Virada em que o blefe foi pra mesa (limite de paciência — ver bite_wait_beats).
var _bite_wait_beat := 0
## O blefe está na mesa esperando a mordida da IA (ver force_ai_interrupt).
var _await_bite := false
## Cargas de interromper vistas no quadro anterior (ver _interrupt_used).
## Quantos segundos antes do fim o quadrado amarelo aparece (janela de 20s).
const CLOCK_WARN_SECONDS := 10.0

var _charges_seen := -1
## Virada em que o blefe foi mordido — o cartão final entra na virada SEGUINTE
## a esta (ver _update_combat_lesson).
var _bitten_beat := -1
## Quando o cartão ELE CAIU entrou (depois da cena do golpe). 0 = ainda não.
var _bitten_card_ms := 0
## Torres que o tutorial já plantou (uma de cada lado) — não contam como "construiu".
var _starter_cells: Array = []
var _starters_done := false
## Desde quando a tela está limpa pra abrir a etapa 1 (ver _quiet_screen).
var _quiet_since_ms := 0
## Quadros já tickados. A etapa 1 espera dois: no primeiro quadro da partida os
## sistemas ainda estão montando e a placa nasceria em cima do nada.
var _ticks := 0
var _start = null


func _init(host: Node2D) -> void:
	game = host
	_start = MatchStartCall.new(self)
	layer = CanvasLayer.new()
	layer.name = "FirstMatchCoachLayer"
	# 8: acima da HUD da partida, abaixo da tela de fim de jogo (10) e do
	# TutorialLayer (9) — os três nunca coexistem, mas a ordem fica clara.
	layer.layer = 8
	game.add_child(layer)

	# ORDEM IMPORTA: quem entra antes desenha por baixo. O VÉU da aula é o mais
	# fundo de todos (2026-09-13): desenhado junto com a placa, ele apagava o
	# filminho e o núcleo que a setona aponta.
	var veil := CoachDimVeil.new()
	veil.name = "CoachDimVeil"
	veil.coach = self
	layer.add_child(veil)

	# O filminho escurece a tela inteira, então ele vem antes das placas — senão
	# o véu dele apagaria a placa que está tentando explicar a cena.
	var film := CombatDemoFilm.new()
	film.name = "CombatDemoFilm"
	film.coach = self
	layer.add_child(film)

	_plaque = BuildCallPlaque.new()
	_plaque.name = "BuildCallPlaque"
	_plaque.coach = self
	layer.add_child(_plaque)

	var combat := CombatCallPlaque.new()
	combat.name = "CombatCallPlaque"
	combat.coach = self
	layer.add_child(combat)

	# A setona mora no mundo (aponta o núcleo lá no campo): por cima do véu.
	var arrow := CoreArrowMarker.new()
	arrow.name = "CoreArrowMarker"
	arrow.coach = self
	layer.add_child(arrow)

	var lesson := GoldLessonOverlay.new()
	lesson.name = "GoldLessonOverlay"
	lesson.coach = self
	layer.add_child(lesson)

	var decision_clock := TutorialDecisionClock.new()
	decision_clock.name = "TutorialDecisionClock"
	decision_clock.coach = self
	layer.add_child(decision_clock)


## Chamada todo quadro do topo de match_ui_hud._update_ui() — o único ponto por
## onde HOST e CLIENTE passam sempre (ver turn_phase.tick).
func tick(_delta := 0.0) -> void:
	if not _starters_done and MatchConfig.first_match_coached and TUNING.starter_slot != "":
		_starters_done = true
		_starter_cells = CoreLesson.plant_starters(self)
	if not _built and _local_has_tower_or_tower_order():
		_built = true
	# Desde 2026-09-23 o MENTIR mora na barra do meio: a etapa "começou" quando
	# o jogador arma uma torre e a barra VERDADE/MENTIRA aparece.
	if _combat_stage == "feint" and _bar_armed():
		_feint_started = true
	_update_gold_lesson()
	_update_combat_lesson()
	_start.tick()


## ─────────────────────────── AULA DO OURO ───────────────────────────
func _update_gold_lesson() -> void:
	var team: String = game._local_build_team()
	var gold: int = game.blue_gold if team == "blue" else game.red_gold
	# Dispara quando o jogador JÁ decidiu a 1ª torre (`_built`) e o ouro dele
	# ACABOU de cair — essa queda É o pagamento da torre. (`_built` já cobre a
	# ordem selada; a torre em si só entra em game.towers turnos depois.)
	if not _gold_lesson_done and MatchConfig.first_match_coached and TUNING.lesson_enabled \
			and _built and _gold_seen > 0 and gold < _gold_seen:
		_gold_lesson_done = true
		_gold_lesson_ms = Time.get_ticks_msec()
		_gold_lesson_from = _gold_seen  # o cofre um quadro ANTES da queda
		_gold_lesson_to = gold
		game.cue_gold_reel(team)  # o tilintar de moeda
	_gold_seen = gold
	# A aula CONGELA o mundo (2026-09-09, pedido do usuário: "na etapa que mostra
	# o gasto de gold pause o tempo de tudo") — mas pelo caminho seguro
	# (holding_time -> match_loop, igual ao turno zero), NUNCA Engine.time_scale
	# cru, que bagunçava o herói recém-saído com a ordem da torre. Ver
	# holding_time() e docs/notas/ui__first_match__first_match_coach.md#gold-lesson.


## ───────────────────── AULA DA FASE DE COMBATE ─────────────────────
## A máquina de etapas. Roda no relógio de PAREDE: a etapa "spawn" para o mundo
## e lá o delta do _process é zero.
func _update_combat_lesson() -> void:
	_ticks += 1
	var tz_holding: bool = game.turn_zero_system != null and game.turn_zero_system.holding_time()
	var deciding: bool = game.turn_phase != null and game.turn_phase.deciding()
	# O OBJETIVO DO JOGO É A 1ª TELA DE TODAS (2026-09-09, pedido do usuário:
	# "coloca essa janela como a primeirona, antes mesmo do ERGUER TORRE — temos
	# que mostrar o objetivo do jogo logo de cara"). Entra assim que a revelação
	# do turno zero sai (já na fase "prep"): o mundo trava por
	# combat_spawn_seconds (holding_time) e roda o filminho da tropa.
	if _combat_stage == "" and _ticks > 2 and _combat_coaching() \
			and _quiet_screen() and _turn_zero_ready_for_spawn():
		_enter_combat_stage("spawn")
	elif _combat_stage == "spawn" and combat_stage_left() <= 0.0:
		# ERGA SUA TORRE assume agora: "wait_build" não desenha placa nenhuma do
		# coach (combat_stage() devolve "" pros estados wait_*), então
		# build_call_active() acende sozinho.
		_enter_combat_stage("wait_build")
		_cut_beat_short()
	elif _combat_stage == "wait_build" and not tz_holding and _quiet_screen() \
			and _built and not lesson_active() and _gold_lesson_settled():
		# A preparação acabou (torre erguida/mandada erguer) E a AULA DO OURO já
		# passou — só agora "veja o oponente", sem placa em cima do holofote.
		_enter_combat_stage("watch")
	elif _combat_stage == "watch" and (combat_stage_left() <= 0.0 or deciding):
		# Espera a PRÓXIMA virada pra falar de ouro (pedido do usuário: a renda
		# não é desta virada).
		_enter_combat_stage("wait_gold")
	elif _combat_stage == "wait_gold" and _planning() and not lesson_active():
		# NA FASE DE CONSTRUÇÃO, não no combate (pedido do usuário 2026-09-09:
		# "é lá que ganha o ouro"). A placa nasce com o dock já aceso.
		_enter_combat_stage("gold")
	elif _combat_stage == "gold" and (combat_stage_left() <= 0.0 or not _planning()):
		# EVOLUIR é NESTA MESMA virada, logo depois do ouro — o dinheiro que
		# acabou de entrar é justamente o que paga o próximo nível.
		_enter_combat_stage("wait_evolve")
	elif _combat_stage == "wait_evolve" and TUNING.evolve_enabled and _planning() \
			and not _local_towers().is_empty():
		_enter_combat_stage("evolve")
	elif _combat_stage == "evolve" and (_upgrade_ordered() or _stage_expired()):
		# AÇÃO AGENDADA não é ensinada. O bônus inicial de ouro faz a evolução
		# caber nesta janela; depois dela, segue direto para INTERROMPER.
		# HERÓI EM CAMPO: sem INTERROMPER nem MENTIR, a aula fecha aqui (ver hero_field.gd).
		_enter_combat_stage("finale" if game.hero_field_on() else "wait_interrupt")
	elif _combat_stage == "wait_interrupt" and _interrupt_moment():
		# 2026-09-25: antes do botão, o holofote na SUA plaquinha (a carga).
		_enter_combat_stage("interrupt")
	elif _combat_stage == "interrupt" and (_interrupt_used() or _stage_expired()):
		# A AULA DO INTERROMPER É A CHAVE DO MENTIR: só depois de saber que o
		# outro pode cancelar o seu ritual é que blefar quer dizer alguma coisa
		# (ver feint_suppressed). O botão só reaparece agora.
		_feint_unlocked = true
		# 2026-09-26: SUA CARGA vem DEPOIS do primeiro INTERROMPER (antes ele
		# nem sabia o que era), e só quando a cena do golpe acaba.
		_enter_combat_stage("wait_charge_mine" if TUNING.charge_lesson_enabled else "wait_feint")
	elif _combat_stage == "wait_charge_mine" and not CoreLesson.scene_freeze_running(game):
		_enter_combat_stage("charge_mine")
	elif _combat_stage == "charge_mine" and combat_stage_left() <= 0.0:
		_enter_combat_stage("wait_feint")
	elif _combat_stage == "wait_feint" and game.feint_off() and _planning():
		# MENTIR fora do jogo: a aula fecha depois do INTERROMPER (ver game.feint_off).
		_enter_combat_stage("finale")
	elif _combat_stage == "wait_feint" and TUNING.feint_enabled and _planning():
		# Antes do MENTIR, a plaquinha DELE: "cheia? ele pode te cancelar".
		_enter_combat_stage("charge_foe" if TUNING.charge_lesson_enabled else "feint")
	elif _combat_stage == "charge_foe" and combat_stage_left() <= 0.0:
		_enter_combat_stage("feint")
	elif _combat_stage == "feint" and (_feint_ordered() or _stage_expired()):
		# A MENTIRA ESTÁ NA MESA: a partir daqui a IA é OBRIGADA a morder (ver
		# force_ai_interrupt) — sem a mordida a lição não tem desfecho.
		_await_bite = true
		_bite_wait_beat = game.beat
		_enter_combat_stage("wait_bite")
	elif _combat_stage == "wait_bite" and game.beat - _bite_wait_beat > TUNING.bite_wait_beats:
		# Ela não mordeu em tempo nenhum: a guia não pode desistir EM SILÊNCIO
		# (2026-09-12, relato do usuário: "o tutorial não prossegue"). Sem a
		# mordida pula o ELE CAIU e fecha pela regra da plaquinha + FINALE.
		_await_bite = false
		_enter_combat_stage("read_plate")
	elif _combat_stage == "wait_bite" and _foe_bit_my_feint():
		# Ele caiu: mordeu a mentira. O cartão espera a cena do golpe (abaixo).
		_await_bite = false
		_bitten_beat = game.beat
		_enter_combat_stage("feint_bitten")
	elif _combat_stage == "feint_bitten" and _bitten_card_ms == 0 \
			and (not CoreLesson.scene_freeze_running(game) or _stage_expired()):
		# 2026-09-25: o cartão espera a cena do golpe acabar e só então PARA o
		# mundo, com o holofote na plaquinha dele (a régua zerada).
		_bitten_card_ms = Time.get_ticks_msec()
		_combat_stage_ms = _bitten_card_ms
	elif _combat_stage == "feint_bitten" and _bitten_card_ms > 0 and combat_stage_left() <= 0.0:
		_enter_combat_stage("read_plate")
	elif _combat_stage == "read_plate" and combat_stage_left() <= 0.0:
		# A regra do core (cheia: minta / vazia: construa) e aí o FINALE.
		_enter_combat_stage("finale")
	elif _combat_stage == "finale" and combat_stage_left() <= 0.0:
		# Depois da última instrução, o coaching desliga e a partida vira de
		# verdade (ver combat_stage()/gate_active()).
		_enter_combat_stage("done")
	_was_deciding = deciding


## A TELA ESTÁ LIMPA pra a aula abrir? (2026-09-09, pedido do usuário: a etapa
## 1 nascia por cima do menu da torre / da mira de toque e virava "muitas
## janelas uma em cima da outra"). Também segura a cena por
## `spawn_delay_seconds` depois que a preparação acaba.
func _quiet_screen() -> bool:
	if _tower_menu_open() or not game.dual_confirm_kind.is_empty() \
			or (game.touch_place_aim != null and game.touch_place_aim.armed()) \
			or (game.target_verb_aim != null and game.target_verb_aim.armed()):
		# Voltou a ficar cheio: o relógio do atraso recomeça do zero, senão a
		# cena abriria por cima do menu que acabou de subir.
		_quiet_since_ms = 0
		return false
	# O relógio do atraso começa no primeiro quadro em que o resto já está
	# limpo (é aí que _quiet_since_ms nasce).
	var now := Time.get_ticks_msec()
	if _quiet_since_ms == 0:
		_quiet_since_ms = now
		return false
	return float(now - _quiet_since_ms) / 1000.0 >= TUNING.combat_spawn_delay


## O turno zero já saiu da revelação (baú/VS) e dá pra abrir a tela do objetivo?
## Espera a abertura (backdrop azul em layer 20) SUMIR — senão o filminho nasce
## por baixo dela.
func _turn_zero_ready_for_spawn() -> bool:
	var tz = game.turn_zero_system
	if tz == null or tz.phase in ["done", "off"]:
		return true
	return tz.phase == "prep" and tz.opening_cleared()


## A AULA DO OURO já cumpriu (ou está desligada)? Trava o "wait_build → watch"
## pra a placa do combate não subir por cima do holofote do ouro. Válvula de
## segurança: se ela não disparou em `mandatory_timeout` de wait_build (ordem
## bloqueada, gasto que não veio...), segue o baile mesmo assim.
func _gold_lesson_settled() -> bool:
	if not TUNING.lesson_enabled or _gold_lesson_done:
		return true
	return _combat_stage == "wait_build" \
		and float(Time.get_ticks_msec() - _combat_stage_ms) / 1000.0 >= TUNING.mandatory_timeout


## ───────────────── A PACIÊNCIA DA GUIA ─────────────────
## Esperando a ação pedida, com o mundo parado. SEM PRAZO desde 2026-09-24
## (pedido do usuário: "remova todo tipo de penalidade de tempo" — antes, ao
## zerar, a guia devolvia o novato pra tela inicial).
func patience_active() -> bool:
	if not _combat_coaching():
		return false
	if _stage_mandatory(_combat_stage):
		return true
	return _combat_stage == "wait_build" and build_call_active()


## Beat de ASSISTIR (o objetivo do jogo, o "veja o oponente"): dock trancado
## inteiro, nada pra construir.
func _watch_only_stage() -> bool:
	return combat_stage() in ["spawn", "watch", "finale"] + PLATE_STAGES or _combat_stage == "wait_interrupt"


## A FASE DE DECISÃO está aberta E o dock aceso? É a "fase de construção" que
## o usuário chama — a hora de falar de ouro e de evoluir.
func _planning() -> bool:
	if game == null or game.turn_phase == null:
		return false
	# SÓ COMBATE: não há janela — vale o mundo andando sem trava (ver live_orders.gd).
	if game.turn_phase.combat_only():
		return game.turn_phase.can_act() and not game.combat_intro_active()
	return game.turn_phase.planning_open()


## As torres do jogador local no tabuleiro (sem a neutra).
func _local_towers() -> Array:
	var mine: Array = []
	if game == null:
		return mine
	var team: String = game._local_build_team()
	for cell in game.towers:
		if game.towers[cell] == team and cell != game.neutral_tower_cell:
			mine.append(cell)
	return mine


## O menu da torre está aberto? A aula do EVOLUIR sai de cena no momento em que
## o jogador ABRE o menu — ele já fez o que a placa pediu.
func _tower_menu_open() -> bool:
	return game != null and game.tower_menu != null and game.tower_menu.visible


## ─────────── AS ETAPAS OBRIGATÓRIAS (2026-09-09) ───────────
## Evoluir, interromper e mentir não passam sozinhas: elas esperam o jogador
## FAZER a coisa (o dock fica travado no botão certo — ver CoachGate). O
## cronômetro some nelas; o que existe é uma válvula de segurança, pro caso de
## o jogo entrar num estado onde a ação não dá mais (sem ouro, sem carga...).
##
## Estas CONGELAM o mundo (holding_time). feint_bitten NÃO entra aqui: ela
## espera a cena do golpe e depois segura um tempo fixo (PLATE_STAGES).
func _stage_mandatory(stage: String) -> bool:
	return stage in ["evolve", "interrupt", "feint"]


## Etapas que TRAVAM O DOCK no botão/slot certo e mantêm a placa acesa até o
## jogador agir — SEM necessariamente congelar o mundo. As obrigatórias
## congelam; a mensagem do atordoamento apenas acompanha o turno.
func _action_gated_stage(stage: String) -> bool:
	return _stage_mandatory(stage)


func _stage_expired() -> bool:
	return float(Time.get_ticks_msec() - _combat_stage_ms) / 1000.0 >= TUNING.mandatory_timeout


## A ordem de EVOLUIR já foi selada?
func _upgrade_ordered() -> bool:
	return game.order_sealed and str(game.queued_order.get("type", "")) == "upgrade"


## O herói do OPONENTE está atordoado? (mordeu o blefe — ver hero_stun)
func _foe_stunned() -> bool:
	return game.hero_stun != null and game.hero_stun.stunned(_foe_team())


## ELE MORDEU A MENTIRA? Desde que o blefe mordido vira obra de verdade (ver
## FeintHardening) o atordoamento deixou de existir no caso normal, e esperar
## por ele deixava a aula parada em "wait_bite" pra sempre. O atordoamento
## continua valendo como segunda leitura: ele volta quando a mentira não tem
## lastro e desaba pelo caminho antigo.
func _foe_bit_my_feint() -> bool:
	if game.interrupt_charges != null \
			and game.interrupt_charges.feint_bitten_now(game._local_build_team()):
		return true
	return _foe_stunned()


## A IA É OBRIGADA A MORDER? (2026-09-09, pedido do usuário: "nessa fase temos
## que obrigar o PC a nos interromper... eu joguei aqui e o PC não me
## interrompeu"). Vale da hora em que o blefe é selado até a mordida acontecer.
## Lido por AiBrain._add_interrupt_options, que joga o placar do INTERROMPER lá
## em cima em vez de sortear.
func force_ai_interrupt() -> bool:
	if not MatchConfig.first_match_coached or not TUNING.feint_enabled or game.feint_off():
		return false
	# Depois da aula: SEMPRE morde, se tiver carga (2026-09-25).
	return _await_bite or CoreLesson.post_lesson_bite(self)


## A AULA SEGURA O DIA até a mordida (2026-09-25, relato: "a IA não está me
## cancelando"). ver docs/notas/ui__first_match__first_match_coach.md#segura-o-dia
func holds_combat_for_bite() -> bool:
	if not force_ai_interrupt():
		return false
	if not coach_finished() and _combat_stage != "wait_bite":
		return false
	return CoreLesson.local_feint_live(game)


## O jogador já MENTIU (blefe selado)?
func _feint_ordered() -> bool:
	return game.order_sealed and str(game.queued_order.get("type", "")).begins_with("feint")


## O jogador já mandou erguer a ELITE (a torre grátis da mordida)?
func _elite_ordered() -> bool:
	var bitten_slots := _tuning_slots(TUNING.feint_bitten_slots, ["melee_especial"])
	return game.order_sealed and str(game.queued_order.get("type", "")) == "tower" \
		and str(game.queued_order.get("slot", "")) in bitten_slots


## PRÊMIO EM OURO por etapa (2026-09-09, pedido do usuário). A partida guiada é
## solo contra a IA, então mexer no cofre local aqui é seguro (fora do modo
## novato nada disto roda). Uma vez por transição — _enter_combat_stage chama.
func _grant_stage_gold(stage: String) -> void:
	if game == null or not MatchConfig.first_match_coached:
		return
	var amount: int = {
		"feint": TUNING.feint_grant,
		"feint_bitten": TUNING.feint_bitten_grant,
		"finale": TUNING.finale_prize,
	}.get(stage, 0)
	if amount <= 0:
		return
	var team: String = game._local_build_team()
	if team == "blue":
		game.blue_gold += amount
	else:
		game.red_gold += amount
	game.cue_gold_reel(team)


## O jogador já INTERROMPEU? A investida do herói (freeze "dash") é o sinal
## imediato; a carga gasta cobre o resto.
func _interrupt_used() -> bool:
	if game.freeze_until_ms > 0 and game.freeze_kind == "dash":
		return true
	var now: int = game.interrupt_charges.charges(game._local_build_team()) if game.interrupt_charges != null else -1
	var spent: bool = _charges_seen >= 0 and now >= 0 and now < _charges_seen
	_charges_seen = now
	return spent


## O oponente está LANÇANDO alguma coisa agora? (ritual vivo no campo)
func _foe_casting() -> bool:
	if game == null or game.ritual_system == null:
		return false
	return not game.ritual_system._project(_foe_team()).is_empty()


## O botão de INTERROMPER fica apagado enquanto a guia espera o ritual rival
## ficar legível. Usa a mesma fração ao vivo da barra desenhada no campo.
func interrupt_tutorial_ready() -> bool:
	if _combat_stage != "wait_interrupt" or not _combat_coaching():
		return true
	var project: Dictionary = game.ritual_system._project(_foe_team())
	if project.is_empty():
		return false
	return game.ritual_system._project_progress_ratio(project, true) >= INTERRUPT_LESSON_MIN_PROGRESS


## A hora certa da lição do INTERROMPER: o outro lançando, a fase de combate
## rolando e o verbo liberado (ver TurnPhase.can_interrupt).
func _interrupt_moment() -> bool:
	if not _combat_coaching() or not TUNING.interrupt_enabled:
		return false
	if game.turn_phase == null or not game.turn_phase.can_interrupt():
		return false
	return _foe_casting() and interrupt_tutorial_ready()


## O CARTÃO "COMO VENCER" COMEU A VIRADA (2026-09-12, pedido do usuário: "quando
## sumir essa tela tem que pular pro próximo turno já"). Ele para o mundo por
## ~10s dentro de uma virada NORMAL; quando sai, o que sobra dela é combate com
## o tabuleiro vazio — sem torre, sem tropa, sem nada pra clicar. Eram os "7
## segundos que não fazem nada" antes da primeira fase de construção.
##
## Fechar a virada é UMA linha porque a máquina já sabe fazer isso sozinha:
## `beat_left` zerado faz match_loop concluir a virada no quadro seguinte, e
## quem abre a janela de decisão é o conclude_beat de sempre. Só quem SIMULA
## mexe no relógio — no cliente ele é enfeite que o retrato sobrescreve.
func _cut_beat_short() -> void:
	if game == null or game.game_over:
		return
	if game.net_match != null and game.net_match.is_client():
		return
	game.beat_left = minf(game.beat_left, 0.0)


func _foe_team() -> String:
	return "red" if game._local_build_team() == "blue" else "blue"


func _combat_coaching() -> bool:
	return MatchConfig.first_match_coached and TUNING.enabled and TUNING.combat_enabled \
		and game != null and not game.game_over


func _enter_combat_stage(next_stage: String) -> void:
	_combat_stage = next_stage
	_combat_stage_ms = Time.get_ticks_msec()
	if next_stage == "feint":
		_feint_started = false
	if next_stage == "feint_bitten":
		_bitten_card_ms = 0
	CoreLesson.stage_charges(self, next_stage)
	_grant_stage_gold(next_stage)
	# FIM DA AULA: paga quem ensinou. É no-op fora da partida de ensino online
	# (ver teaching_puppet.grant_veteran_prize).
	if next_stage == "done":
		TeachingPuppet.grant_veteran_prize(game)


## A ETAPA CRUA, `wait_*` inclusive — o nome interno da máquina. Só a rede usa:
## é ela que viaja pro veterano na partida de ensino (ver net_match
## build_snapshot, chave "coach_stage", e opponent_coach._translate). A tela
## deste lado continua perguntando combat_stage(), que esconde os `wait_*`.
func raw_stage() -> String:
	return _combat_stage


## A AULA ACABOU? É o sinal do "acabou o tutorial" simultâneo: aqui ele solta o
## boneco do veterano (ver teaching_puppet.gd) e, do outro lado, a etapa "done"
## que viaja no retrato acende o SINAL VERDE e devolve o dock dele.
func coach_finished() -> bool:
	return _combat_stage == "done"


func tutorial_input_locked() -> bool:
	return MatchConfig.first_match_coached and TUNING.enabled and not coach_finished()


## Relógio central da janela de 20s: chama o jogador nos 10s finais, se ele
## ainda não tiver feito nenhuma escolha nesta virada. Embora o nó tenha nascido
## na guia da primeira partida, este aviso também faz parte da partida normal.
## A única exceção é a tela do veterano numa partida de ensino, que esconde a
## camada inteira acima (ver match_bootstrap).
func decision_clock_active() -> bool:
	if coach_finished() or game == null \
			or game.game_over or game.turn_phase == null:
		return false
	# ESPERANDO A AÇÃO PEDIDA: sem prazo, sem relógio (2026-09-24).
	if patience_active():
		return false
	if not game.turn_phase.deciding() or game.turn_phase.local_committed_this_beat():
		return false
	if not game.selected_action.is_empty() or game.order_sealed \
			or not game.queued_order.is_empty() or not game.buffered_action.is_empty():
		return false
	var left: float = game.turn_phase.decision_left()
	return left > 0.0 and left <= CLOCK_WARN_SECONDS


func decision_clock_left() -> float:
	if game == null or game.turn_phase == null:
		return 0.0
	return game.turn_phase.decision_left()


## Qual placa está no ar: "spawn", "watch", "gold" — "" fora da aula.
func combat_stage() -> String:
	if _combat_stage.begins_with("wait_") or _combat_stage in ["", "done"]:
		return ""
	return _combat_stage


## A etapa atual mostra cronômetro? As que ESPERAM AÇÃO não: um relógio correndo
## ali só assusta. O FINALE também não — é cartão de missão, não corrida.
func stage_shows_timer() -> bool:
	# "feint_bitten" também não: é cartão de desfecho, não corrida.
	return not _action_gated_stage(_combat_stage) \
		and _combat_stage not in ["finale", "feint_bitten"]


## Segundos que faltam na etapa atual (é o número do cronômetro ao lado da placa).
func combat_stage_left() -> float:
	var total: float = _combat_stage_seconds()
	if total <= 0.0:
		return 0.0
	return maxf(0.0, total - float(Time.get_ticks_msec() - _combat_stage_ms) / 1000.0)


func _combat_stage_seconds() -> float:
	# As OBRIGATÓRIAS não têm relógio nenhum: quem as fecha é a ação do jogador
	# (ou a válvula de segurança, que não é cronômetro de tela).
	if _stage_mandatory(_combat_stage):
		return 0.0
	match _combat_stage:
		"spawn":
			return TUNING.combat_spawn_seconds
		"watch":
			return TUNING.combat_watch_seconds
		"gold":
			return TUNING.combat_gold_seconds
		"finale":
			return TUNING.finale_seconds
		"charge_mine":
			return TUNING.charge_mine_seconds
		"charge_foe":
			return TUNING.charge_foe_seconds
		"feint_bitten":
			return TUNING.feint_bitten_seconds
		"read_plate":
			return TUNING.read_plate_seconds
	# As obrigatórias não têm relógio: quem as fecha é a AÇÃO do jogador.
	return 0.0


## O MUNDO ESTÁ PARADO POR CAUSA DA AULA? Lido por match_loop.process, do mesmo
## jeito que o turno zero segura a partida — nada de Engine.time_scale cru.
func holding_time() -> bool:
	if game == null or game.game_over:
		return false
	if _stage_mandatory(_combat_stage):
		return true
	# AULA DO OURO: o mundo para enquanto o número gira do valor antigo pro novo
	# (pedido do usuário 2026-09-09). Pelo match_loop, nunca Engine.time_scale.
	if lesson_active():
		return true
	# ERGA SUA TORRE: o turno NÃO passa sozinho enquanto ela não vem (2026-09-12).
	if _combat_stage == "wait_build" and build_call_active():
		return true
	# ELE CAIU só segura depois que a cena do golpe acabou e o cartão entrou.
	if _combat_stage == "feint_bitten" and _bitten_card_ms == 0:
		return false
	return _combat_stage in ["spawn", "gold", "finale"] + PLATE_STAGES and combat_stage_left() > 0.0


## A setona está no ar? Nas etapas que apontam alguma coisa no campo ou no dock.
func marker_active() -> bool:
	if game == null or game.game_over:
		return false
	if _ring_build_hint() or _plate_owner() != "" or _start.marker_active():
		return true
	return combat_stage() in ["spawn", "evolve", "interrupt", "feint"]


## De quem é a plaquinha que a etapa ilumina ("" = nenhuma).
func _plate_owner() -> String:
	match combat_stage():
		"charge_mine":
			return game._local_build_team()
		"charge_foe", "read_plate":
			return _foe_team()
		"feint_bitten":
			return _foe_team() if _bitten_card_ms > 0 else ""
	return ""



## ─────────────── A AULA NO ANEL (2026-09-24) ───────────────
## Sem dock, o que a guia aponta muda de lugar: a casa livre (em vez do botão
## da torre), a opção dentro do anel e a barra do meio. As regras são as mesmas.
## ver docs/notas/ui__first_match__first_match_coach.md#anel
func _ring_mode() -> bool:
	return game != null and game.board_ring != null and game.board_ring.active()


## Anel pode abrir `action` agora? ("prepare", "capture"...) Solto fora das
## etapas travadas; dentro delas, só o que a etapa libera.
func ring_allows(action: String) -> bool:
	if not gate_active():
		return true
	return action in allowed_actions()


## A 1ª TORRE no anel: a placa manda tocar num lugar vazio, e a setona mostra
## uma casa livre (era o botão PORRADA pulsando na dock).
func _ring_build_hint() -> bool:
	# Só na AULA: a placa RITUAL DE TORRE também aparece na partida normal, e lá
	# ninguém precisa de setona.
	if not MatchConfig.first_match_coached or not _ring_mode() or not build_call_active():
		return false
	return not game.board_ring.is_open() and game.selected_action.is_empty()


## A 1ª casa da zona local onde `slot` cabe, em MUNDO (Rect2 vazio = nenhuma).
func _free_cell_rect(slot: String) -> Rect2:
	var team: String = game._local_build_team()
	var xs: Array = range(game.blue_zone_max_x(), -1, -1) if team == "blue" else range(game.red_zone_min_x(), game.COLS)
	for y in game.tower_rows:
		for x in xs:
			var cell := Vector2i(int(x), int(y))
			var anchor: Vector2i = game.tower_system._resolve_tower_anchor(slot, cell, team)
			if anchor.x >= 0 and game.tower_system._is_tower_footprint_free(anchor, slot):
				var half := Vector2(game.CELL, game.CELL) * 0.5
				return Rect2(game._cell_to_pos(cell) - half, half * 2.0)
	return Rect2()


## O QUE a setona aponta no MUNDO, por etapa (Rect2 vazio = não aponta nada).
## "spawn": o núcleo inimigo. Interromper: o ritual que o outro está lançando.
func marker_world_rect() -> Rect2:
	if _ring_build_hint() or _start.marker_active():
		return _free_cell_rect(feint_bluff_slot())
	var plate_owner := _plate_owner()
	if plate_owner != "":
		var plate: Rect2 = CoreLesson.plate_world_rect(game, plate_owner)
		return plate.grow(TUNING.plate_mark_pad) if plate.size.x > 0.0 else Rect2()
	match combat_stage():
		"spawn":
			# O hitbox é a verdade de "onde ele pode ser atingido" — a mesma
			# que a tropa persegue (ver scripts/match/core_hitbox.gd).
			return CoreHitbox.rect(game, _foe_team())
		"evolve":
			# No anel: tocou na torre, a setona sai dela e fica só o pulso na
			# opção EVOLUIR (e depois na barra).
			if _ring_mode() and (game.board_ring.is_open() or game.target_verb_aim.armed()):
				return Rect2()
			# A PRIMEIRA torre do jogador: é ela que a placa manda tocar.
			var mine: Array = _local_towers()
			if mine.is_empty():
				return Rect2()
			var pos: Vector2 = game._cell_to_pos(mine[0])
			var span := Vector2(game.CELL, game.CELL) * TUNING.evolve_mark_cells
			# O quadrado estava baixo demais sobre o sprite da torre. A extensão
			# é medida na tela e cresce só para cima, preservando a borda inferior.
			var zoom_y := absf(game.get_global_transform_with_canvas().get_scale().y)
			var top_extension := TUNING.evolve_mark_top_extension_screen_px / maxf(zoom_y, 0.001)
			return Rect2(pos - span * 0.5 - Vector2(0.0, top_extension), span + Vector2(0.0, top_extension))
		"interrupt":
			var project: Dictionary = game.ritual_system._project(_foe_team())
			if project.is_empty():
				return Rect2()
			var center: Vector2 = game.ritual_system._project_footprint_center(project)
			var size := Vector2(game.CELL, game.CELL) * TUNING.interrupt_mark_cells
			return Rect2(center - size * 0.5, size)
		"feint":
			# No anel: antes de armar, a casa livre onde a mentira vai "subir".
			if _ring_mode() and not game.board_ring.is_open() and not _bar_armed():
				return _free_cell_rect(feint_bluff_slot())
	return Rect2()


## ─────────────────────────── A TRAVA ───────────────────────────
## A guia trava o dock? (ver scripts/ui/first_match/coach_gate.gd)
func gate_active() -> bool:
	if game == null or not MatchConfig.first_match_coached or not TUNING.gate_enabled:
		return false
	return _prep_gate() or _action_gated_stage(_combat_stage) or _watch_only_stage()


## O TURNO ZERO só oferece a torre BASE (2026-09-09, pedido do usuário: "deixa
## apenas a torre melee base habilitada no início" — ver TUNING.prep_slots). Com
## só ela a 20 e o upgrade a 30, a conta não fecha na hora e a lição da AÇÃO
## AGENDADA acontece.
## (2026-09-13) Vale também na 1ª JANELA DE DECISÃO, enquanto a placa "ERGA SUA
## TORRE" ainda está pedindo: só a preparação travava, e quem chegava na fase de
## construção sem ter erguido nada via as QUATRO torres acesas — "é pra deixar
## apenas a torre porrada pro ele erguer no começo, as outras deixa apagada".
## `build_call_active()` já morre sozinho assim que a torre sobe (`_built`).
func _prep_gate() -> bool:
	return build_call_active()


## Quais arquétipos de torre estão clicáveis agora.
func allowed_slots() -> PackedStringArray:
	# BEATS DE ASSISTIR (objetivo do jogo / veja o oponente): dock trancado.
	if _watch_only_stage():
		return PackedStringArray()
	if _prep_gate():
		return _tuning_slots(TUNING.prep_slots, ["melee_base"])
	match _combat_stage:
		"feint":
			# O arquétipo é escolhido no menu da célula. O menu desabilita cada
			# aposta que não cabe no ouro atual, sem forçar apenas a torre base.
			return PackedStringArray(["melee_base", "melee_especial", "alcance", "especial"])
	return PackedStringArray()


## Slots liberados NO DOCK (as pílulas laterais). Até 2026-09-22 a etapa
## MENTIR apagava tudo e deixava só o botão MENTIR da dock; desde 2026-09-23 o
## MENTIR é o outro final da barra do meio, então a aula acende os arquétipos:
## arma a torre, a barra aparece com a VERDADE trancada (bar_truth_locked).
func allowed_dock_slots() -> PackedStringArray:
	return allowed_slots()


## O arquétipo que o MENTIR finge construir na aula (o dock não oferece escolha).
## O 1º de prep_slots — a torre base.
func feint_bluff_slot() -> String:
	var slots := _tuning_slots(TUNING.prep_slots, ["melee_base"])
	return slots[0] if not slots.is_empty() else "melee_base"


func _tuning_slots(value: Variant, fallback: Array[String]) -> PackedStringArray:
	if value is PackedStringArray:
		return value as PackedStringArray
	var out := PackedStringArray()
	for item in fallback:
		out.append(item)
	return out


## Este arquétipo está trancado agora? A MESMA lista que o dock usa — o menu
## de contexto pergunta por aqui (ver game.coach_slot_locked).
func slot_locked(slot: String) -> bool:
	if not gate_active():
		return false
	return slot not in allowed_slots()


## O MENU DE CONTEXTO desta célula pode abrir agora? (2026-09-13, relato do
## usuário: "na parte de EVOLUIR eu consigo criar torres novas — é pra tirar as
## opções de ações possíveis enquanto ensina"). Os quatro CONSTRUIR apagados
## ainda liam como "posso construir": agora o menu nem sobe.
##
##   - célula VAZIA: só abre se a etapa libera algum arquétipo (a preparação e o
##     MENTIR liberam; o resto da aula, não);
##   - célula COM TORRE: só na etapa EVOLUIR, que é justamente a que manda tocar
##     nela.
func menu_blocked(cell: Vector2i) -> bool:
	if not gate_active() or game == null:
		return false
	if str(game.towers.get(cell, "")).is_empty():
		return allowed_slots().is_empty()
	return _combat_stage != "evolve"


## Quais botões do dock estão clicáveis agora ("" = nenhum).
func allowed_actions() -> PackedStringArray:
	match _combat_stage:
		"interrupt":
			return PackedStringArray(["interrupt"])
		"evolve":
			# O EVOLUIR mora na dock desde 2026-09-23 (tocar na torre também arma).
			return PackedStringArray(["upgrade"])
	# PREPARAÇÃO: a placa manda ERGUER TORRE e é só isso que se pode fazer —
	# CAPTURAR/SABOTAR ali só queimariam o ouro que a lição seguinte precisa.
	return PackedStringArray()


## A COR da marca: vermelho quando a etapa aponta coisa do oponente (o núcleo,
## o ritual dele), azul quando aponta coisa MINHA (a torre a evoluir) — uma
## marca vermelha em cima da própria torre lê como ameaça.
func marker_color() -> Color:
	var mine: bool = combat_stage() in ["evolve", "feint", "charge_mine"] or _ring_build_hint() \
		or _start.marker_active()
	var team: String = game._local_build_team() if mine else _foe_team()
	return VisualTheme.RED if team == "red" else VisualTheme.BLUE


## O BOTÃO que a etapa manda apertar, em coordenadas de TELA (Rect2 vazio =
## nenhum). Hoje só o INTERROMPER.
func marker_button_rect() -> Rect2:
	var bar = game.verb_bar
	match combat_stage():
		"interrupt":
			return _visible_rect(game.buttons.get("interrupt"))
		"evolve":
			# Tocou na torre: a barra subiu e a setona passa pro EVOLUIR dela.
			if bar != null and bar.truth_rect().size.x > 0.0:
				return bar.truth_rect()
			# No anel, antes da barra: a opção EVOLUIR do anel aberto.
			if _ring_mode():
				return game.board_ring.option_rect("verb:upgrade")
			return Rect2()
		"feint":
			# Primeiro a torre base na dock; com ela armada, o MENTIR da barra
			# (se a torre armada não couber no ouro, o MENTIR fica apagado e a
			# setona volta pra torre base).
			if bar != null and bar.lie_rect().size.x > 0.0 and not bar.lie.disabled:
				return bar.lie_rect()
			# No anel: a torre base dentro do anel aberto.
			if _ring_mode():
				return game.board_ring.option_rect("build:" + feint_bluff_slot())
			return _visible_rect(game.tower_slot_buttons.get(feint_bluff_slot()))
	return Rect2()


func _visible_rect(button) -> Rect2:
	if button == null or not is_instance_valid(button) or not button.visible:
		return Rect2()
	return button.get_global_rect()


## A barra VERDADE/MENTIRA está no ar? (uma torre armada na dock)
func _bar_armed() -> bool:
	return game.selected_action in ["tower", "feint_tower"]


## Na aula do MENTIR a barra só aceita a MENTIRA: a VERDADE apagada ao lado é
## o que ensina que a mesma torre tem dois finais (ver VerbBar.tick).
func bar_truth_locked() -> bool:
	return MatchConfig.first_match_coached and _combat_stage == "feint"


## A janelinha do filminho (a tropa marchando até o núcleo) — SÓ na etapa 1.
## (holding_time sozinho não serve: o ouro e o evoluir também param o mundo.)
func film_active() -> bool:
	if _start.film_active():
		return true
	return TUNING.film_enabled and combat_stage() == "spawn" and holding_time()


## A abertura da partida usa uma composição compacta em duas colunas.
func start_film_active() -> bool:
	return _start != null and _start.opening_active()


## Escurecido do campo atrás do filminho: a aula para o mundo; a abertura, não.
func film_dim_alpha() -> float:
	return TUNING.film_dim_alpha if combat_stage() == "spawn" else TUNING.start_film_dim_alpha


## A placa da fase de combate deve estar acesa AGORA? (Relógio de parede.)
func combat_call_active() -> bool:
	if combat_stage() == "" or game == null or game.game_over:
		return false
	# Ao tocar MENTIR, a placa já cumpriu o papel dela. O campo continua
	# totalmente visível enquanto o jogador escolhe a célula e confirma o blefe.
	if _combat_stage == "feint" and (_feint_started or _bar_armed()):
		return false
	# EVOLUIR: armou (tocou na torre ou no botão), a barra + frase assumem e a
	# placa sai — as duas juntas empilhavam no meio (relato 2026-09-23).
	if _combat_stage == "evolve" and game.target_verb_aim != null and game.target_verb_aim.armed():
		return false
	# A AULA DO OURO tem a tela só pra ela — a placa do combate espera passar.
	if lesson_active():
		return false
	# A DICA DO COMBATE ("veja o ritual do oponente") sai de cena se a janela de
	# decisão abrir — ela já cumpriu o papel. As etapas de CONSTRUÇÃO (ouro,
	# evoluir) são o contrário: elas só existem dentro da janela.
	if _combat_stage == "watch" and game.turn_phase != null and game.turn_phase.deciding():
		return false
	# ELE CAIU: espera a cena do golpe acabar e dura feint_bitten_seconds
	# (2026-09-25; antes acompanhava o turno do atordoamento, que não existe mais).
	if _combat_stage == "feint_bitten":
		return _bitten_card_ms > 0 and combat_stage_left() > 0.0
	return _action_gated_stage(_combat_stage) or combat_stage_left() > 0.0


func lesson_active() -> bool:
	return _gold_lesson_done and Time.get_ticks_msec() - _gold_lesson_ms < int(TUNING.lesson_seconds * 1000.0)


## 0 -> 1 ao longo da aula (relógio de parede — o mundo pode estar congelado).
func lesson_ratio() -> float:
	if not _gold_lesson_done:
		return 0.0
	return clampf(float(Time.get_ticks_msec() - _gold_lesson_ms) / maxf(TUNING.lesson_seconds * 1000.0, 1.0), 0.0, 1.0)


## O ouro ANTES / DEPOIS da 1ª compra — o holofote gira de um pro outro.
func gold_lesson_from() -> int:
	return _gold_lesson_from


func gold_lesson_to() -> int:
	return _gold_lesson_to


## O MENTIR está escondido pra este jogador AGORA? Só no modo novato, e só até o
## jogo ensinar INTERROMPER. Fora disso, sempre false — o dock é o de sempre.
func feint_suppressed() -> bool:
	if not MatchConfig.first_match_coached:
		return false
	# A ETAPA DA MORDIDA (2026-09-09, pedido do usuário) — o prêmio é uma ELITE
	# DE VERDADE, de graça, com o inimigo atordoado. O menu de contexto abria a
	# ELITE nas DUAS fileiras (CONSTRUIR e MENTIR): `allowed_slots` só sabe o
	# ARQUÉTIPO, não o verbo, então o MENTIR entrava de carona. Blefar aqui
	# desperdiçaria a única janela de graça da aula.
	if _combat_stage == "feint_bitten":
		return true
	if _feint_unlocked:
		return false
	# A ETAPA DO MENTIR manda usar o botão: ele não pode continuar escondido
	# nela (vale como trava de segurança se a ordem das etapas mudar).
	return combat_stage() != "feint"


## VENDER reaparece quando o tutorial libera a partida (cartão AGORA VALE).
func sell_coached_out() -> bool:
	return MatchConfig.first_match_coached and TUNING.enabled and not coach_finished()


## A placa "ERGA SUA TORRE" é do aprendiz. Antes ela valia para toda partida,
## o que fazia o veterano parecer um segundo novato quando o aprendiz entrava
## como P2/vermelho.
## ver docs/notas/ui__first_match__first_match_coach.md#build-call-active
func build_call_active() -> bool:
	# O cartão RITUAL DE TORRE também é uma dica visual da partida normal. A
	# flag continua protegendo apenas as travas e as etapas da aula.
	if not TUNING.enabled or _built:
		return false
	if game == null or game.game_over:
		return false
	# A mira de construção já é a instrução agora: depois que o jogador
	# escolhe uma torre no dock, o fantasma + range + CONSTRUIR ocupam o lugar
	# da placa azul "RITUAL DE TORRE". Mantém a placa antes do clique, mas não
	# deixa as duas interfaces disputarem o centro da tela.
	if game.touch_place_aim != null and game.touch_place_aim.armed():
		return false
	# SEM DOCK (anel no tabuleiro): tocar a célula vazia ou o PASSAR (que abre o
	# anel do caldeirão) não passa pelo touch_place_aim acima — o anel aberto já
	# é a resposta ao convite da placa, então ela cala assim que ele abre.
	# ver docs/notas/ui__first_match__first_match_coach.md#build-call-active
	if _ring_mode() and game.board_ring.is_open():
		return false
	# LADO DO VETERANO na partida de ensino: o dock dele está TRANCADO enquanto
	# a aula corre (ver opponent_coach.gd) — mandar "ERGA SUA TORRE" pra quem
	# não pode erguer nada é a pior placa possível. Quem fala do lado de lá é a
	# OpponentCallPlaque.
	if game.opponent_coach != null and game.opponent_coach.gate_active():
		return false
	# UMA PLACA POR VEZ: se a aula do combate está falando, a chamada de
	# construção cala a boca — quem nunca ergueu torre na preparação chegaria na
	# fase de construção com as duas placas empilhadas.
	if combat_stage() != "":
		return false
	# A AULA DO OURO tem a tela só pra ela (holofote + número girando).
	if lesson_active():
		return false
	# PREPARAÇÃO do Turno Zero (um "turno antes" da 1ª decisão): é onde o antigo
	# aviso de texto morava, e é a primeira vez que dá pra plantar torre.
	var in_prep: bool = game.turn_zero_system != null and game.turn_zero_system.phase == "prep"
	# ...ou qualquer janela de decisão normal, com o dock já aceso, se o jogador
	# passou da preparação sem construir.
	var in_decision: bool = _planning()
	return in_prep or in_decision


## O jogador local já tem torre no tabuleiro OU já mandou uma ordem de torre
## (preparada, na fila esperando ouro, herói a caminho ou canalizando).
func _local_has_tower_or_tower_order() -> bool:
	var team: String = game._local_build_team()
	for cell in game.towers:
		if game.towers[cell] == team and cell not in _starter_cells:
			return true
	var pools: Array = [game.queued_order]
	if team == "blue":
		pools.append_array([game.blue_active, game.blue_project, game.blue_arrived_order])
	else:
		pools.append_array([game.red_active, game.red_project, game.red_arrived_order])
	for order in pools:
		if not order.is_empty() and str(order.get("type", "")) == "tower":
			return true
	return false

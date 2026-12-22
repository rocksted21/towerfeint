extends RefCounted
class_name TurnZeroSystem
## turn_zero_system.gd — a ABERTURA da partida (2026-09-03, pedido do usuário).
## ver docs/notas/match__turn_zero__turn_zero_system.md#cabecalho

const TUNING: TurnZeroTuning = preload("res://tuning/turn_zero_tuning.tres")
const POOL: TurnZeroPool = preload("res://tuning/turn_zero_pool.tres")

## Id gravado em game.turn_zero_event_id quando a abertura NÃO roda (tutorial,
## .tres desligado). Significa "modo legado: todos os eventos ligados juntos",
## e é o que faz esta feature ser removível sem quebrar nada.
const LEGACY_ALL := "all"

## Id gravado quando a abertura roda sem evento selecionado para esta partida.
## ver docs/notas/match__turn_zero__turn_zero_system.md#no-event
const NO_EVENT := "nenhum"

var game: Node2D
var layer: CanvasLayer = null

## A SOMBRA na lane de combate durante a abertura — ver TurnZeroLaneDim. Só
## nasce quando a abertura realmente roda (nada no tutorial/legado).
var lane_dim: TurnZeroLaneDim = null

## "off" | "splash" | "draw" | "result" | "prep" | "done"
var phase := "off"

var tower_entry: Resource = null
var event_entry: Resource = null
var tower_faces: Array = []
var event_faces: Array = []

## Esta run é SEM EVENTO (nenhum modificador de evento foi marcado)?
## ver docs/notas/match__turn_zero__turn_zero_system.md#events-off
var _events_off := false

## PRONTO de cada lado na preparação. O timer curto termina a fase de
## qualquer jeito (pedido do usuário: "timer curto!") — esperar os dois
## marcarem travaria a partida online se alguém fechasse o jogo.
var blue_ready := false
var red_ready := false

var _phase_until_ms := 0
var _phase_span_ms := 1

## O baú já parou no evento sorteado? Vira TRUE no fim do sorteio (e na hora,
## se a fase de resultado chegar pelo retrato). Desliga o tremor do baú e trava
## o letreiro no nome sorteado — ver TurnZeroChest.settled.
var _settled := false

## Relógio de PAREDE do instante em que o baú parou — é dele que sai a
## revelação do prêmio (ver _reveal). De parede pelo mesmo motivo de todo o
## resto daqui: o mundo pode estar com o tempo escalado.
var _settled_ms := 0

## Quanto a revelação do prêmio demora, em segundos. Curta: ela acontece dentro
## da fase de RESULTADO, que já tem o seu próprio tempo de leitura depois.
const REVEAL_SECONDS := 0.45

## Quantas FACES já passaram pelo letreiro desde o começo do sorteio (parte
## inteira = a face que está no ar). Cresce rápido no começo e quase para no
## fim; é o acumulador da freada — ver _drive_draw.
var _roll_faces := 0.0

## Relógio de PAREDE do último _drive_draw, pra tirar o delta. Não dá pra usar
## o delta do _process: o CLIENTE desenha por client_tick(), que não recebe um.
var _drive_ms := 0

## A voz de cada herói já foi tocada nesta abertura? Um por lado, e nunca
## reposto: a apresentação acontece uma vez só (ver _drive_hero_intros).
var _blue_named := false
var _red_named := false
## O tambor do meio já bateu? (ver TurnZeroTuning.hero_drum_seconds)
var _drum_played := false

## Última vez que um retrato trouxe "tz" (só o cliente usa — ver o
## cão-de-guarda em client_tick). Começa valendo o instante do setup pra a
## contagem ser "desde que a partida abriu", não "desde 1970".
var _net_seen_ms := 0

## O CanvasLayer de herói-vs-herói não tem função durante a preparação. Ele
## sai assim que termina o fade; não fica invisível por todo o timer do turno
## zero segurando retratos, baú e o ícone do evento.
var _opening_layer_discarded := false
var _opening_art_released := false


func _init(match_node: Node2D) -> void:
	game = match_node


## Chamado em game._ready() ANTES de map_event_system.setup(): é lá que o id
## sorteado decide quais agendas de evento sequer são criadas.
func setup() -> void:
	_net_seen_ms = Time.get_ticks_msec()
	tower_faces = _usable(POOL.neutral_towers)
	event_faces = _usable(POOL.events)
	if not _should_run():
		game.turn_zero_event_id = LEGACY_ALL
		phase = "off"
		return
	_events_off = not _events_allowed()
	if not _events_off:
		event_faces = _selected_event_faces(event_faces)
		_events_off = event_faces.is_empty()
	if _events_off:
		# Sem sorteio e sem evento no mapa. O id vai pro NO_EVENT (e não pro
		# LEGACY_ALL do caminho de cima) — este jogador tem que ver a partida
		# LIMPA, não a partida com os três eventos juntos.
		tower_entry = null
		event_entry = null
		game.turn_zero_event_id = NO_EVENT
	else:
		# O CLIENTE não sorteia: ele adota o resultado do host no primeiro retrato…
		# ver docs/notas/match__turn_zero__turn_zero_system.md#bloco-4
		tower_entry = _draw_from(tower_faces)
		event_entry = _draw_from(event_faces)
		game.turn_zero_event_id = _id_of(event_entry)
	layer = TurnZeroScreen.build(game, _on_ready_pressed)
	# O chão de combate entra na sombra JÁ, atrás da tela de abertura: quando a
	# apresentação esmaecer, o tabuleiro já aparece com a zona de construção
	# sendo a única coisa acesa (ver TurnZeroLaneDim).
	lane_dim = TurnZeroLaneDim.new(game)
	lane_dim.apply(TUNING.prep_lane_dim_color)
	_drive_ms = Time.get_ticks_msec()
	# A trilha da PARTIDA já começou em game._ready (MusicManager .play_match_start…
	# ver docs/notas/match__turn_zero__turn_zero_system.md#bloco-5
	if TUNING.music_track != "":
		MusicManager.play(TUNING.music_track)
	_enter("splash")


## A abertura fica de fora quando a partida é simplificada, além do .tres
## desmarcado.
func _should_run() -> bool:
	if not TUNING.enabled:
		return false
	if MatchConfig.simplified_run():
		return false
	return not event_faces.is_empty()


## O EVENTO entra nesta run?
## ver docs/notas/match__turn_zero__turn_zero_system.md#events-allowed
func _events_allowed() -> bool:
	# As salas online podem reativar o sorteio por modificadores. Partidas solo
	# e simplificadas continuam sem evento até a regra delas ser reaberta.
	return MatchConfig.mode == MatchConfig.Mode.ONLINE \
		and not MatchConfig.simplified_run() \
		and not MatchConfig.online_event_modifiers.is_empty()

func _selected_event_faces(entries: Array) -> Array:
	var selected: Array = []
	for entry in entries:
		if MatchConfig.online_event_modifiers.has(str(entry.get("id"))):
			selected.append(entry)
	return selected


## TRUE enquanto a partida ainda não pode simular. Lido pelo gate em
## game._process.
func holding_time() -> bool:
	return phase != "off" and phase != "done"


## TRUE quando o jogador já pode clicar no tabuleiro (a preparação é uma
## batida de verdade, só que sem relógio de partida correndo).
func board_is_live() -> bool:
	return phase == "prep" or phase == "done" or phase == "off"


## Segundos que faltam na PREPARAÇÃO — o contador regressivo ao lado da placa
## "ERGA SUA TORRE" (ver scripts/ui/first_match/build_call_plaque.gd). 0 fora
## da fase "prep". _phase_until_ms é reancorado no host e no cliente.
func prep_seconds_left() -> float:
	if phase != "prep":
		return 0.0
	return maxf(0.0, float(_phase_until_ms - Time.get_ticks_msec()) / 1000.0)


## Preserva a fase da abertura quando o jogador pausa pelo menu. Os prazos são
## absolutos de relógio de parede, então precisam avançar junto com a pausa.
func shift_wall_clock_timestamps(paused_ms: int) -> void:
	if paused_ms <= 0 or phase in ["off", "done"]:
		return
	if _phase_until_ms > 0:
		_phase_until_ms += paused_ms
	if _settled_ms > 0:
		_settled_ms += paused_ms
	if _drive_ms > 0:
		_drive_ms += paused_ms
	if _net_seen_ms > 0:
		_net_seen_ms += paused_ms


## O id sorteado, pros sistemas de evento se ligarem/desligarem.
func event_id() -> String:
	return str(game.turn_zero_event_id)


## Atalho de leitura pra quem só quer saber "este evento roda nesta run?".
## `LEGACY_ALL` responde sim pra todo mundo — é o modo antigo.
func allows(kind: String) -> bool:
	var current := event_id()
	return current == LEGACY_ALL or current == kind


## ───────────────────────────── RELÓGIO ─────────────────────────────
func tick(delta: float) -> void:
	if not holding_time():
		return
	var now := Time.get_ticks_msec()
	_drive_draw(now)
	_drive_hero_intros()
	# A GUIA DA PRIMEIRA PARTIDA pode segurar o mundo DENTRO da preparação (a
	# tela do objetivo do jogo, com o filminho). Enquanto ela segura, o relógio
	# da preparação NÃO corre — senão o filminho comeria metade do tempo de
	# pensar. Ver FirstMatchCoach.holding_time.
	if phase == "prep" and game.first_match_coach != null and game.first_match_coach.holding_time():
		_phase_until_ms += int(delta * 1000.0)
	# PREPARAÇÃO acaba cedo: a primeira torre é resolvida na hora no solo, ou os
	# dois marcam PRONTO (só resta no online). A abertura não precisa mostrar o
	# herói andando/canalizando uma torre que ninguém ainda pode interromper.
	# ver #prep-early-out na nota.
	# PARTIDA DE ENSINO: o outro lado é um BONECO com o dock trancado — ele
	# nunca vai marcar PRONTO nem selar ordem nenhuma. Sem isto, o novato erguia
	# a torre e ficava olhando a preparação inteira correr (relato do usuário
	# 2026-09-09: "após o novato erguer a torre fica travado"). Ver
	# scripts/ui/first_match/teaching_puppet.gd.
	# ONLINE: a ordem do cliente VALE como PRONTO (ver _peer_sealed_prep_order).
	var peer_done: bool = not _online() or TeachingPuppet.peer_is_ready(game) \
		or _peer_sealed_prep_order()
	if phase == "prep" and peer_done and _complete_blue_prep_tower():
		_enter("done")
	elif phase == "prep" and (
			(blue_ready and (red_ready or peer_done))
			or (peer_done and _blue_sealed_prep_order())):
		_enter("done")
	elif now >= _phase_until_ms:
		_advance()
	refresh_screen()


## O jogador (azul) já selou a ordem da preparação? Substitui o botão PRONTO no
## solo — sem ele, esperar o timer cheio depois de já ter agido lê como
## "travou" (relato do usuário 2026-09-09).
func _blue_sealed_prep_order() -> bool:
	return game.order_sealed and not game.queued_order.is_empty()


## O OUTRO LADO já entregou a abertura dele? Só o HOST responde: a fase é dele
## e o cliente recebe "done" pelo retrato (ver apply_net). Vale tanto o PRONTO
## (set_peer_ready) quanto a ordem de tabuleiro que o cliente mandou.
## ver docs/notas/match__turn_zero__turn_zero_system.md#prep-early-out
func _peer_sealed_prep_order() -> bool:
	if game.net_match == null or not game.net_match.is_host():
		return false
	return red_ready or game.net_match.client_committed_this_beat()


## A primeira torre é uma escolha de abertura, não um ritual da partida. Resolve
## a ordem azul no instante em que o alvo é selado, antes de liberar a batida 1.
## O caminho normal continua usando o herói, a barra de progresso e o
## INTERROMPER normalmente.
func _complete_blue_prep_tower() -> bool:
	if not game.order_sealed or game.queued_order.is_empty():
		return false
	var order: Dictionary = game.queued_order
	if str(order.get("type", "")) != "tower":
		return false
	if not game.ritual_progress._complete_initial_tower("blue", order):
		return false
	game.queued_order = {}
	game.order_sealed = false
	game.selected_action = ""
	game.pending_tower_slot = ""
	game.pending_tower_variant = ""
	game.pending_tower_aim = ""
	if game.touch_place_aim != null:
		game.touch_place_aim.stop()
	return true


## Cliente online: não avança fase nenhuma sozinho (a fase chega em apply_net), só…
## ver docs/notas/match__turn_zero__turn_zero_system.md#net-watchdog-ms
const NET_WATCHDOG_MS := 12000

func client_tick() -> void:
	if layer == null:
		return
	if Time.get_ticks_msec() - _net_seen_ms > NET_WATCHDOG_MS:
		push_warning("[turno zero] nenhum retrato com 'tz' em %ds — encerrando a abertura no cliente." % int(NET_WATCHDOG_MS / 1000))
		_finish()
		return
	_drive_draw(Time.get_ticks_msec())
	_drive_hero_intros()
	refresh_screen()


## O estado inteiro da tela num Dicionário — a tela não lê nada daqui por conta…
## ver docs/notas/match__turn_zero__turn_zero_system.md#refresh-screen
func refresh_screen() -> void:
	if layer == null:
		return
	var settled: bool = _settled or phase == "result" or phase == "prep"
	TurnZeroScreen.update(layer, {
		"phase": phase,
		"ratio": _ratio(),
		"event_name": _rolling_name(),
		# A REGRA só aparece quando o baú já parou: mostrada antes, ela entrega
		# o sorteio enquanto os nomes ainda estão passando.
		"event_rule": _event_rule() if settled else "",
		"chest": _chest_progress(),
		# QUAL baú da folha (a coluna, 0 = madeira … 9 = o mais ornamentado).
		# ver docs/notas/match__turn_zero__turn_zero_system.md#bloco-9
		"chest_column": TUNING.chest_column,
		"settled": settled,
		"vs_alpha": _vs_alpha(),
		# A ENTRADA de cada herói, 0..1 (ver _drive_hero_intros).
		"intro_blue": _hero_intro("blue"),
		"intro_red": _hero_intro("red"),
		# A ENTRADA do "VS", 0..1 — ele só nasce na batida do tambor.
		"vs_intro": _vs_intro(),
		# O SUMIÇO da tela inteira, 1..0, no começo da preparação.
		"screen_alpha": _screen_alpha(),
		"local_ready": red_ready if game.net_match != null and game.net_match.is_client() else blue_ready,
		# REVELAÇÃO DO PRÊMIO, 0..1: quando o baú para, ele apaga e o ÍCONE DO
		# EVENTO cresce no lugar dele (ver TurnZeroScreen._apply_reveal).
		"reveal": _reveal(),
		"peer_ready": red_ready if game._local_build_team() == "blue" else blue_ready,
		"online": _online(),
		"tutorial_input_locked": game.tutorial_input_locked(),
	})


## Fração que FALTA da fase atual (1 no começo, 0 no fim) — hoje só a barra do
## timer de preparação usa.
func _ratio() -> float:
	if _phase_span_ms <= 0:
		return 0.0
	var left: float = float(_phase_until_ms - Time.get_ticks_msec())
	return clampf(left / float(_phase_span_ms), 0.0, 1.0)


func _enter(next_phase: String) -> void:
	phase = next_phase
	var seconds := 0.0
	_play_phase_sound(next_phase)
	match next_phase:
		"splash":
			seconds = _splash_seconds()
			_blue_named = false
			_red_named = false
			_drum_played = false
		"draw":
			seconds = TUNING.draw_seconds
			_settled = false
			_roll_faces = 0.0
		"result":
			seconds = TUNING.result_seconds
			_settle()
		"prep":
			seconds = TUNING.prep_seconds
			# Sem evento não há baú pra parar — _settle() aqui só tocaria o som
			# de "sorteio concluído" no vazio.
			if not _events_off:
				_settle()
			game.status = "PREPARAÇÃO: posicione sua primeira torre. %s" % _event_status_line()
			_schedule_opening_discard()
		"done":
			_finish()
			return
	_phase_span_ms = maxi(int(seconds * 1000.0), 1)
	_phase_until_ms = Time.get_ticks_msec() + _phase_span_ms


## O som de cada fase mora AQUI e não dentro de _enter porque o CLIENTE online nunca…
## ver docs/notas/match__turn_zero__turn_zero_system.md#play-phase-sound
func _play_phase_sound(which: String) -> void:
	match which:
		# "splash" NÃO toca nada.
		# ver docs/notas/match__turn_zero__turn_zero_system.md#bloco-11
		"prep":
			AudioManager.play_ui("Reliquia")


func _advance() -> void:
	match phase:
		"splash":
			# Run sem evento: o sorteio e o resultado simplesmente não existem —
			# a apresentação dos heróis cai direto na preparação.
			_enter("prep" if _events_off else "draw")
		"draw":
			_enter("result")
		"result":
			_enter("prep")
		"prep":
			_enter("done")


func _finish() -> void:
	phase = "done"
	# O campo ACENDE de volta junto com a primeira batida — o fim da sombra é
	# o sinal de que a marcha começou.
	if lane_dim != null:
		var fade: float = TUNING.prep_lane_dim_fade_seconds
		lane_dim.release(fade)
		# SÓ SOLTA A REFERÊNCIA QUANDO O ACENDER TERMINA (2026-09-12): quem
		# espera a vez (BuildFocus) usa `lane_dim == null` como "pode capturar
		# o modulate original agora". Zerar aqui, com o tween de release ainda
		# no ar, fazia ele capturar um valor ESCURO e depois ser atropelado
		# pelo próprio tween. Timer com ignore_time_scale: aqui o jogo pode
		# estar congelado ([[feedback_frozen_block_wall_clock]]).
		var dim := lane_dim
		var timer := game.get_tree().create_timer(fade + 0.05, true, false, true)
		timer.timeout.connect(func() -> void:
			if lane_dim == dim:
				lane_dim = null
		)
	if layer != null:
		refresh_screen()
	_discard_opening_layer()
	# O RELÓGIO DA PARTIDA só começa a contar agora.
	# ver docs/notas/match__turn_zero__turn_zero_system.md#bloco-12
	game.match_started_ms = Time.get_ticks_msec()
	# Zera o desconto de pausa junto do relógio: se o jogador abriu o menu de
	# opções DURANTE a encenação do Turno Zero, aquele tempo parado é de antes
	# da partida e não entra na conta dela (ver MatchPauseClock).
	game.pause_clock.reset()
	# Mesmo motivo pro extra de velocidade (ver MatchSpeedClock): o 3x apertado
	# durante a encenação do Turno Zero é de ANTES da partida.
	game.speed_clock.reset()
	# A BATIDA 1 vira JÁ (ver TurnZeroTuning.first_beat_delay_seconds).
	# ver docs/notas/match__turn_zero__turn_zero_system.md#bloco-13
	game.beat_left = TUNING.first_beat_delay_seconds
	# ...E A VIRADA 1 NÃO ABRE JANELA DE DECISÃO (2026-09-06).
	# ver docs/notas/match__turn_zero__turn_zero_system.md#bloco-14
	game.skip_next_decision_window = true
	# Devolve a trilha da partida (a abertura pode ter tomado a trilha pra si —
	# ver music_track no setup). No-op quando Partida_Calma já é a que toca.
	if TUNING.music_track != "":
		MusicManager.play_match_start()
	game.status = _event_status_line()


## Agenda o descarte no fim do fade. O painel ainda aparece por
## `outro_seconds`; logo depois ele não serve para a preparação nem para o
## turno 1.
func _schedule_opening_discard() -> void:
	if _opening_layer_discarded:
		return
	var fade_seconds: float = maxf(TUNING.outro_seconds, 0.0)
	if fade_seconds <= 0.0:
		call_deferred("_discard_opening_layer")
		return
	game.get_tree().create_timer(fade_seconds).timeout.connect(_discard_opening_layer, CONNECT_ONE_SHOT)


## Mata os nós primeiro. O process_frame seguinte é a fronteira em que a
## auditoria pode verificar as texturas sem elas ainda pertencerem ao CanvasLayer.
func _discard_opening_layer() -> void:
	if _opening_layer_discarded:
		return
	_opening_layer_discarded = true
	if layer != null:
		layer.queue_free()
		layer = null
	game.get_tree().process_frame.connect(_release_opening_art, CONNECT_ONE_SHOT)


## Roda um quadro depois de queue_free(), quando o renderer já deixou de
## desenhar a tela herói-vs-herói. A arte dos heróis ativos não é forçada a
## descarregar, pois o tabuleiro usa os mesmos sprites; só o ícone temporário
## do evento é removido do LazyArt.
func _release_opening_art() -> void:
	if _opening_art_released:
		return
	_opening_art_released = true
	EventIcon.release_preview_art(game.turn_zero_event_id)
	MemProbe.mark("abertura: tela herói vs herói liberada")


## Uma linha de status dizendo o clima da run — é a mesma regra curta do
## rodapé do rolo, repetida onde o jogador vai olhar durante a partida.
func _event_status_line() -> String:
	if event_entry == null:
		return ""
	return "%s: %s." % [str(event_entry.get("banner")), str(event_entry.get("rule")).capitalize()]


## ─────────────────── APRESENTAÇÃO DOS HERÓIS ─────────────────── A CADÊNCIA LENTA…
## ver docs/notas/match__turn_zero__turn_zero_system.md#slow-cadence
func _slow_cadence() -> bool:
	var slow := str(TUNING.slow_hero_id)
	if slow == "":
		return false
	return (game._hero_id_for_team("blue") == slow
		or game._hero_id_for_team("red") == slow)


func _splash_seconds() -> float:
	return TUNING.slow_splash_seconds if _slow_cadence() else TUNING.splash_seconds


func _drum_seconds() -> float:
	return TUNING.slow_drum_seconds if _slow_cadence() else TUNING.hero_drum_seconds


func _cue_red_seconds() -> float:
	return TUNING.slow_cue_red_seconds if _slow_cadence() else TUNING.hero_cue_red_seconds



## Um de cada vez: o AZUL entra, a voz fala o nome dele, e só então o VERMELHO (ver…
## ver docs/notas/match__turn_zero__turn_zero_system.md#drive-hero-intros
func _drive_hero_intros() -> void:
	if phase != "splash":
		return
	var elapsed := _splash_elapsed()
	if not _blue_named and elapsed >= TUNING.hero_cue_blue_seconds:
		_blue_named = true
		AudioManager.play_hero_name(game._hero_id_for_team("blue"), false)
	# O TAMBOR no vão entre as duas falas — mesmo som que abre o splash (ver
	# _play_phase_sound), de propósito.
	if not _drum_played and _drum_seconds() > 0.0 and elapsed >= _drum_seconds():
		_drum_played = true
		AudioManager.play_profile("TurnoZero/Tambor", false, "SFX", false)
	if not _red_named and elapsed >= _cue_red_seconds():
		_red_named = true
		AudioManager.play_hero_name(game._hero_id_for_team("red"), false)


## Segundos desde o começo do SPLASH. Fora dele devolve um número grande de
## propósito: em qualquer fase depois, os dois heróis já estão assentados (a
## entrada é uma só, no começo da abertura).
func _splash_elapsed() -> float:
	if phase != "splash":
		return 9999.0
	return _phase_elapsed()


## Segundos desde o começo da FASE atual — o avesso de _ratio(), que conta o que falta.
## ver docs/notas/match__turn_zero__turn_zero_system.md#phase-elapsed
func _phase_elapsed() -> float:
	return (1.0 - _ratio()) * float(_phase_span_ms) / 1000.0


## A tela de abertura (backdrop azul, VS, baú) já saiu de cena? A guia da
## primeira partida espera isto pra abrir o filminho do objetivo SEM a abertura
## por cima (ver FirstMatchCoach._turn_zero_ready_for_spawn).
func opening_cleared() -> bool:
	return _screen_alpha() <= 0.01


## 0..1 — quanto da tela de abertura ainda está no ar.
## ver docs/notas/match__turn_zero__turn_zero_system.md#screen-alpha
func _screen_alpha() -> float:
	match phase:
		"splash", "draw", "result":
			return 1.0
		"prep":
			var fade: float = maxf(TUNING.outro_seconds, 0.001)
			return 1.0 - clampf(_phase_elapsed() / fade, 0.0, 1.0)
		_:
			return 0.0


## 0..1 — a entrada do "VS" (2026-09-03, pedido do usuário: "tira ele do início e faz…
## ver docs/notas/match__turn_zero__turn_zero_system.md#vs-intro
func _vs_intro() -> float:
	if phase != "splash":
		return 1.0
	if _drum_seconds() <= 0.0:
		return 1.0
	var span: float = maxf(TUNING.hero_intro_seconds, 0.01)
	return clampf((_splash_elapsed() - _drum_seconds()) / span, 0.0, 1.0)


## 0..1 — a entrada de um herói: 0 ainda fora da tela, 1 assentado.
func _hero_intro(team: String) -> float:
	var cue: float = TUNING.hero_cue_blue_seconds if team == "blue" else _cue_red_seconds()
	var span: float = maxf(TUNING.hero_intro_seconds, 0.01)
	return clampf((_splash_elapsed() - cue) / span, 0.0, 1.0)


## ───────────────────────────── O SORTEIO ─────────────────────────────
## FACES POR SEGUNDO passando pelo letreiro: solto, e no fim da freada.
const _ROLL_FAST := 7.0
const _ROLL_SLOW := 0.6

## Fração INICIAL do sorteio em que o "VS" some e o baú nasce no lugar dele.
## Curta de propósito: a troca é o gatilho do sorteio, não uma transição.
const _VS_FADE := 0.28

## A partir desta fração o letreiro TRAVA no evento sorteado e o baú assenta — o resto…
## ver docs/notas/match__turn_zero__turn_zero_system.md#lock-at
const _LOCK_AT := 0.88


## Avança o letreiro. Roda no HOST (tick) e no CLIENTE (client_tick) com o
## mesmo código: os dois têm fase e tempo restante, que é tudo o que ele lê.
func _drive_draw(now: int) -> void:
	# Delta de PAREDE, e não o do _process: o cliente desenha por client_tick(),
	# que não recebe delta. O teto de 0,1s segura o salto do primeiro frame
	# depois de um travamento (senão o letreiro pularia dezenas de faces).
	var dt: float = clampf(float(now - _drive_ms) / 1000.0, 0.0, 0.1)
	_drive_ms = now
	if layer == null or phase != "draw" or _settled:
		return
	var t := _draw_ratio()
	if t >= _LOCK_AT:
		_settle()
		return
	var brake_from: float = 1.0 - clampf(TUNING.draw_brake, 0.0, 1.0)
	var speed := _ROLL_FAST
	if t > brake_from:
		var u: float = clampf((t - brake_from) / maxf(_LOCK_AT - brake_from, 0.001), 0.0, 1.0)
		# Rampa quadrática: perde velocidade devagar no começo e desaba no fim,
		# que é como uma roleta de verdade se comporta.
		speed = lerpf(_ROLL_FAST, _ROLL_SLOW, u * u)
	var before := int(_roll_faces)
	_roll_faces += speed * dt
	# UM TIQUE POR NOME QUE VIRA.
	# ver docs/notas/match__turn_zero__turn_zero_system.md#bloco-21
	if int(_roll_faces) != before:
		AudioManager.play_profile("TurnoZero/Tique", false, "SFX", false)


## O baú para no evento sorteado. É idempotente porque chega por três caminhos:
## o fim natural do sorteio, a entrada em resultado/preparação, e o retrato do
## host caindo direto numa fase adiantada (cliente que entrou atrasado).
func _settle() -> void:
	if _settled:
		return
	_settled = true
	_settled_ms = Time.get_ticks_msec()
	# A CHEGADA dos tiques — o baú cheio tilintando. Era "Clique" (o mesmo som
	# de apertar botão), que fechava o sorteio sem climax nenhum.
	AudioManager.play_profile("TurnoZero/Parada", false, "SFX", false)


## Quanto do SORTEIO já passou (0 no começo, 1 no fim). Fora da fase de sorteio
## responde o extremo certo, pra tela não precisar saber de fase nenhuma.
func _draw_ratio() -> float:
	match phase:
		"draw":
			return 1.0 - _ratio()
		"result", "prep", "done":
			return 1.0
		_:
			return 0.0


## O nome no letreiro. Durante o sorteio é a face da vez; travado (ou em
## qualquer fase depois), é o evento sorteado.
func _rolling_name() -> String:
	if phase == "splash" or phase == "off":
		return ""
	if phase == "draw" and not _settled and not event_faces.is_empty():
		var index: int = int(_roll_faces) % event_faces.size()
		return str(event_faces[index].get("label"))
	return str(event_entry.get("label")) if event_entry != null else ""


## 0..1 — a troca do BAÚ pelo PRÊMIO, assim que o sorteio para.
## ver docs/notas/match__turn_zero__turn_zero_system.md#reveal
func _reveal() -> float:
	if not _settled:
		return 0.0
	var elapsed: float = float(Time.get_ticks_msec() - _settled_ms) / 1000.0
	return clampf(elapsed / REVEAL_SECONDS, 0.0, 1.0)


func _event_rule() -> String:
	return str(event_entry.get("rule")) if event_entry != null else ""


## 0..1 — o quanto o baú está cheio (a LINHA da folha, ver TurnZeroChest).
## Enche junto com a freada e termina cheio no instante em que o nome trava.
func _chest_progress() -> float:
	return clampf(_draw_ratio() / _LOCK_AT, 0.0, 1.0)


## O "VS" some nos primeiros _VS_FADE do sorteio — e o baú entra na MESMA
## rampa, do outro lado (a tela usa 1 - isto como alpha do baú).
func _vs_alpha() -> float:
	# Sem evento o "VS" não é substituído por nada: ele fica no ar até a tela
	# inteira esmaecer na preparação (ver _screen_alpha).
	if _events_off:
		return 1.0
	if phase == "splash":
		return 1.0
	if phase != "draw":
		return 0.0
	return clampf(1.0 - _draw_ratio() / _VS_FADE, 0.0, 1.0)


## ───────────────────────────── ENTRADA ───────────────────────────── Não existe…
## ver docs/notas/match__turn_zero__turn_zero_system.md#skip-intro
func skip_intro() -> bool:
	if phase != "splash" and phase != "draw" and phase != "result":
		return false
	if game.net_match != null and game.net_match.is_client():
		return false
	_enter("prep")
	refresh_screen()
	return true


func _on_ready_pressed() -> void:
	if phase != "prep":
		return
	AudioManager.play_ui_local("Clique")
	# CLIENTE online: quem decide é o host (autoridade). Marca o próprio lado
	# só pra a UI responder na hora e manda o aviso.
	if game.net_match != null and game.net_match.is_client():
		red_ready = true
		NetManager.send_order({"action": "turn_zero_ready"})
		return
	blue_ready = true


## A preparação aceita uma primeira torre, mas não a exige. O mesmo caminho do
## botão PASSAR também é usado pelo Espaço para que os dois não divirjam entre
## partida solo e online.
func pass_preparation() -> bool:
	if phase != "prep":
		return false
	_on_ready_pressed()
	return true


## Chamado pelo HOST quando o cliente avisa que marcou PRONTO (ver
## NetMatch._on_order_received).
func set_peer_ready() -> void:
	red_ready = true


## ───────────────────────────── REDE ─────────────────────────────
## Retrato do host -> estado local do cliente. O cliente nunca decide fase:
## a fase, o tempo que falta e os dois ids sorteados vêm todos daqui.
func apply_net(data: Dictionary) -> void:
	if data.is_empty():
		return
	_net_seen_ms = Time.get_ticks_msec()
	var net_phase := str(data.get("p", "off"))
	var seconds_left := float(data.get("l", 0.0))
	var net_event := str(data.get("e", ""))
	# Run sem evento anunciada pelo host (sala com novato — ver lobby_screen).
	# O cliente pode ter destravado o evento e sorteado um por conta própria no
	# setup; esta linha desfaz isso.
	if net_event == NO_EVENT:
		_events_off = true
		event_entry = null
		tower_entry = null
		game.turn_zero_event_id = NO_EVENT
		net_event = ""
	var net_tower := str(data.get("t", ""))
	if net_event != "" and net_event != str(game.turn_zero_event_id):
		# O SORTEIO DO HOST chegou e é outro.
		# ver docs/notas/match__turn_zero__turn_zero_system.md#bloco-24
		event_entry = _entry_with_id(event_faces, net_event)
		game.turn_zero_event_id = net_event
		TurnZeroScreen.rebuild_icon(layer, game)
	elif net_event != "":
		event_entry = _entry_with_id(event_faces, net_event)
	if net_tower != "":
		tower_entry = _entry_with_id(tower_faces, net_tower)
	blue_ready = bool(data.get("b", false))
	red_ready = bool(data.get("r", false))
	if net_phase != phase:
		phase = net_phase
		# Mesmo som que o host toca ao entrar na fase — ver _play_phase_sound.
		_play_phase_sound(phase)
		# Cada fase nova recomeça o relógio LOCAL do cliente a partir do tempo que o host…
		# ver docs/notas/match__turn_zero__turn_zero_system.md#bloco-25
		_phase_span_ms = maxi(int(seconds_left * 1000.0), 1)
		_phase_until_ms = Time.get_ticks_msec() + _phase_span_ms
		if phase == "result" or phase == "prep":
			_settle()
			if phase == "prep":
				_schedule_opening_discard()
		elif phase == "draw":
			_settled = false
			_roll_faces = 0.0
		elif phase == "done":
			_finish()


## O que vai no retrato. `l` é TEMPO QUE FALTA, não timestamp.
func net_state() -> Dictionary:
	return {
		"p": phase,
		"l": maxf(0.0, float(_phase_until_ms - Time.get_ticks_msec()) / 1000.0),
		"e": NO_EVENT if _events_off else _id_of(event_entry),
		"t": _id_of(tower_entry),
		"b": blue_ready,
		"r": red_ready,
	}


## ───────────────────────────── SORTEIO ───────────────────────────── Sorteio por…
## ver docs/notas/match__turn_zero__turn_zero_system.md#draw-from
func _draw_from(faces: Array) -> Resource:
	if faces.is_empty():
		return null
	var total := 0.0
	for face in faces:
		total += maxf(float(face.get("weight")), 0.0)
	if total <= 0.0:
		return faces[0]
	var roll := randf() * total
	for face in faces:
		roll -= maxf(float(face.get("weight")), 0.0)
		if roll <= 0.0:
			return face
	return faces[faces.size() - 1]


## Só as faces marcadas `enabled` e com id preenchido. É o filtro que deixa
## uma face futura ficar guardada no .tres sem entrar no jogo antes da hora.
func _usable(entries: Array) -> Array:
	var out: Array = []
	for entry in entries:
		if entry == null:
			continue
		if not bool(entry.get("enabled")):
			continue
		if str(entry.get("id")) == "":
			continue
		out.append(entry)
	return out


func _entry_with_id(faces: Array, wanted: String) -> Resource:
	for face in faces:
		if str(face.get("id")) == wanted:
			return face
	return null


func _id_of(entry: Resource) -> String:
	return str(entry.get("id")) if entry != null else ""


func _online() -> bool:
	return game.net_match != null and game.net_match.active()

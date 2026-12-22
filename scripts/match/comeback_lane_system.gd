extends RefCounted
class_name ComebackLaneSystem
## comeback_lane_system.gd — mecânica "FAIXA DE VIRADA" (2026-09-01, pedido do
## usuário: partida empatada no late game precisa de mais uma
## via de pressão pra não travar).
## ver docs/notas/match__comeback_lane_system.md#cabecalho
const TUNING: ComebackLaneTuning = preload("res://tuning/comeback_lane_tuning.tres")
const CoreDockAnchor = preload("res://scripts/rendering/core_dock_anchor.gd")

## Quantas FILEIRAS a faixa nova acrescenta ao tabuleiro ("2 fileiras a mais", pedido…
## ver docs/notas/match__comeback_lane_system.md#strip-rows
const STRIP_ROWS := 2
## Quantas fileiras 1.0 de `wide_offset` vale DENTRO da faixa (ver…
## ver docs/notas/match__comeback_lane_system.md#lane-span
const LANE_SPAN := 1.0
## Segundos do movimento de câmera que revela a faixa.
## ver docs/notas/match__comeback_lane_system.md#reframe-seconds
const REFRAME_SECONDS := 1.4
## Quanto o jogo fica parado DEPOIS de a câmera assentar, antes de voltar a
## andar. Sem esta sobra o mundo volta a se mexer no mesmo quadro em que a
## câmera para, e o jogador nunca chega a olhar a faixa nova parada.
const REVEAL_HOLD_SECONDS := 1.2

## ── FASES ── O evento não é instantâneo: ele PARA o jogo, explica, e só então muda o…
## ver docs/notas/match__comeback_lane_system.md#phase-closed
const PHASE_CLOSED := 0
const PHASE_ANNOUNCE := 1
const PHASE_REVEAL := 2
const PHASE_OPEN := 3

var game: Node2D
var active := false
var phase := PHASE_CLOSED
## A VIRADA em que a faixa abriu de verdade (ver _open() — roda igual nos dois lados…
## ver docs/notas/match__comeback_lane_system.md#open-beat
var open_beat := -1
## Id lógico da lane da faixa = a fileira de CIMA dela (-STRIP_ROWS no norte,
## game.ROWS no sul). -1 enquanto fechada — nunca é um id válido de faixa.
var lane_row := -1
var open_north := false
var _side_picked := false

var _camera_from_position := Vector2.ZERO
var _camera_from_zoom := Vector2.ONE
var _camera_target_position := Vector2.ZERO
var _camera_target_zoom := Vector2.ONE
## Relógio da revelação em MILISSEGUNDOS DE PAREDE (Time.get_ticks_msec), não em…
## ver docs/notas/match__comeback_lane_system.md#reveal-started-ms
var _reveal_started_ms := 0

func _init(match_node: Node2D) -> void:
	game = match_node


## Esta FILEIRA pertence à faixa de virada?
## ver docs/notas/match__comeback_lane_system.md#owns-row
func owns_row(row: int) -> bool:
	return active and row >= lane_row and row < lane_row + STRIP_ROWS


## Este id de LANE é o da faixa? (`lane_row` só é válido com a faixa aberta.)
func is_lane(lane: int) -> bool:
	return active and lane == lane_row


## O evento está segurando o tempo agora (aviso na tela OU revelação rolando)?
## ver docs/notas/match__comeback_lane_system.md#holding-time
func holding_time() -> bool:
	return phase == PHASE_ANNOUNCE or phase == PHASE_REVEAL


## Chamado 1x por frame de arcane_feint_match._process (só no host — cliente online só…
## ver docs/notas/match__comeback_lane_system.md#tick
func tick(_delta: float) -> void:
	# CLIENTE online não decide nada aqui: quem abre a faixa é o host (ver…
	# ver docs/notas/match__comeback_lane_system.md#bloco-12
	if game.net_match != null and game.net_match.is_client():
		client_tick()
		return
	match phase:
		PHASE_CLOSED:
			# Não dispara daqui desde 2026-09-17: o aviso entra no COMEÇO DA
			# VIRADA, antes da janela de decisão (ver announce_at_beat_start).
			pass
		PHASE_ANNOUNCE:
			# Reafirma o congelamento todo frame enquanto o aviso está de pé.
			# ver docs/notas/match__comeback_lane_system.md#bloco-13
			if not game.net_freeze_held():
				Engine.time_scale = 0.0
		PHASE_REVEAL:
			_advance_reveal()


func _should_trigger() -> bool:
	# Já aberta por fora (scripts/test/test_lane_preview_config.gd chama _open()
	# direto, pulando o anúncio): sem isto o relógio ainda bateria os 4 minutos
	# e o aviso apareceria pra uma faixa que já está na tela.
	if active:
		return false
	# DESLIGADA no Inspector (2026-09-24): só as duas lanes, a faixa não abre.
	if not TUNING.enabled:
		return false
	# Mapa clássico: a mecânica não existe (ver o bloco de comentário no topo).
	if not game.wide_central_lane:
		return false
	# A primeira partida guiada é simplificada: não ganha mecânica nova no meio
	# da lição.
	if MatchConfig.simplified_run():
		return false
	if game.game_over:
		return false
	# Não entra POR CIMA de outra pausa.
	# ver docs/notas/match__comeback_lane_system.md#bloco-14
	if game.freeze_until_ms > 0 or not game.dual_confirm_kind.is_empty():
		return false
	if not game.capture_contest.is_empty():
		return false
	if game.reveal_phase.reveal_active():
		return false
	# Virada partida ao meio (ver game.beat_resolve_pending / REVEAL_SECONDS):
	# espera a metade de baixo resolver antes de parar o mundo, senão o evento
	# entra no vão entre as duas metades da mesma virada.
	if game.beat_resolve_pending:
		return false
	# FIM POR VIRADA ligado (2026-09-16): o relógio de parede não mede mais
	# nada — a faixa abre pela virada (ver ComebackLaneTuning.trigger_beat).
	if game.match_time_limit != null and game.match_time_limit.turn_limit_active():
		return TUNING.trigger_beat > 0 and game.beat >= TUNING.trigger_beat
	return game._match_elapsed_seconds() >= TUNING.trigger_seconds


## COMEÇO DA VIRADA (2026-09-17, pedido do usuário: "o aviso de abertura de
## nova lane deve ser avisado no começo do turno do player, antes dele decidir
## a ação do turno"). Chamada por BeatCycle.start_beat ANTES de a janela de
## decisão abrir: com o aviso de pé, a revelação fica pendente
## (reveal_pending_pause) e só abre depois do OK + câmera — o jogador decide
## a virada já sabendo da faixa. Devolve true se parou o mundo.
## ver docs/notas/match__comeback_lane_system.md#announce-at-beat-start
func announce_at_beat_start() -> bool:
	if phase != PHASE_CLOSED or not _should_trigger():
		return false
	_begin_announce()
	return true


## CLIENTE online: o lado sorteado pelo host chega no retrato já na fase de
## aviso — a janela precisa escrever NORTE/SUL antes de a faixa abrir.
func mirror_side(north: bool) -> void:
	_side_picked = true
	open_north = north


## PARA o jogo e põe o aviso na tela.
## ver docs/notas/match__comeback_lane_system.md#begin-announce
func _begin_announce() -> void:
	phase = PHASE_ANNOUNCE
	_pick_side()
	game.match_ui._show_comeback_lane_intro()


## Sorteia NORTE ou SUL.
## ver docs/notas/match__comeback_lane_system.md#pick-side
func _pick_side() -> void:
	if _side_picked:
		return
	_side_picked = true
	open_north = (randi() % 2) == 0


## Chamado por MatchUI._finish_dual_confirm_if_ready quando o modal fecha — no OK do…
## ver docs/notas/match__comeback_lane_system.md#on-intro-confirmed
func on_intro_confirmed() -> void:
	if phase != PHASE_ANNOUNCE:
		return
	phase = PHASE_REVEAL
	_reveal_started_ms = Time.get_ticks_msec()
	_open()
	# O anúncio pra rede vai DEPOIS do _open(): é ele que liga `active`, e é `active` que…
	# ver docs/notas/match__comeback_lane_system.md#bloco-18
	game.begin_net_freeze_grace()
	if not game.net_freeze_held():
		Engine.time_scale = 0.0


## Quanto já andou da revelação, 0..1 sobre REFRAME_SECONDS. Passa de 1.0
## durante o HOLD (a sobra parada depois de a câmera assentar).
func _reveal_progress() -> float:
	var elapsed: float = float(Time.get_ticks_msec() - _reveal_started_ms) / 1000.0
	return elapsed / maxf(REFRAME_SECONDS, 0.001)


func _advance_reveal() -> void:
	# Mesma reafirmação da fase de anúncio, pelo mesmo motivo: Engine.time_scale é global…
	# ver docs/notas/match__comeback_lane_system.md#bloco-19
	if not game.net_freeze_held():
		Engine.time_scale = 0.0
	_advance_reframe()
	var elapsed: float = float(Time.get_ticks_msec() - _reveal_started_ms) / 1000.0
	if elapsed >= REFRAME_SECONDS + REVEAL_HOLD_SECONDS:
		_finish_reveal()


func _finish_reveal() -> void:
	phase = PHASE_OPEN
	# speed_multiplier, não 1.0: o jogador pode estar no 3x (ver
	# MatchUI._toggle_game_speed), e devolver 1.0 fixo tiraria isso dele.
	Engine.time_scale = game.speed_multiplier


func _open(announce: bool = true) -> void:
	# Chamada direta por scripts/test/test_lane_preview_config.gd pra pular os 4 minutos…
	# ver docs/notas/match__comeback_lane_system.md#bloco-20
	if active or not game.wide_central_lane:
		return
	active = true
	open_beat = int(game.beat)
	# Chamada direta (cena de teste): a fase pula o anúncio/revelação e vai
	# direto pro estado final, senão o tick() ficaria esperando um evento que
	# nunca começou.
	if phase == PHASE_CLOSED:
		phase = PHASE_OPEN
	_pick_side()
	if open_north:
		lane_row = -STRIP_ROWS
		game.min_active_row = lane_row
	else:
		lane_row = int(game.ROWS)
		game.inactive_row = lane_row + STRIP_ROWS
	# Entrar em troop_lanes é o que faz a faixa existir pro resto do jogo sem código…
	# ver docs/notas/match__comeback_lane_system.md#bloco-21
	game.troop_lanes.append(lane_row)
	_begin_reframe()
	# A trilha vira AGRESSIVA junto com a faixa (pedido do usuário 2026-09-07).
	# ver docs/notas/match__comeback_lane_system.md#bloco-22
	MusicManager.enter_aggressive_phase()
	# `announce` false no CLIENTE online: o aviso flutuante e o texto de status
	# já chegam prontos pelo retrato (floating_alerts/status são campos
	# sincronizados), e criá-los de novo aqui daria dois avisos na tela.
	if announce:
		game.ritual_system._show_floating_alert(
			"FAIXA DE VIRADA ABERTA!", game.GOLD, Vector2i(5, _center_row_int())
		)
		game.status = "FAIXA DE VIRADA ABERTA (%s)! Torres dessa zona enviam tropas pelas duas rotas." % ("NORTE" if open_north else "SUL")


## CLIENTE online: abre a faixa por ORDEM DO HOST, com o lado que ELE sorteou — nunca…
## ver docs/notas/match__comeback_lane_system.md#open-from-host
func open_from_host(north: bool, host_phase: int) -> void:
	if active or not game.wide_central_lane:
		return
	_side_picked = true
	open_north = north
	phase = PHASE_REVEAL
	_reveal_started_ms = Time.get_ticks_msec()
	_open(false)
	if host_phase == PHASE_OPEN:
		# Joga o relógio da encenação pro passado: _advance_reframe abaixo
		# clampa em 1.0 e assenta a câmera no destino de uma vez.
		_reveal_started_ms -= int((REFRAME_SECONDS + REVEAL_HOLD_SECONDS) * 1000.0)
		_advance_reframe()
		phase = PHASE_OPEN

## CLIENTE online: avança SÓ a encenação de câmera. Nunca mexe em
## Engine.time_scale (o congelamento do cliente vem do retrato, ver
## NetMatch._apply_freeze_window) e nunca dispara a abertura.
func client_tick() -> void:
	if phase != PHASE_REVEAL:
		return
	_advance_reframe()
	if float(Time.get_ticks_msec() - _reveal_started_ms) / 1000.0 >= REFRAME_SECONDS + REVEAL_HOLD_SECONDS:
		phase = PHASE_OPEN

## Fileira "do meio" da faixa, arredondada — pro aviso flutuante mirar o meio
## dela em vez da borda de cima.
func _center_row_int() -> int:
	return lane_row + int(STRIP_ROWS / 2)


## --------------------------------------------------------------------------- PORTAL (SAIU)
## 2026-09-13: a faixa NÃO tem mais portal nenhum. Ele era, na prática, um
## SEGUNDO NÚCLEO — nascia tropa nele e dava pra pontuar/sabotar nele —, e com
## o zoom out da revelação a tela ficava com dois pares de núcleo. O usuário
## desfez: o núcleo é UM só, e a faixa virou só um CAMINHO por cima do
## tabuleiro (ver TroopRunnerRoute).


## --------------------------------------------------------------------------- CÂMERA…
## ver docs/notas/match__comeback_lane_system.md#begin-reframe
func _begin_reframe() -> void:
	if game.world_camera == null:
		return
	_camera_from_position = game.camera_base_position
	_camera_from_zoom = game.camera_base_zoom
	var shift: float = float(STRIP_ROWS) * float(game.CELL) * 0.5
	_camera_target_position = Vector2(
		game.camera_base_position.x,
		game.CAMERA_Y_BOTH_LANES + (-shift if open_north else shift)
	)
	var zoom: float = maxf(TUNING.opened_camera_zoom, 0.1)
	_camera_target_zoom = Vector2(zoom, zoom)
	# O núcleo pula pro vão da dock da câmera nova (ver CoreDockAnchor.begin_jump).
	CoreDockAnchor.begin_jump(game, _camera_target_position, _camera_target_zoom, _reveal_started_ms, REFRAME_SECONDS)


func _advance_reframe() -> void:
	if game.world_camera == null:
		return
	var t: float = clampf(_reveal_progress(), 0.0, 1.0)
	# smoothstep: sai e chega devagar. Movimento de câmera com começo/fim secos
	# lê como "engasgo", não como "afastar pra mostrar".
	var eased: float = t * t * (3.0 - 2.0 * t)
	game.camera_base_position = _camera_from_position.lerp(_camera_target_position, eased)
	game.camera_base_zoom = _camera_from_zoom.lerp(_camera_target_zoom, eased)
	# Escreve TAMBÉM na câmera de verdade: MatchUI._update_event_dim_and_zoom só
	# re-sincroniza a câmera com o repouso quando o ZOOM difere, e o último
	# frame do movimento chega com os dois já iguais.
	game.world_camera.position = game.camera_base_position
	game.world_camera.zoom = game.camera_base_zoom

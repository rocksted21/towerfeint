extends Node2D
class_name WaveHoldPlaque
## wave_hold_plaque.gd — o AVISO DE TELA do JUNTAR (2026-09-14, pedido do
## usuário: "ta ruim esse aviso ficar somente no botão... deveria ter algo bem
## na tela avisando o player que a wave vai ser guardada, usando as caixas de
## aviso que temos no tutorial").
##
## Veste a MESMA casca das placas da guia (CoachChrome: halo concêntrico, miolo,
## borda e Ls de canto) sem depender da guia — o coach só existe na primeira
## partida, e este aviso vale pra sempre.
## ver docs/notas/ui__wave_hold_plaque.md#cabecalho
const TUNING: WaveHoldTuning = preload("res://tuning/wave_hold_tuning.tres")
const CoachChromeRef = preload("res://scripts/ui/first_match/coach_chrome.gd")

var game: Node2D

## O que está escrito agora. Vazio = nada na tela.
var _head := ""
var _body := ""
var _color := Color.WHITE
## Relógio de PAREDE: a placa nasce durante a janela de decisão, e lá
## Engine.time_scale é 0 — o delta do _process seria zero (ver
## [[feedback_frozen_block_wall_clock]]).
var _shown_ms := 0
var _amount := 0.0
var _last_ms := 0

## Estado do quadro anterior, pra disparar na BORDA (e não todo quadro).
var _was_armed := false
var _was_held := 0


func _process(_delta: float) -> void:
	if game == null or game.wave_hold == null or not TUNING.notice_enabled:
		visible = false
		return
	var now := Time.get_ticks_msec()
	var step := clampf(float(now - _last_ms) / 1000.0, 0.0, 0.1)
	_last_ms = now
	_watch_state()
	# Alvo do fade: cheio enquanto a placa é nova, zero depois do tempo dela.
	var alive: bool = _head != "" and float(now - _shown_ms) / 1000.0 <= TUNING.notice_seconds
	var target := 1.0 if alive else 0.0
	var seconds: float = TUNING.notice_fade_in if target > _amount else TUNING.notice_fade_out
	if seconds <= 0.0:
		_amount = target
	else:
		_amount = move_toward(_amount, target, step / seconds)
	if _amount <= 0.001 and not alive:
		_head = ""
	visible = _amount > 0.001
	if visible:
		queue_redraw()


## As duas BORDAS que merecem aviso. Segurar é uma decisão do jogador (ele
## precisa saber que pegou); soltar acontece SOZINHO na virada seguinte, e é
## justamente por ser sozinho que precisa ser anunciado.
## ver docs/notas/ui__wave_hold_plaque.md#watch-state
func _watch_state() -> void:
	var team: String = game._local_build_team()
	var armed: bool = game.wave_hold.armed(team)
	var held: int = game.wave_hold.held(team)
	if armed and not _was_armed:
		_announce(TUNING.notice_hold_head, TUNING.notice_hold_body, ActionButtonAccent.color_for("hold"))
	elif held <= 0 and _was_held > 0:
		_announce(TUNING.notice_release_head, TUNING.notice_release_body, ActionButtonAccent.color_for("hold"))
	elif not armed and _was_armed and held <= _was_held:
		# DESFEZ (2026-09-14, pedido do usuário: "quando clica de novo pra não
		# fazer mais, não aparece nenhum aviso que foi desfeita a ordem").
		# O `held <= _was_held` é o que separa DESFAZER de GUARDAR: na virada em
		# que a leva é presa de verdade, `armed` também cai — mas ali o `held`
		# SOBE, e aquilo não é um desfazer.
		_announce(TUNING.notice_undo_head, TUNING.notice_undo_body, TUNING.notice_undo_color)
	_was_armed = armed
	_was_held = held


func _announce(head: String, body: String, color: Color) -> void:
	_head = UIKit.fold_accents(head)
	_body = UIKit.fold_accents(body)
	_color = color
	_shown_ms = Time.get_ticks_msec()


func _draw() -> void:
	if _head == "" or _amount <= 0.001:
		return
	var font := GameLogo.pixel_font()
	var head_px: int = TUNING.notice_head_size
	var body_px: int = TUNING.notice_body_size
	var gap: float = TUNING.notice_line_gap
	var pad: float = TUNING.notice_padding
	# Medido na própria fonte do jogo (Press Start 2P avança caractere a
	# caractere): a placa nasce do tamanho exato do texto e nunca corta.
	var head_w: float = NameplateText.measure(_head, head_px)
	var head_h: float = font.get_height(head_px)
	var body_w: float = NameplateText.measure(_body, body_px) if _body != "" else 0.0
	var body_h: float = font.get_height(body_px) if _body != "" else 0.0
	var block_w: float = maxf(head_w, body_w)
	var block_h: float = head_h + (gap + body_h if _body != "" else 0.0)
	var vp: Vector2 = get_viewport_rect().size
	var anchor := Vector2(vp.x * 0.5, vp.y * 0.5 + TUNING.notice_nudge_y)
	var box := Rect2(
		anchor - Vector2(block_w, block_h) * 0.5 - Vector2(pad, pad),
		Vector2(block_w, block_h) + Vector2(pad, pad) * 2.0)
	# Presa na tela: os docks laterais têm 112px cada e a placa não pode subir
	# em cima deles (mesma régua de BuildCallPlaque).
	var x0: float = clampf(box.position.x, TUNING.notice_edge_margin, maxf(TUNING.notice_edge_margin, vp.x - TUNING.notice_edge_margin - box.size.x))
	box.position = Vector2(x0, maxf(box.position.y, TUNING.notice_edge_margin))
	# Fundo escuro ANTES da casca: o miolo do CoachChrome é a cor do aviso em
	# cima do que estiver atrás, e verde sobre grama verde não lê.
	var backdrop: Color = TUNING.notice_backdrop
	draw_rect(box, Color(backdrop.r, backdrop.g, backdrop.b, backdrop.a * _amount), true)
	CoachChromeRef.draw_plaque(self, box, _color, _amount)
	# A respiração é a mesma dos Ls do tutorial, só que amarrada ao relógio de
	# parede — sem isso os cantos congelam junto com o mundo na decisão.
	var breath: float = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.006)
	CoachChromeRef.draw_corners(self, box, _color, _amount, breath)
	var cursor := Vector2(box.position.x + pad, box.position.y + pad)
	CoachChromeRef.line(self, _head, head_px, Vector2(anchor.x - head_w * 0.5, cursor.y), _color, _amount)
	if _body != "":
		var body_y: float = cursor.y + head_h + gap
		CoachChromeRef.line(self, _body, body_px, Vector2(anchor.x - body_w * 0.5, body_y), Color(1, 0.98, 0.92), _amount)

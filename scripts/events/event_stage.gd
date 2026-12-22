extends RefCounted
class_name EventStage
## event_stage.gd — A CHEGADA DE EVENTO (2026-09-07).
## ver docs/notas/events__event_stage.md#cabecalho

const TUNING: EventStageTuning = preload("res://tuning/event_stage_tuning.tres")

## O texto de cada evento, por id de prêmio (ver MapEventSystem.PRIZES /…
## ver docs/notas/events__event_stage.md#texts
const TEXTS := {
	"blackout_shield": {
		"title": "PEGUE O GERADOR",
		"line": "Ou suas torres apagam.",
	},
	"wave": {
		"title": "WAVE DE GRAÇA",
		"line": "Uma wave inteira.",
	},
	"gold": {
		"title": "TESOURO!",
		"line": "Ouro DI GRAÇA.",
	},
	"attr_forca": {
		"title": "MAIS FORÇA",
		"line": "Buff permanente!!",
	},
	"attr_defesa": {
		"title": "MAIS DEFESA",
		"line": "Buff permanente!!",
	},
	"attr_velocidade": {
		"title": "MAIS VELOCIDADE",
		"line": "Buff permanente!!",
	},
}

## A ÚNICA linha de regra que sobrou, igual pros três: o que o jogador tem que FAZER.
## Sem VOGAL ACENTUADA MAIÚSCULA: a Press Start 2P não tem esses glifos e "HERÓI"
## sai "HERóI" (2026-09-09, ver [[feedback_no_unicode_symbols_in_pixel_font]]).
## ver docs/notas/events__event_stage.md#call-to-action
const CALL_TO_ACTION := "CORRA PRO BRILHO!"

var game: Node2D

## Id do prêmio deste evento (chave de TEXTS). "" = nenhum evento chegando.
var kind := ""
## Célula do evento — o alvo do holofote.
var cell := Vector2i(-1, -1)
## "" | "number" | "fly" | "word" | "modal" | "out"
var phase := ""
## Relógio de PAREDE (Time.get_ticks_msec) do começo da fase atual: durante
## tudo isto o mundo está parado, então delta chega zero (mesma armadilha
## descrita em match_beat_flight.gd).
var _phase_ms := 0


func _init(match_node: Node2D) -> void:
	game = match_node


## HOST: começa a chegada.
## ver docs/notas/events__event_stage.md#begin
func begin(prize: Dictionary, at_cell: Vector2i) -> bool:
	var prize_id := str(prize.get("id", ""))
	if not TEXTS.has(prize_id):
		return false
	kind = prize_id
	cell = at_cell
	_set_phase("number")
	# COMO O MUNDO PARA DURANTE O CARTAZ.
	# ver docs/notas/events__event_stage.md#bloco-5
	if game.net_match == null or not game.net_match.active():
		Engine.time_scale = 0.0
	# FECHA TODO MENU/MIRA ABERTO (2026-09-08, pedido do usuário: "feche todos os menus…
	# ver docs/notas/events__event_stage.md#bloco-6
	if game.order_planning != null:
		game.order_planning.abort_planning_ui_for_event()
	return true


func active() -> bool:
	return not phase.is_empty()


## O cartaz da virada está segurando o número no meio da tela? (ver
## match_beat_flight.gd — enquanto for verdade, ele não voa pro dock).
func banner_active() -> bool:
	return phase == "number"


## É a hora da palavra EVENTO sozinha na faixa (ver
## MatchBeatFlight._draw_word_poster). O número já foi embora.
func word_active() -> bool:
	return phase == "word"


## O mundo está parado por causa da chegada de evento? (cartaz e janela; a
## dissolvida do holofote já roda com o jogo andando). Ver MatchLoop.
func holding_time() -> bool:
	return phase == "number" or phase == "fly" or phase == "word" or phase == "modal"


## Alfa da palavra EVENTO: entra num fade curto no começo da fase dela e sai no
## mesmo fade no fim — a faixa ABRE e FECHA com ela, sem número nenhum junto.
func word_alpha() -> float:
	if phase != "word":
		return 0.0
	var fade: float = maxf(TUNING.word_fade_seconds, 0.001)
	var t: float = _elapsed()
	var out: float = TUNING.word_seconds - t
	return clampf(minf(t / fade, out / fade), 0.0, 1.0)


## Quanto do efeito P&B está no ar (0 = tela normal, 1 = tudo cinza menos a
## célula). Ver MatchUI._update_event_dim_and_zoom.
func veil_mix() -> float:
	match phase:
		"number":
			var ramp: float = clampf(_elapsed() / maxf(TUNING.ramp_seconds, 0.001), 0.0, 1.0)
			return ramp
		"fly", "word":
			return 1.0
		"modal":
			# A PULSAÇÃO: o véu respira em cima da célula em vez de ficar chapado.
			# É o que faz o olho voltar pra lá enquanto o jogador lê a janela.
			var wave: float = 0.5 + 0.5 * sin(_elapsed() * TAU * TUNING.pulse_hz)
			return lerpf(TUNING.pulse_min, 1.0, wave)
		"out":
			return 1.0 - clampf(_elapsed() / maxf(TUNING.out_seconds, 0.001), 0.0, 1.0)
	return 0.0


func title() -> String:
	return str(TEXTS.get(kind, {}).get("title", "EVENTO"))


func line() -> String:
	return str(TEXTS.get(kind, {}).get("line", ""))


## HOST: chamado todo quadro por MatchUI._update_ui (o único ponto por onde
## host e cliente passam mesmo com o jogo parado). O cliente NÃO avança fase
## por aqui — ver apply_net.
func tick() -> void:
	if phase.is_empty():
		return
	if game.net_match != null and game.net_match.is_client():
		return
	match phase:
		"number":
			if _elapsed() >= TUNING.number_seconds:
				_set_phase("fly")
		"fly":
			if _elapsed() >= TUNING.fly_seconds:
				_set_phase("word")
		"word":
			if _elapsed() >= TUNING.word_seconds:
				_set_phase("modal")
				game.match_ui._show_event_intro()
		"out":
			if _elapsed() >= TUNING.out_seconds:
				_clear()


## HOST: a janela fechou (os dois deram OK, ou o prazo venceu) — ver
## MatchUI._finish_dual_confirm_if_ready.
func on_modal_closed() -> void:
	if phase != "modal":
		return
	_set_phase("out")


func modal_seconds() -> float:
	return TUNING.modal_seconds


## CLIENTE: espelha o que veio no retrato.
## ver docs/notas/events__event_stage.md#apply-net
func apply_net(net_kind: String, net_phase: String, net_cell: Vector2i) -> void:
	kind = net_kind
	cell = net_cell
	if net_phase != phase:
		var was_idle: bool = phase.is_empty()
		phase = net_phase
		_phase_ms = Time.get_ticks_msec()
		if phase.is_empty():
			_clear()
		elif was_idle and game.order_planning != null:
			# CLIENTE: mesma faxina de menu/mira que o host faz em begin().
			game.order_planning.abort_planning_ui_for_event()


func _set_phase(next: String) -> void:
	phase = next
	_phase_ms = Time.get_ticks_msec()


func _clear() -> void:
	kind = ""
	cell = Vector2i(-1, -1)
	phase = ""
	_phase_ms = 0


func _elapsed() -> float:
	if _phase_ms == 0:
		return 0.0
	return float(Time.get_ticks_msec() - _phase_ms) / 1000.0

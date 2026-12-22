extends Control
class_name MatchBeatFlight
## match_beat_flight.gd — o ANÚNCIO DA VIRADA: um cartaz "TURNO 03" no meio da
## tela, que depois solta o número pra voar até o compartimento dele no dock
## direito (ver match_clock_dock.gd).
## ver docs/notas/ui__match_beat_flight.md#cabecalho

const TUNING: BeatAnnounceTuning = preload("res://tuning/beat_announce_tuning.tres")
const LevelUpStage = preload("res://scripts/towers/tower_level_up_stage.gd")

var game: Node2D
var clock_dock: MatchClockDock

## Virada que o cartaz atual está anunciando. Comparar com game.beat é o que
## dispara um anúncio novo — ver _process.
var _shown_beat := -1
## Instante em que o cartaz atual começou, em relógio de PAREDE. -1 = não há
## anúncio na tela.
var _start_ms := -1
## O último _draw pintou a palavra EVENTO?
## ver docs/notas/ui__match_beat_flight.md#word-poster-shown
var _word_poster_shown := false


static func build(match_node: Node2D, hud: CanvasLayer, dock: MatchClockDock) -> MatchBeatFlight:
	var node := MatchBeatFlight.new()
	node.name = "BeatFlight"
	node.game = match_node
	node.clock_dock = dock
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(node)
	# set_anchors_AND_OFFSETS_preset, nunca só o de âncoras: o preset de âncoras sozinho…
	# ver docs/notas/ui__match_beat_flight.md#bloco-3
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return node


func _process(_delta: float) -> void:
	if game == null:
		return
	var beat := int(game.beat)
	if beat != _shown_beat:
		_shown_beat = beat
		# Virada 0 é o estado inicial da partida, antes de qualquer batida:
		# anunciar "TURNO 00" na abertura seria mentira.
		_start_ms = Time.get_ticks_msec() if beat > 0 else -1
	# Redesenhar só enquanto há cartaz.
	# ver docs/notas/ui__match_beat_flight.md#word-now
	var word_now: bool = game.event_stage != null and game.event_stage.word_active()
	if word_now or _word_poster_shown:
		# `_word_poster_shown` garante o frame de limpeza: quando word_active()
		# cai pra false, ainda entramos aqui uma vez, o _draw roda com a palavra
		# já desligada e apaga o cartaz.
		_word_poster_shown = word_now
		queue_redraw()
	# LEVEL UP DA FORJA tem o palco sozinho: o cartaz do turno entra depois.
	if _start_ms >= 0 and LevelUpStage.active(game):
		_start_ms = Time.get_ticks_msec()
		queue_redraw()
		return
	if _start_ms >= 0:
		# CHEGADA DE EVENTO (ver scripts/events/event_stage.gd): enquanto o cartaz estiver…
		# ver docs/notas/ui__match_beat_flight.md#bloco-5
		if game.event_stage != null and game.event_stage.banner_active():
			_start_ms = maxi(_start_ms, Time.get_ticks_msec() - int(TUNING.hold_seconds * 1000.0))
		queue_redraw()
		if _elapsed() > _total_seconds():
			_start_ms = -1
			queue_redraw()


func _elapsed() -> float:
	if _start_ms < 0:
		return -1.0
	return float(Time.get_ticks_msec() - _start_ms) / 1000.0


func _total_seconds() -> float:
	return TUNING.hold_seconds + TUNING.flight_seconds


## O compartimento do turno no dock fica VAZIO enquanto o número está a
## caminho — senão o jogador vê o mesmo número duas vezes, parado no destino e
## chegando. Quem pergunta é o MatchClockDock, todo quadro.
func has_announcement() -> bool:
	return _elapsed() >= 0.0


func _draw() -> void:
	if game == null or clock_dock == null or game.game_over:
		return
	if game.event_stage != null and game.event_stage.word_active():
		_draw_word_poster(game.event_stage.word_alpha())
		return
	var t := _elapsed()
	if t < 0.0 or t > _total_seconds() or LevelUpStage.active(game):
		return
	var text := "%02d" % _shown_beat
	# `travel` 0 durante o cartaz parado, 0→1 no voo. Ease-in-out: sai devagar
	# do meio e desacelera encostando no dock.
	var travel: float = clampf((t - TUNING.hold_seconds) / maxf(TUNING.flight_seconds, 0.001), 0.0, 1.0)
	var eased: float = travel * travel * (3.0 - 2.0 * travel)
	# `open` 0→1 na entrada. É ele que abre a faixa e dá o estouro de tamanho.
	var open: float = clampf(t / maxf(TUNING.open_seconds, 0.001), 0.0, 1.0)

	# UM corpo de fonte só, e o tamanho vira ZOOM (ver ScaledText). O número
	# encolhendo de 59 até 17 durante o voo pedia um corpo NOVO por quadro, e
	# cada corpo abre um atlas de glifos próprio que nunca mais é devolvido.
	# ver docs/notas/ui__match_beat_flight.md#poster-px
	var base_px: int = TUNING.number_font_size
	var poster_zoom: float = 1.0 + TUNING.pop * _bump(open)
	var landing_zoom: float = float(clock_dock.beat_font_size()) / float(maxi(base_px, 1))
	var number_zoom: float = lerpf(poster_zoom, landing_zoom, eased)
	var poster_w: float = ScaledText.width(text, base_px, poster_zoom)
	var poster_h: float = ScaledText.height(base_px, poster_zoom)
	var number_w: float = ScaledText.width(text, base_px, number_zoom)

	# ONDE O NÚMERO ESTÁ AGORA.
	# ver docs/notas/ui__match_beat_flight.md#canvas
	var canvas: Vector2 = size if size.x > 1.0 and size.y > 1.0 else get_viewport_rect().size
	var center: Vector2 = canvas * 0.5
	var landed: Vector2 = clock_dock.beat_slot_global()
	var landed_w: float = ScaledText.width(text, base_px, landing_zoom)
	# O cartaz nasce um tico mais BAIXO e sobe enquanto assenta — o número não
	# aparece do nada no lugar final, ele chega nele.
	var parked := Vector2(center.x - poster_w * 0.5, center.y - poster_h * 0.35)
	parked.y += TUNING.rise * (1.0 - _settle(open))
	var mid_x: float = lerpf(parked.x + poster_w * 0.5, landed.x + landed_w * 0.5, eased)
	var at := Vector2(mid_x - number_w * 0.5, lerpf(parked.y, landed.y, eased))
	at.y -= sin(eased * PI) * TUNING.arc

	# O CARTAZ (faixa + legenda) só existe enquanto o número está parado no
	# meio: assim que ele parte, o que viaja é o número sozinho.
	var poster: float = (1.0 - travel) * open
	if poster > 0.01:
		_draw_poster(parked, poster_w, poster_h, poster, open)
	_draw_number(text, base_px, number_zoom, at, 1.0)


## Curva de assentamento da entrada: chega rápido e desacelera (ease-out
## cúbico). É ela que faz o cartaz BATER no lugar em vez de deslizar até ele.
func _settle(open: float) -> float:
	return 1.0 - pow(1.0 - open, 3.0)


## O ESTOURO de tamanho: 0 → 1 → 0 ao longo da entrada. O número passa do
## tamanho final e volta pra ele — o soquinho que faz o olho ir até lá.
func _bump(open: float) -> float:
	if open >= 1.0:
		return 0.0
	return sin(PI * open)


## A FAIXA e a palavra TURNO. `amount` some junto quando o número parte.
func _draw_poster(at: Vector2, number_w: float, number_h: float, amount: float, open: float) -> void:
	var font := NameplateText.font()
	var label := "TURNO"
	var label_w: float = NameplateText.measure(label, TUNING.label_font_size)
	var label_h: float = font.get_height(TUNING.label_font_size)

	# A caixa abraça as DUAS linhas (legenda em cima, número embaixo), medidas pela mais…
	# ver docs/notas/ui__match_beat_flight.md#inner-w
	var inner_w: float = maxf(label_w, number_w)
	var box := Rect2(
		Vector2(at.x + number_w * 0.5 - inner_w * 0.5, at.y - label_h - TUNING.line_gap),
		Vector2(inner_w, label_h + TUNING.line_gap + number_h)
	).grow_individual(TUNING.pad.x, TUNING.pad.y, TUNING.pad.x, TUNING.pad.y)

	# O WIPE: a faixa abre do centro pros lados. Multiplica só a LARGURA — uma
	# caixa crescendo nos dois eixos leria como "algo chegando de longe", e
	# isto é uma placa se abrindo na cara do jogador.
	var wipe: float = _settle(open) * (0.35 + 0.65 * amount)
	var plate := box
	plate.position.x = box.get_center().x - box.size.x * 0.5 * wipe
	plate.size.x = box.size.x * wipe

	var back: Color = TUNING.plate_color
	back.a *= amount
	draw_rect(plate, back, true)

	# As duas réguas de ouro passam da faixa pros lados: é o rabicho que dá
	# largura ao anúncio sem precisar engordar a caixa escura.
	var rule: Color = TUNING.rule_color
	rule.a *= amount
	var over: float = TUNING.rule_overhang * wipe
	for y in [plate.position.y, plate.end.y]:
		draw_line(Vector2(plate.position.x - over, y), Vector2(plate.end.x + over, y), rule, TUNING.rule_width)

	# A legenda só entra quando a faixa já abriu o bastante pra caber nela —
	# texto vazando pela borda de uma caixa que ainda está abrindo é o tipo de
	# coisa que se lê como bug, não como animação.
	if plate.size.x < label_w:
		return
	var label_color: Color = TUNING.label_color
	label_color.a *= amount
	var label_at := Vector2(box.get_center().x - label_w * 0.5, at.y - label_h - TUNING.line_gap)
	if TUNING.outline > 0.0:
		NameplateText.draw(self, label, TUNING.label_font_size, label_at, Color(0.0, 0.0, 0.0, amount * 0.9), 0.0, 0.0, 0.0, 0.0, TUNING.outline)
	NameplateText.draw(self, label, TUNING.label_font_size, label_at, label_color)
	# Só faltava o número — que é desenhado FORA daqui, porque ele sobrevive ao
	# cartaz e segue viagem (ver _draw).


## O número, nas três passadas de sempre: contorno preto, halo colorido, texto.
## Mesma receita da placa de nome do herói (ver hero_nameplate_layer._draw) —
## é o que faz pixel art fina sobreviver a qualquer fundo.
## `zoom` multiplica o corpo `px` na hora de desenhar. O contorno e o halo vão
## em pixel de TELA (ScaledText desconta o zoom): eles são legibilidade, não
## desenho — engordar junto com o número borraria o cartaz no auge.
func _draw_number(text: String, px: int, zoom: float, at: Vector2, amount: float) -> void:
	if TUNING.outline > 0.0:
		ScaledText.draw(self, text, px, at, zoom, Color(0.0, 0.0, 0.0, amount * 0.9), TUNING.outline)
	if TUNING.glow > 0.0 and TUNING.glow_alpha > 0.0:
		var halo: Color = TUNING.number_color
		halo.a = TUNING.glow_alpha * amount
		ScaledText.draw(self, text, px, at, zoom, halo, TUNING.outline + TUNING.glow)
	var ink: Color = TUNING.number_color
	ink.a = amount
	ScaledText.draw(self, text, px, at, zoom, ink)


## O CARTAZ DA PALAVRA: a faixa reabre no mesmo lugar do número — que já voou pro dock…
## ver docs/notas/ui__match_beat_flight.md#draw-word-poster
func _draw_word_poster(amount: float) -> void:
	if amount <= 0.01:
		return
	var text := "EVENTO"
	var font := NameplateText.font()
	var px: int = TUNING.word_font_size
	var w: float = NameplateText.measure(text, px)
	var h: float = font.get_height(px)
	var canvas: Vector2 = size if size.x > 1.0 and size.y > 1.0 else get_viewport_rect().size
	var center: Vector2 = canvas * 0.5
	# MESMA linha de base do número (ver _draw): o cartaz não pula de lugar
	# entre uma fase e outra.
	var at := Vector2(center.x - w * 0.5, center.y - h * 0.35)

	var box := Rect2(at, Vector2(w, h)).grow_individual(TUNING.pad.x, TUNING.pad.y, TUNING.pad.x, TUNING.pad.y)
	var back: Color = TUNING.plate_color
	back.a *= amount
	draw_rect(box, back, true)
	var rule: Color = TUNING.rule_color
	rule.a *= amount
	for y in [box.position.y, box.end.y]:
		draw_line(Vector2(box.position.x - TUNING.rule_overhang, y), Vector2(box.end.x + TUNING.rule_overhang, y), rule, TUNING.rule_width)
	_draw_number(text, px, 1.0, at, amount)

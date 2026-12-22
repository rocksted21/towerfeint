extends Control
class_name MatchClockDock
## match_clock_dock.gd — o cronômetro e o contador de virada, agora DENTRO do
## dock direito (2026-09-05, pedido do usuário: "essa caixa de contador de
## tempo e turno dá pra gente pôr em alguma das docks né, tirando poluição
## visual do jogo").
## ver docs/notas/ui__match_clock_dock.md#cabecalho

## Mesma Resource que o match_time_limit.gd usa pra decidir QUANDO a partida
## acaba; aqui só serve pra saber QUANTO FALTA.
const TUNING: ComebackLaneTuning = preload("res://tuning/comeback_lane_tuning.tres")

## Cores e regras herdadas inteiras da placa antiga — o visual não estava em
## discussão, só o lugar.
const PLATE_BG := Color(0.025, 0.015, 0.06, 0.88)
const PLATE_BORDER_ALPHA := 0.45
const CLOCK_COLOR := Color(0.82, 0.86, 0.92, 0.92)
const CLOCK_COLOR_ENDED := Color(1.0, 0.83, 0.42, 1.0)
const CLOCK_COLOR_URGENT := Color(1.0, 0.24, 0.2, 1.0)
const CLOCK_URGENT_SECONDS := 59
const CLOCK_URGENT_PULSE_SPEED := 9.0

## Fonte MAIOR do que a da placa antiga (era 9/11). Lá ela vivia em unidades de
## mundo e a câmera a ampliava; aqui é pixel de tela direto, e o jogo é pra
## celular — ver [[project_padrao_layout_telas]], nada de letra pequena.
const CLOCK_FONT_SIZE := 14
const BEAT_FONT_SIZE := 17
## Piso do encolhimento automático (ver o laço no _draw). Abaixo disto não vale
## a pena mostrar num celular — melhor deixar estourar e ficar óbvio.
const FONT_SIZE_MIN := 10

const PAD_X := 5.0
const GAP := 5.0
## Quanto a cápsula do número da virada cresce além do texto.
const BEAT_CAPSULE_PAD := Vector2(4.0, 2.0)

## Onde a caixa mora dentro do RightDock: 6..52, com a mesma margem lateral (6)
## dos botões. O Slot_Emote (MatchHUD.tscn) começa em 58 pra caber a 2ª linha.
## ver docs/notas/ui__match_clock_dock.md#ficha-do-rival
const DOCK_RECT := Rect2(Vector2(6.0, 6.0), Vector2(100.0, 46.0))
## A 2ª linha: MENTIRAS resolvidas de cada time (ver feint_tally_row.gd).
const FEINT_ROW_H := 20.0
const FeintTallyRow = preload("res://scripts/ui/feint_tally_row.gd")
## O EFEITO: máscara voando do blefe até esta linha (ver feint_tally_fx.gd).
const FeintTallyFx = preload("res://scripts/ui/feint_tally_fx.gd")

var game: Node2D
## Canto SUPERIOR esquerdo do número da virada, em coordenada LOCAL. Guardado
## no _draw pro voo saber onde pousar (ver beat_slot_global). Topo, e não linha
## de base: NameplateText ancora pela caixa, e o voo interpola caixa com caixa.
var _beat_slot := Vector2.ZERO
## Corpo REAL da fonte do número depois do encolhimento — o voo tem que pousar
## neste tamanho, não no teto.
var _beat_px := BEAT_FONT_SIZE
## O efeito da FICHA DO RIVAL, pendurado na HUD (desenha por cima de tudo).
var _fx: Control = null
## A VIRADA mora na placa da engrenagem (09-29, gear_turn_plate.gd): aqui fica só o
## relógio, e o voo do número pousa lá. null = a virada segue nesta caixa.
var turn_badge: Control = null


## Cria a caixa dentro do RightDock. Chamada 1x, no _make_ui.
static func build(match_node: Node2D, hud: CanvasLayer) -> MatchClockDock:
	var dock := hud.get_node_or_null("RightDock") as Control
	if dock == null:
		return null
	var node := MatchClockDock.new()
	node.name = "ClockStrip"
	node.game = match_node
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock.add_child(node)
	node.position = DOCK_RECT.position
	# HERÓI EM CAMPO: sem MENTIR não há FICHA DO RIVAL — a caixa perde a 2ª linha.
	node.size = DOCK_RECT.size - (Vector2(0.0, FEINT_ROW_H) if match_node.feint_off() else Vector2.ZERO)
	# Na raiz da HUD, tela inteira: a máscara nasce no tabuleiro e voa até aqui.
	var fx = FeintTallyFx.new()
	fx.name = "FeintTallyFx"
	fx.game = match_node
	fx.dock = node
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(fx)
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx.setup()
	node._fx = fx
	return node


func _process(_delta: float) -> void:
	# Com a virada na placa da engrenagem, o relógio sozinho só aparece em DEBUG (09-29).
	if turn_badge != null:
		visible = MatchDebug.show_clock
		if not visible:
			return
	# O relógio anda todo frame e o número da virada some enquanto voa — não há
	# estado a comparar que saia mais barato do que só redesenhar.
	if _fx != null:
		_fx.tick()
	queue_redraw()


func _draw() -> void:
	if game == null:
		return
	var font := NameplateText.font()
	var clock_text := _clock_text()
	# A cápsula é só o número da virada. Chegou a dizer "02/20" (fim por
	# virada, 2026-09-16), mas junto com o cronômetro não cabe nos 100px —
	# ver docs/notas/ui__match_clock_dock.md#fim-por-virada.
	var beat_text := "%02d" % int(game.beat)
	var rect := Rect2(Vector2.ZERO, size)
	# Relógio e virada ficam na faixa de cima; a de baixo é da FICHA DO RIVAL.
	var tally: bool = not game.feint_off()
	var top_h: float = size.y - (FEINT_ROW_H if tally else 0.0)

	draw_rect(rect, PLATE_BG, true)
	draw_rect(rect, Color(game.GOLD.r, game.GOLD.g, game.GOLD.b, PLATE_BORDER_ALPHA), false, 1.2)
	# VIRADA NA ENGRENAGEM (09-29): a caixa vira só o relógio, centrado.
	if turn_badge != null:
		var clock_w_only: float = NameplateText.measure(clock_text, CLOCK_FONT_SIZE)
		NameplateText.draw(self, clock_text, CLOCK_FONT_SIZE,
			Vector2(roundf((size.x - clock_w_only) * 0.5), (top_h - font.get_height(CLOCK_FONT_SIZE)) * 0.5), _clock_color())
		return

	# ENCOLHER ATÉ CABER (2026-09-05).
	# ver docs/notas/ui__match_clock_dock.md#clock-px
	var clock_px := CLOCK_FONT_SIZE
	var beat_px := BEAT_FONT_SIZE
	var clock_w: float = 0.0
	var beat_w: float = 0.0
	var inner_w: float = 0.0
	while true:
		clock_w = NameplateText.measure(clock_text, clock_px)
		beat_w = NameplateText.measure(beat_text, beat_px)
		inner_w = clock_w + GAP * 2.0 + beat_w + BEAT_CAPSULE_PAD.x * 2.0
		if clock_text.is_empty():
			inner_w = beat_w + BEAT_CAPSULE_PAD.x * 2.0
		if inner_w <= size.x - PAD_X * 2.0 or clock_px <= FONT_SIZE_MIN:
			break
		clock_px -= 1
		beat_px -= 1

	# Os dois compartimentos são centralizados JUNTOS na caixa: o relógio muda
	# de largura ("6:54" -> "0:59") e ancorar cada um na sua borda faria o
	# conteúdo inteiro dançar toda vez que o minuto vira.
	var cursor: float = maxf(PAD_X, (size.x - inner_w) * 0.5)

	# SEM RELÓGIO (fim por virada, 2026-09-16): só a cápsula, centrada sozinha.
	# O banco de tempo NÃO mora aqui — já é o trecho dourado da moldura do dock
	# (TurnPhaseDock); um "+10s" ao lado tirava a cápsula do esquadro.
	if clock_text.is_empty():
		inner_w = beat_w + BEAT_CAPSULE_PAD.x * 2.0
		cursor = maxf(PAD_X, (size.x - inner_w) * 0.5) + BEAT_CAPSULE_PAD.x
	else:
		NameplateText.draw(self, clock_text, clock_px,
			Vector2(cursor, (top_h - font.get_height(clock_px)) * 0.5), _clock_color())
		cursor += clock_w + GAP

		# Divisória: é ela que faz a caixa ler como "duas informações juntas" em vez
		# de uma frase só.
		draw_line(
			Vector2(cursor, 4.0), Vector2(cursor, top_h - 2.0),
			Color(game.GOLD.r, game.GOLD.g, game.GOLD.b, 0.28), 1.0
		)
		cursor += GAP + BEAT_CAPSULE_PAD.x

	_beat_slot = Vector2(cursor, (top_h - font.get_height(beat_px)) * 0.5)
	_beat_px = beat_px
	# A CÁPSULA fica SEMPRE, com ou sem número dentro: ela é o compartimento, e
	# um compartimento que some junto com o conteúdo lê como buraco na caixa.
	var capsule := Rect2(_beat_slot - BEAT_CAPSULE_PAD,
		Vector2(beat_w, font.get_height(beat_px)) + BEAT_CAPSULE_PAD * 2.0)
	draw_rect(capsule, Color(game.GOLD.r, game.GOLD.g, game.GOLD.b, 0.14), true)
	draw_rect(capsule, Color(game.GOLD.r, game.GOLD.g, game.GOLD.b, 0.34), false, 1.0)
	# Enquanto o número está voando, o compartimento fica VAZIO — senão o
	# jogador vê o mesmo número duas vezes (parado no destino e chegando).
	if game.beat_flight == null or not game.beat_flight.has_announcement():
		NameplateText.draw(self, beat_text, beat_px, _beat_slot, game.GOLD)

	# FICHA DO RIVAL: fio separando as duas faixas, e as máscaras embaixo.
	if not tally:
		return
	draw_line(Vector2(4.0, top_h), Vector2(size.x - 4.0, top_h),
		Color(game.GOLD.r, game.GOLD.g, game.GOLD.b, 0.28), 1.0)
	FeintTallyRow.draw(self, game, _feint_row(), _fx)


## A faixa de baixo da caixa (coordenada local), onde mora a FICHA DO RIVAL.
func _feint_row() -> Rect2:
	return Rect2(Vector2(0.0, size.y - FEINT_ROW_H), Vector2(size.x, FEINT_ROW_H))


## Onde a máscara deste time mora, em pixel de TELA — é onde o voo pousa.
func feint_icon_global(team: String) -> Vector2:
	var count: int = _fx.shown(team) if _fx != null else 0
	var cell: Rect2 = FeintTallyRow.cell_rect(game, _feint_row(), team)
	return global_position + FeintTallyRow.icon_center(cell, count)


## Onde o número da virada pousa, em pixel de TELA (ver match_beat_flight.gd).
## É o canto SUPERIOR ESQUERDO do número, não o centro dele.
func beat_slot_global() -> Vector2:
	if turn_badge != null:
		return turn_badge.beat_slot_global()
	return global_position + _beat_slot


## Tamanho da fonte do número parado — o voo termina exatamente neste tamanho.
## ver docs/notas/ui__match_clock_dock.md#beat-font-size
func beat_font_size() -> int:
	if turn_badge != null:
		return turn_badge.beat_font_size()
	return _beat_px


func _remaining_seconds() -> float:
	return maxf(TUNING.match_time_limit_seconds - game._match_elapsed_seconds(), 0.0)


## Fim por VIRADA ligado (2026-09-16): o cronômetro CRESCE a partir do zero e
## não para em fase nenhuma (janela, aproximação, combate) — só no menu, como
## sempre. Pedido do usuário: "quero medir quanto tempo vai levar uma partida
## inteira agora". Sem o fim por virada, é a contagem regressiva de antes.
func _counting_up() -> bool:
	return game.match_time_limit != null and game.match_time_limit.turn_limit_active()


func _clock_text() -> String:
	var total: int = int(game._match_elapsed_seconds()) if _counting_up() else int(_remaining_seconds())
	return "%d:%02d" % [total / 60, total % 60]


## Branco de sempre; âmbar quando a partida acabou; vermelho PULSANTE no minuto final.
## ver docs/notas/ui__match_clock_dock.md#clock-color
func _clock_color() -> Color:
	if game.game_over:
		return CLOCK_COLOR_ENDED
	# Crescendo não tem "minuto final" — o fim é a virada 20, não o relógio.
	if _counting_up():
		return CLOCK_COLOR
	if _remaining_seconds() > float(CLOCK_URGENT_SECONDS):
		return CLOCK_COLOR
	var wave: float = 0.5 + 0.5 * sin(float(game.animation_clock) * CLOCK_URGENT_PULSE_SPEED)
	return CLOCK_COLOR.lerp(CLOCK_COLOR_URGENT, 0.55 + 0.45 * wave)

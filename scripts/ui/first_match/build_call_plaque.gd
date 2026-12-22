extends Control
class_name BuildCallPlaque
## build_call_plaque.gd — a PLACA "ERGA SUA TORRE" do beat 2 da guia da primeira
## partida (ver scripts/ui/first_match/first_match_coach.gd). Fala a mesma
## língua visual do grid azul (build_zone_relight_layer): halo concêntrico +
## Ls de canto em ciano, com o título na fonte do jogo.
## ver docs/notas/ui__first_match__build_call_plaque.md#cabecalho

const TUNING: FirstMatchCoachTuning = preload("res://tuning/first_match_coach_tuning.tres")
const VisualTheme = preload("res://scripts/data/visual_theme.gd")
const COIN := preload("res://ui/icones/moeda.png")
const CoachChrome = preload("res://scripts/ui/first_match/coach_chrome.gd")

## O dono. Precisa de `.game` (o Node2D da partida) e de `build_call_active()`.
var coach = null

## 0 = escondida, 1 = cheia. Perseguido no _process com RELÓGIO DE PAREDE — a
## fase de decisão congela Engine.time_scale e o delta chega zerado.
var _amount := 0.0
var _last_ms := 0
## Desvio vertical suavizado (px): quando o menu de torre abre, a placa desliza
## pro lado OPOSTO da zona clicada pra não ficar embaixo do menu.
var _dodge := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A placa é leitura, não cenário: fonte pixel sem borrar no scale.
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(_delta: float) -> void:
	if coach == null:
		return
	var now := Time.get_ticks_msec()
	var step := clampf(float(now - _last_ms) / 1000.0, 0.0, 0.1)
	_last_ms = now
	var target := 1.0 if coach.build_call_active() else 0.0
	var seconds: float = TUNING.call_fade_in if target > _amount else TUNING.call_fade_out
	if seconds <= 0.0:
		_amount = target
	else:
		_amount = move_toward(_amount, target, step / seconds)
	# Desvio do menu de torre — desliza até o alvo em ~call_fade_in segundos.
	var dodge_to: float = _menu_dodge_target(coach.game)
	var dodge_d: float = absf(dodge_to - _dodge)
	if dodge_d <= 0.5:
		_dodge = dodge_to
	else:
		_dodge = move_toward(_dodge, dodge_to, dodge_d * step / maxf(TUNING.call_fade_in, 0.01))
	visible = _amount > 0.001
	if visible:
		queue_redraw()


## Pra onde a placa desvia com o menu de torre aberto: pro lado OPOSTO da zona
## clicada (sul -> sobe, norte -> desce), 0 com o menu fechado.
func _menu_dodge_target(game) -> float:
	if game == null or game.tower_menu == null or not game.tower_menu.visible:
		return 0.0
	var tgt: Vector2i = game.tower_menu_target
	var rows: Array = game.tower_rows
	if rows.size() < 4 or tgt.y < 0:
		return 0.0
	var sorted := rows.duplicate()
	sorted.sort()
	if tgt.y >= int(sorted[2]):        # zona SUL -> placa pra CIMA
		return -TUNING.call_menu_dodge
	if tgt.y <= int(sorted[1]):        # zona NORTE -> placa pra BAIXO
		return TUNING.call_menu_dodge
	return 0.0


func _draw() -> void:
	if _amount <= 0.001 or coach == null:
		return
	var game = coach.game
	if game == null or not game.is_inside_tree():
		return

	# MEIO DA TELA (09-29; call_screen_center). false = acima da cabeça do herói,
	# como era desde 09-09. ver docs/notas/ui__first_match__build_call_plaque.md#meio-da-tela
	var team: String = game._local_build_team()
	var anchor: Vector2 = get_viewport_rect().size * 0.5
	if not TUNING.call_screen_center:
		anchor = game.get_global_transform_with_canvas() * HeroMotion.draw_pos(game, team)
		anchor.y += TUNING.call_screen_nudge_y
	anchor.y += _dodge

	# respiração — relógio de parede
	var clock := float(Time.get_ticks_msec()) / 1000.0
	var breath := 0.5 + 0.5 * sin(clock * TAU * TUNING.call_pulse_hz)
	var a: float = _amount * lerpf(1.0 - TUNING.call_pulse_depth, 1.0, breath)
	# Cada janela mostra o lado LOCAL: P1 azul e P2 vermelho. O mesmo cartão
	# reaparece na partida normal, então não pode ficar azul hard-coded.
	var color: Color = VisualTheme.RED if team == "red" else VisualTheme.BLUE

	var font := GameLogo.pixel_font()
	var head: String = TUNING.call_headline
	var body: String = TUNING.call_body
	var hint: String = TUNING.call_hint
	# Sem dock (anel no tabuleiro): a torre sai do chão, não da dock.
	if game.board_ring != null and game.board_ring.active():
		body = game.board_ring.tuning().call_body
		hint = game.board_ring.tuning().call_hint
	var lane_rule: String = TUNING.call_lane_rule
	var note: String = TUNING.call_note
	var head_px: int = TUNING.call_headline_size
	var body_px: int = TUNING.call_body_size
	var gap: float = TUNING.call_line_gap
	var pad: float = TUNING.call_padding

	# Larguras medidas na própria fonte do jogo — a Press Start 2P avança
	# caractere a caractere (ver NameplateText.measure), então a placa nasce do
	# tamanho exato do texto e nunca corta.
	# Sem título (09-29: "remova esse NOITE"): a placa começa direto no texto.
	var head_w: float = NameplateText.measure(head, head_px) if head != "" else 0.0
	var head_h: float = font.get_height(head_px) if head != "" else 0.0
	var body_w: float = NameplateText.measure(body, body_px) if body != "" else 0.0
	var body_h: float = font.get_height(body_px) if body != "" else 0.0
	var hint_w: float = NameplateText.measure(hint, body_px) if hint != "" else 0.0
	var hint_h: float = font.get_height(body_px) if hint != "" else 0.0
	var lane_rule_w: float = NameplateText.measure(lane_rule, body_px) if lane_rule != "" else 0.0
	var lane_rule_h: float = font.get_height(body_px) if lane_rule != "" else 0.0
	# LINHA DE PAGAMENTO: "Pague em" + a moeda de ouro (a MESMA moeda que vai
	# antes do custo das torres, pra a pessoa associar). A moeda entra na
	# largura da linha pra não furar a moldura.
	var note_h: float = font.get_height(body_px) if note != "" else 0.0
	var coin_sz: float = round(body_px * 1.3) if note != "" else 0.0
	var coin_gap: float = 6.0 if note != "" else 0.0
	var note_text_w: float = NameplateText.measure(note, body_px) if note != "" else 0.0
	var note_w: float = note_text_w + coin_gap + coin_sz

	var block_w := maxf(head_w, maxf(body_w, maxf(hint_w, maxf(lane_rule_w, note_w))))
	var block_h := head_h
	if body != "":
		block_h += (gap if head != "" else 0.0) + body_h
	if hint != "":
		block_h += gap + hint_h
	if lane_rule != "":
		block_h += gap + lane_rule_h
	if note != "":
		block_h += gap + note_h
	var box := Rect2(
		anchor - Vector2(block_w, block_h) * 0.5 - Vector2(pad, pad),
		Vector2(block_w, block_h) + Vector2(pad, pad) * 2.0)

	# NÃO CORTAR NA BORDA: o herói fica no canto, então a placa centrada nele
	# vazava a tela (relato do usuário). Cada jogador vê a PRÓPRIA tela — pode
	# cruzar o meio à vontade —, só não pode sair da tela nem subir em cima do
	# dock lateral. O conjunto = placa + caixinha do contador; o texto
	# acompanha o deslize (anchor += shift).
	var vp: Vector2 = get_viewport_rect().size
	var timer_w: float = _prep_timer_width(game, box, pad)
	var group_w: float = box.size.x + (TUNING.call_timer_gap + timer_w if timer_w > 0.0 else 0.0)
	# No meio da tela quem centra é o CONJUNTO (placa + contador), não só a placa.
	if TUNING.call_screen_center:
		var center_shift: float = vp.x * 0.5 - group_w * 0.5 - box.position.x
		box.position.x += center_shift
		anchor.x += center_shift
	var left_lim: float = TUNING.call_edge_margin_left
	var right_lim: float = vp.x - TUNING.call_edge_margin_right
	# maxf garante hi >= lo: se o conjunto for mais largo que a tela útil, ele
	# encosta à esquerda em vez de sumir (aí é encurtar o texto — REGRA ZERO).
	var x0: float = clampf(box.position.x, left_lim, maxf(left_lim, right_lim - group_w))
	var y0: float = maxf(box.position.y, TUNING.call_edge_margin_top)
	anchor += Vector2(x0 - box.position.x, y0 - box.position.y)
	box.position = Vector2(x0, y0)

	_draw_plaque(box, color, a)
	_draw_corners(box, color, a, breath)
	_draw_prep_timer(game, box, color, breath)

	# TEXTO: mesma técnica do resto do jogo (NameplateText) — um passe escuro
	# com `ring` faz o contorno, o passe colorido por cima é o corpo. Linhas
	# empilhadas do topo pra baixo, cada uma centrada em anchor.x.
	var outline := Color(0.0, 0.0, 0.0, 0.9 * _amount)
	var ring: float = TUNING.call_text_ring
	var y: float = anchor.y - block_h * 0.5
	if head != "":
		_line(head, head_px, Vector2(anchor.x - head_w * 0.5, y), color.lerp(Color.WHITE, 0.85), a, outline, ring)
		y += head_h + gap
	if body != "":
		_line(body, body_px, Vector2(anchor.x - body_w * 0.5, y), color.lerp(Color.WHITE, 0.5), a, outline, ring)
		y += body_h
	if hint != "":
		y += gap
		_line(hint, body_px, Vector2(anchor.x - hint_w * 0.5, y), color.lerp(Color.WHITE, 0.5), a, outline, ring)
		y += hint_h
	if lane_rule != "":
		y += gap
		_line(lane_rule, body_px, Vector2(anchor.x - lane_rule_w * 0.5, y), color.lerp(Color.WHITE, 0.5), a, outline, ring)
		y += lane_rule_h
	if note != "":
		y += gap
		var note_origin := Vector2(anchor.x - note_w * 0.5, y)
		_line(note, body_px, note_origin, color.lerp(Color.WHITE, 0.5), a, outline, ring)
		# -0.12*note_h: a Press Start 2P desenha os glifos na parte de CIMA da
		# caixa da linha, então centrar a moeda no note_h a deixa baixa demais.
		var coin_rect := Rect2(
			Vector2(note_origin.x + note_text_w + coin_gap, note_origin.y + (note_h - coin_sz) * 0.5 - note_h * 0.12),
			Vector2(coin_sz, coin_sz))
		draw_texture_rect(COIN, coin_rect, false, Color(1.0, 1.0, 1.0, a))


## Uma linha de texto do jogo: contorno escuro + corpo colorido, alinhada pelo
## canto superior-esquerdo em `origin`.
func _line(text: String, px: int, origin: Vector2, tint: Color, alpha: float, outline: Color, ring: float) -> void:
	var ink := tint
	ink.a = alpha
	NameplateText.draw(self, text, px, origin, outline, 0.0, 0.0, 0.0, 0.0, ring)
	NameplateText.draw(self, text, px, origin, ink)


## Largura da caixinha do contador (0 fora da preparação) — o _draw usa isto pra
## incluir a caixinha na conta de "cabe na metade da tela".
func _prep_timer_width(game, box: Rect2, pad: float) -> float:
	if not TUNING.call_timer_enabled:
		return 0.0
	var tz = game.turn_zero_system
	if tz == null or tz.phase != "prep":
		return 0.0
	var text: String = str(maxi(0, int(ceil(tz.prep_seconds_left()))))
	return maxf(NameplateText.measure(text, TUNING.call_timer_size) + pad * 2.0, box.size.y)


## Contador regressivo da preparação, numa caixinha à DIREITA da placa. Só na
## fase "prep" do Turno Zero (ver TurnZeroSystem.prep_seconds_left).
func _draw_prep_timer(game, box: Rect2, color: Color, breath: float) -> void:
	if not TUNING.call_timer_enabled:
		return
	var tz = game.turn_zero_system
	if tz == null or tz.phase != "prep":
		return
	var left: float = tz.prep_seconds_left()
	var text: String = str(maxi(0, int(ceil(left))))
	var px: int = TUNING.call_timer_size
	var font := GameLogo.pixel_font()
	var w: float = NameplateText.measure(text, px)
	var h: float = font.get_height(px)
	var pad: float = TUNING.call_padding
	# SIMÉTRICA com a placa de texto (pedido do usuário): mesma ALTURA, e o
	# número com a mesma folga `pad` em volta que o texto tem. Piso quadrado pra
	# um dígito só não virar uma tira fina.
	var tbox := Rect2(
		Vector2(box.position.x + box.size.x + TUNING.call_timer_gap, box.position.y),
		Vector2(_prep_timer_width(game, box, pad), box.size.y))
	var tint: Color = Color(1.0, 0.72, 0.3) if left <= TUNING.call_timer_warn_at else color
	_draw_plaque(tbox, tint, _amount)
	_draw_corners(tbox, tint, _amount, breath)
	var ink := tint.lerp(Color.WHITE, 0.85)
	ink.a = _amount
	var outline := Color(0.0, 0.0, 0.0, 0.9 * _amount)
	var origin := Vector2(tbox.get_center().x - w * 0.5, tbox.get_center().y - h * 0.5)
	NameplateText.draw(self, text, px, origin, outline, 0.0, 0.0, 0.0, 0.0, TUNING.call_text_ring)
	NameplateText.draw(self, text, px, origin, ink)


## A MOLDURA agora mora em coach_chrome.gd (a aula do combate e a janelinha do
## filminho desenham a mesma casca). Estes dois repasses ficam porque o _draw
## acima e o CombatCallPlaque chamam por aqui.
func _draw_plaque(box: Rect2, color: Color, a: float) -> void:
	CoachChrome.draw_plaque(self, box, color, a)


func _draw_corners(box: Rect2, color: Color, a: float, breath: float) -> void:
	CoachChrome.draw_corners(self, box, color, a, breath)

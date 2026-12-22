extends Node2D
## reveal_skip_button.gd — o botão de PULAR A REVELAÇÃO, morando logo ACIMA da
## placa do herói do jogador.
## ver docs/notas/ui__reveal_skip_button.md#cabecalho

const TUNING = preload("res://tuning/reveal_skip_button_tuning.tres")
const NameplateText = preload("res://scripts/ui/nameplate_text.gd")

var match_node: Node2D = null
## A placa de quem este botão coroa. Preenchida por quem monta (hero_layer).
var plate: Node2D = null

## 0 fora de cena, 1 inteiro. Perseguido por quadro (e não tween) pelo mesmo
## motivo da placa: a revelação pode ser cortada no meio da própria animação de
## entrada, e perseguir um alvo é imune a isso.
var _show := 0.0
## Só pra o toque ter resposta: 1 no frame do clique, decaindo.
var _press := 0.0
## 0..1 de "o ponteiro está em cima". Perseguido igual ao resto — acender e
## apagar seco num botão que também flutua lê como piscada, não como resposta.
var _hover := 0.0
## Estado bruto do quadro anterior, só pra disparar o som UMA vez na ENTRADA.
## Sem isto o "Hover" tocaria a cada quadro com o ponteiro parado em cima.
var _hovering := false
## Retângulo em MUNDO do último desenho — é ele que o clique testa. Guardado em
## vez de recalculado porque o botão flutua com a cabeça: testar contra uma
## conta feita meio quadro depois erraria a borda.
var _rect := Rect2()
## RELÓGIO DE PAREDE (2026-09-07).
## ver docs/notas/ui__reveal_skip_button.md#last-ms
var _last_ms: int = 0
## Relógio do PULSO PARADO, em segundos reais acumulados (ver _draw).
## ver docs/notas/ui__reveal_skip_button.md#pulse-clock
var _pulse_clock := 0.0


func _ready() -> void:
	z_index = 2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	if match_node == null:
		return
	var target: float = 1.0 if _should_show() else 0.0
	var speed: float = TUNING.appear_speed if target > _show else TUNING.vanish_speed
	_show = move_toward(_show, target, maxf(speed, 0.01) * delta)
	var real: float = _wall_delta()
	_press = maxf(_press - real * maxf(TUNING.press_release, 0.01), 0.0)
	_tick_hover(real)
	_pulse_clock += real
	# A PLACA PRECISA SABER: enquanto o botão está no ar, o nome se recolhe pra
	# não dividir a mesma faixa com ele (no canto ele não divide nada).
	if plate != null:
		plate.skip_button_cover = 0.0 if _corner() else _show
	queue_redraw()


## Segundos REAIS desde o quadro anterior — ver _last_ms. Cortado em 0.1s pra
## que voltar de um congelamento longo não teleporte o hover.
func _wall_delta() -> float:
	var now: int = Time.get_ticks_msec()
	if _last_ms == 0:
		_last_ms = now
		return 0.0
	var d: float = float(now - _last_ms) / 1000.0
	_last_ms = now
	return minf(d, 0.1)


## O ponteiro está dentro do retângulo desenhado?
## ver docs/notas/ui__reveal_skip_button.md#tick-hover
func _tick_hover(delta: float) -> void:
	var inside: bool = (
		_show > 0.5
		and _rect.size != Vector2.ZERO
		and _rect.has_point(get_global_mouse_position())
	)
	if inside and not _hovering:
		AudioManager.play_ui("Hover")
	_hovering = inside
	var target: float = 1.0 if inside else 0.0
	var speed: float = TUNING.hover_attack if target > _hover else TUNING.hover_release
	_hover = move_toward(_hover, target, maxf(speed, 0.01) * delta)


## No ar durante a REVELAÇÃO e mais nada. Fim de jogo e disputa de captura
## tomam o input inteiro (mesma guarda de order_planning._unhandled_input), e
## um botão que aparece sem poder ser apertado é pior que botão nenhum.
func _should_show() -> bool:
	if not bool(TUNING.enabled) or match_node == null:
		return false
	if match_node.game_over or not match_node.capture_contest.is_empty():
		return false
	if match_node.tutorial_input_locked():
		return false
	# Anel aberto (o PASSAR acabou de abrir o do caldeirão): o botão sai de cena.
	if match_node.board_ring != null and match_node.board_ring.is_open():
		return false
	# NO CANTO: só com a vaga livre — o ULTIMATE é dono dela no combate.
	if _corner() and match_node.phase_slot_swap != null and not match_node.phase_slot_swap.shows_sell():
		return false
	return match_node.reveal_active()


## Mora no canto do ULTIMATE? (Anel ligado = tela sem dock, ver corner_in_ring.)
func _corner() -> bool:
	return bool(TUNING.corner_in_ring) and match_node != null \
		and match_node.board_ring != null and match_node.board_ring.active()


func _unhandled_input(event: InputEvent) -> void:
	if _show < 0.5 or _rect.size == Vector2.ZERO:
		return
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		return
	if not _rect.has_point(get_global_mouse_position()):
		return
	# Acabou de trocar de dono com o ULTIMATE: segura o toque um instante, igual
	# ao ULTIMATE faz na volta (ver PhaseSlotSwap.cooling).
	if _corner() and match_node.phase_slot_swap != null and match_node.phase_slot_swap.cooling():
		get_viewport().set_input_as_handled()
		return
	_press = 1.0
	AudioManager.play_ui("Clique")
	# Com a base do herói (anel no tabuleiro), PASSAR = ir pro caldeirão: abre o
	# anel do PREPARAR em vez de fechar a janela à toa.
	if match_node.board_ring == null or not match_node.board_ring.open_base():
		match_node._end_reveal_early()
	# CONSOME o clique: sem isto o mesmo toque desce pra order_planning e vira
	# "mirar minha ação" no tabuleiro logo atrás do botão.
	# [[feedback_clique_extra_e_bug]]
	get_viewport().set_input_as_handled()


func _draw() -> void:
	_rect = Rect2()
	if _show <= 0.01 or plate == null or not plate.has_method("plate_top"):
		return
	var label := str(TUNING.label)
	var size_px: int = maxi(1, roundi(TUNING.glyph_height))
	var text_width: float = NameplateText.measure(label, size_px)
	if text_width <= 0.0:
		return
	var pad: Vector2 = TUNING.padding
	var box: Vector2 = Vector2(text_width, float(size_px)) + pad * 2.0
	# NA FAIXA DO NOME: o pé do botão é a linha de base da palavra, e ele cresce pra cima…
	# ver docs/notas/ui__reveal_skip_button.md#eased
	var eased: float = _show * _show * (3.0 - 2.0 * _show)
	var foot: Vector2 = plate.plate_name_bottom() - Vector2(0.0, TUNING.gap_above_plate)
	foot.y += TUNING.slide_in * (1.0 - eased)
	var pos: Vector2 = Vector2(foot.x - box.x * 0.5, foot.y - box.y)
	# BASE DO HERÓI (2026-09-24): embaixo da plaquinha de ouro/cargas, não mais
	# em cima da cabeça (ficava por cima do núcleo). Cresce pra baixo.
	if match_node.board_ring != null and match_node.board_ring.active() and plate.has_method("plate_strip_bottom"):
		var head: Vector2 = plate.plate_strip_bottom() + Vector2(0.0, TUNING.gap_above_plate + 2.0)
		head.y -= TUNING.slide_in * (1.0 - eased)
		pos = Vector2(head.x - box.x * 0.5, head.y)
	# NO CANTO DO POLEGAR (2026-09-25): a vaga do ULTIMATE, longe do toque do herói.
	var border_w: float = TUNING.border_width
	if _corner():
		var corner: Dictionary = _corner_layout(label, eased)
		size_px = int(corner.size_px)
		pad = corner.pad
		box = corner.box
		pos = corner.pos
		border_w = float(corner.border)
	# Afundar no toque em vez de piscar: o botão é pequeno e o dedo cobre ele
	# inteiro no celular — o que se vê é ele reaparecendo mais baixo.
	pos.y += TUNING.press_drop * _press
	_rect = Rect2(pos, box)

	# ─── AS CORES: A MESMA RECEITA DOS BOTÕES DO MENU E DA SELEÇÃO DE HERÓI ─── O…
	# ver docs/notas/ui__reveal_skip_button.md#team-color
	var team_color: Color = match_node.BLUE if _team() == "blue" else match_node.RED
	var ready: Color = Color(TUNING.ready_color)
	# suavizado nas pontas: acender/apagar linear num botão que também flutua
	# lê como piscada, não como resposta.
	var lit: float = maxf(_hover, _press)
	lit = lit * lit * (3.0 - 2.0 * lit)

	# ─── O POP DE ESCALA (2026-09-07) ───────────────────────────────────────── Relato…
	# ver docs/notas/ui__reveal_skip_button.md#breath
	var breath: float = 0.0
	if TUNING.idle_pulse_speed > 0.0:
		breath = 0.5 - 0.5 * cos(_pulse_clock * TUNING.idle_pulse_speed * TAU)
		breath *= (1.0 - lit) * eased
	var pop: float = lerpf(1.0, TUNING.corner_pulse_scale if _corner() else TUNING.idle_pulse_scale, breath)
	pop *= lerpf(1.0, TUNING.hover_scale, _hover) * lerpf(1.0, TUNING.press_scale, _press)
	if not is_equal_approx(pop, 1.0):
		var center: Vector2 = pos + box * 0.5
		box *= pop
		pos = center - box * 0.5
		# O corpo da letra é INTEIRO (Press Start 2P é pixel de verdade, ver…
		# ver docs/notas/ui__reveal_skip_button.md#bloco-8
		size_px = maxi(1, roundi(float(size_px) * pop))
		pad = (box - Vector2(NameplateText.measure(label, size_px), float(size_px))) * 0.5
		_rect = Rect2(pos, box)

	var border: Color = team_color.lerp(ready, TUNING.border_tint)
	border = border.lerp(Color.WHITE, lit * TUNING.hover_border_lift)
	border.a *= eased
	# A LUZ ACESA do miolo é a cor do TIME (não o ouro): é a mesma escolha do
	# card de herói — clarear/misturar a cor de identidade em vez de puxar tudo
	# pra uma cor neutra, senão o botão do vermelho e o do azul acendem iguais.
	var glow: Color = team_color.lerp(ready, TUNING.hover_glow_tint)
	# O miolo acende um tico no pico do pulso — mesma receita do hover, fração
	# da força. Os dois somam porque `breath` já foi apagado pelo `lit`.
	var bg: Color = Color(TUNING.background_color).lerp(glow, lit * TUNING.hover_fill_mix + breath * TUNING.idle_pulse_glow)
	bg.a *= eased

	_rounded_rect(pos + TUNING.shadow_offset, box, TUNING.corner_radius, Color(0.0, 0.0, 0.0, 0.45 * eased))
	_rounded_rect(pos, box, TUNING.corner_radius, border)
	var inset: float = maxf(border_w, 0.0)
	var inner_pos: Vector2 = pos + Vector2.ONE * inset
	var inner_box: Vector2 = box - Vector2.ONE * inset * 2.0
	var inner_radius: float = maxf(TUNING.corner_radius - inset, 0.0)
	_rounded_rect(inner_pos, inner_box, inner_radius, bg)
	# REFLEXO: uma faixa clara colada por DENTRO da borda de cima. É o detalhe
	# que faz a luz parecer vir da moldura acesa e bater no fundo, em vez de o
	# fundo ter simplesmente trocado de cor sozinho. Só existe aceso.
	if lit > 0.01 and TUNING.hover_sheen_height > 0.0:
		var sheen: Color = Color.WHITE.lerp(glow, 0.4)
		sheen.a = TUNING.hover_sheen_alpha * lit * eased
		var h: float = minf(TUNING.hover_sheen_height, inner_box.y * 0.5)
		_rounded_rect(inner_pos, Vector2(inner_box.x, h), minf(inner_radius, h * 0.5), sheen)

	var ink: Color = ready.lerp(Color.WHITE, lit * TUNING.hover_ink_lift)
	ink.a *= eased
	NameplateText.draw(self, label, size_px, pos + pad, ink)


func _team() -> String:
	return str(plate.get("team")) if plate != null else "blue"


## A caixa no canto de baixo do lado do jogador (esquerda azul, direita vermelho): medida em pixel de TELA e levada pro
## mundo (o botão mora no mundo). A folga de lado encolhe antes de a caixa sair
## da coluna da base e tampar o 1º grid.
func _corner_layout(label: String, eased: float) -> Dictionary:
	var to_screen: Transform2D = get_global_transform_with_canvas()
	var zoom: float = maxf(absf(to_screen.get_scale().x), 0.01)
	var size_px: int = maxi(1, roundi(float(TUNING.corner_glyph_px) / zoom))
	var text_w: float = NameplateText.measure(label, size_px)
	var pad: Vector2 = TUNING.corner_padding / zoom
	var view: Vector2 = get_viewport_rect().size
	# P2 (vermelho) joga da direita: o canto espelha pro lado dele.
	var right: bool = match_node._local_build_team() == "red"
	var margin_x: float = view.x - TUNING.corner_margin.x if right else TUNING.corner_margin.x
	var edge: Vector2 = match_node._cell_to_pos(Vector2i(match_node.COLS - 1 if right else 0, 0)) \
		+ Vector2(match_node.CELL * (0.5 if right else -0.5), 0.0)
	var edge_x: float = (match_node.get_global_transform_with_canvas() * edge).x
	var room: float = ((margin_x - edge_x - TUNING.corner_board_gap) if right else (edge_x - TUNING.corner_board_gap - margin_x)) / zoom
	pad.x = clampf((room - text_w) * 0.5, minf(TUNING.corner_min_pad / zoom, pad.x), pad.x)
	var box := Vector2(text_w, float(size_px)) + pad * 2.0
	var foot_screen := Vector2(margin_x - (box.x * zoom if right else 0.0), view.y - TUNING.corner_margin.y)
	var foot: Vector2 = to_screen.affine_inverse() * foot_screen
	var pos := Vector2(foot.x, foot.y - box.y + TUNING.slide_in * (1.0 - eased))
	return {"size_px": size_px, "pad": pad, "box": box, "pos": pos, "border": TUNING.corner_border_px / zoom}


## Mesmo desenho da plaquinha de ouro (hero_status_pip._rounded_rect) — Godot
## não tem draw_round_rect, e a moldura ter EXATAMENTE o mesmo canto é o que
## faz os dois lerem como uma coluna só em vez de dois enfeites parecidos.
func _rounded_rect(pos: Vector2, size: Vector2, radius: float, color: Color) -> void:
	if size.x <= 0.0 or size.y <= 0.0 or color.a <= 0.003:
		return
	radius = minf(radius, minf(size.x, size.y) * 0.5)
	if radius <= 0.5:
		draw_rect(Rect2(pos, size), color, true)
		return
	draw_rect(Rect2(pos + Vector2(radius, 0.0), Vector2(size.x - radius * 2.0, size.y)), color, true)
	draw_rect(Rect2(pos + Vector2(0.0, radius), Vector2(size.x, size.y - radius * 2.0)), color, true)
	for corner in [Vector2(radius, radius), Vector2(size.x - radius, radius), Vector2(radius, size.y - radius), Vector2(size.x - radius, size.y - radius)]:
		draw_circle(pos + corner, radius, color)

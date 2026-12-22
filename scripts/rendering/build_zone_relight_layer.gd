extends Node2D
class_name BuildZoneRelightLayer
## build_zone_relight_layer.gd — a ZONA DE CONSTRUÇÃO do jogador acendendo em
## cascata quando a fase de combate acaba (2026-09-06).
## ver docs/notas/rendering__build_zone_relight_layer.md#cabecalho

const TUNING: RelightTuning = preload("res://tuning/relight_tuning.tres")
const VisualTheme = preload("res://scripts/data/visual_theme.gd")

var match_node: Node2D = null
## Estado do quadro anterior, só pra saber se PRECISA redesenhar.
var _was_showing := false
## Célula sob o cursor no quadro anterior (ver _hover_cell). Mudou? Redesenha —
## com o pulso ligado o quadro já seria refeito de qualquer jeito, mas o realce
## do hover não pode depender de a respiração estar ligada.
var _was_hover := Vector2i(-1, -1)
## Casa tocada enquanto o anel de construção está aberto.
var _was_confirmation := Vector2i(-1, -1)
## Só o anel de construção acende o grid agora (combate, sem janela): a outra
## zona fica apagada. ver docs/notas/rendering__build_zone_relight_layer.md#anel-coluna
var _ring_only := false
## O grid parado ENTRA/SAI suave em vez de cortar seco — ver TUNING.tile_hold_fade_seconds…
## ver docs/notas/rendering__build_zone_relight_layer.md#fade
var _hold_fade := 0.0
## Relógio de parede do quadro anterior, pra tirar o dt do fade (a fase de
## decisão congela Engine.time_scale — mesma razão do _hold_amount).
var _last_fade_clock: float = -1.0
## A respiração redesenha a 20 Hz, não por quadro: com o grid fixo a janela
## inteira ele está na tela (ver UiRefresh e o CLAUDE.md, regra 2).
var _refresh := UiRefresh.new()


## Redesenhar tem custo (são 20 células com halo, anel e cantos) e o que está na tela…
## ver docs/notas/rendering__build_zone_relight_layer.md#process
func _process(_delta: float) -> void:
	if match_node == null or match_node.relight_wave == null:
		return
	match_node.relight_wave.tick(match_node)
	var confirmation := _build_confirmation_cell()
	_advance_hold_fade(confirmation)
	var showing := _showing()
	var hover := _hover_cell()
	if _wave_running() or showing != _was_showing or hover != _was_hover \
			or confirmation != _was_confirmation \
			or (showing and TUNING.tile_hold_pulse_hz > 0.0 and _refresh.due()) \
			or (_hold_fade > 0.0 and _hold_fade < 1.0):
		queue_redraw()
	_was_showing = showing
	_was_hover = hover
	_was_confirmation = confirmation


## Empurra _hold_fade em direção a 1 (armado) ou 0 (desarmado) no ritmo de
## TUNING.tile_hold_fade_seconds. Relógio de parede — ver o campo acima.
func _advance_hold_fade(confirmation: Vector2i) -> void:
	var clock: float = float(Time.get_ticks_msec()) / 1000.0
	var dt: float = 0.0 if _last_fade_clock < 0.0 else clock - _last_fade_clock
	_last_fade_clock = clock
	var called: bool = _hold_armed()
	var was_ring_only: bool = _ring_only
	_ring_only = confirmation.x >= 0 and not called and TUNING.tile_hold_alpha > 0.0
	# O anel fechou e era só ele que acendia: o grid sai JUNTO com o anel, sem
	# sobrar um quarto de segundo do grid inteiro piscando azul.
	if was_ring_only and not _ring_only and not called:
		_hold_fade = 0.0
		return
	var target: float = 1.0 if called or _ring_only else 0.0
	if TUNING.tile_hold_fade_seconds <= 0.0:
		_hold_fade = target
		return
	var step: float = dt / TUNING.tile_hold_fade_seconds
	_hold_fade = move_toward(_hold_fade, target, step)


## O grid parado tem PEDIDO pra aparecer: uma ação de dock armada (torre,
## SABOTAR/profane, capturar...) OU o mouse em cima da zona de construção —
## ver docs/notas/rendering__build_zone_relight_layer.md#hold-armed
func _hold_armed() -> bool:
	if TUNING.tile_hold_alpha <= 0.0:
		return false
	# PREPARAÇÃO do Turno Zero (2026-09-09): a janela de decisão ainda não abriu
	# e no toque não existe hover — mas é AQUI que a placa "ERGA SUA TORRE" manda
	# tocar num "quadrado azul", então a zona inteira acende sem pedir nada.
	if match_node.turn_zero_system != null and match_node.turn_zero_system.phase == "prep":
		return true
	# A GUIA PEDINDO A 1a TORRE (2026-09-12): a placa manda "toque num quadrado
	# azul" e no celular NÃO existe hover pra achar o quadrado. Enquanto ela
	# estiver pedindo — na preparação ou na janela de decisão seguinte — a zona
	# fica acesa sozinha. Assim que a torre é mandada, volta ao normal.
	if match_node.first_match_coach != null and match_node.first_match_coach.build_call_active():
		return true
	if match_node.turn_phase == null or not match_node.turn_phase.planning_open():
		return false
	# GRID FIXO (2026-09-24): na janela ele não depende mais do mouse.
	if TUNING.tile_hold_always_in_decision:
		return true
	if not match_node.selected_action.is_empty():
		return true
	return _hover_in_build_zone()


## O hover está em cima de uma casa da PRÓPRIA zona de construção (vazia,
## dentro das fileiras do time local)?
func _hover_in_build_zone() -> bool:
	var hover: Vector2i = _hover_cell()
	if hover.x < 0:
		return false
	return hover in _build_cells(match_node._local_build_team())


## Tem alguma coisa a desenhar? Ou a onda está passando, ou o grid parado
## ainda não terminou de entrar/sair (fade > 0) — ver
## docs/notas/rendering__build_zone_relight_layer.md#showing
func _showing() -> bool:
	if not TUNING.enabled or not TUNING.tiles_enabled:
		return false
	if match_node.game_over:
		return false
	if _wave_running():
		return true
	return _hold_fade > 0.001


func _wave_running() -> bool:
	# O atraso do último tile é o pior caso: a onda inteira + a última coluna.
	var longest: float = match_node.relight_wave.front_span() + TUNING.tile_lead + TUNING.tile_col_stagger * 5.0
	return match_node.relight_wave.active(longest, TUNING.tile_flash_seconds)


## O anel marca em vermelho só a zona da casa escolhida; a casa tocada fica azul.
func _build_confirmation_cell() -> Vector2i:
	if match_node.board_ring == null:
		return Vector2i(-1, -1)
	return match_node.board_ring.build_confirmation_cell()


func _draw() -> void:
	if match_node == null or not _showing():
		return
	var team: String = match_node._local_build_team()
	var color: Color = VisualTheme.RED if team == "red" else VisualTheme.BLUE
	# O volume do grid parado é POR TIME: o azul precisa de mais alfa que o
	# vermelho pra ler igual, porque cai em cima de chão azulado (ver
	# TUNING.tile_hold_gain_blue).
	var hold: float = _hold_amount() * (TUNING.tile_hold_gain_blue if team == "blue" else TUNING.tile_hold_gain_red)
	var cell_size: float = match_node.CELL
	# UMA vez pro laço inteiro: a transformada do tabuleiro pra tela não muda
	# no meio de um quadro, e pedir ela por célula era 20 idas ao servidor de
	# renderização por quadro.
	var to_canvas: Transform2D = match_node.get_global_transform_with_canvas()
	var hover: Vector2i = _hover_cell()
	var confirmation: Vector2i = _build_confirmation_cell()
	var has_confirmation: bool = confirmation.x >= 0
	var confirmation_zone: int = match_node.tower_system._tower_zone_base_row(confirmation.y) if has_confirmation else -1
	var wave: RelightWave = match_node.relight_wave
	for cell: Vector2i in _build_cells(team):
		var delay: float = _delay_of(cell, team, to_canvas)
		var burst: float = wave.burst(delay, TUNING.tile_flash_seconds)
		var lit: float = wave.lit(delay)
		var in_confirmed_zone: bool = confirmation_zone >= 0 \
			and match_node.tower_system._tower_zone_base_row(cell.y) == confirmation_zone
		# Só o anel acendeu o grid: fora da zona dele sobra só a onda (se passar).
		var zone_hold: float = 0.0 if _ring_only and not in_confirmed_zone else hold
		if burst <= 0.005 and zone_hold <= 0.0:
			continue
		# A zona tocada fica vermelha; só a célula exata tocada fica azul,
		# inclusive no cliente online, cujo grid normal é vermelho.
		var chosen: bool = cell == confirmation
		var cell_color: Color = VisualTheme.BLUE if chosen else (VisualTheme.RED if in_confirmed_zone else color)
		# O REALCE DO MOUSE é volume do MESMO grid (ver TUNING.tile_hover_boost): a casa sob…
		# ver docs/notas/rendering__build_zone_relight_layer.md#cell-hold
		var gain: float = TUNING.tile_hover_boost if chosen else _hover_gain(cell, hover)
		var cell_hold: float = clampf(zone_hold * gain, 0.0, 1.0)
		var center: Vector2 = match_node._cell_to_pos(cell)
		var base := Rect2(center - Vector2(cell_size, cell_size) * 0.5, Vector2(cell_size, cell_size))
		# O halo do que FICA entra pelo MESMO caminho do halo da onda (maxf, não
		# soma): é um efeito só em dois volumes, e somar os dois estouraria o
		# alfa justo no auge, chapando a célula.
		# BRILHO DA ZONA (2026-09-24): só aqui o halo do que fica sobe
		# `tile_hold_glow_boost` — a dica de faixa e o foco de torre usam o mesmo
		# CellHalo e não mudam.
		CellHalo.draw_halo(self, base, cell_color, maxf(burst, cell_hold * TUNING.tile_hold_halo * TUNING.tile_hold_glow_boost))
		_draw_ring(base, cell_color, burst, lit)
		CellHalo.draw_grid(self, base, cell_color, cell_hold)
		# Os cantinhos são o único pedaço que sobrevive à onda: no auge eles
		# vêm com ela, e depois assentam no `hold`. maxf, e não soma: com os
		# dois somados o auge estouraria o alfa e o efeito ficaria chapado.
		CellHalo.draw_corners(self, base, cell_color, maxf(burst, cell_hold))


## O HALO, a MOLDURA e os CANTINHOS mudaram de casa em 2026-09-14: viraram
## scripts/rendering/cell_halo.gd, pra a dica de faixa de marcha
## (a dica de faixa, removida em 2026-10-01) acender a casa com o MESMO desenho desta zona.

## ANEL fechando: nasce em TUNING.tile_ring_from vezes a célula e chega nela
## conforme a casa acende (`lit`, que é a mesma curva do botão religando).
func _draw_ring(base: Rect2, color: Color, burst: float, lit: float) -> void:
	if burst <= 0.005:
		return
	var scale: float = lerpf(TUNING.tile_ring_from, 1.0, lit)
	var grow: float = base.size.x * (scale - 1.0) * 0.5
	var ring: Color = color
	ring.a = clampf(burst * 0.9, 0.0, 1.0)
	draw_polyline(OnionRing.outline(base.grow(grow), 3.0), ring, TUNING.tile_ring_width)


## Quanto do grid parado está aceso AGORA: zero enquanto o fade não abriu,
## senão o tile_hold_alpha respirando devagar × o fade de entrada/saída
## (_hold_fade). Relógio de parede — ver o cabeçalho.
func _hold_amount() -> float:
	if _hold_fade <= 0.0:
		return 0.0
	var base: float = TUNING.tile_hold_alpha
	if TUNING.tile_hold_pulse_hz > 0.0:
		var clock: float = float(Time.get_ticks_msec()) / 1000.0
		# sin em [-1,1] -> [0,1]; a profundidade decide quanto ele TIRA do topo, e
		# o topo continua sendo o tile_hold_alpha cheio (a respiração escurece, não
		# clareia — senão o valor do Inspector não seria mais o que se vê).
		var wave: float = 0.5 + 0.5 * sin(clock * TAU * TUNING.tile_hold_pulse_hz)
		base *= lerpf(1.0 - TUNING.tile_hold_pulse_depth, 1.0, wave)
	return base * _hold_fade


## Quanto esta célula sobe por causa do cursor: cheio na casa apontada, um
## degrau menor nas 4 vizinhas ortogonais, 1.0 (nada) no resto.
func _hover_gain(cell: Vector2i, hover: Vector2i) -> float:
	if hover.x < 0:
		return 1.0
	if cell == hover:
		return TUNING.tile_hover_boost
	var d: Vector2i = cell - hover
	if absi(d.x) + absi(d.y) == 1:
		return TUNING.tile_hover_neighbor_boost
	return 1.0


## A célula sob o ponteiro, ou {-1,-1} quando não há realce a fazer.
## ver docs/notas/rendering__build_zone_relight_layer.md#hover-cell
func _hover_cell() -> Vector2i:
	var none := Vector2i(-1, -1)
	if match_node == null or match_node.game_over:
		return none
	# Anel de construção aberto: quem brilha é a coluna escolhida, não o mouse passeando.
	if _build_confirmation_cell().x >= 0:
		return none
	var touch_aiming: bool = match_node.touch_place_aim != null and match_node.touch_place_aim.aiming()
	if match_node._has_touchscreen and not touch_aiming:
		return none
	if not touch_aiming and match_node.match_ui != null and match_node.match_ui._mouse_is_over_ui():
		return none
	var cell: Vector2i = match_node._pointer_cell()
	if not match_node._valid_cell(cell):
		return none
	return cell


## ─────────────────────────── QUEM ACENDE QUANDO ───────────────────────────
## Atraso = quando a frente da dock passa NA ALTURA DA CÉLULA + o empurrão do
## chão + a distância horizontal até a dock do jogador.
func _delay_of(cell: Vector2i, team: String, to_canvas: Transform2D) -> float:
	var canvas: Vector2 = to_canvas * match_node._cell_to_pos(cell)
	var from_dock: int = cell.x if team == "blue" else (match_node.COLS - 1 - cell.x)
	return match_node.relight_wave.delay_for_y(canvas.y) \
		+ TUNING.tile_lead + float(from_dock) * TUNING.tile_col_stagger


## As casas onde ESTE jogador pode plantar torre: as fileiras de construção do mapa…
## ver docs/notas/rendering__build_zone_relight_layer.md#build-cells
func _build_cells(team: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var lo: int = 0 if team == "blue" else match_node.red_zone_min_x()
	var hi: int = match_node.blue_zone_max_x() if team == "blue" else match_node.COLS - 1
	for row in match_node.tower_rows:
		for x in range(lo, hi + 1):
			var cell := Vector2i(x, int(row))
			if match_node.tower_footprint_owner.has(cell):
				continue
			out.append(cell)
	return out

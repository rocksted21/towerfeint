extends RefCounted
## tower_base_badges.gd — a fileira de selos no PÉ da torre (2026-09-05).
## ver docs/notas/rendering__tower_base_badges.md#cabecalho

const TUNING: TowerBadgeTuning = preload("res://tuning/tower_badge_tuning.tres")
## preload e não o class_name global `TowerStats`: este arquivo é carregado
## cedo (na criação dos autoloads), antes do cache de classes globais estar
## pronto — pelo nome global a compilação falhava com "Identifier not declared".
const TowerStatsData = preload("res://scripts/data/tower_stats.gd")

var game: Node2D
## Texturas de variante já carregadas, por caminho. load() por frame numa
## _draw() que roda em toda torre do tabuleiro seria absurdo; o dicionário
## vive enquanto a partida vive.
var _icon_cache: Dictionary = {}


func _init(match_node: Node2D) -> void:
	game = match_node


## Ponto de entrada da camada (ver tower_badge_layer.gd). `focus_cell` é a
## torre sob o mouse / com menu aberto ({-1,-1} = nenhuma), calculada pelo
## MatchRenderer porque quem sabe do menu e do hover é ele.
func draw_all(canvas: CanvasItem, focus_cell: Vector2i) -> void:
	draw_static(canvas)
	draw_focus(canvas, focus_cell)


## A identidade de cada torre não pulsa quando ela não está em foco. Separar
## essa parte permite deixá-la numa camada que só redesenha ao mudar torre,
## nível, dono ou ritual, em vez de repetir todos os selos a cada quadro.
func draw_static(canvas: CanvasItem) -> void:
	if not TUNING.identity_always:
		return
	for cell in game.towers.keys():
		# Torre marchando (TowerMarch): o selo não fica pendurado no platô vazio.
		if game.tower_march != null and game.tower_march.marching(cell):
			continue
		_draw_identity(canvas, cell, false)


## Só o selo sob cursor/menu e a fileira de buffs podem mudar por frame.
func draw_focus(canvas: CanvasItem, focus_cell: Vector2i) -> void:
	if focus_cell == Vector2i(-1, -1):
		return
	_draw_identity(canvas, focus_cell, true)
	if focus_cell != Vector2i(-1, -1):
		_draw_buff_row(canvas, focus_cell)


## Centro da célula do PÉ da torre — o mesmo ponto que o MatchRenderer usa pra
## qualquer coisa pendurada nela, pra as duas fileiras e os selos de canto
## nunca discordarem de onde a torre "está".
func foot_pos(cell: Vector2i) -> Vector2:
	var slot: String = game.tower_system._tower_slot(cell)
	return game.tower_system._tower_visual_position(cell, slot, game.tower_system._tower_level(cell))

## X do CENTRO real do footprint — é daqui que as duas fileiras de selo penduram, NÃO…
## ver docs/notas/rendering__tower_base_badges.md#footprint-center-x
func _footprint_center_x(cell: Vector2i) -> float:
	var slot: String = game.tower_system._tower_slot(cell)
	var w: int = game.tower_system._tower_footprint_size(slot).x
	var extra: float = (float(w - 1) * 0.5 - float(int((w - 1) / 2))) * float(game.CELL)
	return foot_pos(cell).x + extra

## Esta torre é da metade NORTE do tabuleiro? É o que decide pra que lado as
## fileiras saem (ver TowerBadgeTuning.identity_outer_edge).
func _is_north(cell: Vector2i) -> bool:
	return foot_cell(cell).y * 2 < int(game.ROWS)

func foot_cell(cell: Vector2i) -> Vector2i:
	var slot: String = game.tower_system._tower_slot(cell)
	return game.tower_system._tower_foot_cell(cell, slot, game.tower_system._tower_level(cell))

## Y de onde a fileira `index` (0 = identidade, 1 = buffs) sai, já do lado
## certo. No norte as fileiras crescem pra CIMA a partir do topo do footprint;
## no sul, pra BAIXO a partir do pé — espelhadas, como todo o resto do jogo.
func _row_y(cell: Vector2i, index: int) -> float:
	# Base diferente por lado: a do norte vive presa na trava de tela, a do sul desce até…
	# ver docs/notas/rendering__tower_base_badges.md#north
	var north: bool = TUNING.identity_outer_edge and _is_north(cell)
	var base: float = TUNING.identity_offset_y if north else TUNING.identity_offset_y_south
	# A fileira de buffs (index 1) senta SEMPRE mais abaixo NA TELA que a de identidade…
	# ver docs/notas/rendering__tower_base_badges.md#step
	var step: float = float(index) * TUNING.buff_row_gap
	var offset: float = base + (-step if north else step)
	var y: float
	if north:
		var visual_offset_y: float = foot_pos(cell).y - game._cell_to_pos(foot_cell(cell)).y
		y = game._cell_to_pos(_top_cell(cell)).y + visual_offset_y - offset
	else:
		y = foot_pos(cell).y + offset
	# Presa dentro da TELA, não do tabuleiro.
	# ver docs/notas/rendering__tower_base_badges.md#half
	var half: float = maxf(TUNING.identity_icon_size, TUNING.pip_radius * 2.0) * 0.5 + TUNING.identity_plate_pad.y
	var view: Rect2 = game.renderer.visible_world_rect()
	var top_limit: float = view.position.y + half + TUNING.identity_screen_margin_top
	var bottom_limit: float = view.end.y - half - TUNING.identity_screen_margin_bottom
	if top_limit > bottom_limit:
		return y
	return clampf(y, top_limit, bottom_limit)

## Célula do TOPO do footprint (a mais ao norte). Numa torre de 2 fileiras é a
## de cima; numa de 1, é a própria.
func _top_cell(cell: Vector2i) -> Vector2i:
	var slot: String = game.tower_system._tower_slot(cell)
	var cells: Array[Vector2i] = game.tower_system._tower_footprint_cells(cell, slot)
	if cells.is_empty():
		return foot_cell(cell)
	var top: Vector2i = cells[0]
	for c in cells:
		if c.y < top.y:
			top = c
	return top


func _drawable(cell: Vector2i) -> bool:
	if not game.towers.has(cell):
		return false
	# Torre desligada (apagão/selo) não anuncia nível nem variante: naquele
	# momento ela não é nenhuma das duas coisas.
	if game.tower_system._is_tower_disabled(cell):
		return false
	# TORRE EM RITUAL não mostra ESTA fileira — mas não é mais porque o nível "não cabe"…
	# ver docs/notas/rendering__tower_base_badges.md#bloco-6
	return not _is_ritual_target(cell)

func _is_ritual_target(cell: Vector2i) -> bool:
	for project in [game.blue_project, game.red_project]:
		if not project.is_empty() and project.get("target", Vector2i(-1, -1)) == cell:
			return true
	return false

## Fileira 1: identidade. Chapa escura + (ícone) + nível. `focused` = torre sob
## o mouse ou com o menu aberto — ela pulsa e fica opaca; as outras ficam em
## meia-luz, como legenda.
func _draw_identity(canvas: CanvasItem, cell: Vector2i, focused: bool) -> void:
	if not _drawable(cell):
		return
	var level: int = game.tower_system._tower_level(cell)
	var ceiling: int = _level_ceiling(cell)
	var icon: Texture2D = _identity_icon(cell)
	var font := ThemeDB.fallback_font
	var label: String = str(level)
	var label_width: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, TUNING.level_font_size).x
	var pips_width: float = float(ceiling) * (TUNING.pip_radius * 2.0) + float(maxi(0, ceiling - 1)) * TUNING.pip_gap
	var total: float = label_width if TUNING.level_as_number else pips_width
	if icon != null:
		total += TUNING.identity_icon_size + TUNING.identity_gap
	# JUNTAR (2026-09-14, ver scripts/match/wave_hold.gd): quantas levas o dono
	# desta torre está segurando. Entra na MESMA placa da identidade porque ela
	# é a dona única deste espaço (ver o cabeçalho) — uma placa nova no pé da
	# torre brigaria com esta por pixel na primeira torre com variante e nível.
	var hold_pips: int = _hold_pips(cell)
	if hold_pips > 0:
		total += TUNING.hold_gap + float(hold_pips) * (TUNING.pip_radius * 2.0) \
				+ float(hold_pips - 1) * TUNING.pip_gap
	var center := Vector2(_footprint_center_x(cell), _row_y(cell, 0))
	# A torre em FOCO pulsa (2026-09-05, pedido do usuário: "quando passamos o mouse em…
	# ver docs/notas/rendering__tower_base_badges.md#alpha
	var alpha: float = TUNING.identity_alpha_idle
	var grow := 0.0
	if focused:
		var wave: float = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * TUNING.identity_focus_pulse_speed)
		alpha = lerpf(TUNING.identity_focus_pulse_min, TUNING.identity_alpha_focus, wave)
		grow = TUNING.identity_focus_pulse_grow * wave
	var height: float = maxf(TUNING.identity_icon_size, float(TUNING.level_font_size) if TUNING.level_as_number else TUNING.pip_radius * 2.0)
	var plate := Rect2(
		center - Vector2(total * 0.5, height * 0.5) - TUNING.identity_plate_pad,
		Vector2(total, height) + TUNING.identity_plate_pad * 2.0
	).grow(grow)
	var plate_color: Color = TUNING.identity_plate_color
	canvas.draw_rect(plate, Color(plate_color.r, plate_color.g, plate_color.b, plate_color.a * alpha), true)
	var cursor: float = center.x - total * 0.5
	if icon != null:
		var box := Rect2(Vector2(cursor, center.y - TUNING.identity_icon_size * 0.5), Vector2(TUNING.identity_icon_size, TUNING.identity_icon_size))
		canvas.draw_texture_rect(icon, box, false, Color(1.0, 1.0, 1.0, alpha))
		cursor += TUNING.identity_icon_size + TUNING.identity_gap
	if TUNING.level_as_number:
		var color: Color = _level_color(level)
		# Baseline centrada na fileira: ascent/descent de verdade, não "+2" no
		# olho — o mesmo acerto que a placa AGENDADA levou em 2026-08-31.
		var baseline: float = center.y + (font.get_ascent(TUNING.level_font_size) - font.get_descent(TUNING.level_font_size)) * 0.5
		game.renderer._draw_outlined_text(Vector2(cursor, baseline), label, TUNING.level_font_size, Color(color.r, color.g, color.b, alpha), canvas)
		_draw_hold_pips(canvas, cursor + label_width, center.y, hold_pips, alpha)
		return
	for i in range(ceiling):
		var pip_center := Vector2(cursor + TUNING.pip_radius, center.y)
		var pip_color: Color = TUNING.pip_filled_color if i < level else TUNING.pip_empty_color
		_draw_pip(canvas, pip_center, Color(pip_color.r, pip_color.g, pip_color.b, pip_color.a * alpha))
		cursor += TUNING.pip_radius * 2.0 + TUNING.pip_gap
	_draw_hold_pips(canvas, cursor - TUNING.pip_gap, center.y, hold_pips, alpha)


## Quantas levas o dono desta torre está segurando (0 = nenhuma). A leitura é
## do TIME, não da torre: o JUNTAR é uma decisão do exército inteiro, então
## todas as torres do dono mostram o mesmo número — é isso que faz o oponente
## ler a ameaça olhando qualquer uma delas.
## ver docs/notas/rendering__tower_base_badges.md#hold-pips
func _hold_pips(cell: Vector2i) -> int:
	if game.wave_hold == null:
		return 0
	var owner: String = str(game.towers.get(cell, ""))
	if owner != "blue" and owner != "red":
		return 0
	return game.wave_hold.pips(owner)


## Os losangos da leva guardada, na cor do botão JUNTAR. Desenhados DEPOIS do
## nível e com um vão maior antes, pra ninguém ler "nível 4".
func _draw_hold_pips(canvas: CanvasItem, start_x: float, y: float, count: int, alpha: float) -> void:
	if count <= 0:
		return
	var cursor: float = start_x + TUNING.hold_gap
	var color: Color = TUNING.hold_pip_color
	for _i in range(count):
		_draw_pip(canvas, Vector2(cursor + TUNING.pip_radius, y), Color(color.r, color.g, color.b, color.a * alpha))
		cursor += TUNING.pip_radius * 2.0 + TUNING.pip_gap


## Cor do número pelo nível.
## ver docs/notas/rendering__tower_base_badges.md#level-color
func _level_color(level: int) -> Color:
	return RitualLevelPair.level_color(level, TUNING)


## Losango, não círculo: círculo de 2px em pixel art vira um quadradinho borrado.
## ver docs/notas/rendering__tower_base_badges.md#draw-pip
func _draw_pip(canvas: CanvasItem, center: Vector2, color: Color) -> void:
	var r: float = TUNING.pip_radius
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(center.x - r, center.y), Vector2(center.x, center.y - r),
		Vector2(center.x + r, center.y), Vector2(center.x, center.y + r),
	]), color)


## Até que nível esta torre pode ir — quantos pips a fileira reserva. A FORJA
## (torre neutra) sobe mais que as outras, ver game.NEUTRAL_TOWER_MAX_LEVEL.
func _level_ceiling(cell: Vector2i) -> int:
	return int(game.NEUTRAL_TOWER_MAX_LEVEL) if cell == game.neutral_tower_cell else 3


## O ícone do selo. Por padrão o do ARQUÉTIPO (TowerStats.ARCHETYPE_ICONS) — o MESMO…
## ver docs/notas/rendering__tower_base_badges.md#identity-icon
func _identity_icon(cell: Vector2i) -> Texture2D:
	# A FORJA não tem ícone de arquétipo (2026-09-05).
	# ver docs/notas/rendering__tower_base_badges.md#bloco-11
	if cell == game.neutral_tower_cell or game.captured_towers.has(cell):
		return null
	# Selo só com o NÍVEL (ver TowerBadgeTuning.identity_show_icon): mesmo
	# caminho da forja logo acima — sem textura, a fileira encolhe sozinha pro
	# dígito.
	if not TUNING.identity_show_icon:
		return null
	var path := ""
	if TUNING.identity_use_archetype_icon:
		path = TowerStatsData.archetype_icon(game.tower_system._tower_slot(cell))
	else:
		path = str(game.tower_system._tower_variant_stats(cell).get("icon_path", ""))
	if path == "":
		return null
	if _icon_cache.has(path):
		return _icon_cache[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_icon_cache[path] = tex
	return tex


## Fileira 2: os selos de buff (ícone + quanto ele vale). Quem decide quais
## existem é TowerSupport._tower_buff_badges — a MESMA lista que o menu da
## torre desenha ao clicar nela, pra ícone e número nunca discordarem.
func _draw_buff_row(canvas: CanvasItem, cell: Vector2i) -> void:
	if not _drawable(cell):
		return
	var badges: Array[Dictionary] = []
	for badge in game.tower_system.support._tower_buff_badges(cell):
		# O selo de ESCUDO saiu da arte do tabuleiro a pedido do usuário
		# 2026-08-27 ("tá feio isso") — continua valendo e aparece no menu.
		if str(badge.get("icon", "")) == "shield":
			continue
		# "amount" 0 = o exército tem esse buff mas ESTA torre não contribui
		# com nada nele (ex.: Bastião nível 1). Um "+0" só sujaria.
		if int(badge.get("amount", 0)) > 0:
			badges.append(badge)
	if badges.is_empty():
		return
	var center := Vector2(_footprint_center_x(cell), _row_y(cell, 1))
	var font := ThemeDB.fallback_font
	var total_width := 0.0
	for badge in badges:
		var value_size := font.get_string_size(str(badge.get("value", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, TUNING.buff_value_font_size)
		total_width += game.STATUS_ICON_SIZE + game.STATUS_ICON_TEXT_GAP + value_size.x
	total_width += TUNING.buff_entry_gap * float(badges.size() - 1)
	var cursor: float = center.x - total_width / 2.0
	for badge in badges:
		var icon: Texture2D = game.BUFF_ICON_TEXTURES.get(str(badge.get("icon", "dano")), game.BUFF_ICON_TEXTURES.dano)
		var icon_rect := Rect2(Vector2(cursor, center.y - game.STATUS_ICON_SIZE / 2.0), Vector2(game.STATUS_ICON_SIZE, game.STATUS_ICON_SIZE))
		canvas.draw_rect(icon_rect.grow(2.0), Color(0.05, 0.03, 0.09, 0.72), true)
		canvas.draw_texture_rect(icon, icon_rect, false)
		var value := str(badge.get("value", ""))
		# Baseline PROPORCIONAL à fonte, não o "+3,5" chumbado que existia aqui (ele era o…
		# ver docs/notas/rendering__tower_base_badges.md#value-pos
		var value_pos := Vector2(icon_rect.end.x + game.STATUS_ICON_TEXT_GAP, center.y + float(TUNING.buff_value_font_size) * 0.38)
		game.renderer._draw_outlined_text(value_pos, value, TUNING.buff_value_font_size, Color("fff7df"), canvas)
		cursor = value_pos.x + font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, TUNING.buff_value_font_size).x + TUNING.buff_entry_gap

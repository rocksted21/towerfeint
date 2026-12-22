extends RefCounted
class_name MatchRenderer
## Bloco de DESENHO tirado do arcane_feint_match.gd (ver REFACTOR_NOTES.md). Só
## as ~35 funções que EMITEM comando de desenho moram aqui; tudo que MUTA estado
## visual de verdade (nós de cena, troops[], torres, ouro) continua no match.
## ver docs/notas/rendering__match_renderer.md#cabecalho
var game: Node2D
## comeback_lane_draw.gd SAIU em 2026-09-13: o que ele ainda desenhava era a
## marca de PORTAL PROFANADO, e a faixa não tem mais portal (ver
## TroopRunnerRoute). O chão dela é tileset do usuário desde 2026-09-09.

## Fileira de selos no pé da torre (variante + pips de nível + buffs) e os selos de…
## ver docs/notas/rendering__match_renderer.md#towerbasebadges
const TowerBaseBadges = preload("res://scripts/rendering/tower_base_badges.gd")
const TowerHintChips = preload("res://scripts/rendering/tower_hint_chips.gd")
const BADGE_TUNING: TowerBadgeTuning = preload("res://tuning/tower_badge_tuning.tres")
## Quadro do contato de um golpe (ver _hero_attack_impact_frame e o ultimate).
const SwingClock = preload("res://scripts/heroes/hero_swing_clock.gd")
var tower_badges: RefCounted
var tower_chips: RefCounted
var field: RenderField
var towers: RenderTowers
var troops: RenderTroops
var heroes: RenderHeroes
var orders: RenderOrders
var reveal: RenderReveal
var prims: RenderPrimitives

## Tamanho de desenho do herói (ver _draw_hero).
## ver docs/notas/rendering__match_renderer.md#hero-draw-size-default
const HERO_DRAW_SIZE_DEFAULT := Vector2(64, 64)
const HERO_DRAW_SIZE := {
	"orc": HERO_DRAW_SIZE_DEFAULT * 0.75,
	"infernal": HERO_DRAW_SIZE_DEFAULT * 0.75,
	"vampire": HERO_DRAW_SIZE_DEFAULT * 0.75,
	"slime": HERO_DRAW_SIZE_DEFAULT * 0.75,
	"religiosos": HERO_DRAW_SIZE_DEFAULT * 0.75,
	"natureza": HERO_DRAW_SIZE_DEFAULT * 0.75,
	"reino_humano": HERO_DRAW_SIZE_DEFAULT * 0.75,
}

## Fonte dos avisos da Forja central (ver _draw_forge_capture_hint).
const FORGE_HINT_FONT_SIZE := 7

func _init(match_node: Node2D) -> void:
	game = match_node
	tower_badges = TowerBaseBadges.new(match_node)
	tower_chips = TowerHintChips.new(match_node)
	field = RenderField.new(match_node, self)
	towers = RenderTowers.new(match_node, self)
	troops = RenderTroops.new(match_node, self)
	heroes = RenderHeroes.new(match_node, self)
	orders = RenderOrders.new(match_node, self)
	reveal = RenderReveal.new(match_node, self)
	prims = RenderPrimitives.new(match_node, self)


func draw_everything() -> void:
	# Grade fraca inteira = node "GridReferencia" da cena, ligado/desligado por
	# game._update_grid_reference. O realce da célula sob o mouse + vizinhas é
	# _draw_grid_hover, lá embaixo junto das outras prévias de hover.
	field._draw_tower_range_overlay()
	# Dica de lane da colocação: desenhada na MarchBandHintLayer (por cima do
	# chão), não aqui — ver scripts/rendering/march_band_hint_layer.gd.
	# A torre sempre planta com o pé na fileira de baixo da zona. Os halos
	# brancos de foco/faixa eram um indicativo antigo; o alcance laranja continua
	# sendo a única dica visual da construção.
	# RELÍQUIA no CHÃO: ela é um LUGAR do tabuleiro, não um popup — desenhada por cima…
	# ver docs/notas/rendering__match_renderer.md#bloco-4
	if game.map_event_system != null:
		game.map_event_system.draw_marker()
		field._draw_event_flash()
	# Anel de choque da comemoração de conquista (scripts/events/event_grab.gd) — no…
	# ver docs/notas/rendering__match_renderer.md#bloco-5
	if game.footer_lane_active:
		var footer_y: float = game.ORIGIN.y + float(game.FOOTER_LANE) * game.CELL
		field._draw_footer_gate(Vector2(-24, footer_y), game.BLUE)
		field._draw_footer_gate(Vector2(376, footer_y), game.RED)
	if game.top_lane_active:
		var top_y: float = game.ORIGIN.y + float(game.TOP_LANE) * game.CELL
		field._draw_footer_gate(Vector2(-24, top_y), game.BLUE)
		field._draw_footer_gate(Vector2(376, top_y), game.RED)
	# Marcas de torre SELADA e o anel do telegrafe de Surto saíram deste laço pro
	# tower_badge_layer (z 6) — aqui, no _draw() do tabuleiro (z -1), ficavam
	# ATRÁS da arte da torre. Ver _draw_sealed_tower_marks.
	for cell in game.towers:
		var slot: String = game.tower_system._tower_slot(cell)
		var tower_pos: Vector2 = game.tower_system._tower_visual_position(cell, slot, game.tower_system._tower_level(cell))
		towers._draw_upgrade_confirmed_badge(cell, tower_pos)
	# Tropa caída NÃO desenha aqui (fallen_troop_layer.gd): neste canvas (z -1) a
	# animação de morte aparecia por baixo da chama de impacto (z 0) e das tropas
	# vivas (z 2) — mesmo motivo que tirou os heróis daqui (hero_layer.gd).
	for troop in game.troops:
		troops._draw_troop(troop)
	# Só os rituais PAUSADOS: o ritual vivo virou a palavra com contorno na
	# tower_badge_layer (_draw_ritual_action_word), e o anel+barra dele já é o
	# CastRing (cena, ritual_system._sync_cast_rings).
	orders._draw_project(game.blue_paused_project, Color(game.BLUE.r, game.BLUE.g, game.BLUE.b, 0.62), false)
	orders._draw_project(game.red_paused_project, Color(game.RED.r, game.RED.g, game.RED.b, 0.62), false)
	# Os dois heróis NÃO são desenhados aqui — game.hero_layer (z acima de
	# torre/projétil) chama _draw_hero direto, passando a si mesmo como canvas.
	heroes._draw_hero_taunts()
	# A CENA DO CANCELAMENTO não é desenhada aqui (scripts/rituals/cancel_scene.gd):
	# neste canvas (z -1) a barra condenada, os cacos e o rótulo ficavam ATRÁS da
	# torre e do herói. Quem chama agora é a world_alert_overlay (z 10).
	field._draw_active_routes()
	field._draw_queued_move_preview()
	field._draw_hover_preview()
	# O contador de virada NÃO é desenhado aqui — vive na world_alert_overlay
	# (z 10), dentro da placa de tempo (scripts/ui/match_clock_dock.gd).

func _draw_event_flash() -> void:
	field._draw_event_flash()


func _draw_tower_range_overlay() -> void:
	field._draw_tower_range_overlay()


func _lane_center_row(lane: int) -> float:
	return field._lane_center_row(lane)


func _paint_range_cells(cells: Array[Vector2i]) -> void:
	field._paint_range_cells(cells)


func _draw_targeting_overlay(canvas: CanvasItem) -> void:
	field._draw_targeting_overlay(canvas)


func _capture_progress_for_cell(cell: Vector2i) -> Dictionary:
	return towers._capture_progress_for_cell(cell)


func visible_world_rect() -> Rect2:
	return field.visible_world_rect()

func _draw_forge_capture_hint(canvas: CanvasItem) -> void:
	towers._draw_forge_capture_hint(canvas)

func _draw_first_tower_upgrade_hint(canvas: CanvasItem) -> void:
	towers._draw_first_tower_upgrade_hint(canvas)


func _draw_upgrade_confirmed_badge(cell: Vector2i, tower_pos: Vector2) -> void:
	towers._draw_upgrade_confirmed_badge(cell, tower_pos)

func _order_pending_real_upgrade(cell: Vector2i, team: String) -> bool:
	return towers._order_pending_real_upgrade(cell, team)


func _draw_sealed_tower_marks(canvas: CanvasItem) -> void:
	towers._draw_sealed_tower_marks(canvas)

func _draw_seal_countdown(tower_pos: Vector2, cell: Vector2i, canvas: CanvasItem) -> void:
	towers._draw_seal_countdown(tower_pos, cell, canvas)


func _queued_order_waiting() -> bool:
	return orders._queued_order_waiting()

func _draw_premeditated_order_marker(canvas: CanvasItem) -> void:
	orders._draw_premeditated_order_marker(canvas)

func _schedule_chip_anchor(center: Vector2, foot_cell: Vector2i) -> Vector2:
	return orders._schedule_chip_anchor(center, foot_cell)

func _draw_ritual_footprint_dashes(canvas: CanvasItem) -> void:
	orders._draw_ritual_footprint_dashes(canvas)

func _draw_blackout_marker(canvas: CanvasItem) -> void:
	towers._draw_blackout_marker(canvas)


func _draw_blackout_tower_bar(tower_pos: Vector2, cell: Vector2i, canvas: CanvasItem) -> void:
	towers._draw_blackout_tower_bar(tower_pos, cell, canvas)

func _draw_tower_buff_badges(canvas: CanvasItem) -> void:
	towers._draw_tower_buff_badges(canvas)


func _draw_static_tower_badges(canvas: CanvasItem) -> void:
	tower_badges.draw_static(canvas)


func _draw_focused_tower_badges(canvas: CanvasItem) -> void:
	tower_badges.draw_focus(canvas, _tower_badge_focus_cell())

func _tower_badge_focus_cell() -> Vector2i:
	return towers._tower_badge_focus_cell()


func _draw_grid_hover() -> void:
	field._draw_grid_hover()


func _hover_is_build_only() -> bool:
	return field._hover_is_build_only()


func _draw_tower_footprint_hover(tower_cell: Vector2i) -> void:
	field._draw_tower_footprint_hover(tower_cell)


func _draw_footprint_neighbor_veil(cells: Array[Vector2i]) -> void:
	field._draw_footprint_neighbor_veil(cells)


func _draw_hover_preview() -> void:
	field._draw_hover_preview()


func _draw_tower_footprint_preview(cell: Vector2i) -> void:
	field._draw_tower_footprint_preview(cell)


func _draw_tower_preview(pos: Vector2, color: Color) -> void:
	field._draw_tower_preview(pos, color)


func _draw_queued_move_preview() -> void:
	field._draw_queued_move_preview()

func _draw_active_routes() -> void:
	field._draw_active_routes()


func _draw_footer_gate(pos: Vector2, color: Color) -> void:
	field._draw_footer_gate(pos, color)


func _draw_tower(pos: Vector2, owner: String) -> void:
	towers._draw_tower(pos, owner)

func _hero_attack_impact_frame(character_type: String, progress: float) -> int:
	return heroes._hero_attack_impact_frame(character_type, progress)


func _draw_hero(team: String, pos: Vector2, canvas: CanvasItem = null) -> void:
	heroes._draw_hero(team, pos, canvas)


func _draw_hero_buff_badge(team: String, pos: Vector2, canvas: CanvasItem = null) -> void:
	heroes._draw_hero_buff_badge(team, pos, canvas)


func _draw_troop(troop: Dictionary) -> void:
	troops._draw_troop(troop)


func _draw_all_troop_health_bars(canvas: CanvasItem) -> void:
	troops._draw_all_troop_health_bars(canvas)

func _troop_health_bar_allowed(troop: Dictionary) -> bool:
	return troops._troop_health_bar_allowed(troop)


func _draw_troop_health_bar(pos: Vector2, troop: Dictionary, color: Color, canvas: CanvasItem = null) -> void:
	troops._draw_troop_health_bar(pos, troop, color, canvas)

func _widest_status_counter(troop: Dictionary) -> float:
	return troops._widest_status_counter(troop)

func _troop_status_anchor(pos: Vector2, troop: Dictionary) -> Vector2:
	return troops._troop_status_anchor(pos, troop)

func _draw_outlined_text(pos: Vector2, text: String, font_size: int, color: Color = Color("fff7df"), canvas: CanvasItem = null) -> void:
	prims._draw_outlined_text(pos, text, font_size, color, canvas)

func _draw_icon_count(icon_center_x: float, y: float, texture: Texture2D, count: int) -> Vector2:
	return prims._draw_icon_count(icon_center_x, y, texture, count)

func _icon_count_width(count: int) -> float:
	return prims._icon_count_width(count)


func _draw_group_count(pos: Vector2, troop: Dictionary) -> void:
	troops._draw_group_count(pos, troop)


func _draw_fallen_troop(fallen: Dictionary, canvas: CanvasItem = null) -> void:
	troops._draw_fallen_troop(fallen, canvas)


func _draw_troop_death_sprite(character_type: String, facing: String, visual_level: int, center: Vector2, started: float, color: Color, team: String, canvas: CanvasItem = null) -> void:
	troops._draw_troop_death_sprite(character_type, facing, visual_level, center, started, color, team, canvas)


func _troop_death_animation_name(frames: SpriteFrames, facing: String, visual_level: int) -> String:
	return troops._troop_death_animation_name(frames, facing, visual_level)


func _troop_death_sprite_frames(character_type: String) -> SpriteFrames:
	return troops._troop_death_sprite_frames(character_type)


func _draw_character_frame(character_type: String, animation: String, facing: String, center: Vector2, size: Vector2, started: float, color: Color, flip_h: bool, frame_override: int = -1, loop_animation: bool = false, canvas: CanvasItem = null, fps_scale: float = 1.0) -> void:
	prims._draw_character_frame(character_type, animation, facing, center, size, started, color, flip_h, frame_override, loop_animation, canvas, fps_scale)


func _character_frame_size(raw_character_type: String) -> Vector2:
	return prims._character_frame_size(raw_character_type)


func _character_texture(character_type: String, animation: String) -> Texture2D:
	return prims._character_texture(character_type, animation)


func _animation_loops(animation: String) -> bool:
	return prims._animation_loops(animation)


func _direction_row(facing: String, character_type: String = "") -> int:
	return prims._direction_row(facing, character_type)


func _draw_project(project: Dictionary, color: Color, live: bool = false) -> void:
	orders._draw_project(project, color, live)

func _hero_windup(team: String) -> Dictionary:
	return heroes._hero_windup(team)


func _draw_hero_taunts() -> void:
	heroes._draw_hero_taunts()


func _draw_rotated_rect(center: Vector2, size: Vector2, angle: float, color: Color) -> void:
	prims._draw_rotated_rect(center, size, angle, color)

func _draw_action_word(canvas: CanvasItem, anchor: Vector2, text: String, color: Color, alpha: float) -> void:
	orders._draw_action_word(canvas, anchor, text, color, alpha)


func _draw_ritual_action_words(canvas: CanvasItem) -> void:
	orders._draw_ritual_action_words(canvas)

func _draw_ritual_action_word(canvas: CanvasItem, team: String) -> void:
	orders._draw_ritual_action_word(canvas, team)

func _cast_bar_top(team: String) -> float:
	return orders._cast_bar_top(team)

func _draw_world_tag(anchor: Vector2, text: String, color: Color, font_size: int = -1, alpha: float = 1.0, keep_on_screen: bool = false, canvas: CanvasItem = null) -> void:
	orders._draw_world_tag(anchor, text, color, font_size, alpha, keep_on_screen, canvas)


func _draw_order_reveal(canvas: CanvasItem) -> void:
	reveal._draw_order_reveal(canvas)


func _draw_reveal_veil(canvas: CanvasItem, veil: float) -> void:
	reveal._draw_reveal_veil(canvas, veil)

func _reveal_hole_cells() -> Dictionary:
	return reveal._reveal_hole_cells()

func _draw_reveal_entry(canvas: CanvasItem, entry: Dictionary, ea: float, alpha: float, blink: float, plates: Array[Rect2]) -> void:
	reveal._draw_reveal_entry(canvas, entry, ea, alpha, blink, plates)

func _draw_reveal_dashes(canvas: CanvasItem, points: PackedVector2Array, color: Color, progress: float) -> void:
	reveal._draw_reveal_dashes(canvas, points, color, progress)

func _point_along(points: PackedVector2Array, distance: float) -> Vector2:
	return reveal._point_along(points, distance)

func _draw_reveal_label(canvas: CanvasItem, entry: Dictionary, color: Color, hero_pos: Vector2, ea: float, alpha: float, plates: Array[Rect2]) -> void:
	reveal._draw_reveal_label(canvas, entry, color, hero_pos, ea, alpha, plates)

func _rect_hits_any(rect: Rect2, others: Array[Rect2]) -> bool:
	return reveal._rect_hits_any(rect, others)

## _draw_beat_announcement (o número da virada nascendo grande no meio do tabuleiro)…
## ver docs/notas/rendering__match_renderer.md#bloco-6

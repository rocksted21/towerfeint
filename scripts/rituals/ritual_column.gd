extends RefCounted
## ritual_column.gd — O DONO DA COLUNA (2026-09-07).
## ver docs/notas/rituals__ritual_column.md#cabecalho

const TUNING: RitualColumnTuning = preload("res://tuning/ritual_column_tuning.tres")
const BADGE_TUNING: TowerBadgeTuning = preload("res://tuning/tower_badge_tuning.tres")
const PlateMetrics = preload("res://scripts/heroes/hero_plate_metrics.gd")

## Tamanho do viewport de projeto, usado quando a árvore ainda não respondeu
## (harness, primeiro quadro). Bate com display/window/size no project.godot.
const FALLBACK_VIEWPORT := Vector2(960.0, 540.0)


# ───────────────────── DE QUE LADO O BLOCO MORA ─────────────────────

## O bloco palavra+barra fica do lado da torre VIRADO PRO CAMPO — pra dentro do…
## ver docs/notas/rituals__ritual_column.md#block-below
static func block_below(game: Node2D, target: Vector2i) -> bool:
	if target == Vector2i(-1, -1):
		return false
	if not BADGE_TUNING.ritual_block_always_below:
		# Modo antigo, mantido pelo Inspector: o bloco foge do herói.
		return false
	return north_zone(game, target.y)

## A fileira pertence à zona de construção do TOPO?
## ver docs/notas/rituals__ritual_column.md#north-zone
static func north_zone(game: Node2D, row: int) -> bool:
	var rows: Array = game.tower_rows
	if rows.size() >= 4:
		return row <= int(rows[1])
	return row * 2 < int(game.ROWS)


# ───────────────────── ONDE O HERÓI PODE PARAR ─────────────────────

## Custo EXTRA de um herói parar em `cell` pra trabalhar num footprint.
## ver docs/notas/rituals__ritual_column.md#stand-cost
static func stand_cost(game: Node2D, team: String, cell: Vector2i, footprint: Array[Vector2i], target: Vector2i) -> float:
	var cost := off_frame(game, team, cell) * TUNING.off_frame_cost_per_pixel
	if block_below(game, target) and _below_footprint(cell, footprint):
		cost += TUNING.block_side_cost
	# Fora da zona de construção é LANE: tapa a briga. Platô com torre é a
	# reserva, ele sobe na torre vizinha antes de descer pra lane.
	# ver docs/notas/rituals__ritual_column.md#stand-cost-lane
	if not game.tower_system._is_tower_cell(cell):
		cost += TUNING.lane_cell_cost
	elif game.towers.has(cell) or game.tower_footprint_owner.has(cell):
		cost += TUNING.tower_cell_cost
	return cost

## A célula está ABAIXO de todo o corpo da torre? (Não basta olhar a âncora:
## o footprint tem 2 fileiras, ver TowerGeometry._tower_footprint_cells.)
static func _below_footprint(cell: Vector2i, footprint: Array[Vector2i]) -> bool:
	if footprint.is_empty():
		return false
	var lowest := -9999
	for body in footprint:
		lowest = maxi(lowest, body.y)
	return cell.y > lowest


# ───────────────────── O QUADRO DA CÂMERA ─────────────────────

const SCENE_TUNING: InterruptSceneTuning = preload("res://tuning/interrupt_scene_tuning.tres")
## Altura da barra de cast (ver CancelScene.BAR_HEIGHT).
const BAR_HEIGHT := 6.0

## ONDE A CÂMERA DO INTERROMPER MIRA, em Y (2026-09-07).
## ver docs/notas/rituals__ritual_column.md#cancel-focus-y
static func cancel_focus_y(game: Node2D, origin: Vector2, target: Vector2i) -> float:
	var bar_top: float = BADGE_TUNING.ritual_block_below_y if block_below(game, target) else -34.0
	# Uma folga abaixo da barra pros cacos que caem dela (ver
	# CancelScene._draw_shards) não nascerem fora do quadro.
	var bottom: float = origin.y + bar_top + BAR_HEIGHT + SCENE_TUNING.cancel_zoom_lift
	var top: float = origin.y + bar_top
	for team in ["blue", "red"]:
		var cell: Vector2i = game._hero_cell(team)
		var pos: Vector2 = game._cell_to_pos(cell)
		if pos.distance_to(origin) > SCENE_TUNING.cancel_zoom_reach:
			continue
		top = minf(top, hero_span(game, team, cell).x)
	return (top + bottom) * 0.5



## Retângulo do mundo que a câmera de REPOUSO enquadra (ver MatchBootstrap…
## ver docs/notas/rituals__ritual_column.md#field-rect
static func field_rect(game: Node2D) -> Rect2:
	var zoom: Vector2 = game.camera_base_zoom
	if zoom.x <= 0.001 or zoom.y <= 0.001:
		zoom = Vector2.ONE
	var size := FALLBACK_VIEWPORT
	var viewport := game.get_viewport()
	if viewport != null:
		var visible: Vector2 = viewport.get_visible_rect().size
		if visible.x > 1.0 and visible.y > 1.0:
			size = visible
	var half := Vector2(size.x / zoom.x, size.y / zoom.y) * 0.5
	return Rect2(game.camera_base_position - half, half * 2.0)

## Quantos pixels da PLACA do herói ficariam acima da borda de cima do quadro se ele…
## ver docs/notas/rituals__ritual_column.md#off-frame
static func off_frame(game: Node2D, team: String, cell: Vector2i) -> float:
	var frame := field_rect(game)
	var span := hero_span(game, team, cell)
	return maxf((frame.position.y + TUNING.frame_margin) - span.x, 0.0)

## (topo, base) em Y que o herói ocupa parado em `cell` — mas só do que PRECISA caber…
## ver docs/notas/rituals__ritual_column.md#hero-span
static func hero_span(game: Node2D, team: String, cell: Vector2i) -> Vector2:
	var center_y: float = PlateMetrics.hero_center_y(game, cell)
	var draw_height: float = _hero_draw_height(game, team)
	var reach: float = PlateMetrics.info_reach(game, team, draw_height) - PlateMetrics.plate_air()
	return Vector2(center_y - reach, center_y + draw_height * 0.5)

static func _hero_draw_height(game: Node2D, team: String) -> float:
	var renderer = game.renderer
	if renderer == null:
		return 48.0
	var hero_id: String = str(MatchConfig.player_hero if team == "blue" else MatchConfig.ai_hero)
	var size: Vector2 = renderer.HERO_DRAW_SIZE.get(hero_id, renderer.HERO_DRAW_SIZE_DEFAULT)
	return size.y


## ─────────── DUAS PLACAS NÃO SE COBREM (2026-09-07) ─────────── Quanto a placa deste…
## ver docs/notas/rituals__ritual_column.md#plate-shove
static func plate_shove(game: Node2D, team: String, my_top: float) -> float:
	var other := "red" if team == "blue" else "blue"
	var my_half: float = PlateMetrics.plate_half_width(game, team)
	var other_half: float = PlateMetrics.plate_half_width(game, other)
	if my_half <= 0.0 or other_half <= 0.0:
		return 0.0
	# ALTURA PRIMEIRO: placas em fileiras diferentes não brigam por espaço
	# nenhum, e empurrar ali seria a placa fugindo de um vizinho que ela nem
	# encosta.
	var other_top: float = PlateMetrics.hero_center_y(game, game._hero_cell(other)) - PlateMetrics.info_reach(game, other, _hero_draw_height(game, other))
	var box: float = PlateMetrics.reserved_pip_height(game, team)
	if absf(my_top - other_top) >= box:
		return 0.0
	var my_x: float = HeroMotion.draw_pos(game, team).x
	var other_x: float = HeroMotion.draw_pos(game, other).x
	var need: float = my_half + other_half + TUNING.plate_gap
	var dx: float = other_x - my_x
	var overlap: float = need - absf(dx)
	if overlap <= 0.0:
		return 0.0
	# Empatados na mesma coluna (raro, mas acontece na largada): cada um foge
	# pro próprio lado do mapa, senão os dois iriam pro mesmo.
	var away: float = -signf(dx) if absf(dx) > 0.01 else (-1.0 if team == "blue" else 1.0)
	return away * overlap * 0.5

## Quanto a placa precisa DESCER pra não nascer cortada na borda de cima da tela…
## ver docs/notas/rituals__ritual_column.md#plate-pull
static func plate_pull(game: Node2D, plate_top: float, air: float) -> float:
	if not TUNING.plate_frame_guard or air <= 0.0:
		return 0.0
	var limit: float = field_rect(game).position.y + TUNING.plate_frame_margin
	return clampf(limit - plate_top, 0.0, air)

extends Node2D
## Camada dos selos do PÉ da torre — identidade (ícone da variante + pips de
## nível) e buffs (ícone + número), ver scripts/rendering/tower_base_badges.gd.
## ver docs/notas/tower_badge_layer.md#cabecalho

var match_node: Node2D = null
## Foco, selos e avisos de torre podem pulsar; sem nenhum deles esta camada
## não tem pixels dinâmicos. O redraw central ainda existe para outras camadas,
## mas não precisa mais acordar esta em toda a partida.
var _was_active := false


func _process(_delta: float) -> void:
	if match_node == null:
		return
	var profiler: MatchLoopProfiler = match_node.match_loop.prof if MatchLoopProfiler.active and match_node.match_loop != null else null
	var started_usec: int = profiler.now() if profiler != null else 0
	var active: bool = _needs_redraw()
	if active or _was_active:
		queue_redraw()
	_was_active = active
	if profiler != null:
		profiler.add("layer:tower_dynamic_badges_process", started_usec)


func _needs_redraw() -> bool:
	if match_node.game_over:
		return false
	if match_node.renderer._tower_badge_focus_cell() != Vector2i(-1, -1):
		return true
	if not match_node.disabled_towers.is_empty() or not match_node.arcane_surto_pending.is_empty():
		return true
	if match_node.arcane_blackout_beats > 0:
		return true
	if match_node.order_sealed and not match_node.queued_order.is_empty():
		return true
	# O marcador do apagão também pulsa durante sua janela de aviso.
	return match_node.blackout_turns_left <= match_node.BLACKOUT_WARNING_TURNS

func _draw() -> void:
	if match_node == null:
		return
	var profiler: MatchLoopProfiler = match_node.match_loop.prof if MatchLoopProfiler.active and match_node.match_loop != null else null
	var started_usec: int = profiler.now() if profiler != null else 0
	match_node.renderer._draw_focused_tower_badges(self)
	match_node.renderer._draw_sealed_tower_marks(self)
	match_node.renderer._draw_premeditated_order_marker(self)
	# A marcha tracejada da torre em ritual SAIU daqui em 2026-09-07: ela é marcação de…
	# ver docs/notas/tower_badge_layer.md#bloco-2
	match_node.renderer._draw_blackout_marker(self)
	if profiler != null:
		profiler.add("layer:tower_dynamic_badges_draw", started_usec)

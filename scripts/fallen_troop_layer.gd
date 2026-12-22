extends Node2D
## Camada só pra animação de morte das tropas (ver z_index no _ready de
## arcane_feint_match.gd) — mesmo truque do hero_layer.gd/world_alert_overlay.gd:
## um CanvasItem à parte com z_index mais alto, porque a tropa que já morreu
## não tem mais nó de corpo de verdade (removido, ver troop_movement.gd/
## _queue_troop_death) — sem esta camada, o desenho caía em game._draw(),
## ver docs/notas/fallen_troop_layer.md#cabecalho

var match_node: Node2D = null
## A morte é animada enquanto existe uma entrada viva em fallen_troops. Fora
## desse intervalo esta camada está vazia; pedir redraw dela pelo loop central
## em todo frame só limpa/desenha um canvas sem conteúdo.
var _was_active := false


func _process(_delta: float) -> void:
	if match_node == null:
		return
	var profiler: MatchLoopProfiler = match_node.match_loop.prof if MatchLoopProfiler.active and match_node.match_loop != null else null
	var started_usec: int = profiler.now() if profiler != null else 0
	var active: bool = not match_node.fallen_troops.is_empty()
	if active or _was_active:
		queue_redraw()
	_was_active = active
	if profiler != null:
		profiler.add("layer:fallen_troops_process", started_usec)

func _draw() -> void:
	if match_node == null:
		return
	var profiler: MatchLoopProfiler = match_node.match_loop.prof if MatchLoopProfiler.active and match_node.match_loop != null else null
	var started_usec: int = profiler.now() if profiler != null else 0
	for fallen in match_node.fallen_troops:
		match_node.renderer._draw_fallen_troop(fallen, self)
	if profiler != null:
		profiler.add("layer:fallen_troops_draw", started_usec)

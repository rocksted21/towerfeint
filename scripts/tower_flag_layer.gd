extends Node2D
## Camada da MARCA DE POSSE da relíquia neutra/capturada — hoje o selo
## redondo de TowerHintChips.draw_capture_hint. A bandeirinha que dava nome a
## esta camada (mastro + pano) foi removida em 2026-09-05 e virou esse selo. Mesmo motivo das
## outras camadas do projeto (tower_badge_layer.gd, hero_layer.gd,
## world_alert_overlay.gd): draw_line/draw_colored_polygon desenham no
## ver docs/notas/tower_flag_layer.md#cabecalho

var match_node: Node2D = null

## SAI DA FRENTE DA CENA DO INTERROMPER (2026-09-05).
## ver docs/notas/tower_flag_layer.md#flag-min-alpha
const FLAG_MIN_ALPHA := 0.12
var _stage_hide := StageHide.new()

func _process(_delta: float) -> void:
	if match_node == null:
		return
	var profiler: MatchLoopProfiler = match_node.match_loop.prof if MatchLoopProfiler.active and match_node.match_loop != null else null
	var started_usec: int = profiler.now() if profiler != null else 0
	var hidden: float = _stage_hide.tick(CancelScene.stage_active(match_node), CancelScene.plate_hide_seconds())
	var alpha: float = lerpf(1.0, FLAG_MIN_ALPHA, hidden)
	if not is_equal_approx(modulate.a, alpha):
		modulate.a = alpha
		queue_redraw()
	if profiler != null:
		profiler.add("layer:tower_flag_process", started_usec)

func _draw() -> void:
	if match_node == null:
		return
	var profiler: MatchLoopProfiler = match_node.match_loop.prof if MatchLoopProfiler.active and match_node.match_loop != null else null
	var started_usec: int = profiler.now() if profiler != null else 0
	match_node.renderer._draw_forge_capture_hint(self)
	match_node.renderer._draw_first_tower_upgrade_hint(self)
	if profiler != null:
		profiler.add("layer:tower_flag_draw", started_usec)

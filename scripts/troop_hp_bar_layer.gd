extends Node2D
## Camada só das barras de vida das tropas (ver
## MatchRenderer._draw_all_troop_health_bars / _draw_troop_health_bar).
## Mesmo motivo das outras camadas do projeto (tower_badge_layer.gd,
## hero_layer.gd): draw_rect desenha no CanvasItem do NÓ que chama, e o _draw()
## do tabuleiro tem z_index -1 — a barra saía atrás da arte da torre (z_index 1)
## ver docs/notas/troop_hp_bar_layer.md#cabecalho

var match_node: Node2D = null
var _since_redraw := 0.0
var _was_active := false


func _process(delta: float) -> void:
	if match_node == null:
		return
	var active: bool = not match_node.troops.is_empty()
	if not active:
		if _was_active:
			queue_redraw()
		_was_active = false
		_since_redraw = 0.0
		return
	_was_active = true
	var interval: float = _redraw_interval()
	if interval <= 0.0:
		queue_redraw()
		return
	_since_redraw += delta
	if _since_redraw >= interval:
		_since_redraw = 0.0
		queue_redraw()


## Em qualidade normal a barra acompanha cada quadro. Quando o governador já
## detectou um aparelho em dificuldade, ler HP continua importante, mas 15/10
## atualizações por segundo são mais legíveis que travar o jogo inteiro.
func _redraw_interval() -> float:
	match PerformanceGovernor.quality_level:
		1: return 1.0 / 15.0
		2: return 1.0 / 10.0
		_: return 0.0

func _draw() -> void:
	if match_node == null:
		return
	var profiler: MatchLoopProfiler = match_node.match_loop.prof if MatchLoopProfiler.active and match_node.match_loop != null else null
	var started_usec: int = profiler.now() if profiler != null else 0
	match_node.renderer._draw_all_troop_health_bars(self)
	WarHeroCrown.draw_all(match_node, self)
	ForgeBlessingIcon.draw_all(match_node, self)
	if profiler != null:
		profiler.add("layer:troop_hp_bars_draw", started_usec)

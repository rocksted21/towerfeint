extends Node2D
## damage_number_layer.gd — camada só dos números de dano (ver
## scripts/troops/damage_numbers.gd). Existe pelo mesmo motivo de
## troop_hp_bar_layer.gd / world_alert_overlay.gd: draw_string desenha no
## CanvasItem do NÓ que chama, e o número precisa ficar por cima de torre,
## tropa e aviso — z_index 11, o teto do tabuleiro.
## ver docs/notas/troops__damage_numbers.md#camada

var match_node: Node2D = null
var _was_active := false


func _process(delta: float) -> void:
	if match_node == null or match_node.damage_numbers == null:
		return
	var profiler: MatchLoopProfiler = match_node.match_loop.prof if MatchLoopProfiler.active and match_node.match_loop != null else null
	var started_usec: int = profiler.now() if profiler != null else 0
	# Tempo do MUNDO: com o mundo congelado (interromper, menu) o delta é zero e
	# o número fica parado no ar — que é a leitura certa, ele é parte da cena.
	match_node.damage_numbers.update(delta)
	var active: bool = match_node.damage_numbers.has_any()
	if active or _was_active:
		queue_redraw()
	_was_active = active
	if profiler != null:
		profiler.add("layer:damage_numbers_process", started_usec)


func _draw() -> void:
	if match_node == null or match_node.damage_numbers == null:
		return
	var profiler: MatchLoopProfiler = match_node.match_loop.prof if MatchLoopProfiler.active and match_node.match_loop != null else null
	var started_usec: int = profiler.now() if profiler != null else 0
	match_node.damage_numbers.draw(self)
	if profiler != null:
		profiler.add("layer:damage_numbers_draw", started_usec)

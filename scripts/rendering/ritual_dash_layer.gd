extends Node2D
class_name RitualDashLayer
## ritual_dash_layer.gd — a MARCHA TRACEJADA em volta da torre em ritual
## ("Construindo"/"Evoluindo"), numa camada só dela, DEBAIXO das torres.
## ver docs/notas/rendering__ritual_dash_layer.md#cabecalho

var match_node: Node2D = null
## O tracejado existe apenas durante um ritual. Assim como a camada de mira,
## ele atualiza sozinho enquanto anima e redesenha uma última vez ao desaparecer.
var _was_active := false


func _process(_delta: float) -> void:
	if match_node == null:
		return
	var active: bool = not match_node.blue_project.is_empty() or not match_node.red_project.is_empty() \
		or not match_node.blue_paused_project.is_empty() or not match_node.red_paused_project.is_empty()
	if active or _was_active:
		queue_redraw()
	_was_active = active


func _draw() -> void:
	if match_node == null:
		return
	match_node.renderer._draw_ritual_footprint_dashes(self)

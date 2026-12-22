extends Node2D
## Metade da HeroLayer (ver hero_layer.gd), uma por time — canvas PRÓPRIO
## pra poder carregar um ShaderMaterial de contorno com a cor certa (azul ou
## vermelho) sem misturar as duas no mesmo _draw() (um CanvasItem só tem UM
## material, não dá pra trocar cor no meio do desenho). Ver shaders/
## hero_outline.gdshader.
## ver docs/notas/hero_outline_layer.md#cabecalho

var match_node: Node2D = null
var team := "blue"

func _draw() -> void:
	if match_node == null:
		return
	# Posição INTERPOLADA, não a da célula: o passo de 32px de uma vez era o
	# que deixava a sombra projetada saltando (ver scripts/heroes/
	# hero_motion.gd). A célula segue sendo a verdade de regra.
	match_node.renderer._draw_hero(team, HeroMotion.draw_pos(match_node, team), self)

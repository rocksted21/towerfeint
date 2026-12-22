extends Node2D
## AttributeCell.tscn — objeto da célula de atributo no mapa (GAME_DESIGN.md
## §9.2.1, 2026-08-28). O resto da cena é pura arte editável no editor (o
## usuário troca os tiles/instâncias de cada nó Icon* livremente); este
## script só cuida de UMA coisa: tocar em loop a animação de corrida do
## Swordsman1a3 que foi colocado dentro de "IconVelocidade" — sem isso ele
## ver docs/notas/events__attribute_cell.md#cabecalho
func _ready() -> void:
	var sprite := get_node_or_null("IconVelocidade/Swordsman1a3/AnimatedSprite2D") as AnimatedSprite2D
	if sprite != null:
		sprite.play("run_side_lvl1")

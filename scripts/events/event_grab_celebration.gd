extends Node2D
class_name EventGrabCelebration
## event_grab_celebration.gd — a ARTE que surge acima da cabeça do herói quando
## ele conquista um evento de mapa (2026-09-05, pedido do usuário: "todos os
## eventos conquistados vão surgir algo em cima da cabeça com a arte que vou
## colocar — fica padrão").
## ver docs/notas/events__event_grab_celebration.md#cabecalho
const NODE_FOR_KEY := {
	"gold": "IconGold",
	"wave": "IconWave",
	"forca": "IconForca",
	"defesa": "IconDefesa",
	"velocidade": "IconVelocidade",
	"blackout": "IconBlackout",
	"tower_1": "IconTower1",
	"tower_2": "IconTower2",
}

## Liga só o filho do prêmio conquistado.
## ver docs/notas/events__event_grab_celebration.md#show-for
func show_for(prize_key: String) -> void:
	var wanted: String = str(NODE_FOR_KEY.get(prize_key, ""))
	for child in get_children():
		if child is CanvasItem:
			child.visible = child.name == wanted

extends Node2D
## Versão 2 da rajada de spawn da Célula de Atributo — pedido do usuário
## (2026-08-28): reproduzir a explosão da Estrela da Morte só com
## CPUParticles2D, sem shader. Três camadas, todas one-shot:
## ver docs/notas/effects__attribute_cell_spawn_fx2.md#cabecalho

@onready var _clarao: CPUParticles2D = $Clarao
@onready var _anel: CPUParticles2D = $AnelDeChoque
@onready var _estilhacos: CPUParticles2D = $Estilhacos

## Folga depois da partícula mais longa (Estilhacos, 1.1s + randomness).
const VIDA_TOTAL := 1.8

## Mesma assinatura da versão 1, pra ser plug-and-play. Tinge só o anel:
## o clarão e os estilhaços são fogo, tingir de roxo mataria a leitura.
func apply(color: Color) -> void:
	if _anel != null:
		_anel.color = Color(color.r, color.g, color.b, _anel.color.a)

func replay() -> void:
	for p in [_clarao, _anel, _estilhacos]:
		if p != null:
			p.restart()

func _ready() -> void:
	replay()
	await get_tree().create_timer(VIDA_TOTAL).timeout
	queue_free()

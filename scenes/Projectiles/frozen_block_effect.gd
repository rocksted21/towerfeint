extends Node2D

## Bloco de gelo (placeholder ColorRect — pedido do usuário 2026-08-22:
## "cria um colorrect qualquer lá que eu vou fazer bonito depois") pra
## tropa "presa" depois do empurrão do Míssil Arcano do Lich (ver
## "knockback_started"/status "preso" em troop_system.gd). Reparentado no
## nó visual da tropa (ver game._attach_frozen_block_effect), fica colado
## nela e se autodestrói sozinho depois de `duration`.

@export var duration := 1.0

func _ready() -> void:
	await get_tree().create_timer(duration).timeout
	queue_free()

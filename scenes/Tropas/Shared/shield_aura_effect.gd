extends Node2D

## Escudo (ícone "shield", ver troop_combat.gd _apply_armor_defense/
## _strip_shield_buff) pendurado no corpo de quem está protegido — pedido do
## usuário 2026-08-27, mesmo padrão do BurningEffect (ver burning_effect.gd):
## fica grudado enquanto o buff durar e só o dono do escudo manda apagar
## (extinguish()), não é um estouro por tempo.
##
## Visual: sprite animado (FX/shield4, 20 frames) em vez de partículas — o
## usuário trocou a primeira versão (partículas Kenney em anel) por essa
## animação pronta, achou melhor visualmente.

@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	_sprite.play("default")

## Some: para a animação e libera o nó. Sem fade — ao contrário do fogo (que
## tinha partículas no ar terminando de subir), aqui não tem nada pendente
## pra esperar.
func extinguish() -> void:
	queue_free()

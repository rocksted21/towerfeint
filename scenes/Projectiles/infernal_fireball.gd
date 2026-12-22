extends Node2D
## Bola de fogo da Torre Infernal de Alcance — sprite do pack fire-magic-effects
## no lugar do sopro de partículas (2026-09-17). Voa em linha reta pro alvo e
## estoura ao chegar. Quem move é quem instancia (InfernalTower no host,
## NetVfxReplay no cliente); este nó só cuida da animação e de se apagar.
## ver docs/notas/projectiles__infernal_fireball.md

const TUNING: InfernalFireballTuning = preload("res://tuning/infernal_fireball_tuning.tres")

## Deslocamento que põe a CABEÇA da bola no ponto do nó (a arte tem cauda à esquerda).
@export var flight_offset := Vector2(-21, -4)
## Deslocamento que centraliza o estouro no ponto de chegada.
@export var burst_offset := Vector2(-3, -2)

var level := 1

@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	# Lidos pelo NetVfxReplay depois do add_child: voo reto no tempo do tuning.
	set_meta("flight_style", "straight")
	set_meta("travel_time", TUNING.travel_time)
	scale = Vector2.ONE * TUNING.scale_for(level)
	_sprite.offset = flight_offset
	_sprite.play("voo")
	await get_tree().create_timer(TUNING.travel_time).timeout
	if not is_instance_valid(_sprite):
		return
	# Estouro sempre em pé, não importa pra onde a bola voava.
	_sprite.rotation = -rotation
	_sprite.offset = burst_offset
	_sprite.play("estouro")
	await _sprite.animation_finished
	queue_free()

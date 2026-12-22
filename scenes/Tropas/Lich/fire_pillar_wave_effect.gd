extends Node2D

## Onda de Fogo em 3 passos do Lich (ver _fire_lich_fire_pillar em
## troop_abilities.gd) — mesmo padrão da Onda Gama do Gnoll de Pedra
## (gamma_wave_effect.gd): 3 anéis de fogo (ExplosaoFogo, ver
## explosao_fogo.gd) estouram em sequência avançando da posição do Lich até
## o alcance real dele, como se a chama fosse engolindo a rota inteira. Sem
## dano — o dano/queimadura já foi resolvido na hora em troop_abilities.gd,
## isto é só a onda visual. Se autodestrói sozinha. Era a Onda de Gelo
## (2026-08-22), recolorida pra fogo 2026-08-27.

const EXPLOSAO_FOGO_SCENE := preload("res://scenes/Projectiles/ExplosaoFogo.tscn")
const STEP_COUNT := 3
## Alcance real do Lich em pixels (range 2.0 grids * CELL 32px, ver
## troop_registry.gd/arcane_feint_match.gd) — os 3 passos cobrem essa
## distância inteira, não um valor inventado.
const WAVE_MAX_DISTANCE := 64.0
const STEP_STAGGER := 0.15

## Sentido da onda: +1.0 rumo à direita (time azul), -1.0 rumo à esquerda
## (time vermelho). Setado por quem instancia ANTES do add_child (mesma
## convenção de gamma_wave_effect.gd).
var direction_x := 1.0

func _ready() -> void:
	for step_index in STEP_COUNT:
		_spawn_step(step_index)
		if step_index < STEP_COUNT - 1:
			await get_tree().create_timer(STEP_STAGGER).timeout
	await get_tree().create_timer(0.4).timeout
	queue_free()

func _spawn_step(step_index: int) -> void:
	var progress := float(step_index + 1) / float(STEP_COUNT)
	var forward: float = WAVE_MAX_DISTANCE * progress * direction_x
	var ring := EXPLOSAO_FOGO_SCENE.instantiate() as Node2D
	if ring == null:
		return
	add_child(ring)
	ring.position = Vector2(forward, 0.0)

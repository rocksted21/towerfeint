extends Resource
class_name TurnZeroPool
## turn_zero_pool.gd — os DOIS rolos do caça-níquel do TURNO ZERO, 2026-09-03.
## Instância padrão em res://tuning/turn_zero_pool.tres.
## ver docs/notas/match__turn_zero__turn_zero_pool.md#cabecalho

## O rolo da ESQUERDA. Uma entrada = a torre neutra daquela partida.
@export var neutral_towers: Array[Resource] = []

## O rolo da DIREITA. Uma entrada = o evento daquela partida. Adicionar o BAÚ
## ou a PROFANAÇÃO no futuro é acrescentar uma entrada aqui (e ensinar o id
## novo a quem liga o sistema — ver TurnZeroEntry.id).
@export var events: Array[Resource] = []

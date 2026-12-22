extends Resource
class_name HeroFieldTuning
## hero_field_tuning.gd — os números do HERÓI EM CAMPO (ver scripts/match/hero_field.gd).
## Instância em res://tuning/hero_field_tuning.tres.
## ver docs/notas/match__hero_field.md#cabecalho

## A chave do modo inteiro. Ligada: INTERROMPER e MENTIR dormem, a obra sobe
## sozinha e o herói desce pra lane em todo combate. Desligada: o jogo de antes.
@export var enabled: bool = false

## Viradas que o herói fica fora depois de morrer em campo.
@export_range(0, 5, 1) var down_beats: int = 1

## Segundos de combate antes de ele descer — tempo pras tropas nascerem e a
## faixa mais cheia de inimigo existir de verdade.
@export_range(0.0, 5.0, 0.1) var deploy_delay_seconds: float = 1.2

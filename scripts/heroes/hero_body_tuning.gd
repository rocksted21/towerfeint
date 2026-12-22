extends Resource
class_name HeroBodyTuning
## hero_body_tuning.gd — O HERÓI COMO CORPO: o tamanho dele em campo e a força
## com que ele mexe com as tropas que estão no caminho. Resource editável pelo
## Inspector (regra da casa), instância padrão em
## res://tuning/hero_body_tuning.tres.
## ver docs/notas/heroes__hero_body_tuning.md#cabecalho

## Desliga tudo (volta ao herói fantasma, que as tropas atravessam).
@export var enabled := true

## ─────────────────────── O TAMANHO DO CORPO ─────────────────────── Meia-largura do…
## ver docs/notas/heroes__hero_body_tuning.md#radius-cells
@export var radius_cells := 0.75
## Meia-altura do corpo em FILEIRAS. Acima disto a tropa passa de lado sem
## encostar (a altura de um corpo é ~0.55, ver TroopMovement.BODY_ROW_HEIGHT).
@export var radius_rows := 0.7

## ─────────────────────── A FORÇA ─────────────────────── Herói ANDANDO: fileiras por…
## ver docs/notas/heroes__hero_body_tuning.md#shove-speed-rows
@export var shove_speed_rows := 2.2
## Herói PARADO (construindo, castando, esperando): fileiras por segundo que a
## tropa escorrega pra contornar. Mais lento de propósito — é um desvio, não um
## tranco.
@export var step_aside_speed_rows := 1.3

## O empurrão do herói ANDANDO alcança também quem está em combate.
## ver docs/notas/heroes__hero_body_tuning.md#shove-reaches-fighters
@export var shove_reaches_fighters := true

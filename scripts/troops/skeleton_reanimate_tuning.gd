extends Resource
class_name SkeletonReanimateTuning
## skeleton_reanimate_tuning.gd — números da Reanimação dos Ossos Amaldiçoados
## (ver skeleton_reanimate.gd), num Resource editável pelo Inspector em vez de
## const espalhada pelo script (regra do projeto: valor de tuning vira .tres —
## mesmo padrão de TroopVisualTuning / ComebackLaneTuning).
## Instância padrão em res://tuning/skeleton_reanimate_tuning.tres, carregada
## ver docs/notas/troops__skeleton_reanimate_tuning.md#cabecalho

## Chance (0..1) de um Osso Amaldiçoado comum se reerguer ao morrer.
## ver docs/notas/troops__skeleton_reanimate_tuning.md#bloco-2
@export_range(0.0, 1.0, 0.05) var revive_chance: float = 0.35

## A partir deste visual_level o Osso é o REI ESQUELETO (coroa) e usa…
## ver docs/notas/troops__skeleton_reanimate_tuning.md#bloco-3
@export_range(1, 3, 1) var king_level: int = 3

## Chance de reerguer quando quem morreu é o Rei Esqueleto. Mais alta: o Rei
## É o motivo de evoluir a torre até 3.
@export_range(0.0, 1.0, 0.05) var king_revive_chance: float = 0.75

## Fração da vida cheia com que o Osso volta. Meia vida = ele volta pra
## atrapalhar mais uma troca de golpes, não pra reabrir a linha inteira.
@export_range(0.05, 1.0, 0.05) var revive_hp_ratio: float = 0.5

## Segundos que o cadáver fica caído ANTES de começar a se reerguer — é o "corpo…
## ver docs/notas/troops__skeleton_reanimate_tuning.md#bloco-4
@export_range(0.0, 3.0, 0.1) var rise_delay: float = 0.8

## SACUDIDA do cadáver durante o rise_delay (ver MatchRenderer._draw_fallen_troop): o…
## ver docs/notas/troops__skeleton_reanimate_tuning.md#bloco-5
@export_range(0.0, 12.0, 0.5) var shake_amplitude: float = 3.5
## Quão rápido vai-e-volta (radianos/s dentro do seno).
@export_range(1.0, 60.0, 1.0) var shake_frequency: float = 28.0

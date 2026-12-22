extends Resource
class_name BuildFocusTuning
## build_focus_tuning.gd — os números do FOCO NA ZONA DE CONSTRUÇÃO
## (2026-09-08).
## ver docs/notas/rendering__build_focus_tuning.md#cabecalho

## Liga/desliga o efeito inteiro. Desligado, a fase de decisão volta a ser o
## campo todo aceso como era antes de 2026-09-08.
@export var enabled: bool = true

## O tint da LANE DE COMBATE (o chão pintado por onde as tropas marcham) na fase de…
## ver docs/notas/rendering__build_focus_tuning.md#lane-tint
@export var lane_tint: Color = Color(0.46, 0.46, 0.58, 1.0)

## O tint das TROPAS (corpos, corpos caídos e barras de vida).
## ver docs/notas/rendering__build_focus_tuning.md#troop-tint
@export var troop_tint: Color = Color(0.62, 0.62, 0.72, 1.0)

## Tint neutro da lane fora da fase de construção; mantém a arte original.
## ver docs/notas/rendering__build_focus_tuning.md#combat-tint
@export var combat_lane_tint: Color = Color.WHITE

## Tint neutro das tropas fora da fase de construção.
@export var combat_troop_tint: Color = Color(1.0, 1.0, 1.0, 1.0)

## Quanto tempo a sombra leva pra entrar quando a janela de decisão abre.
@export_range(0.0, 2.0, 0.05) var fade_in_seconds: float = 0.35

## E pra sair quando o combate volta. Mais rápido que a entrada: o combate
## começa junto e o campo tem que estar aceso quando a primeira tropa anda.
@export_range(0.0, 2.0, 0.05) var fade_out_seconds: float = 0.22

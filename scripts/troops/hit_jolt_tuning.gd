extends Resource
class_name HitJoltTuning
## hit_jolt_tuning.gd — números do TRANCO de quem leva projétil de torre (ver
## scripts/troops/troop_hit_jolt.gd). Instância padrão em
## res://tuning/hit_jolt_tuning.tres.
## ver docs/notas/troops__troop_hit_jolt.md#cabecalho

## Desliga o tranco inteiro (compara com/sem num playtest).
@export var enabled: bool = true

## Quantos px o corpo é empurrado pra LONGE da torre no pico.
@export var knockback_px: float = 3.0

## Segundos até chegar no pico do empurrão (ida rápida).
@export var push_seconds: float = 0.04

## Segundos totais do tranco (ida + volta + tremida).
@export var duration: float = 0.2

## Amplitude (px) da tremida perpendicular ao empurrão; some até o fim.
@export var shake_px: float = 1.0

## Vibrações por segundo da tremida.
@export var shake_hz: float = 28.0

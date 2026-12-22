extends Resource
class_name ObraAndaimeTuning
## obra_andaime_tuning.gd — os números do ANDAIME que substitui a torre
## subindo (ver scripts/effects/obra_andaime.gd). Instância em
## res://tuning/obra_andaime_tuning.tres.
## ver docs/notas/effects__obra_andaime_tuning.md#cabecalho

## Desligado = volta a torre crescendo de antes (comparar lado a lado).
@export var enabled: bool = true
## Os 4 filmes (martelando/desabando × largo/estreito). A velocidade de cada
## um se ajusta no painel do SpriteFrames.
@export var frames: SpriteFrames = preload("res://scenes/effects/obra/andaime_frames.tres")

@export_group("Queda")
## Quanto a pilha de tábuas fica parada depois do último quadro.
@export_range(0.0, 2.0, 0.05) var pile_hold_seconds: float = 0.6
## Quanto a pilha leva pra sumir.
@export_range(0.0, 1.0, 0.05) var fade_seconds: float = 0.35

@export_group("Cancelamento")
## Multiplica o tremor da preparação (game.CANCEL_WINDUP_SHAKE) no andaime.
@export_range(0.0, 4.0, 0.1) var windup_shake_scale: float = 1.0
## Clarão da piscada e do golpe: 0 = sem clarão, 2 = quase branco.
@export_range(0.0, 4.0, 0.1) var flash_boost: float = 1.6

@export_group("Posição")
## Ajuste fino, em pixels, do andaime de 64 (alcance e especial).
@export var offset_largo: Vector2 = Vector2.ZERO
## Ajuste fino, em pixels, do andaime estreito 32×64 (as duas melee).
@export var offset_estreito: Vector2 = Vector2.ZERO

@export_group("Ícone do tipo de torre")
## Onde o ícone senta a partir do MEIO do andaime de 64 (+Y desce).
@export var type_icon_offset_largo: Vector2 = Vector2(0, 5)
## Mesmo ajuste no andaime estreito.
@export var type_icon_offset_estreito: Vector2 = Vector2(0, 2)

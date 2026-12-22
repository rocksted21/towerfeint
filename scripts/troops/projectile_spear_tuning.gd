extends Resource
class_name ProjectileSpearTuning
## projectile_spear_tuning.gd — tuning do TEATRO da lança do Caçador Orc no
## ar (ver projectile_spear.gd), num Resource editável pelo Inspector sem
## mexer em código (regra do projeto, mesmo padrão de TroopVisualTuning).
## Instância padrão em res://tuning/projectile_spear_tuning.tres.
## ver docs/notas/troops__projectile_spear_tuning.md#cabecalho

## Orientação BASE da arte em relação ao nó raiz (que já chega travado na direção do…
## ver docs/notas/troops__projectile_spear_tuning.md#art-forward-offset-rad
@export var art_forward_offset_rad: float = -1.5707964

## Amplitude do chacoalho da ponta durante o voo, em radianos — pequeno
## demais fica rígido, grande demais volta a parecer cambalhota (era o
## problema original). ~0.12 rad (~7°) lê como "vibrando no ar", não girando.
@export var wobble_amplitude_rad: float = 0.12
## Velocidade do chacoalho, em ciclos por segundo — não depende do tempo de
## voo (o script não sabe quanto vai durar), só oscila no lugar.
@export var wobble_frequency_hz: float = 9.0

## Esticada da arte no eixo de voo NO INSTANTE do impacto (1.0 = tamanho
## normal, >1 = esticada) — dá a sensação de "aceleração final" batendo,
## desincha de volta ao normal enquanto crava/vibra. Ver play_impact().
@export var impact_stretch_scale: float = 1.3
@export var impact_stretch_duration: float = 0.07

## Cravada: depois de "chegar", a lança para de vez (rastro corta) e vibra no lugar…
## ver docs/notas/troops__projectile_spear_tuning.md#embed-shake-amplitude-rad
@export var embed_shake_amplitude_rad: float = 0.35
@export var embed_shake_frequency: float = 40.0
@export var embed_hold_duration: float = 0.16

## Quanto tempo a lança fica VISIVELMENTE CRAVADA no inimigo (seguindo o corpo dele…
## ver docs/notas/troops__projectile_spear_tuning.md#stuck-duration
@export var stuck_duration: float = 2.0
@export var embed_fade_duration: float = 0.14

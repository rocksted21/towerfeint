extends Resource
class_name InfernalHandChargeTuning
## infernal_hand_charge_tuning.gd — tuning da cerimônia das mãos da Torre
## Infernal Alcance (ver infernal_hand_charge.gd e InfernalTower._infernal_
## imp_fire), num Resource editável pelo Inspector (regra do projeto: valor
## de ajuste vira .tres, não const espalhada pelo script).
## Instância padrão em res://tuning/infernal_hand_charge_tuning.tres.
## ver docs/notas/effects__infernal_hand_charge_tuning.md#cabecalho

## Quanto tempo as duas brasas levam da mão até o Centro.
## ver docs/notas/effects__infernal_hand_charge_tuning.md#converge-duration
@export var converge_duration: float = 0.1

## A PAUSA entre o estouro no Centro e o sopro sair (pedido do usuário 2026-09-05…
## ver docs/notas/effects__infernal_hand_charge_tuning.md#flash-to-breath-delay
@export var flash_to_breath_delay: float = 0.06

## Quanto as brasas "arqueiam" pro lado no caminho até o Centro, em pixels, por nível…
## ver docs/notas/effects__infernal_hand_charge_tuning.md#swirl-px-by-level
@export var swirl_px_by_level: PackedFloat32Array = PackedFloat32Array([0.0, 4.0, 8.0])

## Tamanho de cada brasa (multiplicador da escala do nó), por nível.
@export var ember_scale_by_level: PackedFloat32Array = PackedFloat32Array([0.85, 1.1, 1.35])

## Tamanho do clarão do estouro no Centro (multiplicador), por nível — o
## "ponto de energia" de onde o sopro sai.
@export var flash_scale_by_level: PackedFloat32Array = PackedFloat32Array([0.9, 1.2, 1.55])

## Quantas fagulhas o estouro do Centro cospe pra fora, por nível.
@export var burst_amount_by_level: PackedInt32Array = PackedInt32Array([8, 14, 22])

## Quanto tempo o clarão do Centro leva pra crescer e sumir. Roda EM CIMA do
## sopro (o sopro nasce no mesmo instante em que o clarão começa), então
## passar de ~0.2 só deixa o clarão sobrando por cima do cone.
@export var flash_duration: float = 0.16

## Cor das brasas nas mãos (a chama que nasce em cada garra).
@export var ember_color: Color = Color(1.0, 0.72, 0.25, 1.0)

## Cor do clarão do estouro no Centro — mais claro/branco que as brasas de
## propósito: é o pico de energia, o instante mais quente da animação.
@export var flash_color: Color = Color(1.0, 0.93, 0.7, 1.0)

## Em qual frame do "attack" a mão SOLTA o fogo (0-based). O animator estica ou
## encolhe a velocidade da animação pra esse frame cair exatamente no instante
## em que o sopro nasce (converge_duration + flash_to_breath_delay), então os
## dois relógios param de correr soltos. Ver infernal_range_hand_animator.gd.
## Com os 9 frames do PixelLab o meio da abertura é o 3.
## ver docs/notas/effects__infernal_hand_charge_tuning.md#hand-release-frame
@export var hand_release_frame: int = 3

## Trava de segurança pro speed_scale calculado: charge_delay muito curto faria
## a animação virar um borrão, muito longo faria ela congelar.
@export var hand_speed_scale_range: Vector2 = Vector2(0.35, 3.0)

extends Resource
class_name ForgeBlessingTuning
## forge_blessing_tuning.gd — números da BIGORNA acima da tropa abençoada pela
## Forja (ver ForgeBlessingIcon). Instância em res://tuning/forge_blessing_tuning.tres.
## ver docs/notas/towers__forge_blessing.md

## Desligado = nenhuma bigorna aparece (o +1 nível continua valendo).
@export var enabled: bool = true

## PNG da bigorna. Vazio = bigorna desenhada em código.
@export var icon_texture: Texture2D = null

## Tamanho em pixels do campo. O PNG é 19×12 — manter a proporção.
@export_range(6.0, 60.0, 1.0) var icon_width: float = 12.0
@export_range(4.0, 40.0, 1.0) var icon_height: float = 8.0

## Quanto a bigorna flutua acima do pé. Multiplica pela escala do corpo.
@export_range(10.0, 80.0, 1.0) var lift: float = 13.0

## Ajuste fino fixo. X positivo = direita, Y positivo = desce.
@export_range(-40.0, 40.0, 1.0) var offset_x: float = 0.0
@export_range(-40.0, 40.0, 1.0) var offset_y: float = 0.0

## Tropa que também é HERÓI DE GUERRA: a bigorna sai pro lado da coroa.
@export_range(-30.0, 30.0, 1.0) var beside_crown_offset_x: float = -11.0

## A bigorna cresce junto com o corpo? 0 = tamanho fixo.
@export_range(0.0, 1.0, 0.05) var scale_with_body: float = 0.0

## Balanço leve (fase oposta à da coroa, pra não andarem grudadas).
@export_range(0.0, 6.0, 0.25) var bob_amplitude: float = 1.0
@export_range(0.0, 10.0, 0.25) var bob_speed: float = 3.0

## Cores do desenho em código (só quando não há PNG).
@export var hot_iron: Color = Color("f48c28")
@export var outline: Color = Color("3a2410")

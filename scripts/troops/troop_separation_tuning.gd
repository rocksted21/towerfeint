extends Resource
class_name TroopSeparationTuning
## troop_separation_tuning.gd — os números do ESPAÇO DE CADA CORPO (ver
## troop_separation.gd), editáveis no Inspector.
## Instância padrão em res://tuning/troop_separation_tuning.tres.
## ver docs/notas/troops__troop_separation.md#cabecalho

## Desliga e a marcha volta a empilhar corpos no mesmo pixel.
@export var enabled: bool = true

## Raio do corpo em px. Dois corpos param de se empurrar a 2x isto de distância.
@export_range(4.0, 16.0, 0.5) var body_radius_pixels: float = 8.0

## Velocidade do empurrão vertical, em fileiras por segundo.
@export_range(0.1, 4.0, 0.05) var speed_rows_per_second: float = 0.9

## Velocidade do empurrão no eixo da marcha, em células por segundo. Zero
## volta ao comportamento antigo (só vertical).
@export_range(0.0, 2.0, 0.05) var speed_cols_per_second: float = 0.6

## Quem está BRIGANDO é âncora: só abre espaço na vertical, nunca sai do
## alcance do golpe. Desligado, a briga também escorrega pra trás.
@export var engaged_is_anchor: bool = true

## Corpo da metade VIZINHA também empurra? A separação só olhava a própria
## grid, e os limites das duas metades se tocam no meio do campo: norte e sul
## se sobrepunham ali sem nada os afastar. Ligado, o vizinho de outra grid
## empurra só na VERTICAL — o eixo da marcha continua sendo assunto interno de
## cada metade. ver docs/notas/troops__troop_separation.md#metade-vizinha
@export var separate_across_grids: bool = true

## CORPO OVAL: quanto a folga VERTICAL é maior que a horizontal. 1 = círculo
## (o de antes). O sprite é mais alto que largo e o y-sort cobre os pés de quem
## está em cima com a cabeça de quem está embaixo.
## ver docs/notas/troops__troop_separation.md#corpo-oval
@export_range(1.0, 2.0, 0.05) var vertical_radius_scale: float = 1.4

## Quem está DESVIANDO recua no x ao encostar num ALIADO que anda na frente
## (não em briga). Desligado, o desvio atropela o aliado da frente como antes.
## ver docs/notas/troops__troop_separation.md#desvio-cede-ao-aliado
@export var dodger_yields_to_ally_ahead: bool = true

## De quanto em quanto tempo a varredura de vizinhos roda por tropa.
@export_range(0.05, 1.0, 0.05) var rescan_seconds: float = 0.2

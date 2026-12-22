extends Resource
class_name FeintTallyTuning
## feint_tally_tuning.gd — os números do EFEITO da FICHA DO RIVAL: a máscara
## que estoura no lugar do blefe, voa até a dock e faz o número pulsar.
## Instância em res://tuning/feint_tally_tuning.tres.
## ver docs/notas/ui__feint_tally_fx.md#cabecalho

## Desliga só o efeito (a contagem na dock continua).
@export var enabled: bool = true
## Espera a cena do cancelamento ("ERA FEINT!") acabar antes de estourar a
## máscara — senão as duas brigam pelo mesmo pedaço da tela.
@export var wait_cancel_scene: bool = true

## ─────────── O ESTOURO (no lugar do blefe) ───────────
## Lado da máscara grande, em pixel de TELA.
@export var pop_px: float = 96.0
## Quanto dura o estouro (0 -> tamanho cheio, com passada do ponto).
@export var pop_seconds: float = 0.28
## Quanto ela fica parada, grande, antes de partir.
@export var hold_seconds: float = 0.55
## Anel ciano que abre em volta dela no estouro (e de novo, menor, no pouso).
@export var ring_radius: float = 80.0
@export var ring_seconds: float = 0.5
@export var ring_width: float = 5.0
## Brilho ciano atrás da máscara grande (alfa no auge).
@export_range(0.0, 1.0, 0.01) var halo_alpha: float = 0.35

## ─────────── O VOO (até o número na dock) ───────────
@export var fly_seconds: float = 0.55
## Quanto o voo sobe no meio do caminho (arco), em pixel de tela.
@export var arc: float = 70.0

## ─────────── O NÚMERO NA DOCK (depois do pouso) ───────────
## Quanto dura o pulso inteiro.
@export var pulse_seconds: float = 1.6
## Tamanho no auge (1 = não cresce). É zoom, nunca corpo de fonte novo.
@export var pulse_zoom: float = 2.6
## Quantas batidas ele dá (cada uma menor que a anterior).
@export var pulse_blinks: int = 4
## Fundo ciano atrás do número enquanto pulsa (alfa no auge).
@export_range(0.0, 1.0, 0.01) var pulse_glow_alpha: float = 0.6

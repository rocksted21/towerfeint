extends Resource
class_name TroopBandDodgeTuning
## troop_band_dodge_tuning.gd — os números da VAGA DE BRIGA e do DESVIO DE
## FAIXA (ver troop_band_dodge.gd), editáveis no Inspector.
## Instância padrão em res://tuning/troop_band_dodge_tuning.tres.
## ver docs/notas/troops__troop_band_dodge.md#cabecalho

## Desliga tudo e a marcha volta a empoçar como antes, em 1 clique.
@export var enabled: bool = true

## Quantos corpos do MEU time podem estar brigando com o MESMO inimigo. O
## resto da fila não para: desvia. 1 = só a linha de frente.
@export_range(1, 4, 1) var engage_slots: int = 1

## De quantas casas à frente a tropa já enxerga o entupimento e começa a
## escorregar. Curto demais e ela só desvia depois de encostar.
@export_range(0.5, 6.0, 0.1) var lookahead_cols: float = 2.4

## Meia-altura da faixa: quem está a menos disto de mim (em `wide_offset`,
## 0..1 dentro do campo) está NA MINHA FRENTE de verdade.
@export_range(0.02, 0.5, 0.01) var band_half_width: float = 0.12

## Velocidade da troca de faixa, em fileiras por segundo.
@export_range(0.1, 4.0, 0.05) var change_rows_per_second: float = 1.9

## Multiplica a marcha de quem contorna a briga. Acima de 1 = passa correndo
## (1,2 desde 2026-10-01: quem escapa do 1x1 cruza as torres mais rápido).
@export_range(0.1, 2.0, 0.05) var dodge_speed_mult: float = 0.8
## O ritmo ANTIGO (penalidade), que volta quando o GM desliga o DESVIO RÁPIDO.
@export_range(0.1, 2.0, 0.05) var gm_old_speed_mult: float = 0.8

## De quanto em quanto tempo ela reescolhe a faixa (sem isso, duas tropas
## ficam trocando de ideia todo quadro e tremem no lugar).
@export_range(0.1, 3.0, 0.1) var repick_seconds: float = 0.6

## Peso de um ALIADO na conta de qual altura está mais livre. Inimigo pesa 1.
## Acima de zero, a leva se espalha pelas alturas da própria metade em vez de
## marchar toda empilhada na mesma linha.
@export_range(0.0, 2.0, 0.05) var ally_weight: float = 0.5

## ELITE (GAME_DESIGN §19.2): de quantas casas à frente ela enxerga uma briga
## de OUTRA faixa pra atravessar e comprar. Zero na prática desliga a caçada e
## a elite volta a só procurar espaço vazio.
@export_range(0.0, 10.0, 0.5) var elite_hunt_cols: float = 4.0

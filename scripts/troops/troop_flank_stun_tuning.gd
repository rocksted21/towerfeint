extends Resource
class_name TroopFlankStunTuning
## troop_flank_stun_tuning.gd — os números do AGARRÃO DO FLANCO (ver
## troop_flank_stun.gd), editáveis no Inspector.
## Instância padrão em res://tuning/troop_flank_stun_tuning.tres.
## ver docs/notas/troops__troop_flank_stun.md#cabecalho

## Desligado, a elite rodeia um alvo que continua andando — o comportamento
## até 2026-09-17.
@export var enabled: bool = true

## TETO do congelamento, em segundos. É o orçamento inteiro da manobra: a elite
## solta o alvo assim que chega nele, e se demorar mais que isto o alvo
## descongela sozinho. Sem teto, um caminho travado prende o inimigo a partida
## inteira.
@export_range(0.2, 4.0, 0.1, "suffix:s") var stun_seconds: float = 1.2

## Soltar ao chegar (ou ao abortar a manobra). Desligado, o congelamento sempre
## corre o teto inteiro — bom pra enxergar o número no playtest.
@export var release_on_arrival: bool = true

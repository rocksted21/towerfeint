extends Resource
class_name TroopBandLockTuning
## troop_band_lock_tuning.gd — os números da TRAVA DE FAIXA (ver
## troop_band_lock.gd), editáveis no Inspector.
## Instância padrão em res://tuning/troop_band_lock_tuning.tres.
## ver docs/notas/troops__troop_band_lock.md#cabecalho

## Desliga a trava e a marcha volta a escorregar pelo campo inteiro.
@export var enabled: bool = true

## ALTURA DA COLEIRA, em pixels — a tropa anda dentro desta faixa em volta de
## onde nasceu. Metade pra cada lado da altura de nascimento.
##
## A coleira não pode ocupar a folga reservada entre trilhos vizinhos; este
## número só aperta mais o limite quando fica abaixo desse teto.
@export_range(8.0, 128.0, 1.0, "suffix:px") var lock_pixels: float = 48.0

## Vão mínimo entre os corredores de movimento de trilhos vizinhos.
## ver docs/notas/troops__troop_band_lock.md#folga-entre-trilhos
@export_range(0.0, 24.0, 1.0, "suffix:px") var neighbor_clearance_pixels: float = 8.0

## A ELITE é a exceção da grid (ver GAME_DESIGN.md §19.2): com este botão
## ligado ela anda pelas duas faixas e luta na altura de AGORA, não na de
## nascimento. Desligar devolve a elite pro trilho das outras.
@export var elite_ignores_lock: bool = true

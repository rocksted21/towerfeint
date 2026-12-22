extends Resource
class_name SeasonTuning
## season_tuning.gd — números da TEMPORADA da ranqueada, editável em
## res://tuning/season_tuning.tres.
## ver docs/notas/ranking__season.md#cabecalho

## Desligado: a escada não vira nunca, ninguém cai e não há prêmio.
@export var enabled: bool = true
## O dia em que a PRIMEIRA temporada começou. Tem que ser uma SEGUNDA-FEIRA —
## é o que faz toda temporada fechar no domingo à noite.
## ver docs/notas/ranking__season.md#calendario
@export var epoch_date: String = "2026-09-21"
## Quantos dias dura cada uma. 14 e não 15: 14 é múltiplo de semana, então a
## virada cai sempre no mesmo dia. ver docs/notas/ranking__season.md#calendario
@export_range(1, 60) var days: int = 14

@export_group("Virada")
## RESET MOLE: quantos pontos todo mundo perde na virada. Não zera — mantém a
## ordem de quem estava na frente. ver docs/notas/ranking__season.md#reset-mole
@export_range(0, 3000) var reset_drop: int = 600

@export_group("Prêmio")
## Cristais por faixa de PICO, na mesma ordem de RankingTuning.tier_names.
## Paga pelo PICO e não por onde a temporada terminou.
## ver docs/notas/ranking__season.md#pico
@export var peak_prizes: PackedInt32Array = [100, 250, 500, 1000, 2000, 4000]

@export_group("Aviso")
## A linha da temporada fica SEMPRE no ar; isto é o tamanho da RETA FINAL, em
## dias — quando ela troca "13 DIAS" por "ACABA EM 3 DIAS" e fica dourada.
## 0 = nunca fica urgente. ver docs/notas/ranking__season.md#contagem
@export_range(0, 30) var countdown_days: int = 5

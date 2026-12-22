extends Resource
class_name VampireBloodTubTuning
## vampire_blood_tub_tuning.gd — tuning da BANHEIRA DE SANGUE (vampire,
## "especial", 2026-09-21), num Resource editável pelo Inspector (regra do
## projeto: valor de ajuste vira .tres, não const em código).
## Instância padrão em res://tuning/vampire_blood_tub_tuning.tres.
## ver docs/notas/towers__vampire_blood_tub.md#cabecalho

## DESLIGADO volta o Olho do Beholder (cena + feixe), pra comparar os dois.
@export var enabled: bool = true

## --- BEBE ----------------------------------------------------------------
## Varredura do gole. Regra do projeto: nunca por frame.
@export var drain_interval: float = 0.5

## Fatia da pancada da régua que cada gole cobra de cada inimigo no anel.
@export var drain_share: float = 0.25

## Quanto um inimigo sugado enche a banheira (0..1 = cheia). Mais inimigos no
## anel = enche mais rápido: é o que faz a torre responder à leva.
@export var fill_per_enemy: float = 0.10

## Quanto o NÍVEL soma em cima de fill_per_enemy por nível acima do 1. Sobe de
## nível pra transbordar mais vezes, não pra bater mais forte no gole.
@export var fill_per_level: float = 0.04

## --- TRANSBORDA ----------------------------------------------------------
## Pancada da onda, em pancadas da régua (2.0 = o dobro de um tiro cheio).
@export var overflow_share: float = 2.0

## Até onde a onda corre, em GRIDS à frente da banheira. 0 = a faixa inteira.
@export var overflow_length: int = 0

## Respiro depois de transbordar: a banheira fica vazia e sem sugar.
@export var overflow_rest: float = 0.8

## --- Aparência (não muda regra) -------------------------------------------
## O fio de sangue que sai de cada inimigo sugado.
@export var thread_enabled: bool = true

## Quantos fios no máximo por gole. O dano continua pegando TODO MUNDO no
## anel — isto só evita 20 efeitos (e 20 registros de retrato) por meio
## segundo quando a faixa está cheia.
@export var max_threads: int = 6

## Cor do sangue, usada no fio e na onda.
@export var blood_color: Color = Color(0.55, 0.04, 0.08, 1.0)

extends Resource
class_name HeroManaTuning
## hero_mana_tuning.gd — números da BARRA DE MANA do herói (ver scripts/match/hero_mana.gd).
## ver docs/notas/match__hero_mana.md#cabecalho

## A mana existe? Ligada, o INTERROMPER custa mana em vez de carga.
@export var enabled: bool = false
## Teto da barra, em pips.
@export_range(1, 10, 1) var max_pips: int = 5
## Segundos de COMBATE pra encher um pip (mundo parado não conta).
@export_range(0.5, 30.0, 0.5) var seconds_per_pip: float = 10.0
## MANA SÓ EM CASA (2026-09-29, pedido dele: "tô usando muito skill e ataque...
## e o ouro sobra"): a barra só enche com o herói parado na casa dele.
## Desligado = enche sempre, em qualquer lugar. ver docs/notas/match__hero_mana.md#so-em-casa
@export var home_only: bool = true
## Pips na largada da partida.
@export_range(0, 10, 1) var start_pips: int = 0
## Quanto o INTERROMPER custa.
@export_range(1, 10, 1) var interrupt_cost: int = 3
## Custo das duas skills de herói (fase seguinte; ainda sem botão).
@export_range(0, 10, 1) var skill_1_cost: int = 1
@export_range(0, 10, 1) var skill_2_cost: int = 2
## PREÇOS da SKILL e do ULTIMATE (09-29: ataque e escudo a 2 se anulavam, a mana precisa
## de mais ralos). SKILL > 0 = sem recarga de tempo. ver docs/notas/match__hero_mana.md#precos
@export_range(0, 10, 1) var skill_cost: int = 3
## Preço do ULTIMATE (barra cheia). 0 = só o uso único, sem mana.
@export_range(0, 10, 1) var ultimate_cost: int = 5
## ULT SEM LIMITE (09-29): a mana vira a única trava. Só vale com `ultimate_cost` > 0.
## ver docs/notas/match__hero_mana.md#ult-sem-limite
@export var ultimate_unlimited: bool = false

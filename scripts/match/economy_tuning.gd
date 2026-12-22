extends Resource
class_name EconomyTuning
## economy_tuning.gd — TODOS os números da economia da partida num Resource só,
## editável pelo Inspector sem mexer em código (regra do projeto: valor de
## tuning vira .tres, não const espalhada pelo script). Instância padrão em
## res://tuning/economy_tuning.tres.
## ver docs/notas/match__economy_tuning.md#cabecalho

## ─────────────────────────── OURO INICIAL ─────────────────────────── Com quanto…
## ver docs/notas/match__economy_tuning.md#starting-gold
@export var starting_gold: int = 40

## ─────────────────────────── RENDA ─────────────────────────── Ouro por virada antes…
## ver docs/notas/match__economy_tuning.md#income-early
@export var income_early: int = 20
@export var income_late: int = 20

## Em que VIRADA a renda dobra (se income_early != income_late). 20 × 7s = 2min20.
@export var income_step_beat: int = 20

## PRIMEIRA virada que paga renda (2026-09-06, pedido do usuário: "no turno 1 nós…
## ver docs/notas/match__economy_tuning.md#first-income-beat
@export var first_income_beat: int = 2

## Esta virada paga renda?
func pays_income(beat: int) -> bool:
	return beat >= first_income_beat

## Quantas VIRADAS um ritual leva pra fechar (construir, evoluir, capturar, profanar).
## ver docs/notas/match__economy_tuning.md#project-ticks
@export var project_ticks: int = 1

## ─────────────────────── CONSTRUIR TORRE ─────────────────────── Um preço por slot.
## ver docs/notas/match__economy_tuning.md#tower-melee-base
@export var tower_melee_base: int = 20
@export var tower_melee_especial: int = 30
@export var tower_alcance: int = 40
@export var tower_especial: int = 50
## Quantas torres ESPECIAIS cada herói pode ter (em pé + obra). 0 = sem teto.
## ver docs/notas/towers__special_tower_cap.md#cabecalho
@export_range(0, 9, 1) var special_tower_limit: int = 1

## ─────────────────────── EVOLUIR TORRE ───────────────────────
## Dois degraus por slot: o preço de ir pro nível 2 e o de ir pro nível 3.
@export var upgrade_melee_base_lv2: int = 30
@export var upgrade_melee_base_lv3: int = 40
@export var upgrade_melee_especial_lv2: int = 40
@export var upgrade_melee_especial_lv3: int = 50
@export var upgrade_alcance_lv2: int = 50
@export var upgrade_alcance_lv3: int = 60
@export var upgrade_especial_lv2: int = 60
@export var upgrade_especial_lv3: int = 70


## ─────────────────────── VENDER TORRE ─────────────────────── Quanto do OURO JÁ
## INVESTIDO na torre (construção + upgrades pagos) volta pro cofre quando a
## venda fecha. 100 = devolve tudo — de propósito: com o troco cheio, a ameaça
## de vender vira uma decisão de verdade pro adversário reagir (ver
## docs/notas/towers__tower_sell.md).
@export_range(0, 100) var sell_refund_pct: int = 100

## ─────────────────────────── AÇÕES ─────────────────────────── INTERROMPER apaga o…
## ver docs/notas/match__economy_tuning.md#interrupt-cost
@export var interrupt_cost: int = 50
## Tomar a torre neutra e profanar a do outro são rituais de tabuleiro: custam
## quase um upgrade, porque valem quase um upgrade.
@export var capture_cost: int = 40
@export var profane_cost: int = 40
## Onda é o empurrão avulso de tropas — mais barato que qualquer ritual, porque
## não deixa nada em pé no mapa depois.
@export var wave_cost: int = 35
## O primeiro Hino custa 5; cada Hino já iniciado soma mais 5 ao próximo.
@export var anthem_cost: int = 5
@export var anthem_cost_increase: int = 5
## ─────────────────── O BLEFE E A APOSTA ESPELHADA ─────────────────── (2026-09-07…
## ver docs/notas/match__economy_tuning.md#feint-cost
@export var feint_cost: int = 10

## O blefe custa o preço da ação fingida? Em false volta tudo pro blefe de
## `feint_cost` fixo, sem tocar em mais nada — o comparador lado a lado de
## playtest, igual ao InterruptChargeTuning.enabled.
@export var feint_costs_real_price: bool = true

## ─────────── A APOSTA DEIXOU DE SER COBRADA (2026-09-07, noite) ─────────── O…
## ver docs/notas/match__economy_tuning.md#bloco-9

## O blefe DEBITA a aposta do cofre? Não mais (ver o bloco acima). Em `false`
## o preço da ação fingida continua sendo calculado e mostrado — ele é o
## requisito de caixa, não uma cobrança.
@export var feint_charges_stake: bool = false

## Quem MORDE o blefe paga a aposta que estava na mesa (e o blefador recebe a caução…
## ver docs/notas/match__economy_tuning.md#feint-bite-pays-stake
@export var feint_bite_pays_stake: bool = false

## O ouro pode ficar NEGATIVO quando a mordida custa mais do que se tem?
## ver docs/notas/match__economy_tuning.md#gold-can-go-negative
@export var gold_can_go_negative: bool = true

## SEM OURO (2026-10-01): false = CONSTRUIR/EVOLUIR apagam e o toque treme o ouro;
## true = volta a ORDEM AGENDADA (o fantasma espera o ouro chegar).
## ver docs/notas/match__economy_tuning.md#schedule-without-gold
@export var schedule_without_gold: bool = false

@export_group("MINA DE OURO (10-02)")
## Torre de RENDA (igual pra todos): não atira, não solta tropa, paga ouro toda virada.
## ver docs/notas/towers__gold_mine.md#numeros
@export var mine_enabled: bool = true
@export var tower_mina: int = 40
@export var upgrade_mina_lv2: int = 40
@export var upgrade_mina_lv3: int = 50
## Ouro que ela paga por virada em cada nível.
@export var mine_income_lv1: int = 10
@export var mine_income_lv2: int = 20
@export var mine_income_lv3: int = 30
## IA: chance por vez que pensa, torres antes da 1ª mina, torres por mina e ouro de sobra.
@export_range(0.0, 1.0, 0.05) var mine_ai_chance: float = 0.35
@export_range(0, 8, 1) var mine_ai_min_towers: int = 2
@export_range(1, 8, 1) var mine_ai_towers_per_mine: int = 3
@export_range(0, 100, 5) var mine_ai_reserve: int = 0


## Já passou do degrau? Uma pergunta só, usada pela renda — se um dia o degrau
## virar dois, muda aqui e tudo acompanha junto.
func is_late(beat: int) -> bool:
	return beat >= income_step_beat

func income_for_beat(beat: int) -> int:
	return income_late if is_late(beat) else income_early

## Quanto de renda um jogador teria acumulado da virada 1 até `beat`.
## ver docs/notas/match__economy_tuning.md#income-through-beat
func income_through_beat(beat: int) -> int:
	# As viradas anteriores a first_income_beat não pagaram nada (ver o campo
	# acima) — sem este desconto a entrada adiantada do modo de teste começaria
	# mais rica do que uma partida jogada até ali.
	var paid_beats := maxi(beat - maxi(first_income_beat - 1, 0), 0)
	var early_beats := mini(paid_beats, maxi(income_step_beat - first_income_beat, 0))
	var late_beats := maxi(paid_beats - early_beats, 0)
	return early_beats * income_early + late_beats * income_late

## ─── LEITURA POR CHAVE ─── O resto do jogo fala em slot ("melee_base", "alcance"…)…
## ver docs/notas/match__economy_tuning.md#tower-cost-by-slot
func tower_cost_by_slot() -> Dictionary:
	return {
		"melee_base": tower_melee_base,
		"melee_especial": tower_melee_especial,
		"alcance": tower_alcance,
		"especial": tower_especial,
		"mina": tower_mina,
	}

func tower_upgrade_cost_by_slot() -> Dictionary:
	return {
		"melee_base": {2: upgrade_melee_base_lv2, 3: upgrade_melee_base_lv3},
		"melee_especial": {2: upgrade_melee_especial_lv2, 3: upgrade_melee_especial_lv3},
		"alcance": {2: upgrade_alcance_lv2, 3: upgrade_alcance_lv3},
		"especial": {2: upgrade_especial_lv2, 3: upgrade_especial_lv3},
		"mina": {2: upgrade_mina_lv2, 3: upgrade_mina_lv3},
	}

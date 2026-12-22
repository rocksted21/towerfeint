extends Resource
class_name InterruptChargeTuning
## interrupt_charge_tuning.gd — os números das CARGAS DE INTERROMPER num
## Resource próprio, editável pelo Inspector sem mexer em código (regra do
## projeto: valor de tuning vira .tres, não const espalhada pelo script).
## Instância padrão em res://tuning/interrupt_charge_tuning.tres.
## ver docs/notas/match__interrupt_charge_tuning.md#cabecalho

## Desliga a mudança inteira e devolve o INTERROMPER pago só em ouro (o
## comportamento de antes de 2026-09-06). Serve pra comparar as duas versões
## lado a lado num playtest sem trocar de build.
@export var enabled: bool = true

## ROMPER (INTERROMPER) existe? Adormecido 2026-09-29 ("menos pro player pensar"):
## some da mão, da obra, da IA e do online. ver docs/notas/match__interrupt_charge_tuning.md#interrupt-enabled
@export var interrupt_enabled: bool = false

## ─────────────────────────── ESTOQUE ─────────────────────────── Com quantas cargas…
## ver docs/notas/match__interrupt_charge_tuning.md#starting-charges
@export var starting_charges: int = 0

## PIPs já preenchidos na primeira recarga da partida. Começa em 3/5 para
## aproximar a primeira carga sem entregar uma carga pronta no início.
@export var starting_recharge_pips: int = 3

## Teto do estoque. Carga não é poupança: mesmo com o início vazio, o máximo
## curto evita que ficar ocioso vire estratégia de acumular recurso.
@export var max_charges: int = 2

## ─────────────────────────── RECARGA ─────────────────────────── Quantas VIRADAS até…
## ver docs/notas/match__interrupt_charge_tuning.md#recharge-beats
@export var recharge_beats: int = 5

## MENTIR existe? Desligado 2026-09-26 ("tá complicando o jogo"): some da tela,
## da IA, do online e da aula; o INTERROMPER fica. ver docs/notas/match__interrupt_charge_tuning.md#feint-enabled
@export var feint_enabled: bool = true

## ────────────────── O BLEFE MORDIDO (o coração disto) ────────────────── O prêmio do…
## ver docs/notas/match__interrupt_charge_tuning.md#feint-bite-reward
@export var feint_bite_reward: int = 0

## Cargas EXTRAS que quem mordeu o blefe perde, além da que ele já gastou no…
## ver docs/notas/match__interrupt_charge_tuning.md#feint-bite-penalty
@export var feint_bite_penalty: int = 0

## ─────────── O TROCO DO RITUAL CANCELADO (2026-09-07) ─────────── Quanto do OURO do…
## ver docs/notas/match__interrupt_charge_tuning.md#bloco-6
@export_range(0.0, 1.0, 0.05) var cancel_refund_ratio: float = 0.0

## ─────────── A MENTIRA ENDURECE (2026-09-23) ─────────── Blefe mordido não desaba:…
## ver docs/notas/match__interrupt_charge_tuning.md#feint-bite-hardens
@export var feint_bite_hardens: bool = true

## A obra que endureceu despeja DOBRADO na primeira virada dela: a leva que
## perdeu ao nascer no meio do combate sai junto com todas as outras.
## ver docs/notas/match__interrupt_charge_tuning.md#feint-bite-bonus-wave
@export var feint_bite_bonus_wave: bool = true

## ─────────── O ATORDOAMENTO (o prêmio do blefe, 2026-09-07) ─────────── VIRADAS que…
## ver docs/notas/match__interrupt_charge_tuning.md#feint-bite-stun-beats
@export var feint_bite_stun_beats: int = 1

## O atordoamento existe? Separado do número acima porque 0 virou um valor
## VÁLIDO ("só a virada atual"), e não mais "desligado" — sem esta chave não
## haveria como desligar a coisa toda pra comparar.
@export var feint_bite_stun_enabled: bool = true

## ─────────── O OUTRO LADO DO CASTIGO: BLEFE IGNORADO (2026-09-07) ───────────…
## ver docs/notas/match__interrupt_charge_tuning.md#feint-miss-stun-enabled
@export var feint_miss_stun_enabled: bool = true

## A COMEMORAÇÃO não tem número: quem blefou dança até o FIM DA VIRADA em que mordeu…
## ver docs/notas/match__interrupt_charge_tuning.md#bloco-9

## ─────────────────── QUANTO A IA ACHA QUE UMA CARGA VALE ─────────────────── Em…
## ver docs/notas/match__interrupt_charge_tuning.md#ai-charge-value-gold
@export var ai_charge_value_gold: int = 35

## ──────────────── A VÁLVULA DE OURO (desligada por ora) ──────────────── A ideia…
## ver docs/notas/match__interrupt_charge_tuning.md#overcharge-enabled
@export var overcharge_enabled: bool = false
## Ouro por virada de recarga atropelada. 15 = 0,75 de uma renda (20/virada), ou
## seja: furar tudo (3/3) custa ~2,3 viradas de renda, quase o preço antigo do
## INTERROMPER — que é o teto certo pra uma válvula de desespero.
@export var overcharge_gold_per_beat: int = 15

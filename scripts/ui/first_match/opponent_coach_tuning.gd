extends Resource
class_name OpponentCoachTuning
## opponent_coach_tuning.gd — os TEXTOS DO LADO DO OPONENTE na partida de ensino
## (2026-09-09). Editável no Inspector: res://tuning/opponent_coach_tuning.tres.
##
## O LAYOUT (tamanhos, folgas, cronômetro, moldura) NÃO mora aqui: a placa do
## veterano herda CombatCallPlaque e continua lendo first_match_coach_tuning —
## é o pedido de "placas no MESMO estilo". Aqui só o que ele LÊ.
##
## REGRA DE OURO do projeto: o mínimo de texto possível. Jogo de celular,
## ninguém lê — cada linha aqui é uma frase de três palavras.
## ver docs/notas/ui__first_match__opponent_coach.md#tuning

@export var enabled: bool = true

## O dock do veterano fica TRANCADO a aula inteira e a ai_brain joga por ele
## (ANTI-TROLL, decisão do usuário 2026-09-09: "dock trancado, boneco 100%
## automático"). Desligado, ele joga normal e só a mordida do blefe é forçada.
@export var gate_enabled: bool = true

@export_group("As placas, por etapa do novato")

@export_subgroup("learning — o novato está no cartão COMO VENCER")
@export var learning_headline: String = "NOVATO NA MESA"
## `{n}` vira solo_until_beat — o turno em que a aula deve acabar (pedido do
## usuário 2026-09-09: "você joga sozinho ATÉ O TURNO TAL"). Saber que tem fim é
## o que faz o veterano aguentar o dock apagado sem achar que travou.
@export var learning_lines: PackedStringArray = PackedStringArray([
	"ele está aprendendo",
	"você joga sozinho",
	"até o turno {n}",
])

## EM QUE TURNO A AULA ACABA — uma ESTIMATIVA, e é por isso que é um knob e não
## uma conta. A cadeia do novato não tem hora marcada: ela anda por 1ª vez que
## acontece, não por turno fixo (ver first_match_coach._update_combat_lesson).
## Contando o caminho mínimo:
##   turno 0 (preparação) — COMO VENCER + ERGA SUA TORRE
##   turno 1 — a torre sai, aula do ouro
##   turno 2 — RENDA + EVOLUIR + AÇÃO AGENDADA (as três na mesma construção)
##   turno 3 — INTERROMPER (espera o boneco estar lançando)
##   turno 4 — MENTIR, a mordida e o fecho
## Era 6 até 2026-09-13; medido em partida, a aula fecha em 4 (relato do
## usuário: "são 4 turnos a aula e não 6") e a faixa do veterano anunciava
## turnos que não existiam.
## Quem SOLTA o dock de verdade é o cartão AGORA VALE (ver OpponentCoach), não
## este número: se a aula atrasar, ele espera; se adiantar, ele é solto antes.
@export_range(1, 20, 1) var solo_until_beat: int = 4

@export_subgroup("build — ele está erguendo a 1a torre")
@export var build_headline: String = "A 1a TORRE DELE"
@export var build_lines: PackedStringArray = PackedStringArray([
	"deixa ele erguer",
])

@export_subgroup("watch — mandaram ele olhar o seu ritual")
@export var watch_headline: String = "ELE TE OBSERVA"
@export var watch_lines: PackedStringArray = PackedStringArray([
	"seu boneco lança",
])

@export_subgroup("gold — a aula da renda")
@export var gold_headline: String = "AULA: RENDA"
@export var gold_lines: PackedStringArray = PackedStringArray([
	"ele aprende o ouro",
])

@export_subgroup("evolve — a aula de subir a torre")
@export var evolve_headline: String = "AULA: EVOLUIR"
@export var evolve_lines: PackedStringArray = PackedStringArray([
	"ele sobe a torre",
])

@export_subgroup("interrupt — ele vai cancelar o SEU ritual")
@export var interrupt_headline: String = "ELE VAI CANCELAR"
@export var interrupt_lines: PackedStringArray = PackedStringArray([
	"deixa acontecer",
])

@export_subgroup("feint — ele vai blefar")
@export var feint_headline: String = "ELE VAI MENTIR"
@export var feint_lines: PackedStringArray = PackedStringArray([
	"o ritual é falso",
])

@export_subgroup("bite — A PERGUNTA DO USUÁRIO: por que eu mordi?")
## O momento em que force_ai_interrupt obriga o cancelamento. Com o boneco no
## automático a resposta honesta é esta: o blefe é falso, e morder É a lição.
@export var bite_headline: String = "VOCÊ VAI MORDER"
@export var bite_lines: PackedStringArray = PackedStringArray([
	"o ritual é falso",
	"é a lição dele",
])

@export_subgroup("bitten — mordeu, e ficou atordoado")
@export var bitten_headline: String = "MORDEU O BLEFE"
@export var bitten_lines: PackedStringArray = PackedStringArray([
	"a torre dele nasceu",
	"foi de propósito",
])

@export_subgroup("finale — o cartão ESSE É O TOWER FEINT do lado dele")
@export var finale_headline: String = "ACABOU A AULA"
@export var finale_lines: PackedStringArray = PackedStringArray([
	"ele já sabe jogar",
])

@export_subgroup("over — o SINAL VERDE simultâneo (ver over_seconds)")
## O "acabou o tutorial" do lado do veterano. Abre no mesmo quadro em que o
## novato vê o cartão virar `done`, e é o que devolve o dock pra ele.
@export var over_headline: String = "AGORA VALE"
## `{n}` vira veteran_prize — e a MOEDA é desenhada automática no fim da última
## linha, igual às etapas de ouro do novato.
@export var over_lines: PackedStringArray = PackedStringArray([
	"o dock é seu",
	"+{n}",
])
@export_range(2.0, 12.0, 0.5) var over_seconds: float = 4.0

## O PAGAMENTO DE QUEM ENSINOU (2026-09-10, pedido do usuário: "faltou dar o
## gold pro player experiente no final"). Enquanto a aula corria, o novato
## recebia +5 (mentir), +30 (mordida) e +15 (finale) e ainda erguia uma ELITE de
## graça — e o veterano ficava com o dock apagado, sem decidir nada. Este é o
## acerto de contas na hora em que a partida vira de verdade pros dois: 50 é a
## soma exata dos três prêmios do novato.
##
## É pago pelo HOST (o cliente é thin-client — mexer no cofre lá seria apagado
## pelo retrato seguinte). Ver TeachingPuppet.grant_veteran_prize.
@export_range(0, 200, 5) var veteran_prize: int = 50

@export_group("Placa")
## Altura na tela (fração). Mesmo meio-de-tela das placas do novato.
@export_range(0.05, 0.9, 0.01) var plaque_y: float = 0.5
## O cronômetro regressivo da etapa aparece do lado do veterano? Não: o relógio
## é do novato (é ele que tem que agir), e do lado de cá viraria pressão à toa.
@export var timer_enabled: bool = false

extends RefCounted
class_name TeachingPuppet
## teaching_puppet.gd — O BONECO DO VETERANO na partida de ensino (2026-09-09).
##
## O PROBLEMA: a guia da primeira partida nasceu solo. Levando ela pro online,
## o outro lado da mesa é um humano — e um humano pode zoar o novato (rushar,
## ficar parado, cancelar tudo). Decisão do usuário: "dock trancado, boneco 100%
## automático".
##
## A SOLUÇÃO É QUASE NADA DE CÓDIGO, e de propósito. O host já sabe jogar de
## vermelho — é o modo AI inteiro. Então, enquanto a aula corre, ele
## simplesmente NÃO LÊ a ordem que veio do cliente e roda a IA de sempre no
## lugar. Efeitos colaterais de graça:
##   • force_ai_interrupt continua fechando a lição do blefe (a mordida mora na
##     ai_brain, não aqui);
##   • o veterano não consegue trollar porque o dock dele está apagado do outro
##     lado (OpponentCoach.gate_active + CoachGate);
##   • quando a aula acaba, este arquivo desliga e a partida vira de verdade
##     pros DOIS no mesmo quadro (é o "acabou o tutorial" simultâneo).
##
## Tudo estático: não há estado nenhum pra guardar.
## ver docs/notas/ui__first_match__opponent_coach.md#boneco

## O prêmio de quem ensinou mora no mesmo Resource dos textos do veterano.
const TUNING: OpponentCoachTuning = preload("res://tuning/opponent_coach_tuning.tres")


## O boneco está no comando AGORA? Só no HOST (é ele que simula), só em partida
## de ensino, e só até o coach dizer que a aula acabou.
static func active(game) -> bool:
	if not is_teaching_host(game):
		return false
	return not game.first_match_coach.coach_finished()


## Esta é a MÁQUINA DO NOVATO numa partida de ensino? (Sem perguntar se a aula
## já acabou.) Existe separada de active() por causa do prêmio do veterano: ele
## é pago no quadro em que a etapa JÁ virou "done", quando active() por
## definição não vale mais.
static func is_teaching_host(game) -> bool:
	if game == null or not MatchConfig.teaching_match:
		return false
	if game.net_match == null or not game.net_match.is_host():
		return false
	return game.first_match_coach != null


## A ordem do vermelho nesta virada: a MESMA cadeia da partida contra a IA (ver
## ritual_ai.choose_enemy_order). Nunca a ordem que o cliente mandou.
##
## A MORDIDA vem ANTES da cadeia, e nao dentro dela — ver forced_bite.
static func enemy_order(game) -> Dictionary:
	var bite: Dictionary = forced_bite(game)
	if not bite.is_empty():
		return bite
	return game.ritual_system._choose_enemy_order()


## A MORDIDA DO BLEFE, montada na mao (2026-09-09, relato do usuário: "na hora
## do mentir do novato, o p2 não está mordendo a isca").
##
## POR QUE NAO DA PRA DEIXAR ISSO COM A IA. `force_ai_interrupt` so levanta o
## PLACAR da opcao de INTERROMPER la dentro do ai_brain — e placar nenhum
## resolve, porque a opcao muitas vezes nem chega a existir:
##   • ritual_ai.choose_enemy_order() devolve {} de cara quando `red_active`
##     nao esta vazio — o boneco no meio de uma obra nem consulta o cerebro;
##   • _add_interrupt_options() desiste antes de pontuar qualquer coisa se o
##     vermelho estiver sem CARGA (interrupt_charges.can_spend).
## Numa aula isso nao pode ficar no se: sem a mordida o novato nunca ve o
## atordoamento, que e o desfecho da licao inteira. Entao aqui a ordem e
## montada direto, do mesmo formato que a IA montaria, e volta na frente de
## tudo.
##
## Continua obedecendo as regras do jogo: a mordida so sai se existir um ritual
## azul EM CANALIZACAO pra cancelar (é ele que o blefe finge ser), e o
## cancelamento e cobrado normalmente lá no ritual_progress.
static func forced_bite(game) -> Dictionary:
	var coach = game.first_match_coach
	if coach == null or not coach.force_ai_interrupt():
		return {}
	# Ja tem um cancelamento a caminho: nao empilha um segundo.
	if not game.ritual_system._pending_interrupt("red").is_empty():
		return {}
	# O ALVO e o ritual que o azul esta CANALIZANDO — o blefe so vira
	# `blue_project` quando o heroi chega e comeca a fingir. Enquanto ele anda,
	# nao ha o que cancelar: devolve vazio e a IA joga a virada normal (a guia
	# espera bite_wait_beats viradas pela mordida).
	var project: Dictionary = game.ritual_system._project("blue")
	if project.is_empty():
		return {}
	var target: Vector2i = project.get("target", Vector2i(-1, -1))
	if target.x < 0:
		return {}
	var ammo: InterruptCharges = game.interrupt_charges
	if ammo != null and not ammo.can_spend("red"):
		# SEM CARGA A LICAO NAO FECHA. O boneco nao e um jogador — e o professor
		# de apoio. Dar a carga aqui e o mesmo espirito dos +5/+30 que a guia
		# solta no cofre do novato (FirstMatchCoach._grant_stage_gold).
		ammo._grant("red", 1)
	var cost: int = ammo.gold_cost("red") if ammo != null else int(game.INTERRUPT_COST)
	# E SEM OURO TAMBEM NAO FECHA (2026-09-12): a carga e so o primeiro portao —
	# ritual_progress._try_resolve_interrupt cobra o ouro na hora de cancelar, e
	# o boneco costuma estar duro de tanto construir. Sem isto a mordida saia
	# como ordem, o heroi ia ate la e o cancelamento silenciosamente nao
	# acontecia: a aula parava no MENTIR e nunca mostrava o atordoamento.
	if game.red_gold < cost:
		game.red_gold = cost
	return {"type": "interrupt", "target": target, "cost": cost}


## O PAGAMENTO DE QUEM ENSINOU (2026-09-10). Chamado UMA vez, pelo coach do
## novato, no quadro em que a aula vira "done" — o mesmo instante em que o dock
## do veterano é devolvido.
##
## POR QUE MORA AQUI, E NO HOST. Durante a aula o novato recebe +5 / +30 / +15 e
## ainda ergue uma ELITE de graça; o veterano fica com o dock apagado, sem
## decidir nada. Sem este acerto a partida "de verdade" começaria com o
## professor atrás no placar por ter ensinado — o incentivo exatamente errado
## (ver [[project_partida_de_ensino]]). E tem que ser no HOST porque o cliente é
## thin-client: cofre mexido lá seria apagado pelo retrato seguinte.
static func grant_veteran_prize(game) -> void:
	# is_teaching_host, e NÃO active(): quem chama é _enter_combat_stage("done"),
	# que já carimbou a etapa — a esta altura o boneco está oficialmente
	# desligado e active() devolveria false.
	if not is_teaching_host(game):
		return
	var amount: int = TUNING.veteran_prize
	if amount <= 0:
		return
	# O VETERANO é o oponente de quem está aprendendo.
	var learner: String = game._local_build_team()
	var veteran: String = "red" if learner == "blue" else "blue"
	if veteran == "blue":
		game.blue_gold += amount
	else:
		game.red_gold += amount
	# O tilintar toca no aparelho do host também: o novato VÊ que o outro foi
	# pago, e isso é metade do recado ("ele te ensinou, e recebeu por isso").
	game.cue_gold_reel(veteran)


## O OUTRO LADO JÁ RESPONDEU? Sempre — ele é um boneco.
##
## Este é o buraco que só aparece jogando (relato do usuário 2026-09-09: "após
## o novato erguer a torre fica travado"). O jogo online espera o outro celular
## responder em VÁRIOS portões, e todos eles são o mesmo bug agora que o dock
## do veterano está trancado:
##   • a PREPARAÇÃO do turno zero (turn_zero_system.tick) — no solo ela acaba
##     assim que a 1ª ordem é selada, mas no online exigia o PRONTO dos dois...
##     e o botão PRONTO nem existe mais desde 2026-09-09;
##   • a JANELA DE DECISÃO (turn_phase.commit_now) — "DECIDIDO, aguardando o
##     oponente" até o prazo estourar, toda virada;
##   • a CONFIRMAÇÃO DUPLA (match_ui_modals._begin_dual_confirm).
##
## Um boneco não tem o que responder: ele já respondeu.
static func peer_is_ready(game) -> bool:
	return active(game)


## O host pode fechar a janela de decisão sozinho? Normalmente o host ONLINE
## espera o outro celular entregar a jogada (turn_phase.commit_now). Com o dock
## do veterano trancado ele nunca entrega — e o novato ficaria olhando
## "aguardando o oponente" até o prazo estourar, TODA virada. O boneco não tem
## o que esperar: decidiu, acabou.
static func host_may_close_alone(game) -> bool:
	return active(game)

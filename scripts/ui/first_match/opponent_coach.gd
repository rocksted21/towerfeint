extends RefCounted
class_name OpponentCoach
## opponent_coach.gd — O LADO DO OPONENTE da guia da primeira partida
## (2026-09-09). Até aqui a PRIMEIRA VEZ só existia pro novato: enquanto ele lia
## as placas, o veterano do outro lado olhava pro teto sem saber o que estava
## acontecendo.
##
## COMO A PARTIDA DE ENSINO É MONTADA (decisões do usuário, 2026-09-09):
##   1. O NOVATO SIMULA A PARTIDA. Não é detalhe de rede, é o que faz tudo
##      funcionar: o congelamento da aula roda no match_loop de quem simula
##      (FirstMatchCoach.holding_time) e o outro lado é thin-client. Desde
##      2026-09-12 quem ABRE a sala é o veterano, então os papéis se separaram:
##      ele continua dono da sala no Photon e o convidado passa a simular
##      (NetManager.sim_roles_swapped, TeachingRoom.apply_sim_swap). O aprendiz
##      é sempre o AZUL, que é o lado de quem simula.
##   2. O BONECO DO VETERANO JOGA SOZINHO (anti-troll). Quem simula ignora as
##      ordens do cliente e roda a ai_brain no lugar (ver beat_cycle, ramo de ensino) —
##      é a MESMA IA de sempre, então force_ai_interrupt continua fechando a
##      lição do blefe sem uma linha nova.
##   3. Esta camada é COSMÉTICA, igual à do novato: lê a etapa que chegou no
##      retrato (net_match: "coach_stage") e acende placa. Não muda regra, não
##      fala com a rede.
##
## O VOCABULÁRIO É OUTRO. O novato tem etapas de AÇÃO ("erga", "evolua"); o
## veterano tem etapas de NARRAÇÃO ("ele está aprendendo"). Por isso a etapa
## crua do host (inclusive os `wait_*`, que do lado de lá não desenham nada)
## vira uma etapa própria aqui em _translate.
## ver docs/notas/ui__first_match__opponent_coach.md#cabecalho

const TUNING: OpponentCoachTuning = preload("res://tuning/opponent_coach_tuning.tres")
const OpponentLessonProgress = preload("res://scripts/ui/first_match/opponent_lesson_progress.gd")

var game: Node2D
var layer: CanvasLayer

## A etapa CRUA que veio do host no último retrato ("spawn", "wait_bite", ...).
var _raw := ""
## A etapa TRADUZIDA pro vocabulário do veterano (ver _translate).
var _stage := ""
## Relógio de parede do início da etapa atual — o mundo pode estar congelado.
var _stage_ms := 0
## A aula já acabou deste lado? Uma vez true, nunca volta.
var _over := false


## A guia terminou de verdade: o cartão verde já foi recebido do host.
func tutorial_finished() -> bool:
	return _over


func tutorial_input_locked() -> bool:
	return TUNING.enabled and not tutorial_finished()


## A faixa começa quando o primeiro retrato da aula chega e some no sinal verde,
## quando o dock já está prestes a ser devolvido.
func lesson_progress_visible() -> bool:
	return TUNING.enabled and not _raw.is_empty() and not tutorial_finished()


func lesson_total_turns() -> int:
	return maxi(1, TUNING.solo_until_beat)


func lesson_turns_left() -> int:
	if game == null:
		return lesson_total_turns()
	return maxi(0, lesson_total_turns() - int(game.beat))


func lesson_fraction() -> float:
	if game == null:
		return 0.0
	return clampf(float(game.beat) / float(lesson_total_turns()), 0.0, 1.0)


func _init(host: Node2D) -> void:
	game = host
	layer = CanvasLayer.new()
	layer.name = "OpponentCoachLayer"
	# 8: a MESMA camada da guia do novato — os dois nunca coexistem no mesmo
	# aparelho (um é o host coached, o outro é o cliente).
	layer.layer = 8
	game.add_child(layer)

	var plaque := OpponentCallPlaque.new()
	plaque.name = "OpponentCallPlaque"
	plaque.coach = self
	layer.add_child(plaque)

	var progress := OpponentLessonProgress.new()
	progress.name = "OpponentLessonProgress"
	progress.coach = self
	layer.add_child(progress)


## ─────────────────────── O QUE CHEGA DA REDE ───────────────────────
## Chamada por net_match._apply_snapshot com a etapa crua do host. A etapa crua
## inclui os `wait_*` de propósito: "wait_bite" é justamente o momento em que o
## host obriga a mordida, e é a hora em que o veterano MAIS precisa de uma
## explicação (a pergunta do usuário: "o que a gente fala pra ele?").
func set_remote_stage(raw: String) -> void:
	if raw == _raw:
		return
	_raw = raw
	var next: String = _translate(raw)
	# FIM DA AULA: o host virou pra "done" depois do cartão ESSE É O TOWER
	# FEINT. Os dois lados saem juntos — aqui abre o SINAL VERDE, que é o que
	# devolve o dock pro veterano quando ele apagar.
	if raw == "done" and not _over and _stage != "":
		_over = true
		_set_stage("over")
		return
	_set_stage(next)


func _set_stage(next: String) -> void:
	if next == _stage:
		return
	_stage = next
	_stage_ms = Time.get_ticks_msec()


## Chamada todo quadro do topo de match_ui_hud._update_ui(), igual à do novato.
func tick(_delta := 0.0) -> void:
	# O SINAL VERDE é o único cartaz com hora pra sair (o resto acompanha a
	# etapa do host). Quando ele apaga, a trava do dock cai junto.
	if _stage == "over" and stage_left() <= 0.0:
		_set_stage("")


## Etapa crua do host -> etapa do veterano. Os `wait_*` do novato viram a MESMA
## placa da etapa que eles esperam: do lado de cá não existe "esperando a ação
## dele", existe "ele vai fazer X agora".
func _translate(raw: String) -> String:
	match raw:
		"spawn":
			return "learning"
		"wait_build":
			return "build"
		"watch", "wait_gold":
			return "watch"
		"gold":
			return "gold"
		"wait_evolve", "evolve":
			return "evolve"
		"wait_interrupt", "interrupt":
			return "interrupt"
		"wait_feint", "feint":
			return "feint"
		"wait_bite":
			return "bite"
		"feint_bitten":
			return "bitten"
		"finale":
			return "finale"
	return ""


## ─────────────────────────── A PLACA ───────────────────────────
## O nome que a OpponentCallPlaque pergunta (mesma assinatura do coach do
## novato — a placa herda CombatCallPlaque e não sabe de qual lado está).
func combat_stage() -> String:
	return _stage


func combat_call_active() -> bool:
	if not TUNING.enabled or game == null or game.game_over:
		return false
	return _stage != ""


## Segundos que faltam na etapa. Só o SINAL VERDE tem prazo próprio; as outras
## etapas duram o que a etapa do host durar (quem manda é o retrato).
func stage_left() -> float:
	if _stage != "over":
		return 0.0
	return maxf(0.0, TUNING.over_seconds - float(Time.get_ticks_msec() - _stage_ms) / 1000.0)


func combat_stage_left() -> float:
	return stage_left()


## O cronômetro é do NOVATO — é ele que tem que agir. Do lado do veterano um
## relógio correndo só viraria pressão à toa.
func stage_shows_timer() -> bool:
	return TUNING.timer_enabled and _stage == "over"


## ─────────────────────────── A TRAVA ───────────────────────────
## ANTI-TROLL: o dock do veterano fica trancado a aula inteira e a ai_brain joga
## por ele. Cai no SINAL VERDE — daí a partida é de verdade pros dois.
## (Mesma CoachGate da guia do novato: ela só pergunta o que está liberado.)
func gate_active() -> bool:
	if game == null or not TUNING.enabled or not TUNING.gate_enabled or game.game_over:
		return false
	# O dock do veterano deve nascer travado. Antes dependia da primeira etapa
	# chegar pelo snapshot; quando ele hospedava, havia uma janela em que podia
	# jogar livremente antes desse pacote. A única saída é o sinal verde final.
	return not _over


## O TABULEIRO INTEIRO fora do alcance (2026-09-12, pedido do usuário: "é pra
## TRAVAR as ações dele; se ele ficar mexendo vai bugar o tutorial"). A CoachGate
## já apagava o dock, mas o clique numa célula continuava abrindo o menu de
## contexto — porta dos fundos pra erguer torre, capturar e atrapalhar a aula do
## novato. Cai junto com o gate, no cartão AGORA VALE (por volta do turno
## `solo_until_beat`, o número que a placa dele anuncia).
func board_locked() -> bool:
	return gate_active()


func allowed_slots() -> PackedStringArray:
	return PackedStringArray()


func allowed_dock_slots() -> PackedStringArray:
	return PackedStringArray()


func allowed_actions() -> PackedStringArray:
	return PackedStringArray()


## O MENTIR escondido é coisa do novato — o veterano vê o dock de sempre (só
## apagado). Existe porque a CoachGate pergunta.
func feint_suppressed() -> bool:
	return false

extends RefCounted
class_name TeachingRoom
## teaching_room.gd — A REGRA DA SALA DE AULA (2026-09-09). Só o lobby usa.
##
## O novato pode criar OU entrar numa sala, como qualquer jogador. Ele é sempre
## o AZUL e sempre quem SIMULA a partida: quando entra na sala do veterano, o
## dono da sala continua sendo o veterano no Photon, mas a simulação troca de
## lado (ver swaps_sim_roles e NetManager.sim_roles_swapped).
## ver docs/notas/ui__first_match__opponent_coach.md#sala


## O jogador deste aparelho está no modo PRIMEIRA VEZ?
static func local_is_learner() -> bool:
	return MatchConfig.FIRST_MATCH_COACH_ENABLED and MatchConfig.first_match_coached


## ESTA SALA PRECISA TROCAR QUEM SIMULA? (2026-09-12) Só o host pergunta, e a
## resposta viaja no payload ("swap").
##
## O NOVATO É SEMPRE QUEM SIMULA, porque a aula inteira depende disso: o
## congelamento das lições roda no match_loop de quem simula, o boneco do
## veterano é a IA do vermelho (que só existe na máquina que simula) e as placas
## do veterano são alimentadas pelo retrato que vem de lá. Quando era o novato
## que abria a sala, isso saía de graça. Agora que é o VETERANO que abre e
## espera o novato entrar, os dois papéis se separam: ele continua dono da sala
## no Photon e o convidado passa a simular (ver NetManager.sim_roles_swapped).
static func swaps_sim_roles(peer_is_learner: bool) -> bool:
	if MatchConfig.FIRST_MATCH_COACH_ENABLED and peer_is_learner and not local_is_learner():
		return true
	return web_wants_swap()


## NAVEGADOR NUNCA SIMULA quando o outro é APP (2026-09-24): no navegador o
## jogo roda numa linha só e, como cliente, fica bem pior que como host... mas
## simular também pesa. Regra: se EU (dono da sala) estou no navegador e o outro
## não, quem simula é o outro. Os dois no navegador: fica como está.
static func web_wants_swap() -> bool:
	return OS.has_feature("web") and not NetManager.remote_peer_is_web


## HOST, no COMEÇAR: aplica a troca neste aparelho e devolve se ela aconteceu.
## Os dois caminhos que abrem partida online chamam isto (lobby_screen e a
## revanche em hero_select_online_sync), e o resultado viaja no payload.
##
## O HERÓI TAMBÉM TROCA: `player_hero` é o herói do AZUL nos DOIS aparelhos (ver
## match_setup._resolve_hero_ids), e o azul passou a ser o novato. Sem isto o
## veterano montaria a arena e as tropas com os lados invertidos.
static func apply_sim_swap(peer_is_learner: bool) -> bool:
	NetManager.sim_roles_swapped = swaps_sim_roles(peer_is_learner)
	MatchConfig.online_local_team = "blue" if NetManager.sim_is_host() else "red"
	if not NetManager.sim_roles_swapped:
		return false
	MatchConfig.remember_local_pick()
	var hero := str(MatchConfig.player_hero)
	var ultimate: int = MatchConfig.player_ultimate_index
	MatchConfig.player_hero = str(MatchConfig.ai_hero)
	MatchConfig.player_ultimate_index = MatchConfig.ai_ultimate_index
	MatchConfig.ai_hero = hero
	MatchConfig.ai_ultimate_index = ultimate
	return true


## A linha de estado da sala de aula — substitui a linha de
## evento/variante (a aula já é simplificada por definição, ver
## MatchConfig.simplified_run).
static func room_note() -> String:
	return "AULA · o veterano joga no automático."


## HOST apertou COMEÇAR: carimba a partida e o LADO do aprendiz nos dois
## aparelhos. `peer_is_learner` só é relevante no host, onde o convidado é P2.
static func stamp_on_start(peer_is_learner: bool = false) -> void:
	MatchConfig.teaching_match = MatchConfig.FIRST_MATCH_COACH_ENABLED \
		and (local_is_learner() or peer_is_learner)
	# O APRENDIZ É SEMPRE O AZUL. Não é convenção à toa: azul é o lado de quem
	# simula, e quem simula é sempre o novato (ver swaps_sim_roles). É isto que
	# deixa o boneco do veterano ser a IA do vermelho de sempre.
	MatchConfig.teaching_learner_team = "blue" if MatchConfig.teaching_match else ""

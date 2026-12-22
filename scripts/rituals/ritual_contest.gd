extends RefCounted
class_name RitualContest
## ritual_contest.gd — pedaço de ritual_system.gd (quebra de 2026-09-08): a
## disputa de captura (2 heróis mirando o mesmo alvo), o lance secreto e a
## resolução no estilo Rising Sun (vencedor paga o próprio lance, que vai
## inteiro pro perdedor).
## ver docs/notas/rituals__ritual_contest.md#cabecalho
var game: Node2D

func _init(match_node: Node2D) -> void:
	game = match_node

## Só quem chama isto decide QUANDO um leilão pode abrir — hoje é só…
## ver docs/notas/rituals__ritual_contest.md#start-capture-contest-if-needed
func _start_capture_contest_if_needed() -> bool:
	if not _is_capture_contest(game.blue_project, game.red_project):
		return false
	game.capture_contest = {"target": game.blue_project.target}
	game.blue_contest_bid = 0
	game.red_contest_bid = _choose_enemy_contest_bid()
	# A disputa ocupa a próxima batida: uma ordem secreta preparada antes de
	# ela abrir não pode furar o leilão.
	if str(game.queued_order.get("type", "")) == "hero_ultimate":
		game.blue_hero_ultimate_armed = false
	game.queued_order = {}
	game.order_sealed = false
	game.selected_action = ""
	game.tower_system._close_tower_menu()
	AudioManager.play_ui("LeilaoInicio")
	_show_floating_alert("DISPUTA PELA TORRE!", game.GOLD, game.blue_project.target)
	game.status = "Disputa iniciada: lances secretos serão revelados no próximo turno."
	return true

## Vale pra QUALQUER par de rituais mirando a MESMA célula (evoluir x profanar…
## ver docs/notas/rituals__ritual_contest.md#is-capture-contest
func _is_capture_contest(attempt_a: Dictionary, attempt_b: Dictionary) -> bool:
	if attempt_a.is_empty() or attempt_b.is_empty():
		return false
	if not game.ritual_orders.is_ritual_order(attempt_a) or not game.ritual_orders.is_ritual_order(attempt_b):
		return false
	if attempt_a.started_beat != attempt_b.started_beat:
		return false
	return attempt_a.target == attempt_b.target

func _choose_enemy_contest_bid() -> int:
	# DIFÍCIL: o lance sai do valor que ela enxerga no alvo, com uma faixa
	# aleatória por cima pra o jogador não conseguir decorar o número.
	if MatchConfig.ai_is_hard() and game.ai_brain != null:
		return game.ai_brain.contest_bid()
	# FÁCIL: prefere proteger uma captura real, mas não vê o lance do jogador.
	var desired_bid := 15 if game.red_project.type == "capture" else 10
	return game.snap_ai_bid(desired_bid, int(game.red_gold))

func _adjust_contest_bid(amount: int, team := "blue") -> void:
	if game.capture_contest.is_empty():
		return
	# CLIENTE online: o leilão é do lado VERMELHO e roda no host. O botão
	# manda o passo do lance (±5/±10) pro host aplicar em red_contest_bid —
	# mexer no blue_contest_bid local não valia nada.
	if team == "blue" and game.net_match != null and game.net_match.is_client():
		game.net_match.client_send_bid(amount)
		return
	var is_red := team == "red"
	var gold: int = game.red_gold if is_red else game.blue_gold
	var previous_bid: int = game.red_contest_bid if is_red else game.blue_contest_bid
	# Piso do lance: 0 na torre neutra (o prêmio ali é a própria torre), mas
	# o PREÇO do prêmio quando é uma RELÍQUIA.
	var floor_bid := int(game.capture_contest.get("floor", 0))
	var new_bid: int = clampi(previous_bid + amount, mini(floor_bid, gold), gold)
	if is_red:
		game.red_contest_bid = new_bid
	else:
		game.blue_contest_bid = new_bid
	if new_bid != previous_bid:
		game.contest_bid_pulse_left = game.CONTEST_BID_PULSE_DURATION
	game.match_ui._update_ui()

## Quem ganhar já concretiza o que estava fazendo no cast, na mesma hora que vence…
## ver docs/notas/rituals__ritual_contest.md#resolve-capture-contest
func _resolve_capture_contest() -> void:
	# O lance perdedor vai para o banco. O lance vencedor é entregue ao
	# perdedor; no empate, os dois lances são queimados.
	game.blue_contest_bid = mini(game.blue_contest_bid, game.blue_gold)
	game.red_contest_bid = mini(game.red_contest_bid, game.red_gold)
	# Os lances eram secretos até resolver e CONTINUAVAM secretos depois — só
	# o vencedor aparecia. Guarda os dois ANTES de zerar no fim, pra mostrar
	# "Azul X x Y Vermelho" no aviso e no status.
	var blue_bid: int = game.blue_contest_bid
	var red_bid: int = game.red_contest_bid
	var bid_score := "(Azul %d x %d Vermelho)" % [blue_bid, red_bid]
	# Aviso flutuante do RESULTADO: curto e sem caixa. A cor do texto e o
	# número maior já dizem quem venceu; o placar completo fica no status.
	var alert_score := "AZUL %d x %d VERMELHO" % [blue_bid, red_bid]
	if game.blue_contest_bid > game.red_contest_bid:
		game.blue_gold -= game.blue_contest_bid
		game.red_gold -= game.red_contest_bid
		game.red_gold += game.blue_contest_bid
		game.red_project = {}
		_remove_contest_cancellation_alerts()
		AudioManager.play_ui("LeilaoVencido")
		AudioManager.play_fala(game._hero_id_for_team("blue"), "Leilao")
		_show_floating_alert(alert_score, game.BLUE, game.capture_contest.target, false, 0.0, false, true)
		game.status = "Azul venceu a disputa. %s" % bid_score
		# RISING SUN: o lance vencedor (blue_bid) atravessa a tela da placa
		# do Azul pra a do Vermelho. Antes de _finalize (que pode concluir a
		# torre): o freeze tem que abrir aqui.
		game.ritual_freeze.begin_auction_payout("blue", "red", blue_bid, game.capture_contest.target)
		_finalize_contest_winner("blue")
	elif game.red_contest_bid > game.blue_contest_bid:
		game.blue_gold -= game.blue_contest_bid
		game.red_gold -= game.red_contest_bid
		game.blue_gold += game.red_contest_bid
		game.blue_project = {}
		_remove_contest_cancellation_alerts()
		AudioManager.play_ui("LeilaoPerdido")
		_show_floating_alert(alert_score, game.RED, game.capture_contest.target, false, 0.0, false, true)
		game.status = "Vermelho venceu a disputa. %s" % bid_score
		game.ritual_freeze.begin_auction_payout("red", "blue", red_bid, game.capture_contest.target)
		_finalize_contest_winner("red")
	elif game.blue_contest_bid == 0 and (game.blue_gold > 0 or game.red_gold > 0):
		# Lance 0 x 0 = os dois DESISTIRAM. A torre não fica "presa" neutra
		# por causa disso: quem ainda tinha ouro pra disputar leva. Só quando
		# NINGUÉM tem ouro (0 x 0 forçado) ela continua neutra, no `else`.
		game.blue_project = {}
		_remove_contest_cancellation_alerts()
		AudioManager.play_ui("LeilaoPerdido")
		_show_floating_alert("VERMELHO LEVOU", game.RED, game.capture_contest.target, false, 0.0, false, true)
		game.status = "Azul desistiu do leilão: Vermelho leva a torre. %s" % bid_score
		_finalize_contest_winner("red")
	else:
		game.blue_gold -= game.blue_contest_bid
		game.red_gold -= game.red_contest_bid
		game.blue_project = {}
		game.red_project = {}
		_show_floating_alert("EMPATE", game.GOLD, game.capture_contest.target, false, 0.0, false, true)
		game.status = "Empate na disputa: ambas as ações foram canceladas. %s" % bid_score
		# Empate DE VERDADE (lances iguais e > 0): os dois queimam, com pausa
		# curta e moedas caindo pra fora das placas. 0 x 0 sem ouro nenhum
		# não mexe em nada.
		if blue_bid > 0:
			game.ritual_freeze.begin_auction_burn(game.capture_contest.target)
	game.capture_contest = {}
	game.blue_contest_bid = 0
	game.red_contest_bid = 0
	game.contest_bid_pulse_left = 0.0

## Um FEINT vencedor é a única exceção que não conclui na hora: não tem nada de…
## ver docs/notas/rituals__ritual_contest.md#finalize-contest-winner
func _finalize_contest_winner(team: String) -> void:
	var rs: RitualSystem = game.ritual_system
	var project: Dictionary = rs._project(team)
	if str(project.get("type", "")).begins_with("feint"):
		project.started_beat = game.beat
		project.contest_winner = true
		rs._set_project(team, project)
		return
	game.ritual_progress._complete_project(team, project)

func _remove_contest_cancellation_alerts() -> void:
	# O resultado da disputa já comunica qual ação perdeu — não deixamos um
	# alerta de cancelamento concorrer visualmente com o aviso de vitória.
	var kept_alerts: Array[Dictionary] = []
	kept_alerts.assign(game.floating_alerts.filter(func(alert): return not str(alert.text).ends_with("CANCELADA!")))
	game.floating_alerts = kept_alerts

## blink_tail: pisca a ÚLTIMA palavra do texto (ex.: o número em "Forja Nível 2").
## ver docs/notas/rituals__ritual_contest.md#show-floating-alert
func _show_floating_alert(text: String, color: Color, target: Vector2i, blink_tail: bool = false, y_shift: float = 0.0, expire_with_freeze: bool = false, boxless: bool = false, level_up: bool = false) -> void:
	game.floating_alerts.append({"text": text, "color": color, "target": target, "age": 1.45, "blink_tail": blink_tail, "y_shift": y_shift, "expire_with_freeze": expire_with_freeze, "boxless": boxless, "level_up": level_up})

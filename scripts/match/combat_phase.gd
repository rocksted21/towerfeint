extends RefCounted
class_name CombatPhase
## combat_phase.gd — o COMBATE SEM RELÓGIO (2026-09-16): a virada não dura 7s,
## dura até a última tropa cair ou pontuar. Quem ganhou o choque no meio ainda
## tem que atravessar as torres. Mantém `game.beat_left` coerente pra todo
## mundo que lê ele (HUD, guarda do INTERROMPER, retrato online).
## ver docs/notas/match__combat_phase.md#cabecalho

const TUNING: CombatPhaseTuning = preload("res://tuning/combat_phase_tuning.tres")

var game: Node2D

## commit_orders já rodou nesta virada? Antes disso (turno zero, primeira
## batida) o relógio antigo manda.
var _armed := false
## Segundos de SIMULAÇÃO desde o começo do combate.
var _elapsed := 0.0
## O campo limpou: estamos no respiro final, beat_left contando pra zero.
var _settling := false
## Anti-travamento: assinatura do campo e desde quando ela não muda.
var _signature := -1.0
var _stall_since := 0.0
## Relógio separado para filas que ficam penduradas depois que todas as tropas
## saíram do campo. Mudanças de posição de cadáveres não reiniciam esta guarda.
var _empty_field_since := -1.0


func _init(match_node: Node2D) -> void:
	game = match_node


## Este modo está mandando na virada AGORA? Leilão aberto volta ao relógio
## fixo: o lance tem que ter prazo conhecido (ver MatchUIHud "REVELA EM").
func running() -> bool:
	return TUNING.enabled and _armed and game.capture_contest.is_empty()


## running() que vale no CLIENTE online também (lá o combate nunca é armado).
## ver docs/notas/match__combat_phase.md#live
func live() -> bool:
	if game.net_match != null and game.net_match.is_client():
		return TUNING.enabled and game.beat_left > 0.0 and game.capture_contest.is_empty()
	return running()


## O campo já limpou e a virada está no respiro final (HeroField não desce aqui).
func settling() -> bool:
	return _settling


## Segundos de combate desta virada (relógio do jogo; o baú da ultimate lê).
func elapsed() -> float:
	return _elapsed


## Fim por VIRADA ligado (a partida deixa de acabar pelo relógio de parede)?
func turn_limit_active() -> bool:
	return TUNING.enabled and TUNING.match_turn_limit > 0


func turn_limit() -> int:
	return TUNING.match_turn_limit


## O menu de opcoes so oferece PASSAR TURNO no combate, nunca no leilao ou na
## janela de ordens. Mantem a decisao autoritativa no mesmo modulo que fecha a
## virada normalmente.
func can_force_end() -> bool:
	# O cliente nao arma CombatPhase localmente: ele so recebe progresso e
	# beat_left do host. Ainda assim precisa enxergar o botao e poder enviar o
	# pedido durante o combate autoritativo atual.
	if game.net_match != null and game.net_match.is_client():
		return TUNING.enabled and game.beat_left > 0.0 and game.capture_contest.is_empty()
	return running() and game.beat_left > 0.0 and not _settling


## Encerra a virada depois da confirmacao. A fila atrasada pertence a esta
## virada e nao deve vazar para a proxima; tropas que ainda estiverem vivas
## continuam no campo, como no fim normal de uma virada.
func force_end() -> bool:
	if not can_force_end():
		return false
	var recovered_empty_field := _empty_field_has_blocking_residue()
	game.pending_troop_spawns.clear()
	if recovered_empty_field:
		_clear_empty_field_residue()
	if game.hero_lane_unit != null:
		game.hero_lane_unit.withdraw_all()
	_settling = false
	game.beat_left = 0.0
	return recovered_empty_field


## BeatCycle.commit_orders — a janela fechou, as ordens entraram, o combate
## desta virada começa.
func begin_combat() -> void:
	_armed = TUNING.enabled
	_elapsed = 0.0
	_settling = false
	_signature = -1.0
	_stall_since = 0.0
	_empty_field_since = -1.0
	if _armed:
		game.beat_left = game.BEAT_LENGTH


## BeatCycle.start_beat — a virada fechou.
func end_combat() -> void:
	_armed = false
	_settling = false
	_empty_field_since = -1.0


## Chamada UMA vez por quadro de simulação (MatchLoop, no lugar do
## `beat_left -= delta` de antes). `delta` já vem escalado pelo time_scale.
## ver docs/notas/match__combat_phase.md#tick
func tick(delta: float) -> void:
	if not running():
		game.beat_left -= delta
		return
	# Fim FORÇADO por fora (guia da primeira partida zera beat_left): respeita.
	if game.beat_left <= 0.0:
		return
	_elapsed += delta
	if _settling:
		game.beat_left -= delta
		return
	if _should_settle():
		_settling = true
		# HERÓI EM CAMPO: sai junto com o fecho da virada, na hora — a varredura
		# de HeroLaneUnit é a rede de segurança, não o caminho normal.
		if game.hero_lane_unit != null:
			game.hero_lane_unit.withdraw_all()
		game.beat_left = maxf(TUNING.settle_seconds, 0.05)
		return
	# Enquanto a briga rola a barra fica CHEIA — a virada não tem fim previsto.
	game.beat_left = game.BEAT_LENGTH


func _should_settle() -> bool:
	if TUNING.max_seconds > 0.0 and _elapsed >= TUNING.max_seconds:
		# O teto é um encerramento forçado: fila de spawn e efeitos de morte
		# ainda diferidos pertencem a esta virada e não podem reaparecer na
		# próxima. _clear_empty_field_residue preserva tropas que continuam vivas.
		_clear_empty_field_residue()
		game.status = "Limite do combate atingido; virada encerrada."
		return true
	if _elapsed < TUNING.min_seconds:
		return false
	# AULA DO MENTIR: o dia não fecha antes da IA morder o blefe (o teto acima
	# continua valendo). Ver FirstMatchCoach.holds_combat_for_bite.
	if game.first_match_coach != null and game.first_match_coach.holds_combat_for_bite():
		return false
	if field_clear():
		_empty_field_since = -1.0
		return true
	if TUNING.stall_seconds > 0.0 and _empty_field_can_be_recovered():
		if _empty_field_since < 0.0:
			_empty_field_since = _elapsed
		elif _elapsed - _empty_field_since >= TUNING.stall_seconds:
			_clear_empty_field_residue()
			game.status = "Campo vazio recuperado; virada encerrada."
			return true
	else:
		_empty_field_since = -1.0
	if TUNING.stall_seconds > 0.0:
		var signature := _field_signature()
		if absf(signature - _signature) > 0.001:
			_signature = signature
			_stall_since = _elapsed
		elif _elapsed - _stall_since >= TUNING.stall_seconds:
			return true
	return false


## Nenhuma tropa viva e nenhuma esperando pra nascer.
## ver docs/notas/match__combat_phase.md#field-clear
func field_clear() -> bool:
	# Uma torre destruida/capturada pode deixar uma entrada de reforco com
	# source_tower na fila. A fila normal limpa isso no tick seguinte, mas a
	# propria condicao de fim nao deve ficar dependente dessa ordem de chamadas.
	game.troop_system._prune_invalid_pending_spawns()
	if game.troop_system._has_pending_end_of_turn_effects():
		return false
	if not game.pending_troop_spawns.is_empty():
		return false
	for troop in game.troops:
		# O HERÓI EM CAMPO NÃO SEGURA A VIRADA (2026-09-18, ver HeroLaneUnit).
		# Ele é uma tropa pra todo o resto, mas dois heróis sozinhos na lane
		# manteriam a virada aberta pra sempre — que é exatamente o problema
		# que este redesenho do ultimate veio resolver. Quem decide o fim é o
		# resto do campo; eles saem junto (HeroLaneUnit._sweep).
		# ver docs/notas/match__combat_phase.md#heroi-nao-segura
		if HeroLaneUnit.is_unit(troop):
			# ...EXCETO ENQUANTO ELE AINDA PODE COBRAR NO NÚCLEO (2026-09-18):
			# se o campo limpou antes da hora (turno 2 ou 3, quase sem tropa), a
			# virada espera ele terminar a corrida. O teto está em
			# HeroLaneUnit.holds_turn — depois dele volta a não segurar nada.
			if game.hero_lane_unit != null and game.hero_lane_unit.holds_turn(troop):
				return false
			continue
		if game.troop_system._group_count(troop) > 0:
			return false
	return true


## Sem tropa viva capaz de segurar o combate, mas com filas de reforço ou efeitos
## diferidos ainda bloqueando field_clear(). Heróis que ainda podem pontuar ou
## voltar com um saque continuam protegidos por holds_turn().
func _empty_field_can_be_recovered() -> bool:
	for troop in game.troops:
		if game.troop_system._group_count(troop) <= 0:
			continue
		if HeroLaneUnit.is_unit(troop):
			if game.hero_lane_unit != null and game.hero_lane_unit.holds_turn(troop):
				return false
			continue
		return false
	return true


func _empty_field_has_blocking_residue() -> bool:
	return _empty_field_can_be_recovered() and (
		not game.pending_troop_spawns.is_empty()
		or game.troop_system._has_pending_end_of_turn_effects()
	)


## Limpa trabalho diferido somente quando não existe unidade viva que deva
## continuar lutando. Tropas vivas e heróis ainda em corrida ficam no tabuleiro.
func _clear_empty_field_residue() -> void:
	game.pending_troop_spawns.clear()
	game.troop_system._discard_pending_end_of_turn_effects()
	var survivors: Array[Dictionary] = []
	for troop in game.troops:
		if game.troop_system._group_count(troop) > 0:
			survivors.append(troop)
	game.troop_system._set_troops(survivors)


## Posição + vida de todo mundo num número só: se ele não muda, ninguém andou
## nem apanhou.
func _field_signature() -> float:
	var total := float(game.troops.size()) * 1000.0 + float(game.pending_troop_spawns.size())
	for troop in game.troops:
		total += float(troop.get("x", 0.0)) + float(game.troop_system._group_total_hp(troop)) * 0.01
	return total


## Quanto da virada já passou, 0 -> 1. É a barra de cast do ritual (a barra do
## turno no rodapé saiu em 2026-09-22). Fora deste modo é a conta antiga sobre
## BEAT_LENGTH.
## ver docs/notas/match__combat_phase.md#beat-progress
func beat_progress() -> float:
	# CLIENTE online: o host manda o número pronto (ver net_state) — aqui nada
	# arma, e a conta por beat_left daria barra vazia a virada inteira.
	if game.net_match != null and game.net_match.is_client():
		return _net_progress
	if not running():
		return clampf((game.BEAT_LENGTH - game.beat_left) / game.BEAT_LENGTH, 0.0, 1.0)
	var cast: float = clampf(_elapsed / maxf(TUNING.cast_bar_seconds, 0.001), 0.0, 1.0)
	if _settling:
		var settle_done: float = 1.0 - clampf(game.beat_left / maxf(TUNING.settle_seconds, 0.05), 0.0, 1.0)
		cast = maxf(cast, settle_done)
	return cast


## ─────────────────────────── ONLINE ───────────────────────────
## O progresso da virada vai pronto no retrato (padrão InterruptCharges).
var _net_progress := 0.0


func net_state() -> Dictionary:
	return {"cp_prog": beat_progress()}


func load_net_state(snap: Dictionary) -> void:
	_net_progress = clampf(float(snap.get("cp_prog", _net_progress)), 0.0, 1.0)

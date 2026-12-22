extends RefCounted
class_name TroopPairing
## troop_pairing.gd — O PAREAMENTO (2026-09-17, pedido do usuário: "a detecção
## de combate ser feita antes de chegar no range de verdade, a uns 3 grids,
## e as tropas irem se organizando pra não travarem atrás").
##
## Quem briga com quem é decidido a ~3 células, não no contato: cada corpo ganha
## UM par do outro time na mesma metade (mútuo = 1x1). Com par, ele se alinha e
## para só pro par; sem par, já desvia de longe. A vaga de briga
## (TroopBandDodge._slot_taken) lê daqui em vez de medir distância.
## Varredura só a cada `tick_seconds` ou por evento (par desfeito).
## ver docs/notas/troops__troop_pairing.md#cabecalho

const TUNING = preload("res://tuning/troop_pairing_tuning.tres")
const WinRush = preload("res://scripts/troops/troop_win_rush.gd")

## Referência viva ao par (só do host; fora do retrato).
const REF_KEY := "duel_ref"
## O `net_id` do par, que viaja no retrato pra linha do cliente (0 = sem par).
const ID_KEY := "duel_id"
## Carimbo da última varredura em que a tropa estava na lista (fora do retrato).
const SEEN_KEY := "_duel_seen"

## Resposta de `verdict` pra vaga de briga.
enum { UNDECIDED, SLOT_FREE, SLOT_TAKEN }

var game: Node2D
var ts
var _active := false
var _next_tick_at := -1.0
var _next_event_at := -1.0
var _last_clock := -INF
var _dirty := true
var _scan_gen := 0


func _init(match_node: Node2D, troop_system) -> void:
	game = match_node
	ts = troop_system


## Pareamento valendo? Lido de um cache refeito a cada quadro em `tick`.
func active() -> bool:
	return _active


func _compute_active() -> bool:
	if not TUNING.enabled or not bool(game.wide_central_lane):
		return false
	# Chave de obra pra comparar com a regra antiga — só contra a IA.
	if MatchDebug.pairing_off and MatchConfig.mode == MatchConfig.Mode.AI:
		return false
	return true


## Uma chamada por quadro (TroopCombat._troops_fight). Só VARRE quando vence o
## prazo ou quando um par foi desfeito; no resto é uma comparação de relógio.
func tick() -> void:
	var was_active := _active
	_active = _compute_active()
	if not _active:
		if was_active:
			_clear_all()
		return
	var now: float = float(game.animation_clock)
	# Relógio voltou (partida nova): os prazos antigos não valem.
	if now < _last_clock:
		_next_tick_at = -1.0
		_next_event_at = -1.0
		_dirty = true
	_last_clock = now
	var due: bool = now >= _next_tick_at or (_dirty and now >= _next_event_at)
	if not due:
		return
	_next_tick_at = now + TUNING.tick_seconds
	_next_event_at = now + TUNING.event_min_gap_seconds
	_dirty = false
	_rebuild()


## O par de `troop` AGORA, ou {}. Par que deixou de valer é desfeito aqui mesmo
## e antecipa o próximo pareamento — é o "morreu antes do combate" do pedido.
func partner(troop: Dictionary) -> Dictionary:
	var ref: Variant = troop.get(REF_KEY, null)
	if not (ref is Dictionary):
		return {}
	var mate: Dictionary = ref
	if _still_paired(troop, mate):
		return mate
	unlink(troop)
	return {}


## A vaga de briga de `troop` contra `enemy`, pelo par. UNDECIDED = a regra
## antiga (distância) decide: atirador, DOBRA-BRIGA sem par, ou ninguém pareado.
func verdict(troop: Dictionary, enemy: Dictionary) -> int:
	if not _active:
		return UNDECIDED
	# Quem atira tem vaga de APOIO/alcance própria: continua na regra antiga.
	if ts.combat.reach._is_ranged_troop(troop):
		return UNDECIDED
	var mine: Dictionary = partner(troop)
	if not mine.is_empty():
		if is_same(mine, enemy):
			return SLOT_FREE
		return SLOT_FREE if _contact_steal(troop, mine, enemy) else SLOT_TAKEN
	if bool(troop.get("variant_dobra_briga", false)):
		return UNDECIDED
	var theirs: Dictionary = partner(enemy)
	if theirs.is_empty():
		return UNDECIDED
	return SLOT_FREE if _contact_steal(troop, {}, enemy) else SLOT_TAKEN


## Distância em que o corpo a corpo pareado para (células), sempre dentro do golpe.
func stop_distance(troop: Dictionary) -> float:
	return minf(TUNING.melee_stop_pixels / float(game.CELL), ts._troop_attack_reach(troop) - 0.02)


## O corpo a corpo PAREADO segura o chão na distância da briga — por quadro, mas
## O(1) (só o par). Sem isto a checagem de 0,2s deixava os dois se atropelarem, e
## quem passou do par por uma rota de reposicionamento marchava pra longe dele.
## ver docs/notas/troops__troop_pairing.md#segura-o-chao
func hold(troop: Dictionary, delta: float) -> bool:
	if not _active or ts.combat.reach._is_ranged_troop(troop):
		return false
	var mate: Dictionary = partner(troop)
	if mate.is_empty():
		return false
	if not ts.combat.reach._direct_troop_combat_allowed(troop, mate):
		return false
	# RENOVA O CORREDOR LARGO (ver TroopBodyCorridor) enquanto o duelo está
	# ATIVO. Sem isto o empréstimo (aberto antes por flanco/desvio) vencia NO
	# MEIO da briga e o trilho fechava de volta pro sub-trilho estreito de
	# nascimento — se os dois nasceram em sub-faixas diferentes da mesma
	# metade (comum: uma torre alterna reforços entre duas), a briga só era
	# possível com o corredor aberto, e sumia sozinha alguns segundos depois
	# de trocar o primeiro golpe (o "coleira travou a altura" do log).
	# ver docs/notas/troops__troop_pairing.md#segura-o-corredor
	TroopBodyCorridor.open(game, troop)
	var distance: float = ts._combat_distance(troop, mate)
	if distance <= stop_distance(troop):
		return true
	var reach: float = ts._troop_attack_reach(troop)
	# FORA DA GRACE: ainda longe demais pra valer a pena perseguir — deixa a
	# marcha normal fazer o trabalho grosso de aproximar.
	if distance > reach + float(ts.combat.MELEE_IMPACT_REACH_GRACE):
		return false
	# DENTRO DA GRACE, sem chegar no golpe ainda: fecha os DOIS EIXOS JUNTOS
	# na mesma linha reta até o par, como uma rota de reposicionamento já faz —
	# não só x, não só altura em blocos
	# separados. Duas rodadas de conserto ANTERIORES (2026-09-18) tentaram só
	# um eixo por vez, com condições de "só se já cruzou"/"só se já alinhou": o
	# resultado, provado pelo log, era um `x` quase nunca EXATAMENTE alinhado
	# (a marcha normal ainda mexia nele quando `hold` desistia e devolvia
	# `false`) — dava só uns quadros raros de correção de altura, uma
	# convergência de olho-de-lesma (milésimos por meio segundo) que o
	# usuário via como "um foge, o outro não consegue bater". Mover os dois
	# eixos numa `move_toward` só, todo quadro que estiver na GRACE, fecha os
	# dois de vez sem depender de acaso.
	# ver docs/notas/troops__troop_pairing.md#segura-os-dois-eixos-juntos
	var span: float = maxf(float(game._lane_row_span(int(troop.get("lane", 0)))), 1.0)
	var step: float = float(game.TROOP_SPEED) * delta
	var current := Vector2(float(troop.x), float(troop.get("wide_offset", 0.5)) * span)
	var goal := Vector2(float(mate.x), clampf(float(mate.get("wide_offset", 0.5)), 0.0, 1.0) * span)
	var moved := current.move_toward(goal, step)
	var clamped_offset: float = TroopBandLock.clamp_to_home(game, ts, troop, moved.y / span)
	# Só desiste (`unlink`) se a COLEIRA recusar os dois eixos ao mesmo tempo —
	# aí é travamento de trilho de verdade (banda estreita demais, sem
	# corredor aberto), não falta de tentativa.
	if is_equal_approx(moved.x, float(troop.x)) and is_equal_approx(clamped_offset, float(troop.get("wide_offset", 0.5))):
		unlink(troop)
		return false
	troop.x = moved.x
	troop["wide_offset"] = clamped_offset
	return true


## Liga os dois (desfazendo o que cada um tinha).
func link(first: Dictionary, second: Dictionary) -> void:
	_detach(first)
	_detach(second)
	first[REF_KEY] = second
	second[REF_KEY] = first


## Desfaz o par de `troop` dos DOIS lados e antecipa o próximo pareamento.
func unlink(troop: Dictionary) -> void:
	if not troop.has(REF_KEY):
		return
	_detach(troop)
	_dirty = true


## ROUBA-POSTO: a elite herda o par do porrada que ela tirou da frente.
func transfer(from: Dictionary, to: Dictionary) -> void:
	if not _active:
		return
	var enemy: Dictionary = partner(from)
	if enemy.is_empty():
		return
	link(to, enemy)
	_dirty = true


## A tropa saiu da lista (morreu, pontuou, fundiu). Chamado por TroopSpawn.
func on_removed(troop: Dictionary) -> void:
	unlink(troop)


func _detach(troop: Dictionary) -> void:
	var ref: Variant = troop.get(REF_KEY, null)
	troop.erase(REF_KEY)
	if ref is Dictionary and is_same((ref as Dictionary).get(REF_KEY, null), troop):
		(ref as Dictionary).erase(REF_KEY)


## Só perguntas O(1): vivo, mútuo, mesma metade, ainda de frente um pro outro.
func _still_paired(troop: Dictionary, mate: Dictionary) -> bool:
	if not is_same(mate.get(REF_KEY, null), troop):
		return false
	if ts._group_count(troop) <= 0 or ts._group_count(mate) <= 0:
		return false
	if _busy(troop) or _busy(mate):
		return false
	if not TroopBandLock.same_grid_live(game, troop, mate, ts):
		return false
	var gap := _gap(troop, mate)
	return gap >= -TUNING.break_pass_cols and gap <= TUNING.pair_range_cols + TUNING.break_extra_cols


## Estados que tiram o corpo da briga normal (rota própria, travessia).
func _busy(troop: Dictionary) -> bool:
	return bool(troop.get("haunting", false)) or str(troop.get("outro", "")) != "" \
		or str(troop.get("intro", "")) != ""


## Quanto falta, no eixo da marcha, do AZUL até o VERMELHO (negativo = já se cruzaram).
func _gap(first: Dictionary, second: Dictionary) -> float:
	var blue: Dictionary = first if str(first.get("team", "")) == "blue" else second
	var red: Dictionary = second if is_same(blue, first) else first
	return float(red.get("x", 0.0)) - float(blue.get("x", 0.0))


## Pode entrar num par novo?
func _eligible(troop: Dictionary) -> bool:
	# Herói fazendo SKILL não entra em par de briga (ver troop_reach.gd#direct-troop-combat).
	if troop.has("hero_skill"):
		return false
	if ts._group_count(troop) <= 0 or _busy(troop):
		return false
	if int(troop.get("lane", -1)) != int(game.FIELD_LANE) or not bool(troop.get("entered_board", true)):
		return false
	if TroopRunnerRoute.is_runner(troop):
		return false
	# ARRANCADA: quem acabou de vencer o 1x1 não pega par novo enquanto corre.
	if WinRush.skips_fights(troop, float(game.animation_clock)):
		return false
	# Torre marchando (TowerMarch): não briga, então não segura par de ninguém.
	# MAESTRO em trânsito, pelo mesmo motivo (ver HeroMaestro.walks_through).
	if TowerMarch.is_walker(troop) or HeroMaestro.passes_by(troop):
		return false
	return true


## CONTATO VENCE INTENÇÃO: um corpo a corpo que ENCOSTOU no inimigo toma a vaga
## de um par que ainda nem chegou. Atirador nunca segura vaga contra quem encosta.
func _contact_steal(troop: Dictionary, mine: Dictionary, enemy: Dictionary) -> bool:
	if ts._combat_distance(troop, enemy) > ts._troop_attack_reach(troop):
		return false
	if not mine.is_empty() and _in_contact(troop, mine):
		return false
	var theirs: Dictionary = partner(enemy)
	if not theirs.is_empty() and _in_contact(theirs, enemy):
		return false
	if not _eligible(troop) or not _eligible(enemy):
		return false
	if not ts.combat.reach._direct_troop_combat_allowed(troop, enemy):
		return false
	link(troop, enemy)
	# Os dois que ficaram sem par voltam pro próximo pareamento.
	_dirty = true
	return true


func _in_contact(troop: Dictionary, enemy: Dictionary) -> bool:
	if ts.combat.reach._is_ranged_troop(troop):
		return false
	return ts._combat_distance(troop, enemy) <= ts._troop_attack_reach(troop) + float(ts.combat.MELEE_IMPACT_REACH_GRACE)


## A VARREDURA: valida os pares de pé e casa quem ficou sem par, por metade,
## da FRENTE pra trás. Pares válidos ficam (estável: a linha não pula de alvo).
func _rebuild() -> void:
	_scan_gen += 1
	for troop in game.troops:
		troop[SEEN_KEY] = _scan_gen
	var free_by_grid: Dictionary = {}
	for troop in game.troops:
		var ref: Variant = troop.get(REF_KEY, null)
		# Par que saiu da lista sem passar por TroopSpawn (corpo sem nó de cena).
		if ref is Dictionary and int((ref as Dictionary).get(SEEN_KEY, -1)) != _scan_gen:
			_detach(troop)
		if not partner(troop).is_empty() or not _eligible(troop):
			continue
		var grid: int = TroopBandLock.grid_index(game, troop, ts)
		if not free_by_grid.has(grid):
			free_by_grid[grid] = {"blue": [], "red": []}
		free_by_grid[grid]["blue" if str(troop.get("team", "")) == "blue" else "red"].append(troop)
	for grid in free_by_grid:
		_match_grid(free_by_grid[grid]["blue"], free_by_grid[grid]["red"])
	# Os `link` acima não são quebra: não pedem outra varredura.
	_dirty = false


func _match_grid(blues: Array, reds: Array) -> void:
	if blues.is_empty() or reds.is_empty():
		return
	blues.sort_custom(func(a, b): return float(a.x) > float(b.x))
	reds.sort_custom(func(a, b): return float(a.x) < float(b.x))
	var used: Array[bool] = []
	used.resize(reds.size())
	for blue in blues:
		var best := -1
		var best_cost := INF
		for index in reds.size():
			if used[index]:
				continue
			var red: Dictionary = reds[index]
			var gap := float(red.x) - float(blue.x)
			if gap < -TUNING.pair_pass_cols or gap > TUNING.pair_range_cols:
				continue
			var cost := absf(gap) + absf(ts._troop_row(red) - ts._troop_row(blue)) * TUNING.row_weight
			# Quem já trocou golpe fica junto: a trava de alvo pesa mais que a régua.
			if _locked_on(blue, red) or _locked_on(red, blue):
				cost -= 100.0
			if cost < best_cost:
				best_cost = cost
				best = index
		if best >= 0:
			used[best] = true
			link(blue, reds[best])


func _locked_on(troop: Dictionary, enemy: Dictionary) -> bool:
	return is_same(troop.get("combat_target_lock", null), enemy) or is_same(troop.get("attack_locked_enemy", null), enemy)


func _clear_all() -> void:
	for troop in game.troops:
		troop.erase(REF_KEY)
	_dirty = true

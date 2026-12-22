extends RefCounted
class_name UltChest
## ult_chest.gd — O BAÚ SURPRESA (2026-09-23). Uma LEITURA CONCRETA a mais:
## uns segundos depois do combate começar, um baú aparece na célula de evento.
## Tocar nele manda o herói buscar — e quem tem blefe de pé NÃO pode ir ("ou
## blefa, ou baú", FeintLock). Então herói saindo pro baú com obra de pé =
## obra de verdade, e o outro pode interromper sem medo.
##
## A obra de quem foi continua subindo sozinha. Quem chega primeiro espera o
## outro até o fim do combate: só um foi, ele leva; os dois chegaram, LEILÃO
## com o combate parado por trás (sem cronômetro). O conteúdo é SURPRESA: no
## fim do combate, time stop, caça-níquel, o prêmio voa até onde ele mora.
## Números em res://tuning/ult_chest_tuning.tres.
## ver docs/notas/events__ult_chest.md#cabecalho

const TUNING_PATH := "res://tuning/ult_chest_tuning.tres"
const UIKit := preload("res://scripts/ui/kit/ui_kit.gd")
## Varredura de quem largou o baú (re-caminho, leilão) — nunca por quadro.
const SWEEP_SECONDS := 0.5
## Kind do congelamento da revelação (ver RitualFreeze, BeatCycle, véu).
const FREEZE_KIND := "chest"
## A fumaça de quando o baú se perde (a mesma do estouro do Imp).
const SMOKE_SCENE := "res://scenes/Tropas/Demon/BurnExplosion.tscn"

var game: Node2D
var tuning: UltChestTuning

## Célula do baú vivo; (-1,-1) = nenhum no mapa.
var cell := Vector2i(-1, -1)
## Quem mandou buscar ESTE baú.
var claims := {"blue": false, "red": false}
## Dono já decidido (leilão no meio do combate); a revelação espera o fim dele.
var winner := ""
## Virada em que cada time mandou buscar o último baú — segura a obra dele subindo
## no fechamento da virada (ver keeps_casting).
var _claimed_beat := {"blue": -99, "red": -99}
## As viradas sorteadas da partida (uma por janela escolhida) e a próxima.
var _beats: Array[int] = []
var _beat_index := 0
var auction_open := false
## Leilão aberto no FIM do combate (a revelação vem depois das moedas).
var _auction_at_end := false
## Revelação em curso: {team, prize, seq}. Vazio = nenhuma.
var reveal := {}
var _reveal_seq := 0
## Vencedor esperando outro congelamento acabar pra revelar (moedas do leilão).
var _pending_reveal := ""

var node: UltChestNode = null
var spotlight := EventCellSpotlight.new()
var _auction_panel: UltChestAuction = null
var _sweep_left := 0.0
var _ai_react_at := -1.0
var _ai_done := false
## Espelho do cliente: a última revelação que ele já tocou.
var _client_reveal_seq := 0
## Último resultado de leilão (faixa grande nos dois aparelhos): {seq, winner, blue, red}.
var result := {}
var _result_seq := 0
var _client_result_seq := 0
## Relógio de parede do último toque atendido: o mesmo clique chega como mouse
## E como toque (emulate_touch_from_mouse), e o aviso saía duas vezes.
var _last_press_ms := -1000
## Janela em que um segundo toque é o eco do primeiro.
const PRESS_ECHO_MS := 250


func _init(match_node: Node2D) -> void:
	game = match_node
	tuning = ResourceLoader.load(TUNING_PATH) as UltChestTuning
	if tuning == null:
		tuning = UltChestTuning.new()


## Chamado uma vez no bootstrap, depois do layout (event_cell lê tower_rows).
## Sorteia QUANTOS baús (count_min..count_max) e, em cada janela escolhida, a
## virada. Só o host usa a agenda.
func setup() -> void:
	_beats.clear()
	_beat_index = 0
	if not tuning.enabled or MatchConfig.simplified_run() or tuning.windows.is_empty():
		return
	var count: int = clampi(randi_range(tuning.count_min, maxi(tuning.count_min, tuning.count_max)), 0, tuning.windows.size())
	var picks: Array = range(tuning.windows.size())
	picks.shuffle()
	picks = picks.slice(0, count)
	picks.sort()
	for i in picks:
		var window: Vector2i = tuning.windows[i]
		_beats.append(randi_range(window.x, maxi(window.x, window.y)))
	_log("agenda %s" % str(_beats))


func live() -> bool:
	return cell.x >= 0


## TRUE quando a virada do próximo baú chegou, mesmo se ele ainda não nasceu
## por estar esperando o combate começar ou a célula ficar livre.
func spawn_due_this_beat() -> bool:
	if live() or _beat_index >= _beats.size():
		return false
	if int(game.beat) < _beats[_beat_index] or game.map_event_system == null:
		return false
	var target: Vector2i = game.map_event_system.event_cell()
	return game.map_event.is_empty() and not game.towers.has(target) and not game.tower_footprint_owner.has(target)


## Uma linha por EVENTO do baú, nunca por quadro (tuning.debug_log).
func _log(message: String) -> void:
	if tuning.debug_log:
		print("[bau] virada=%d %s" % [int(game.beat), message])


func _is_client() -> bool:
	return game.net_match != null and game.net_match.is_client()


func _red_is_ai() -> bool:
	return not (game.net_match != null and game.net_match.active())


# ─────────────────────────── leitura (quem pergunta) ───────────────────────────

## O herói deste time está preso ao baú (indo ou esperando)? Os retornos
## automáticos pra obra/cantinho perguntam isto (ver RitualOrders).
func holds_hero(team: String) -> bool:
	if not live() or not bool(claims.get(team, false)):
		return false
	return not _hero_busy_elsewhere(team)


## A obra deste time sobe mesmo com o herói longe? Vale na virada que fecha o
## combate em que ele mandou buscar (RitualProgress._advance_projects).
func keeps_casting(team: String) -> bool:
	return int(_claimed_beat.get(team, -99)) == int(game.beat) - 1


## Quem levou comemora (dança de vitória, relógio de parede) durante a revelação.
func celebrating(team: String) -> bool:
	return not reveal.is_empty() and str(reveal.get("team", "")) == team


## Por que `team` não pode mandar buscar agora ("" = pode). "lie" = blefe de pé.
func claim_block(team: String) -> String:
	if not live() or auction_open or not winner.is_empty() or not reveal.is_empty():
		return "gone"
	if bool(claims.get(team, false)):
		return "already"
	if game.game_over or game.turn_phase == null or game.turn_phase.deciding():
		return "phase"
	if game.freeze_until_ms > 0 or not game.dual_confirm_kind.is_empty() or not game.capture_contest.is_empty():
		return "phase"
	if game.hero_stun != null and game.hero_stun.locked(team):
		return "stun"
	if _hero_busy_elsewhere(team):
		return "busy"
	var active: Dictionary = game.blue_active if team == "blue" else game.red_active
	if not active.is_empty():
		return "busy"
	# OU BLEFA, OU BAÚ — a mesma regra do INTERROMPER e do ULTIMATE.
	if FeintLock.blocks_chest(game, team):
		return "lie"
	return ""


func _hero_busy_elsewhere(team: String) -> bool:
	if game.hero_lane_unit != null and game.hero_lane_unit.deployed(team):
		return true
	return game.hero_ultimate_system != null and game.hero_ultimate_system.is_showing(team)


# ─────────────────────────── host: agenda e vida ───────────────────────────

## Uma vez por quadro de simulação, no HOST (MatchLoop, ao lado do map_event_system).
func tick(delta: float) -> void:
	if not live():
		_try_spawn()
		return
	if auction_open or not reveal.is_empty():
		return
	_sweep_left -= delta
	if _sweep_left <= 0.0:
		_sweep_left = SWEEP_SECONDS
		_keep_claimers_at_chest()
		_maybe_open_auction()
	_tick_ai()


func _try_spawn() -> void:
	if _beat_index >= _beats.size() or int(game.beat) < _beats[_beat_index]:
		return
	if game.game_over or game.combat_phase == null or not game.combat_phase.running():
		return
	if game.turn_phase != null and game.turn_phase.deciding():
		return
	if game.combat_phase.elapsed() < tuning.delay_seconds:
		return
	if game.freeze_until_ms > 0 or not game.dual_confirm_kind.is_empty():
		return
	var target: Vector2i = game.map_event_system.event_cell()
	# Célula ocupada (evento de sala online, torre no tabuleiro clássico): fica
	# pendente e tenta de novo no próximo combate.
	if not game.map_event.is_empty() or game.towers.has(target) or game.tower_footprint_owner.has(target):
		return
	_beat_index += 1
	_spawn(target)


func _spawn(target: Vector2i) -> void:
	cell = target
	claims = {"blue": false, "red": false}
	winner = ""
	auction_open = false
	_ai_done = false
	_ai_react_at = game.combat_phase.elapsed() + randf_range(tuning.ai_react_min, maxf(tuning.ai_react_min, tuning.ai_react_max))
	AudioManager.play_ui_local("Reliquia")
	_log("nasceu em %s" % str(target))
	_sync_node()


## BeatCycle.start_beat, logo depois de conclude_beat (a obra já subiu): o
## combate fechou. Dono decidido = revela; um foi = revela; dois = leilão
## (e a revelação vem depois das moedas); ninguém = some.
func on_combat_end() -> void:
	if not live() or auction_open or not reveal.is_empty():
		if live():
			_log("fim do combate ignorado (leilão=%s revelação=%s)" % [str(auction_open), str(not reveal.is_empty())])
		return
	_log("fim do combate: dono=%s azul=%s vermelho=%s" % [winner, str(claims.blue), str(claims.red)])
	if not winner.is_empty():
		_start_reveal(winner)
		return
	var blue: bool = bool(claims.blue)
	var red: bool = bool(claims.red)
	if blue and red:
		_auction_at_end = true
		_open_auction()
	elif blue:
		_start_reveal("blue")
	elif red:
		_start_reveal("red")
	else:
		_vanish()


## Herói que mandou buscar e ficou longe (voltou de um INTERROMPER, por
## exemplo) volta pro baú. A cada SWEEP_SECONDS, nunca por quadro.
func _keep_claimers_at_chest() -> void:
	for team in ["blue", "red"]:
		if not holds_hero(team):
			continue
		if game.hero_stun != null and game.hero_stun.stunned(team):
			continue
		var active: Dictionary = game.blue_active if team == "blue" else game.red_active
		var path: Array[Vector2i] = game.blue_path if team == "blue" else game.red_path
		if not active.is_empty() or not path.is_empty():
			continue
		if _adjacent(team):
			continue
		_walk_to_chest(team)


func _maybe_open_auction() -> void:
	if not winner.is_empty():
		return
	if bool(claims.blue) and bool(claims.red) and _adjacent("blue") and _adjacent("red"):
		if game.freeze_until_ms == 0 and game.dual_confirm_kind.is_empty():
			_auction_at_end = false
			_open_auction()


func _adjacent(team: String) -> bool:
	var hero: Vector2i = game._hero_cell(team)
	return absi(hero.x - cell.x) + absi(hero.y - cell.y) <= 1


func _walk_to_chest(team: String) -> void:
	var stand: Vector2i = game.map_event_system.stand_cell(team)
	if game._hero_cell(team) == stand:
		return
	game.ritual_system._set_path(team, game._manhattan_path(game._hero_cell(team), stand))


# ─────────────────────────── mandar buscar ───────────────────────────

## Toque no tabuleiro (OrderPlanning, antes da recusa de fase). true = o toque
## era no baú e foi atendido aqui, com ou sem sucesso.
func on_board_press(raw_cell: Vector2i) -> bool:
	if not live() or auction_open or not reveal.is_empty() or raw_cell.x < 0:
		return false
	if absi(raw_cell.x - cell.x) + absi(raw_cell.y - cell.y) > tuning.tap_reach:
		return false
	var now := Time.get_ticks_msec()
	if now - _last_press_ms < PRESS_ECHO_MS:
		return true
	_last_press_ms = now
	var team: String = game._local_build_team()
	var block := claim_block(team)
	if block == "already":
		return true
	if not block.is_empty():
		_refuse(team, block)
		return true
	if _is_client():
		AudioManager.play_ui("Clique")
		NetManager.send_order({"action": "ult_chest", "beat": int(game.beat)})
		return true
	claim(team)
	return true


func _refuse(team: String, block: String) -> void:
	AudioManager.play_ui("Erro")
	if node != null and is_instance_valid(node):
		node.shake()
	if block == "lie":
		game.status = tuning.lock_text
		game.ritual_system._show_floating_alert(UIKit.fold_accents(tuning.lock_text), ActionButtonAccent.color_for("feint"), cell, false, -22.0, false, true)
		game.floating_alerts[-1]["scale"] = tuning.lock_font_scale
	elif block == "busy":
		game.status = "HERÓI OCUPADO — tente quando ele chegar."
	else:
		game.status = "%s: BAÚ agora não." % game._team_name(team)


## Registra a ida e põe o herói a caminho. Só no host.
func claim(team: String) -> bool:
	if not claim_block(team).is_empty():
		return false
	claims[team] = true
	_claimed_beat[team] = int(game.beat)
	_log("%s foi buscar" % team)
	AudioManager.play_ui("Clique")
	game.status = "%s foi buscar o BAÚ." % game._team_name(team)
	_walk_to_chest(team)
	_sync_node()
	return true


## A IA espera a reação e decide pelo custo de sair do ritual. Sem ritual vivo
## para perder, pega o baú sempre; com ritual real, pesa a barra já acumulada.
func _tick_ai() -> void:
	if _ai_done or not _red_is_ai():
		return
	if game.combat_phase.elapsed() < _ai_react_at:
		return
	var block := claim_block("red")
	# Ordem a caminho, atordoamento ou uma janela de decisão podem passar. Não
	# queima a chance do baú por uma ocupação temporária: tenta de novo quando
	# o herói puder responder.
	if block in ["busy", "stun", "phase"]:
		return
	_ai_done = true
	if not block.is_empty():
		return
	if randf() > _ai_chest_greed():
		return
	claim("red")


## Ganância dinâmica: sair sem ritual ativo não sacrifica progresso, então a IA
## sempre pega. Durante um ritual real, quanto mais perto de concluir, maior o
## custo de sair. O blefe continua recusado por claim_block/FeintLock.
func _ai_chest_greed() -> float:
	var project: Dictionary = game.ritual_system._project("red")
	if project.is_empty():
		return 1.0
	var baseline := clampf(tuning.ai_greed, 0.0, 1.0)
	var progress: float = game.ritual_system._project_progress_ratio(project, true)
	return lerpf(1.0, baseline, progress)


# ─────────────────────────── leilão ───────────────────────────

func _open_auction() -> void:
	auction_open = true
	game.blue_contest_bid = 0
	game.red_contest_bid = 0
	if _red_is_ai():
		var raw := randi_range(tuning.ai_bid_min, maxi(tuning.ai_bid_min, tuning.ai_bid_max))
		game.red_contest_bid = game.snap_ai_bid(raw, int(game.red_gold))
	game.status = "Os dois foram ao BAÚ: LEILÃO."
	_log("leilão aberto (fim do combate=%s)" % str(_auction_at_end))
	# O combate para por trás (a confirmação dupla congela o mundo). Prazo de
	# auction_seconds com barra embaixo do OK: quando zera, valem os lances da tela.
	game.match_ui._begin_dual_confirm("ult_chest", auction_panel(), tuning.auction_seconds)
	_sync_node()


## A janela do leilão (criada na primeira vez que alguém pede).
func auction_panel() -> Panel:
	if _auction_panel == null or not is_instance_valid(_auction_panel):
		if game.hud == null:
			return null
		_auction_panel = UltChestAuction.build(game, tuning)
	return _auction_panel


## ±5/±10 do painel, lado local. O cliente manda a intenção; o host aplica.
func adjust_local_bid(amount: int) -> void:
	var team: String = game._local_build_team()
	AudioManager.play_ui("Clique")
	if _is_client():
		NetManager.send_order({"action": "chest_bid", "amount": amount})
		return
	_adjust_bid(team, amount)


func _adjust_bid(team: String, amount: int) -> void:
	if not auction_open:
		return
	var gold: int = int(game.blue_gold) if team == "blue" else int(game.red_gold)
	if team == "blue":
		game.blue_contest_bid = clampi(int(game.blue_contest_bid) + amount, 0, maxi(gold, 0))
	else:
		game.red_contest_bid = clampi(int(game.red_contest_bid) + amount, 0, maxi(gold, 0))


## Os dois apertaram OK (MatchUIModals._finish_dual_confirm_if_ready). Mesma
## regra do leilão da relíquia: os dois pagam o próprio lance e o lance
## vencedor vai pro perdedor; empate queima os dois e ninguém leva.
func on_auction_confirmed() -> void:
	if not auction_open:
		return
	auction_open = false
	var blue_bid: int = mini(int(game.blue_contest_bid), maxi(int(game.blue_gold), 0))
	var red_bid: int = mini(int(game.red_contest_bid), maxi(int(game.red_gold), 0))
	game.blue_contest_bid = 0
	game.red_contest_bid = 0
	game.blue_gold -= blue_bid
	game.red_gold -= red_bid
	var won := ""
	if blue_bid > red_bid:
		won = "blue"
		game.red_gold += blue_bid
		game.ritual_system._begin_auction_payout("blue", "red", blue_bid, cell)
	elif red_bid > blue_bid:
		won = "red"
		game.blue_gold += red_bid
		game.ritual_system._begin_auction_payout("red", "blue", red_bid, cell)
	elif blue_bid > 0:
		game.ritual_system._begin_auction_burn(cell)
	# O RESULTADO, grande, nos dois aparelhos (o "EMPATE" pequeno no tabuleiro
	# passou despercebido no primeiro teste).
	_result_seq += 1
	result = {"seq": _result_seq, "winner": won, "blue": blue_bid, "red": red_bid}
	_show_result()
	_log("leilão: azul %d x %d vermelho -> %s" % [blue_bid, red_bid, won if not won.is_empty() else "EMPATE"])
	if won.is_empty():
		_vanish()
		return
	# O perdedor é liberado (volta pra obra); o vencedor segue guardando o baú.
	claims[_rival(won)] = false
	if _auction_at_end:
		# Fim do combate: a revelação entra quando as moedas acabarem (on_thaw).
		_pending_reveal = won
	else:
		# Meio do combate: o baú já tem dono, a surpresa abre no fim do combate.
		winner = won
	_sync_node()


func _rival(team: String) -> String:
	return "red" if team == "blue" else "blue"


## A faixa do resultado (host na hora, cliente quando o retrato chega).
func _show_result() -> void:
	if game.hud == null or result.is_empty():
		return
	var banner := UltChestBanner.new()
	banner.name = "UltChestBanner"
	banner.setup(game, tuning, str(result.get("winner", "")), int(result.get("blue", 0)), int(result.get("red", 0)))
	game.hud.add_child(banner)


# ─────────────────────────── a surpresa ───────────────────────────

## Sorteia o prêmio (pesos do Inspector). FORÇA/VELOCIDADE saem do sorteio pra quem já tem.
func _draw_prize(team: String) -> String:
	var bag := {
		"ult": tuning.weight_ult, "gold": tuning.weight_gold,
		"wave": tuning.weight_wave, "forca": tuning.weight_forca,
		"velocidade": tuning.weight_velocidade,
	}
	for attr in ["forca", "velocidade"]:
		if game.hero_buff.get(team, {}).has(attr):
			bag[attr] = 0
	var total := 0
	for key in bag:
		total += int(bag[key])
	if total <= 0:
		return "gold"
	var roll := randi_range(1, total)
	for key in UltChestReveal.ORDER:
		roll -= int(bag.get(key, 0))
		if roll <= 0:
			return key
	return "gold"


## TIME STOP da revelação (RitualFreeze kind "chest"). Se outro congelamento
## estiver de pé, espera ele acabar (on_thaw).
func _start_reveal(team: String) -> void:
	if game.freeze_until_ms > 0:
		_pending_reveal = team
		_log("revelação na fila (congelamento %s de pé)" % str(game.freeze_kind))
		return
	_pending_reveal = ""
	_reveal_seq += 1
	reveal = {"team": team, "prize": _draw_prize(team), "seq": _reveal_seq}
	_log("revelação: %s leva %s" % [team, str(reveal.prize)])
	game.ritual_system._begin_dramatic_freeze(cell, false, "", tuning.reveal_seconds, FREEZE_KIND)
	_play_reveal()


## Desenho local da revelação (host na hora, cliente quando o retrato chega).
func _play_reveal() -> void:
	AudioManager.play_ui_local("Reliquia")
	# Baú pego: o brilho do chão sai junto (não espera o fim do congelamento).
	spotlight.hide()
	if node != null and is_instance_valid(node):
		node.play_open(tuning.reel_seconds + tuning.land_seconds)
	if game.hud == null:
		return
	var team := str(reveal.get("team", ""))
	var scene := UltChestReveal.new()
	scene.name = "UltChestReveal"
	var ult_icon: String = game.hero_ultimate_system.button_icon(team) if game.hero_ultimate_system != null else ""
	scene.setup(game, tuning, team, str(reveal.get("prize", "")), cell, ult_icon)
	game.hud.add_child(scene)


## RitualFreeze.thaw, no fim de QUALQUER congelamento (kind = o que acabou).
## Host: fim da revelação entrega o prêmio; fim das moedas do leilão abre a revelação.
func on_thaw(kind: String) -> void:
	if _is_client():
		return
	if kind == FREEZE_KIND and not reveal.is_empty():
		var team := str(reveal.team)
		var prize := str(reveal.prize)
		_apply_prize(team, prize)
		reveal = {}
		_clear(true)
		return
	if not _pending_reveal.is_empty() and live():
		_start_reveal(_pending_reveal)


func _apply_prize(team: String, prize: String) -> void:
	AudioManager.play_ui_staggered("Sucesso")
	AudioManager.play_fala(game._hero_id_for_team(team), "Reliquia")
	var word := UltChestReveal.word_for(tuning, prize)
	match prize:
		"ult":
			if game.hero_ultimate_system != null:
				game.hero_ultimate_system.grant_extra_use(team, tuning.ultimate_uses)
		"gold":
			if team == "blue":
				game.blue_gold += tuning.gold_amount
			else:
				game.red_gold += tuning.gold_amount
			game.cue_gold_reel(team)
		"wave":
			_spawn_free_wave(team)
		"forca":
			game.map_event_system._grant_attribute_buff(team, cell, {"attr": "forca", "value": tuning.forca_value})
		"velocidade":
			game.map_event_system._grant_attribute_buff(team, cell, {"attr": "velocidade", "value": tuning.velocidade_value})
	game.status = "%s abriu o BAÚ: %s" % [game._team_name(team), word]


## A mesma wave grátis da relíquia (MapEventSystem._grant_apply, ramo wave),
## saindo pela fileira do baú.
func _spawn_free_wave(team: String) -> void:
	var lane: int = int(game.FIELD_LANE) if game.wide_central_lane else int(game.CENTRAL_LANES[1])
	var band: float = MarchBand.band_for_any_row(game, int(cell.y)) if game.wide_central_lane else -1.0
	for i in tuning.wave_count:
		var wave_index := int(game.player_wave_number.get(team, 0))
		var slot := "melee_base" if wave_index % 2 == 0 else "alcance"
		var troop_type := str(game.HERO_TROOP_ROSTER.get(team, {}).get(slot, "skeleton"))
		game.player_wave_number[team] = wave_index + 1
		game.troop_system._spawn_wave(team, lane, troop_type, float(i) * 1.6, tuning.wave_level, band)


# ─────────────────────────── fim do baú ───────────────────────────

func _vanish() -> void:
	_puff()
	_clear(true)


## O baú se perde numa fumaça, e não de um corte seco (BurnExplosion.tscn).
func _puff() -> void:
	if node == null or not is_instance_valid(node) or node.opening():
		return
	var scene := ResourceLoader.load(SMOKE_SCENE) as PackedScene
	if scene == null:
		return
	var smoke := scene.instantiate() as Node2D
	smoke.position = node.position
	smoke.z_index = 3
	game.add_child(smoke)


func _clear(free_node: bool) -> void:
	cell = Vector2i(-1, -1)
	claims = {"blue": false, "red": false}
	winner = ""
	auction_open = false
	_auction_at_end = false
	_pending_reveal = ""
	spotlight.hide()
	if node != null and is_instance_valid(node):
		if free_node and not node.opening():
			node.queue_free()
	# Abrindo: o nó se solta sozinho quando a tampa termina (UltChestNode.play_open).
	node = null


## Cria/atualiza o desenho a partir do estado (host e cliente).
func _sync_node() -> void:
	if not live():
		return
	if node == null or not is_instance_valid(node):
		# REVELAÇÃO: o baú já abriu e sumiu sozinho — não renasce fechado no fim
		# da cena (era o "soltou o baú de novo" quando o prêmio chegava).
		if not reveal.is_empty():
			node = null
			return
		node = UltChestNode.new()
		node.name = "UltChest"
		node.z_index = 2
		node.setup(tuning, game._cell_to_pos(cell), game.BLUE, game.RED)
		game.add_child(node)
		spotlight.show_at(game, node.position, node.z_index)
	node.claim_blue = bool(claims.blue)
	node.claim_red = bool(claims.red)


# ─────────────────────────── rede ───────────────────────────

## Intenções do cliente (NetMatch._on_order_received). true = era do baú.
func on_net_order(order: Dictionary) -> bool:
	match str(order.get("action", "")):
		"ult_chest":
			if int(order.get("beat", -1)) == int(game.beat):
				claim("red")
			return true
		"chest_bid":
			_adjust_bid("red", int(order.get("amount", 0)))
			return true
	return false


## O prêmio só viaja DEPOIS de sorteado (na revelação) — antes disso nem o
## cliente sabe o que tem dentro.
func net_state() -> Dictionary:
	var hus = game.hero_ultimate_system
	return {
		"uc_x": cell.x, "uc_y": cell.y,
		"uc_cb": bool(claims.blue), "uc_cr": bool(claims.red),
		"uc_auction": auction_open,
		"uc_rv_seq": int(reveal.get("seq", 0)),
		"uc_rv_team": str(reveal.get("team", "")),
		"uc_rv_prize": str(reveal.get("prize", "")),
		"uc_res_seq": int(result.get("seq", 0)),
		"uc_res_w": str(result.get("winner", "")),
		"uc_res_b": int(result.get("blue", 0)),
		"uc_res_r": int(result.get("red", 0)),
		"ult_bonus_blue": int(hus.bonus_uses.get("blue", 0)) if hus != null else 0,
		"ult_bonus_red": int(hus.bonus_uses.get("red", 0)) if hus != null else 0,
	}


func load_net_state(snap: Dictionary) -> void:
	var was_live := live()
	cell = Vector2i(int(snap.get("uc_x", cell.x)), int(snap.get("uc_y", cell.y)))
	claims.blue = bool(snap.get("uc_cb", claims.blue))
	claims.red = bool(snap.get("uc_cr", claims.red))
	auction_open = bool(snap.get("uc_auction", auction_open))
	var hus = game.hero_ultimate_system
	if hus != null:
		hus.bonus_uses["blue"] = int(snap.get("ult_bonus_blue", hus.bonus_uses.get("blue", 0)))
		hus.bonus_uses["red"] = int(snap.get("ult_bonus_red", hus.bonus_uses.get("red", 0)))
	var seq: int = int(snap.get("uc_rv_seq", int(reveal.get("seq", 0))))
	if seq > 0:
		reveal = {"team": str(snap.get("uc_rv_team", reveal.get("team", ""))), "prize": str(snap.get("uc_rv_prize", reveal.get("prize", ""))), "seq": seq}
	else:
		reveal = {}
	if live():
		if not was_live:
			AudioManager.play_ui_local("Reliquia")
		_sync_node()
	if seq > 0 and seq != _client_reveal_seq:
		_client_reveal_seq = seq
		_play_reveal()
	var res_seq: int = int(snap.get("uc_res_seq", int(result.get("seq", 0))))
	if res_seq > 0:
		result = {"seq": res_seq, "winner": str(snap.get("uc_res_w", result.get("winner", ""))),
			"blue": int(snap.get("uc_res_b", result.get("blue", 0))), "red": int(snap.get("uc_res_r", result.get("red", 0)))}
		if res_seq != _client_result_seq:
			_client_result_seq = res_seq
			_show_result()
	if not live():
		if node != null and is_instance_valid(node) and not node.opening():
			_puff()
			node.queue_free()
		node = null
		spotlight.hide()

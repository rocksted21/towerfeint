extends RefCounted
class_name TroopFlank
## troop_flank.gd — a MANOBRA DE FLANCO (quebra de troop_movement.gd,
## 2026-09-09). Quando existe brecha pra contornar a linha inimiga, o arco que
## a tropa descreve pra passar por fora, o passo dentro do arco, o fim da
## manobra e o multiplicador de velocidade enquanto ela dura.
## ver docs/notas/troops__troop_flank.md#cabecalho
var game: Node2D
var ts: TroopSystem
var core: TroopMovement

func _init(match_node: Node2D, troop_system: TroopSystem, troop_movement: TroopMovement) -> void:
	game = match_node
	ts = troop_system
	core = troop_movement

## A VAGA DE FLANCO e o resto dos números editáveis da manobra.
## ver docs/notas/troops__troop_flank.md#vaga-de-flanco
const TUNING: TroopFlankTuning = preload("res://tuning/troop_flank_tuning.tres")
const TroopFlankBackSlot = preload("res://scripts/troops/troop_flank_back_slot.gd")
## MANOBRA DE FLANCO DO MELEE ELITE (2026-08-29, pedido do usuario: "usar flancos e…
## ver docs/notas/troops__troop_flank.md#flank-detect-range
const FLANK_DETECT_RANGE := 2.0
## (Aqui morava FLANK_ROW_SPEED_ROWS, a velocidade vertical propria da manobra.
## ver docs/notas/troops__troop_flank.md#flank-pass-margin
const FLANK_PASS_MARGIN := 0.12
## O quanto ele desvia de lado pra dar a volta, EM FILEIRAS.
## ver docs/notas/troops__troop_flank.md#flank-arc-rows
const FLANK_ARC_ROWS := 0.9
## Corrida da manobra (2026-08-29).
## ver docs/notas/troops__troop_flank.md#flank-speed-mult
const FLANK_SPEED_MULT := 3.0
## ...e a corrida ESCALA COM O NIVEL do elite (2026-08-29, pedido do usuario: "nivel 2…
## ver docs/notas/troops__troop_flank.md#flank-speed-level-step
const FLANK_SPEED_LEVEL_STEP := 0.2

## A corrida DESTE elite, ja com o nivel dele dentro.
func _flank_speed_mult(troop: Dictionary) -> float:
	var level := maxi(int(troop.get("visual_level", 1)), 1)
	return FLANK_SPEED_MULT * (1.0 + float(level - 1) * FLANK_SPEED_LEVEL_STEP)

## Desistencia. Sem isto, um elite que nao consegue passar (alvo empurrando junto…
## ver docs/notas/troops__troop_flank.md#flank-timeout
const FLANK_TIMEOUT := 4.5
## Descanso depois de uma manobra.
## ver docs/notas/troops__troop_flank.md#flank-cooldown
const FLANK_COOLDOWN := 2.5

## O elite NAO abre a briga (2026-08-29, pedido do usuario: "quando o elite detecta…
## ver docs/notas/troops__troop_flank.md#flank-ally-fight-range
const FLANK_ALLY_FIGHT_RANGE := 1.5
## Folga pra considerar que o tanque "vai chegar la antes de mim".
## ver docs/notas/troops__troop_flank.md#flank-tank-lead-slack
const FLANK_TANK_LEAD_SLACK := 0.6

## Vale a pena flanquear ESTE alvo agora?
## ver docs/notas/troops__troop_flank.md#flank-opportunity
## Quantas aliadas já estão rodeando ESTE alvo. Irmã da vaga de briga
## (TroopBandDodge._slot_taken) e decidida do mesmo jeito: sem estado, contando
## quem já está no estado `flanking` apontando pro mesmo inimigo.
## ver docs/notas/troops__troop_flank.md#vaga-de-flanco
func _flank_slot_taken(troop: Dictionary, target: Dictionary) -> bool:
	if not TUNING.enabled:
		return false
	var taken := 0
	for other in game.troops:
		if is_same(other, troop) or other.team != troop.team or ts._group_count(other) <= 0:
			continue
		# Quem já fechou o cerco e está batendo pelas costas continua dono da vaga.
		var rounding: bool = other.has("flanking") and other.get("flank_target_ref", {}) is Dictionary and is_same(other.get("flank_target_ref", {}), target)
		if not rounding and not TroopFlankBackSlot.holds(game, ts, other, target):
			continue
		taken += 1
		if taken >= TUNING.flank_slots:
			return true
	return false

## O inimigo mais perto À FRENTE, na mesma metade, dentro de FLANK_DETECT_RANGE.
## Quem ficou pra trás não vira flanco: a elite corria de volta atrás dele.
## ver docs/notas/troops__troop_flank.md#flank-target
func _flank_target(troop: Dictionary) -> Dictionary:
	var forward := 1.0 if str(troop.team) == "blue" else -1.0
	# 1x1: com PAR, a única briga que ela pode rodear é a dela.
	# ver docs/notas/troops__troop_flank.md#so-a-propria-briga
	if ts.pairing.active():
		var mate: Dictionary = ts.pairing.partner(troop)
		if not mate.is_empty():
			var mate_ahead := (float(mate.x) - float(troop.x)) * forward
			if mate_ahead > 0.0 and ts._combat_distance(troop, mate) <= FLANK_DETECT_RANGE \
					and ts.combat.reach._direct_troop_combat_allowed(troop, mate) and _fights_backwards(mate):
				return mate
			return {}
	var best: Dictionary = {}
	var best_distance := INF
	for other in game.troops:
		if other.team == troop.team or ts._group_count(other) <= 0 or str(other.get("outro", "")) != "":
			continue
		if (float(other.x) - float(troop.x)) * forward <= 0.0 or absf(float(other.x) - float(troop.x)) > FLANK_DETECT_RANGE:
			continue
		if not ts.combat.reach._direct_troop_combat_allowed(troop, other) or not _fights_backwards(other):
			continue
		var distance := ts._combat_distance(troop, other)
		if distance > FLANK_DETECT_RANGE or distance >= best_distance:
			continue
		# Briga com dono (1x1 de outro aliado) não é flanco dela.
		if TroopBandDodge._slot_taken(game, ts, troop, other):
			continue
		best_distance = distance
		best = other
	return best

## O ESPECIAL só briga pra frente (TroopReach._special_target_is_forward): rodeado,
## ninguém bate em ninguém e a elite seguia pro núcleo.
func _fights_backwards(target: Dictionary) -> bool:
	return ts._troop_slot_of_type(str(target.get("type", ""))) != "especial"

func _flank_opportunity(troop: Dictionary, target: Dictionary) -> bool:
	# VAGA DE FLANCO (2026-09-17): a porta abaixo diz se VALE rodear este alvo;
	# esta linha diz se AINDA CABE alguém rodeando ele. Sem ela, `fight_exists`
	# liberava a leva inteira de uma vez — quanto mais aliado brigando, mais
	# elites entravam, todas com o mesmo destino.
	if _flank_slot_taken(troop, target):
		return false
	# Já está batendo pelas costas: o cerco é o prêmio, não larga ele por outro.
	if TroopFlankBackSlot.fighting(game, ts, troop):
		return false
	# 1x1 (2026-09-17): só rodeia a PRÓPRIA briga. A leitura antiga "já tem aliado
	# brigando -> entra por trás" virava 2x1 e troca de lugar com o porrada.
	# ver docs/notas/troops__troop_flank.md#so-a-propria-briga
	if TroopBandDodge._slot_taken(game, ts, troop, target):
		return false
	# O pareamento já decidiu que a briga é dela: o tanque passa, ela rodeia.
	if ts.pairing.active() and is_same(ts.pairing.partner(troop), target):
		return true
	var tank_covering := false
	var my_distance := ts._combat_distance(troop, target)
	for other in game.troops:
		if is_same(other, troop) or other.team != troop.team or ts._group_count(other) <= 0:
			continue
		# Mesma METADE, não só mesma lane: briga ou tanque da outra faixa nunca
		# chega nesse alvo. ver docs/notas/troops__troop_flank.md#flank-target
		if not TroopBandLock.same_grid(game, other, target, ts):
			continue
		var their_distance := ts._combat_distance(other, target)
		if ts._is_frontline_troop(other) and their_distance <= my_distance + FLANK_TANK_LEAD_SLACK:
			tank_covering = true
			break
	return not tank_covering

func _start_flank_maneuver(troop: Dictionary, target: Dictionary) -> void:
	# Desvio velho não sobrevive à manobra: prendia a mira e puxava pra outra altura.
	TroopBandDodge.clear(troop)
	# O alvo É a briga dela: vira (ou continua) o par, e ninguém é repareado no meio.
	if ts.pairing.active() and not is_same(ts.pairing.partner(troop), target):
		ts.pairing.link(troop, target)
	# Rodear precisa da METADE, não do trilho de 48px (ver _flank_row).
	TroopBodyCorridor.open(game, troop)
	var span: float = core.pathing._row_span(troop)
	var home: float = float(troop.get("wide_offset", 0.5))
	var arc: float = FLANK_ARC_ROWS / span
	# O lado do desvio e RELATIVO AO ALVO: ele contorna pelo lado de fora, se afastando…
	# ver docs/notas/troops__troop_flank.md#theirs
	var theirs: float = clampf(float(target.get("wide_offset", 0.5)), 0.0, 1.0)
	var side := -1.0
	if home > theirs:
		side = 1.0
	# Empate (mesma altura exata, que e o caso mais comum quando os dois vem marchando de…
	# ver docs/notas/troops__troop_flank.md#bloco-13
	if is_equal_approx(home, theirs):
		side = 1.0 if home < 0.5 else -1.0
	# ALTURA ABSOLUTA, NAO DESVIO SOMADO (2026-08-29, pedido do usuario: "ele ja esta um…
	# ver docs/notas/troops__troop_flank.md#goal-row
	var goal_row := _flank_row(troop, theirs + side * arc)
	# Esse lado esbarra na borda do campo? Tenta o outro — mas so se o elite ja
	# nao estiver bem colocado deste lado (senao ele atravessaria o alvo de um
	# lado pro outro so pra obedecer a regra da borda, que e o oposto de rodear).
	if absf(goal_row - theirs) < arc * 0.5 and side * (home - theirs) < arc:
		var other := _flank_row(troop, theirs - side * arc)
		if absf(other - theirs) > absf(goal_row - theirs):
			side = -side
			goal_row = other
	# JA ESTA NO FLANCO: mantem a propria altura e so ultrapassa o alvo em x.
	# Sem isto ele "corrigia" a altura pra bater o valor exato do arco — um
	# passo lateral inutil, que era a parte robotica que o usuario apontou.
	if side * (home - theirs) >= arc:
		goal_row = home
	troop["flanking"] = "out"
	troop["flank_target_ref"] = target
	troop["flank_home_row"] = home
	troop["flank_arc_row"] = goal_row
	troop["flank_elapsed"] = 0.0
	troop["haunting_rolled"] = false
	# VAGA DE COSTAS: quem rodeia chega podendo bater (ver TroopFlankBackSlot).
	TroopFlankBackSlot.claim(troop, target)
	# O ALVO PARA ENQUANTO ELA RODEIA (2026-09-17, ver TroopFlankStun): o
	# destino acima foi calculado UMA vez, e só vale até o fim se o alvo não
	# andar. Teto e release ficam no módulo.
	TroopFlankStun.grab(game, troop, target)

func _advance_flank_maneuver(troop: Dictionary, delta: float) -> void:
	var blue_side: bool = str(troop.team) == "blue"
	var move_speed := float(ts._troop_stats(troop).get("move_speed", game.TROOP_SPEED)) * float(troop.get("move_speed_scale", 1.0)) * ts._hero_velocity_scale(str(troop.team))
	var target: Dictionary = troop.get("flank_target_ref", {})
	var target_gone: bool = target.is_empty() or ts._group_count(target) <= 0
	# Estourou o tempo (ver FLANK_TIMEOUT) ou o alvo morreu no meio da volta: encerra e…
	# ver docs/notas/troops__troop_flank.md#bloco-15
	troop["flank_elapsed"] = float(troop.get("flank_elapsed", 0.0)) + delta
	if float(troop.flank_elapsed) >= FLANK_TIMEOUT or target_gone:
		_finish_flank_maneuver(troop, {})
		return
	# O congelamento durante o golpe NAO fica mais aqui: virou regra do jogo
	# inteiro, logo no comeco de _move_troops (ver "ANDA OU BATE"). Este bloco so
	# roda quando a tropa nao esta no meio de um ataque.
	var step: float = move_speed * _flank_speed_mult(troop) * delta
	TroopBodyCorridor.open(game, troop)
	if str(troop.get("flanking", "out")) == "out":
		# Vai DIRETO pro ponto de ultrapassagem, na diagonal (ver _flank_step_toward).
		# ver docs/notas/troops__troop_flank.md#margin-dir
		var margin_dir := FLANK_PASS_MARGIN if blue_side else -FLANK_PASS_MARGIN
		var reached := _flank_step_toward(troop, float(target.x) + margin_dir, float(troop.get("flank_arc_row", 0.5)), step)
		var passed: bool = (float(troop.x) > float(target.x) + FLANK_PASS_MARGIN) if blue_side else (float(troop.x) < float(target.x) - FLANK_PASS_MARGIN)
		if passed or reached:
			troop["flanking"] = "in"
		return
	# "in": fecha o cerco VOLTANDO EM CIMA DO ALVO, agora pelo lado de tras.
	# ver docs/notas/troops__troop_flank.md#bloco-17
	_flank_step_toward(troop, float(target.x), clampf(float(target.get("wide_offset", 0.5)), 0.0, 1.0), step)
	# Fecha na DISTÂNCIA DA BRIGA, não na borda do alcance: na borda, 1px de
	# deriva soltava os dois de costas e a elite ia embora pro núcleo.
	# ver docs/notas/troops__troop_flank.md#fecha-dentro-do-golpe
	if ts._combat_distance(troop, target) <= ts.pairing.stop_distance(troop):
		_finish_flank_maneuver(troop, target)

## Um passo EM LINHA RETA rumo a um ponto do campo, os dois eixos de uma vez.
## ver docs/notas/troops__troop_flank.md#flank-step-toward
func _flank_step_toward(troop: Dictionary, goal_x: float, goal_offset: float, step: float) -> bool:
	var span: float = core.pathing._row_span(troop)
	# Roda depois do clamp geral de TroopMovement: usa a MESMA régua dele, senão
	# os dois discordam e a elite treme contra o trilho (ver _flank_row).
	goal_offset = _flank_row(troop, goal_offset)
	var current := Vector2(float(troop.x), float(troop.get("wide_offset", 0.5)) * span)
	var goal := Vector2(goal_x, goal_offset * span)
	var moved := current.move_toward(goal, step)
	troop.x = moved.x
	troop["wide_offset"] = _flank_row(troop, moved.y / span)
	return moved.is_equal_approx(goal)

## Sai do estado de flanco. `target` vazio = manobra abortada (tempo estourou ou
## o alvo morreu), entao ninguem quebra formacao — so a manobra concluida
## premia.
func _finish_flank_maneuver(troop: Dictionary, target: Dictionary) -> void:
	# Solta o alvo agarrado no começo. Lê a referência VIVA (e não o `target`
	# do parâmetro, que vem vazio quando a manobra aborta) porque o alvo precisa
	# voltar a andar dos dois jeitos — chegando nele ou desistindo dele.
	TroopFlankStun.release(game, troop, troop.get("flank_target_ref", {}))
	troop.erase("flanking")
	troop.erase("flank_target_ref")
	troop.erase("flank_arc_row")
	troop.erase("flank_home_row")
	troop.erase("flank_elapsed")
	troop["flank_cooldown_until"] = game.animation_clock + FLANK_COOLDOWN
	if target.is_empty():
		TroopFlankBackSlot.release(troop)
	else:
		core.pathing._break_formation(target)


## A altura que a manobra pode usar, pela régua ÚNICA da trava de faixa — com o
## corredor emprestado aberto, é a metade inteira. Clampar pelo trilho cru deixava
## o arco a ~12px do alvo e a elite atravessava o corpo dele em vez de rodear.
## ver docs/notas/troops__troop_flank.md#flank-row
func _flank_row(troop: Dictionary, offset: float) -> float:
	return TroopBandLock.clamp_to_home(game, ts, troop, offset)

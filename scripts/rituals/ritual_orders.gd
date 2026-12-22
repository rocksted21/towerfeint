extends RefCounted
class_name RitualOrders
## ritual_orders.gd — pedaço de ritual_system.gd (quebra de 2026-09-08): dar
## início a uma ordem (mover/construir/interromper/...), o passo a passo do
## herói andando, e o que acontece quando ele chega (começar/retomar/
## empurrar pra pausa o ritual atual).
## ver docs/notas/rituals__ritual_orders.md#cabecalho
const MarkedTowerLock = preload("res://scripts/towers/marked_tower_lock.gd")
const ActionLocks = preload("res://scripts/match/action_locks.gd")
var game: Node2D

func _init(match_node: Node2D) -> void:
	game = match_node

## Larga o ritual PRÓPRIO na hora em que MOVER ou o ULTIMATE vai tirar o herói de…
## ver docs/notas/rituals__ritual_orders.md#maybe-abandon-departed-project
func maybe_abandon_departed_project(team: String, order: Dictionary) -> void:
	if order.type != "move" and order.type != "hero_ultimate":
		return
	var rs: RitualSystem = game.ritual_system
	var project := rs._project(team)
	if project.is_empty():
		return
	var target: Vector2i = order.get("target", Vector2i(-1, -1))
	if project.target == target:
		return
	# TRAVA 09-30: o ULT PAUSA a obra sem perder progresso — o herói volta sozinho depois.
	if order.type == "hero_ultimate" and ActionLocks.ult_keeps_obra():
		project["_frozen_pause"] = true
		rs._set_project(team, {})
		rs._set_paused_project(team, project)
		return
	game.ritual_progress._abandon_project(team, project.target)

func begin_order(order: Dictionary, team: String) -> bool:
	if TowerSell.refuse_order_during_attack(game, order, team):
		clear_active_order(team)
		return false
	# TORRE MARCADA (09-30): vender/enviar/evoluir a torre sob ataque não sai (IA e online inclusos).
	if MarkedTowerLock.blocks(game, order, team):
		if team == game._local_build_team():
			MarkedTowerLock.alert(game, order.target)
		clear_active_order(team)
		return false
	maybe_abandon_departed_project(team, order)
	var rs: RitualSystem = game.ritual_system
	match order.type:
		"wave":
			var wave_index := int(game.player_wave_number.get(team, 0))
			var wave_slot := "melee_base" if wave_index % 2 == 0 else "alcance"
			var troop_type := str(game.HERO_TROOP_ROSTER.get(team, {}).get(wave_slot, "skeleton"))
			var troop_data: Dictionary = game.TROOP_TYPES.get(troop_type, {})
			game.player_wave_number[team] = wave_index + 1
			# A GRID DA WAVE (2026-09-14): a fileira que o clique mirou, pela
			# mesma régua da torre. Sem isto os três nasciam em alturas
			# sorteadas — o "nasceu no grid errado" que o usuário relatou.
			var wave_band: float = -1.0
			if game.wide_central_lane:
				wave_band = MarchBand.band_for_any_row(game, int(order.get("feeder_row", order.lane)))
			game.troop_system._spawn_wave(team, int(order.lane), troop_type, 0.0, 1, wave_band)
			game.status = "%s revelou WAVE %s: 3 %s entraram na rota." % [game._team_name(team), game._lane_name(int(order.lane)), str(troop_data.get("name", "tropas")).to_lower()]
			finish_order(team)
			return true
		"tower", "feint", "upgrade", "resume", "capture", "profane", "feint_capture", "feint_profane", "feint_upgrade", "hero_anthem", "sell", "feint_sell", "send", "feint_send":
			return begin_order_next_to_target(order, team)
		"assault":
			# HERÓI ATACA TORRE: cobra a mana e anda pro lado da torre (ver tower_assault.gd).
			return game.tower_assault != null and game.tower_assault.begin(order, team)
		"prepare":
			# PREPARAR na base: o herói volta pra casa e o preparo vai pro fogo na
			# chegada (ver HeroPrepare). Não vira ritual — nada pra interromper.
			return game.hero_prepare != null and game.hero_prepare.begin(order, team)
		"hero_ultimate":
			# A AÇÃO da virada é consumida na hora, igual "wave" — mas o
			# ESPETÁCULO visual roda no seu próprio relógio real, em
			# paralelo, sem prender o loop de virada/beat.
			game.hero_ultimate_system._begin(team, float(order.get("band", -1.0)))
			finish_order(team)
			return true
		"move":
			# RELÍQUIA: os dois heróis clicam na MESMA célula do evento.
			# ver docs/notas/rituals__ritual_orders.md#move-target
			var move_target: Vector2i = order.target
			if not game.map_event.is_empty() and move_target == game.map_event.get("cell", Vector2i(-1, -1)):
				move_target = game.map_event_system.stand_cell(team)
			set_path(team, game._manhattan_path(game._hero_cell(team), move_target))
			return true
		"interrupt":
			var destination := rs._find_interrupt_stand_cell(team, order)
			if destination == Vector2i(-1, -1):
				report_no_space(team, order.target)
				clear_active_order(team)
				return false
			if game._hero_cell(team) == destination:
				# Não ganha um turno extra se o herói já está ao lado — isso
				# preserva a resposta à última etapa do ritual inimigo.
				game.ritual_progress._resolve_interrupt_order(team, order)
				clear_active_order(team)
			# INVESTIDA COM TIME STOP: o tempo para no clique e o herói
			# atravessa o mapa, em vez de sair andando e (no ritmo de turno
			# real) nunca chegar. Vale pros dois lados. Ver interrupt_dash.gd.
			elif game.ritual_system.interrupt_dash.start(team, order, destination):
				pass
			else:
				# Investida recusada (já havia uma cena dramática de pé): o
				# herói vai a pé, como antes.
				set_path(team, game._manhattan_path(game._hero_cell(team), destination))
			return true
	return false

func begin_order_next_to_target(order: Dictionary, team: String) -> bool:
	var rs: RitualSystem = game.ritual_system
	var destination := rs._stand_cell_for_order(team, order)
	if destination == Vector2i(-1, -1):
		destination = rs._find_free_adjacent_cell(team, order)
	if destination == Vector2i(-1, -1):
		report_no_space(team, order.target)
		clear_active_order(team)
		return false
	set_path(team, game._manhattan_path(game._hero_cell(team), destination))
	return true

func move_heroes() -> void:
	if game.hero_step_clock < game.HERO_STEP_TIME:
		return
	game.hero_step_clock = 0.0
	advance_hero("blue")
	advance_hero("red")
	send_hero_back_to_paused_ritual("blue")
	send_hero_back_to_paused_ritual("red")
	send_hero_back_to_active_project("blue")
	send_hero_back_to_active_project("red")
	send_idle_hero_home("blue")
	send_idle_hero_home("red")

## Volta automática ao ritual em pausa: quando o herói acaba o que largou o ritual pra…
## ver docs/notas/rituals__ritual_orders.md#send-hero-back-to-paused-ritual
func send_hero_back_to_paused_ritual(team: String) -> void:
	var rs: RitualSystem = game.ritual_system
	if game.tower_health != null and game.tower_health.guard != null and game.tower_health.guard.locked(team):
		return
	# BAÚ DA ULTIMATE: quem mandou buscar fica lá até o fim do combate (ver UltChest).
	if game.ult_chest != null and game.ult_chest.holds_hero(team):
		return
	# Batendo numa torre rival: a obra espera o ataque acabar (ver tower_assault.gd).
	if game.tower_assault != null and game.tower_assault.busy(team):
		return
	# Na lane (ULT/skill): a obra pausada espera ele voltar (trava 09-30, action_locks.gd).
	if game.hero_lane_unit != null and game.hero_lane_unit.deployed(team):
		return
	if not game.capture_contest.is_empty():
		return
	if Time.get_ticks_msec() < game.freeze_until_ms:
		return
	# Mesma trava do ultimate que send_idle_hero_home tem: um ritual pausado
	# não pode puxar o herói pra fora do golpe no meio dele.
	if game.hero_ultimate_system.is_showing(team):
		return
	var active: Dictionary = game.blue_active if team == "blue" else game.red_active
	if not active.is_empty():
		return
	if not rs._project(team).is_empty() or not rs._pending_interrupt(team).is_empty():
		return
	var path: Array[Vector2i] = game.blue_path if team == "blue" else game.red_path
	if not path.is_empty():
		return
	if team == "blue" and not game.queued_order.is_empty():
		return
	# Ainda montando guarda na relíquia: segura a posição até o evento
	# resolver. `not has("won_by")`: depois do leilão a relíquia já tem dono
	# — o perdedor volta pro ritual dele em vez de esperar _grant_apply.
	if not game.map_event.is_empty() and not game.map_event.has("won_by"):
		var relic: Vector2i = game.map_event.get("cell", Vector2i(-1, -1))
		var hero: Vector2i = game._hero_cell(team)
		if relic.x >= 0 and absi(hero.x - relic.x) + absi(hero.y - relic.y) <= 1:
			return
	var paused := rs._paused_project(team)
	if paused.is_empty():
		return
	var order := {"type": "resume", "target": paused.target, "cost": 0}
	# Anel adjacente todo bloqueado agora: não força (evitaria spam de "sem
	# espaço"). Tenta de novo quando abrir vaga.
	if rs._stand_cell_for_order(team, order) == Vector2i(-1, -1) and rs._find_free_adjacent_cell(team, order) == Vector2i(-1, -1):
		return
	if team == "blue":
		game.blue_active = order
	else:
		game.red_active = order
	game.status = "%s está voltando para retomar o ritual em %s." % [game._team_name(team), game._cell_name(paused.target)]
	begin_order(order, team)

## Volta automática pro RITUAL PRÓPRIO ainda ATIVO, depois de um INTERROMPER…
## ver docs/notas/rituals__ritual_orders.md#send-hero-back-to-active-project
func send_hero_back_to_active_project(team: String) -> void:
	var rs: RitualSystem = game.ritual_system
	# DEFESA EM PESSOA travada: a obra espera ele segurar a pancada (ver tower_guard.gd).
	if game.tower_health != null and game.tower_health.guard != null and game.tower_health.guard.locked(team):
		return
	# BAÚ DA ULTIMATE: quem mandou buscar fica lá até o fim do combate (ver UltChest).
	if game.ult_chest != null and game.ult_chest.holds_hero(team):
		return
	if game.tower_assault != null and game.tower_assault.busy(team):
		return
	if not game.capture_contest.is_empty():
		return
	if Time.get_ticks_msec() < game.freeze_until_ms:
		return
	if game.hero_ultimate_system.is_showing(team):
		return
	var active: Dictionary = game.blue_active if team == "blue" else game.red_active
	if not active.is_empty():
		return
	if not rs._pending_interrupt(team).is_empty():
		return
	var path: Array[Vector2i] = game.blue_path if team == "blue" else game.red_path
	if not path.is_empty():
		return
	if team == "blue" and not game.queued_order.is_empty():
		return
	var project := rs._project(team)
	if project.is_empty():
		return
	if rs._hero_near(team, project.target, str(project.get("slot", ""))):
		return
	var order := {"type": str(project.get("type", "tower")), "target": project.target, "slot": str(project.get("slot", ""))}
	var cell := active_project_stand_cell(team, project)
	if cell == Vector2i(-1, -1):
		cell = rs._find_free_adjacent_cell(team, order)
	if cell == Vector2i(-1, -1):
		return
	game.status = "%s está voltando para o ritual em %s." % [game._team_name(team), game._cell_name(project.target)]
	set_path(team, game._manhattan_path(game._hero_cell(team), cell))

## Célula onde este time estava plantado castando o ritual ATIVO — mesma
## checagem de _stand_cell_for_order, só que lida de `project` (o ritual
## ainda ATIVO) em vez de `_paused_project`.
func active_project_stand_cell(team: String, project: Dictionary) -> Vector2i:
	var rs: RitualSystem = game.ritual_system
	var cell: Vector2i = project.get("stand_cell", Vector2i(-1, -1))
	if cell == Vector2i(-1, -1) or not game._valid_cell(cell):
		return Vector2i(-1, -1)
	if game.towers.has(cell) or game.tower_footprint_owner.has(cell) or rs._cell_reserved_by_other_hero(cell, team):
		return Vector2i(-1, -1)
	var footprint := rs._order_footprint_cells({
		"type": str(project.get("type", "tower")),
		"target": project.target,
		"slot": str(project.get("slot", "")),
	})
	var touches := false
	for body_cell in footprint:
		if cell == body_cell:
			return Vector2i(-1, -1)
		if cell.distance_squared_to(body_cell) == 1:
			touches = true
	return cell if touches else Vector2i(-1, -1)

## Célula-casa do herói, do lado do dock (ver HeroMotion.home_cell).
func hero_home(team: String) -> Vector2i:
	return HeroMotion.home_cell(game, team)

## Herói ocioso = sem ordem ativa, sem caminho pendente, sem ritual (vivo ou pausado)…
## ver docs/notas/rituals__ritual_orders.md#hero-is-idle
func hero_is_idle(team: String) -> bool:
	var rs: RitualSystem = game.ritual_system
	if not rs._project(team).is_empty() or not rs._paused_project(team).is_empty():
		return false
	if not rs._pending_interrupt(team).is_empty():
		return false
	var active: Dictionary = game.blue_active if team == "blue" else game.red_active
	if not active.is_empty():
		return false
	# Batendo numa torre rival não é ocioso: sem isto ele voltava pra casa no meio.
	if game.tower_assault != null and game.tower_assault.busy(team):
		return false
	# Defesa travada / de guarda (DEFESA EM PESSOA, tower_guard.gd): fica até a pancada.
	if game.tower_health != null and game.tower_health.guard != null and game.tower_health.guard.locked(team):
		return false
	var path: Array[Vector2i] = game.blue_path if team == "blue" else game.red_path
	return path.is_empty()

## Depois de terminar qualquer ação, o herói ocioso volta andando pro cantinho dele na…
## ver docs/notas/rituals__ritual_orders.md#send-idle-hero-home
func send_idle_hero_home(team: String, ignore_freeze: bool = false) -> void:
	# O herói implantado volta pelo HeroLaneUnit; um caminho normal aqui concorreria
	# com a interpolação contínua e poderia fazê-lo sair de um ponto intermediário.
	if game.hero_lane_unit != null and game.hero_lane_unit.deployed(team):
		return
	# BAÚ DA ULTIMATE: quem mandou buscar fica lá até o fim do combate (ver UltChest).
	if game.ult_chest != null and game.ult_chest.holds_hero(team):
		return
	if not game.capture_contest.is_empty():
		return
	if not ignore_freeze and Time.get_ticks_msec() < game.freeze_until_ms:
		return
	# ULTIMATE em andamento: sem esta trava o herói começava a voltar pro
	# cantinho no MEIO do show. Quem manda no passo dele é
	# HeroUltimateSystem._step_forward.
	if game.hero_ultimate_system.is_showing(team):
		return
	# ATORDOADO fica onde caiu; a volta só acontece quando o atordoamento vencer.
	if game.hero_stun != null and game.hero_stun.stunned(team):
		return
	# ...e quem BLEFOU fica comemorando na frente dele. Mandar o vencedor pro
	# cantinho desmontaria a cena no meio.
	if game.hero_stun != null and game.hero_stun.celebrating(team):
		return
	# ...e quem PEGOU O EVENTO dança na célula até o fim da virada.
	# `is_claiming` cobre o trecho ANTES da festa (vitória decidida por
	# intenção, herói ainda andando até lá).
	if EventGrab.is_celebrating(game, team) or EventGrab.is_claiming(game, team):
		return
	if not hero_is_idle(team):
		return
	# Relíquia de evento de mapa: se o herói já está do lado dela, precisa ficar parado…
	# ver docs/notas/rituals__ritual_orders.md#bloco-9
	if not game.map_event.is_empty() and not game.map_event.has("won_by"):
		var relic: Vector2i = game.map_event.get("cell", Vector2i(-1, -1))
		var hero: Vector2i = game._hero_cell(team)
		if relic.x >= 0 and absi(hero.x - relic.x) + absi(hero.y - relic.y) <= 1:
			return
	var home := hero_home(team)
	if game._hero_cell(team) == home:
		return
	set_path(team, game._manhattan_path(game._hero_cell(team), home))

func advance_hero(team: String) -> void:
	# ATORDOADO não dá passo nenhum — nem voltando pra casa, nem cumprindo
	# ordem. O caminho fica guardado e continua de onde parou.
	if game.hero_stun != null and game.hero_stun.stunned(team):
		return
	var path: Array[Vector2i] = game.blue_path if team == "blue" else game.red_path
	if path.is_empty():
		return
	var next: Vector2i = path.pop_front()
	start_hero_walk(team, next - game._hero_cell(team))
	if team == "blue":
		game.blue_cell = next
	else:
		game.red_cell = next
	if path.is_empty():
		finish_order(team)
		# Uma interrupção clicada durante o Ultimate espera a volta completa do
		# herói. Só promover aqui, com a célula-base confirmada, evita disparar
		# a investida do ponto onde o show terminou.
		var queued_after_ultimate: Dictionary = game.blue_interrupt_after_ultimate if team == "blue" else game.red_interrupt_after_ultimate
		if not queued_after_ultimate.is_empty() and game._hero_cell(team) == hero_home(team):
			game.ritual_system._resolve_interrupt_after_ultimate(team)
	else:
		var order: Dictionary = game.blue_active if team == "blue" else game.red_active
		if order.is_empty():
			game.status = "%s está voltando pro cantinho." % game._team_name(team)
		else:
			game.status = "%s está indo para %s (%d célula%s)." % [game._team_name(team), game.ritual_system._order_target_name(order), path.size(), "" if path.size() == 1 else "s"]

## Quantas células cada herói já pisou — só pro som de passo não tocar em
## TODAS elas. Zerar isto não tem efeito nenhum de jogo.
var _step_sound_count := {"blue": 0, "red": 0}

func start_hero_walk(team: String, movement: Vector2i) -> void:
	var every: int = maxi(game.HERO_MOVEMENT_TUNING.step_sound_every, 1)
	_step_sound_count[team] = int(_step_sound_count.get(team, 0)) + 1
	if int(_step_sound_count[team]) % every == 0:
		AudioManager.play_hero_step()
	var state: Dictionary = game.hero_animation.get(team, {}).duplicate()
	state.facing = game._facing_from_vector(Vector2(movement))
	# _facing_from_vector colapsa esquerda/direita num "side" só — guarda o
	# sinal de verdade aqui pra virar o sprite pro lado certo.
	if movement.x != 0:
		state.flip_h = movement.x > 0
	# Célula de ORIGEM do passo, pra HeroMotion.draw_pos interpolar o desenho
	# em vez de o herói saltar 32px de uma vez.
	state.walk_from = game._hero_cell(team)
	state.walk_started = game.animation_clock
	state.walk_until = game.animation_clock + game.HERO_STEP_TIME
	state.mode = "walk"
	state.mode_started = game.animation_clock
	game.hero_animation[team] = state

func finish_order(team: String) -> void:
	var order: Dictionary = game.blue_active if team == "blue" else game.red_active
	if order.is_empty():
		return
	if is_ritual_order(order) or order.type == "interrupt":
		# Chegar já resolve a ordem na hora — antes ficava guardada aqui pra
		# só rodar na próxima batida, o que deixava o herói parado plantado
		# em cima do alvo por 1 turno inteiro antes de agir.
		if team == "blue":
			game.blue_arrived_order = order.duplicate()
		else:
			game.red_arrived_order = order.duplicate()
		execute_arrived_order(team)
	elif order.type == "resume":
		game.ritual_system._resume_project(team, order.target)
		game.status = "%s voltou ao ritual em %s." % [game._team_name(team), game._cell_name(order.target)]
	elif order.type == "wave":
		game.status = "%s lançou uma wave de esqueletos." % game._team_name(team)
	elif order.type == "prepare" and game.hero_prepare != null:
		game.hero_prepare.arrive(team, order)
	elif order.type == "assault" and game.tower_assault != null:
		game.tower_assault.arrive(team, order)
	clear_active_order(team)

func clear_active_order(team: String) -> void:
	var empty_path: Array[Vector2i] = []
	if team == "blue":
		game.blue_active = {}
		game.blue_path = empty_path
	else:
		game.red_active = {}
		game.red_path = empty_path

func execute_arrived_order(team: String) -> void:
	var order: Dictionary = game.blue_arrived_order if team == "blue" else game.red_arrived_order
	if order.is_empty():
		return
	var rs: RitualSystem = game.ritual_system
	if order.type == "interrupt":
		game.ritual_progress._resolve_interrupt_order(team, order)
	elif rs._project(team).is_empty():
		start_project(team, order)
	elif is_ritual_order(order):
		# Um ritual novo guarda o atual numa única vaga de pausa. Se essa
		# vaga já estiver ocupada, o ritual pausado mais antigo é descartado.
		var displaced := rs._project(team)
		# Sem punição de abandono SÓ quando a próxima ação é construir/evoluir torre: a pausa…
		# ver docs/notas/rituals__ritual_orders.md#bloco-10
		displaced["_frozen_pause"] = order.type == "tower" or order.type == "upgrade"
		rs._set_paused_project(team, displaced)
		start_project(team, order)
	else:
		game.status = "%s chegou ao alvo, mas já mantém outro ritual." % game._team_name(team)
	if team == "blue":
		game.blue_arrived_order = {}
	else:
		game.red_arrived_order = {}

func set_path(team: String, path: Array[Vector2i]) -> void:
	if team == "blue":
		game.blue_path = path
	else:
		game.red_path = path
	if path.is_empty():
		finish_order(team)

func start_project(team: String, order: Dictionary) -> void:
	# `stand_cell` = a célula em que o herói está PLANTADO enquanto casta este ritual…
	# ver docs/notas/rituals__ritual_orders.md#project
	var project := {"type": order.type, "target": order.target, "progress": 0, "started_beat": game.beat, "cost": int(order.get("cost", 0)), "stand_cell": game._hero_cell(team)}
	if order.has("slot"):
		project["slot"] = order.slot
	if order.has("variant") and str(order.variant) != "":
		project["variant"] = str(order.variant)
	if order.has("aim") and str(order.aim) != "":
		project["aim"] = str(order.aim)
	if order.has("feeder_row"):
		project["feeder_row"] = order.feeder_row
	if team == "blue":
		game.blue_project = project
	else:
		game.red_project = project
	game.status = "%s chegou em %s e iniciou %s." % [game._team_name(team), game._cell_name(order.target), game.ritual_system._public_project_name(project)]
	# HINO: a encenação dispara AGORA, na chegada — não mais no clique nem só
	# no fim. O herói fica preso dançando enquanto o projeto vive.
	if order.type == "hero_anthem":
		game.hero_anthem_system.claim(team)
	# Captura da FORJA central: o aviso "Capturando" é desenhado por…
	# ver docs/notas/rituals__ritual_orders.md#bloco-12
	game.ritual_progress._flush_pending_interrupts()

func is_ritual_order(order: Dictionary) -> bool:
	return order.type == "tower" or order.type == "upgrade" or order.type == "feint" or order.type == "capture" or order.type == "feint_capture" or order.type == "profane" or order.type == "feint_profane" or order.type == "feint_upgrade" or order.type == "hero_anthem" or order.type == "sell" or order.type == "feint_sell" or order.type == "send" or order.type == "feint_send"

func report_no_space(team: String, target: Vector2i) -> void:
	game.status = "%s: SEM ESPAÇO ao redor de %s." % [game._team_name(team), game._cell_name(target)]
	game.ritual_contest._show_floating_alert("SEM ESPAÇO", game.BLUE if team == "blue" else game.RED, target)

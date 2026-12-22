extends Node
## BANCADA DA AULA DO COMBATE (2026-09-09) — abre cena2, força a etapa da guia
## da primeira partida e FOTOGRAFA: placa + setona no núcleo + janelinha do
## filminho (marcha, pancada, carimbo).
##
##     "$GODOT" --path . res://tools/CoachShot.tscn -- etapa=spawn
##     "$GODOT" --path . res://tools/CoachShot.tscn -- etapa=watch
##     "$GODOT" --path . res://tools/CoachShot.tscn -- etapa=gold
##     "$GODOT" --path . res://tools/CoachShot.tscn -- etapa=evolvemenu  (a
##       etapa EVOLUIR com o menu da torre ABERTO — o furo do véu)
##     "$GODOT" --path . res://tools/CoachShot.tscn -- etapa=auto   (não força
##       etapa nenhuma: confere se o fim da preparação acende a aula sozinho)
##
## Mesmas armadilhas do UltShot/EventShot: fechar o Turno Zero na mão e manter
## freeze/reveal zerados no aquecimento, senão a partida nem monta os visuais.
## Relógio de PAREDE nas fotos — a etapa "spawn" segura o mundo.

const OUT := "user://"

var game: Node2D
var stage := "spawn"
var shots: Array = []
var _shot_ms := 0
var _next := 0
var _started := false
var _warm := 0.0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("etapa="):
			stage = arg.substr(6)
	shots = {
		"spawn": [0.6, 1.6, 2.6, 3.4, 4.2, 5.2, 6.4],
		"watch": [0.6, 1.6],
		"gold": [0.6, 1.6],
		# "auto": ninguém força etapa nenhuma — é o caminho de verdade (o fim
		# da preparação acende a aula sozinho).
		"auto": [5.0, 15.0, 25.0, 40.0, 55.0, 70.0, 85.0, 100.0],
		"evolve": [0.6, 1.6, 3.0],
		# "evolvemenu": a etapa EVOLUIR com o MENU DA TORRE aberto — é onde o
		# véu precisa abrir furo no quadrado do upgrade (2026-09-13).
		"evolvemenu": [0.6, 2.0],
		# "evolvebuild": a etapa EVOLUIR com o menu aberto numa CÉLULA VAZIA —
		# a porta dos fundos das torres novas no meio da aula.
		"evolvebuild": [0.6, 2.0],
		# "forja": SEM aula — só a relíquia neutra capturada, pra ver a SETA DE
		# POSSE (scripts/rendering/forge_owner_arrow.gd). Foto 0 = azul dona,
		# foto 1 = vermelha, foto 2 = sem dono.
		"forja": [1.0, 2.0, 3.0],
		"scheduled": [0.6, 1.6],
		"interrupt": [0.6, 1.6],
		"feint": [0.6, 1.6],
		# feintmenu: a etapa do MENTIR com o menu de contexto aberto — é onde a
		# placa precisa DESVIAR.
		"feintmenu": [0.6, 2.0],
		"bitten": [0.6, 1.6],
		# "prep": a PRIMEIRA parte — a preparação com a placa ERGA SUA TORRE.
		"prep": [1.6, 6.0, 14.0, 22.0, 30.0],
		# "construcao": a JANELA DE DECISÃO com a placa ERGA SUA TORRE ainda
		# pedindo (ninguém construiu). É onde o halo azul precisa acender SEM
		# mouse em cima — ver build_zone_relight_layer._hold_armed.
		"construcao": [1.0, 12.0, 15.0],
		# "prepmenu": preparação com o MENU DE CONTEXTO aberto numa célula vazia
		# (a porta dos fundos das torres proibidas).
		"prepmenu": [2.0, 3.5],
	}.get(stage, [1.0])
	MatchConfig.player_hero = "slime"
	MatchConfig.ai_hero = "orc"
	MatchConfig.online_active = false
	MatchConfig.first_match_coached = stage != "forja"
	game = load("res://scenes/cena2.tscn").instantiate()
	add_child(game)
	print("etapa=%s | PNGs em: %s" % [stage, ProjectSettings.globalize_path(OUT)])


func _process(delta: float) -> void:
	if not _started:
		_warm += delta
		Engine.time_scale = 4.0
		if stage in ["prep", "prepmenu"]:
			# Pula splash/sorteio e PARA na preparação (receita da nota do
			# harness: reancorar o prazo UMA vez, senão ela acaba).
			if game.turn_zero_system != null and game.turn_zero_system.skip_intro():
				game.turn_zero_system._phase_until_ms = Time.get_ticks_msec() + 20000
			if _warm < 1.2:
				return
			_started = true
			Engine.time_scale = 1.0
			_shot_ms = Time.get_ticks_msec()
			return
		if game.turn_zero_system != null and game.turn_zero_system.holding_time():
			game.turn_zero_system._finish()
		game.reveal_until_ms = 0
		game.freeze_until_ms = 0
		if _warm < 1.2:
			return
		_started = true
		Engine.time_scale = 1.0
		# OURO e EVOLUIR moram na FASE DE CONSTRUÇÃO: sem uma janela de decisão
		# aberta elas nem acendem (ver first_match_coach._planning).
		if stage in ["gold", "evolve", "evolvemenu", "evolvebuild", "scheduled", "construcao"]:
			game.reveal_started_ms = Time.get_ticks_msec() - 5000
			_pin_window()
		if stage in ["evolve", "evolvemenu", "evolvebuild", "auto"]:
			_plant_blue_tower()
		if stage == "bitten":
			# ELE CAIU só existe COM O OPONENTE ATORDOADO: a etapa acompanha o
			# atordoamento e cai pra o FINALE no quadro em que ele acaba (ver
			# first_match_coach._update_combat_lesson). Sem isto a bancada
			# fotografava o finale achando que era a mordida.
			game.hero_stun.apply_feint_bite("red")
		if stage != "auto":
			var forced: String = str({
				"feintmenu": "feint", "bitten": "feint_bitten",
				"evolvemenu": "evolve", "evolvebuild": "evolve",
				# "construcao": a etapa CRUA em que a guia espera a 1a torre —
				# combat_stage() devolve "" nela, que é o que deixa a placa
				# ERGA SUA TORRE assumir a tela.
				"construcao": "wait_build",
			}.get(stage, stage))
			game.first_match_coach._enter_combat_stage(forced)
		_shot_ms = Time.get_ticks_msec()
		return
	if stage == "feintmenu" and game.tower_menu != null and not game.tower_menu.visible:
		_open_build_menu()
	if stage in ["prepmenu", "evolvebuild"] and game.tower_menu != null and not game.tower_menu.visible:
		_open_build_menu()
	if stage == "evolvemenu" and game.tower_menu != null and not game.tower_menu.visible \
			and game.first_blue_tower_cell != null:
		game.tower_system._open_tower_menu(game.first_blue_tower_cell, "blue")
	if stage in ["gold", "evolve", "evolvemenu", "evolvebuild", "scheduled", "feint", "feintmenu", "bitten", "construcao"]:
		_pin_window()
	if _next >= shots.size():
		get_tree().quit()
		return
	var t := float(Time.get_ticks_msec() - _shot_ms) / 1000.0
	if t < float(shots[_next]):
		return
	# "auto" é o modo de CONFERIR A MÁQUINA: imprime a etapa, o que falta dela,
	# a virada e se o mundo está mesmo parado.
	# "prep": imprime o estado do TURNO ZERO junto — é assim que se vê se a
	# preparação está mesmo ESPERANDO a 1a torre em vez de vencer sozinha (ver
	# turn_zero_system.tick, ramo da guia).
	if stage == "prep":
		print("  fase=%s left=%.1f build_call=%s" % [
			game.turn_zero_system.phase, game.turn_zero_system.prep_seconds_left(),
			str(game.first_match_coach.build_call_active())])
	if stage in ["evolvebuild", "evolvemenu"]:
		var c = game.first_match_coach
		print("  etapa=%s gate=%s locked(melee_base)=%s slots=%s planning=%s" % [
			c._combat_stage, str(c.gate_active()), str(game.coach_slot_locked("melee_base")),
			str(c.allowed_slots()), str(game.turn_phase.planning_open())])
	if stage == "forja":
		var fcell: Vector2i = game.neutral_tower_cell
		var owners := ["blue", "red", "neutral"]
		var owner: String = owners[mini(_next, owners.size() - 1)]
		game.towers[fcell] = owner
		if owner == "neutral":
			game.captured_towers.erase(fcell)
		else:
			game.captured_towers[fcell] = true
		game.tower_system.nodes._refresh_tower_node(fcell) if game.tower_system.nodes.has_method("_refresh_tower_node") else null
		print("  forja dono=%s cell=%s pos=%s" % [owner, str(fcell), str(game._cell_to_pos(fcell))])
	if stage == "auto":
		print("  etapa=%s left=%.1f beat=%d hold=%s" % [
			game.first_match_coach._combat_stage, game.first_match_coach.combat_stage_left(),
			game.beat, str(game.first_match_coach.holding_time())])
	var img := get_viewport().get_texture().get_image()
	var path := "%scoach_%s_%d.png" % [OUT, stage, _next]
	img.save_png(path)
	print("foto %s (t=%.1fs)" % [ProjectSettings.globalize_path(path), t])
	_next += 1


## Segura uma janela de decisão aberta (receita da nota do harness: prazo E
## congelamento pinados todo quadro, senão TurnPhase mata a janela órfã).
func _pin_window() -> void:
	var now := Time.get_ticks_msec()
	game.reveal_until_ms = now + 20000
	game.freeze_until_ms = now + 20000
	game.freeze_kind = "reveal"


## Planta uma torre azul pronta — a aula do EVOLUIR só acende com uma torre do
## jogador no tabuleiro (é nela que a setona bate).
func _plant_blue_tower() -> void:
	for row in game.tower_rows:
		for col in range(game.COLS):
			var cell := Vector2i(int(col), int(row))
			if not game.tower_system._is_tower_cell(cell) or game.towers.has(cell):
				continue
			# Coluna 0 é o canto da tela: planta onde uma torre azul nasce de verdade.
			if cell == game.neutral_tower_cell or cell.x < 1 or cell.x > game.COLS / 3:
				continue
			game.towers[cell] = "blue"
			game.tower_levels[cell] = 1
			game.tower_archetypes[cell] = "melee_base"
			game.first_blue_tower_cell = cell
			print("torre azul plantada em %s" % str(cell))
			return


## Um ritual vermelho vivo, só pra a etapa do INTERROMPER ter o que apontar.
func _plant_red_project() -> void:
	for row in game.tower_rows:
		for col in range(game.COLS - 1, 0, -1):
			var cell := Vector2i(int(col), int(row))
			if not game.tower_system._is_tower_cell(cell) or game.towers.has(cell):
				continue
			if cell == game.neutral_tower_cell or cell.x < 2 * game.COLS / 3:
				continue
			game.red_project = {
				"type": "tower", "target": cell, "slot": "melee_base",
				"cost": 20, "beats_left": 2, "team": "red",
			}
			print("ritual vermelho em %s" % str(cell))
			return


## Abre o menu de contexto numa célula azul vazia — é por ele que dá pra
## escolher arquétipo sem passar pelo dock.
func _open_build_menu() -> void:
	for row in game.tower_rows:
		for col in range(1, game.COLS / 3):
			var cell := Vector2i(int(col), int(row))
			if not game.tower_system._is_tower_cell(cell) or game.towers.has(cell):
				continue
			game.tower_system._open_tower_menu(cell, "blue")
			print("menu aberto em %s" % str(cell))
			return

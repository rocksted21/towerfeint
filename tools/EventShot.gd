extends Node
## BANCADA DE EVENTO (2026-09-07) — abre cena2, força um evento de mapa a
## nascer e FOTOGRAFA a chegada inteira: cartaz "TURNO NN", a palavra EVENTO
## embaixo dele, o voo do número, a janela de aviso e o holofote P&B.
##
##     "$GODOT" --path . res://tools/EventShot.tscn -- modo=evento
##     "$GODOT" --path . res://tools/EventShot.tscn -- modo=apagao
##     "$GODOT" --path . res://tools/EventShot.tscn -- modo=danca
##
## modos:
##   evento  — relíquia nascendo: cartaz -> EVENTO -> janela (ver EventStage)
##   apagao  — apagão em vigor: X + barra regressiva em cada torre apagada
##   danca   — herói pegando o evento e dançando com o prêmio na cabeça
##   faixa   — só a janela de aviso da FAIXA DE VIRADA (ComebackLaneModal)
##
## Os PNG saem na pasta de dados do usuário (caminho impresso no começo).
## Mesma receita do UltShot.gd — inclusive as armadilhas que ele documenta:
## fechar o Turno Zero na mão e esperar o congelamento zerar antes de disparar.

const OUT := "user://"

var game: Node2D
var mode := "evento"
var shots: Array = []
var _t := 0.0
## Relógio de PAREDE: a chegada de evento para o jogo (Engine.time_scale = 0),
## e com `delta` a bancada congelava junto — as fotos todas saíam depois da
## janela fechar, que é justamente o que não se quer ver.
var _shot_ms := 0
var _next := 0
var _started := false
var _warm := 0.0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("modo="):
			mode = arg.substr(5)
	shots = {
		"evento": [0.4, 1.2, 2.4, 3.2, 4.1, 5.2, 6.5, 9.0],
		"apagao": [0.3, 1.0, 2.0, 4.0, 6.0],
		"danca": [0.4, 1.0, 2.0, 3.0, 4.0, 6.0],
		"leilao": [0.5, 1.5, 2.5, 3.5, 5.0, 7.0],
		"wave2": [0.3, 0.6, 1.0],
		"faixa": [0.6, 1.6],
	}.get(mode, [1.0])
	MatchConfig.player_hero = "slime"
	MatchConfig.ai_hero = "orc"
	MatchConfig.online_active = false
	game = load("res://scenes/cena2.tscn").instantiate()
	add_child(game)
	print("modo=%s | PNGs em: %s" % [mode, ProjectSettings.globalize_path(OUT)])


func _process(delta: float) -> void:
	if not _started:
		_warm += delta
		Engine.time_scale = 6.0
		if game.turn_zero_system != null and game.turn_zero_system.holding_time():
			game.turn_zero_system._finish()
		game.reveal_until_ms = 0
		game.freeze_until_ms = 0
		game.red_hero_ultimate_used = true
		if _warm < 2.5:
			return
		_started = true
		Engine.time_scale = 1.0
		_shot_ms = Time.get_ticks_msec()
		_fire()
		return
	_t = float(Time.get_ticks_msec() - _shot_ms) / 1000.0
	if _next < shots.size() and _t >= float(shots[_next]):
		get_viewport().get_texture().get_image().save_png("%s%s_%d.png" % [OUT, mode, _next])
		print("shot %d @ %.2fs | fase=%s kind=%s | dual=%s | apagao=%d | grab=%s | leilao=%s azul=%s vermelho=%s pend=%s" % [
			_next, _t, game.event_stage.phase, game.event_stage.kind,
			game.dual_confirm_kind, game.arcane_blackout_beats, str(game.event_grab),
			str(not game.capture_contest.is_empty()), str(game.blue_cell), str(game.red_cell),
			str(game.map_event.get("contest_pending", false))])
		_next += 1
	if _next >= shots.size():
		get_tree().quit()


func _fire() -> void:
	match mode:
		"apagao":
			# Solta o apagão direto, sem passar pela janela de aviso: o que se
			# quer ver aqui é o TABULEIRO durante o apagão (X + barra por torre).
			game.blackout_deploy_pending = true
			game.tower_system._deploy_blackout_if_due()
		"leilao":
			# Os DOIS mandam o herói: o leilão não pode abrir enquanto os dois
			# chegarem nas faces da célula (ver MapEventSystem.
			# _tick_pending_contest).
			game.map_event_system._spawn_event()
			game.event_stage.apply_net("", "", Vector2i(-1, -1))
			Engine.time_scale = 1.0
			var alvo: Vector2i = game.map_event_system.event_cell()
			game.blue_active = {"type": "move", "target": alvo}
			game.red_active = {"type": "move", "target": alvo}
			game.map_event_system.on_orders_committed()
		"danca":
			# A CHEGADA é pulada (ela já tem bancada própria, modo=evento): o
			# evento nasce, o cartaz/janela são descartados na mão, o herói é
			# plantado na face da célula e a festa começa. O assunto aqui é só a
			# dança com o prêmio na cabeça.
			game.map_event_system._spawn_event()
			game.event_stage.apply_net("", "", Vector2i(-1, -1))
			Engine.time_scale = 1.0
			game.blue_cell = game.map_event_system.stand_cell("blue")
			game.map_event_system.event_grab.begin(
				"blue", game.map_event.get("cell", Vector2i.ZERO),
				game.map_event.get("prize", {}))
		"wave2":
			# Sorteia + resolve 4x seguidas na mão (id alterna wave/gold) só pra
			# imprimir o nível que cada WAVE nasce com — sem esperar os 5-7
			# viradas reais entre cada uma.
			for _i in 6:
				game.map_event_system._spawn_event()
				var prize: Dictionary = game.map_event.get("prize", {})
				print("nasceu: id=%s level=%s" % [prize.get("id"), prize.get("wave_level", "-")])
				game.event_stage.apply_net("", "", Vector2i(-1, -1))
				Engine.time_scale = 1.0
				game.map_event_system._schedule_next_relic(prize)
				game.map_event = {}
		"faixa":
			# Só o AVISO da faixa de virada (ComebackLaneModal): abre a janela na
			# mão pra fotografar o texto dela.
			game.wide_central_lane = true
			game.comeback_lane_system._begin_announce()
		"lane3":
			# Simula: turno zero = celulas, faz a faixa "abrir" num beat qualquer
			# e confere que a 3ª célula fica ancorada em open_beat+2..+4.
			game.turn_zero_event_id = "celulas"
			game.map_event_system.setup()
			# 1ª e 2ª já foram sorteadas dentro das janelas de sempre (setup
			# chama _schedule_next_attribute_window uma vez -> stage 0). Avança
			# a mão pra simular as duas primeiras resolvendo.
			game.map_event_system._schedule_next_attribute_window() # stage 0->1 (a 2a, pos 1a)
			print("stage=%d next=%d (2a janela, esperado 10-11)" % [game.attribute_cell_stage, game.attribute_cell_next_beat])
			game.map_event_system._schedule_next_attribute_window() # stage 1->2, mas cai em LATE_GAME_STAGE=2 na proxima chamada
			print("stage=%d next=%d (3a janela reservada para a faixa de virada)" % [game.attribute_cell_stage, game.attribute_cell_next_beat])
			# Agora simula a faixa abrindo no beat 20 e reagenda a 3a (stage==2)
			game.attribute_cell_stage = 2
			game.wide_central_lane = true
			game.comeback_lane_system.active = true
			game.comeback_lane_system.open_beat = 20
			game.map_event_system._schedule_next_attribute_window()
			print("3a celula: next_beat=%d (open_beat=20 +2..4, empurrado se bater na Forja nv2 em 25) waiting=%s" % [game.attribute_cell_next_beat, str(game.map_event_system._cell_waiting_for_lane)])
			# E o caminho de ESPERA: faixa ainda fechada.
			game.attribute_cell_stage = 2
			game.comeback_lane_system.active = false
			game.comeback_lane_system.open_beat = -1
			game.map_event_system._schedule_next_attribute_window()
			print("3a celula sem faixa aberta: next_beat=%d waiting=%s" % [game.attribute_cell_next_beat, str(game.map_event_system._cell_waiting_for_lane)])
			game.comeback_lane_system.active = true
			game.comeback_lane_system.open_beat = 30
			game.map_event_system.on_beat_start()
			print("apos faixa abrir (open_beat=30): next_beat=%d waiting=%s" % [game.attribute_cell_next_beat, str(game.map_event_system._cell_waiting_for_lane)])
			get_tree().quit()
		"gate":
			# Confirma o sorteio único de volta (2026-09-08): força
			# turn_zero_event_id="celulas" e checa que SÓ a célula está agendada
			# (map_event_next_beat == 0, attribute_cell_next_beat > 0) e que uma
			# tentativa de nascer relíquia não produz nada.
			game.turn_zero_event_id = "celulas"
			game.map_event_system.setup()
			print("gate celulas: map_event_next_beat=%d attribute_cell_next_beat=%d" % [game.map_event_next_beat, game.attribute_cell_next_beat])
			game.turn_zero_event_id = "wave"
			game.map_event_system.setup()
			print("gate wave: map_event_next_beat=%d attribute_cell_next_beat=%d prizes=%s" % [game.map_event_next_beat, game.attribute_cell_next_beat, str(game.map_event_system._allowed_common_prizes().map(func(p): return p.id))])
			get_tree().quit()
		_:
			game.map_event_system._spawn_event()
	print("disparado: map_event=%s blackout=%d" % [str(game.map_event.get("prize", {}).get("id", "-")), game.arcane_blackout_beats])

extends Node
## BANCADA DE FUMAÇA (2026-09-09) — abre cena2 DE VERDADE e deixa a partida
## rodar acelerada até o fim, só pra ver se algum caminho quebra em runtime.
## Existe porque o parser NÃO pega o furo #6 do REFACTOR_NOTES (chamada
## `game.<nome>` pra função que mudou de dono só estoura quando o código roda).
##
##     "$GODOT" --path . res://tools/SmokeRun.tscn -- <heroi_azul> <heroi_vermelho> <segundos> [start_beat] [fim] [elite_debug]
##
## Passa por Turno Zero e pelos modais sozinho, roda em time_scale 8 e imprime
## uma linha por virada. Qualquer "SCRIPT ERROR" na saída é regressão.
var game: Node2D
var _elapsed := 0.0
var _limit := 60.0
var _last_beat := -1
var _shot_at := [8.0, 25.0, 45.0]
var _shot := 0
var _kill_at := -1.0

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	MatchConfig.player_hero = args[0] if args.size() > 0 else "orc"
	MatchConfig.ai_hero = args[1] if args.size() > 1 else "vampire"
	if args.size() > 2:
		_limit = float(args[2])
	MatchConfig.debug_start_beat = int(args[3]) if args.size() > 3 else 0
	if args.size() > 4 and args[4] == "fim":
		_kill_at = _limit * 0.5
	MatchConfig.online_active = false
	game = load("res://scenes/cena2.tscn").instantiate()
	add_child(game)
	if args.size() > 5 and args[5] == "elite_debug":
		# Ensaio de combate focado: monta uma Velara × Gorlas e põe uma ELITE e
		# uma PORRADA frente a frente para exercitar a seleção de alvo sem clique.
		MatchConfig.mode = MatchConfig.Mode.AI
		MatchConfig.player_hero = "vampire"
		MatchConfig.ai_hero = "orc"
		MatchDebug.elite_vs_porrada_test = true
		var lane := int(game.FIELD_LANE)
		var center_x := float(game.COLS) * 0.5
		var elite: Dictionary = game.troop_system._make_troop("blue", lane, center_x - 0.7, "ghost")
		var porrada: Dictionary = game.troop_system._make_troop("red", lane, center_x + 0.7, "orc_grunt")
		var shared_band := float(MarchBand.all_bands()[0])
		for troop in [elite, porrada]:
			troop["wide_offset"] = shared_band
			troop["home_band"] = shared_band
			troop["wide_drift_target"] = shared_band
			for body in troop.get("visual_nodes", []):
				game.troop_system._update_troop_visual_node(body, troop)
		game.troops.append(elite)
		game.troops.append(porrada)
		game.combat_phase.begin_combat()
		print("SMOKE ELITE-DEBUG: Velara ghost contra Gorlas orc_grunt na faixa %d" % lane)
	print("SMOKE: %s vs %s por %.0fs (start_beat=%d)" % [MatchConfig.player_hero, MatchConfig.ai_hero, _limit, MatchConfig.debug_start_beat])

func _process(delta: float) -> void:
	Engine.time_scale = 8.0
	if game == null or not is_instance_valid(game):
		_finish("partida sumiu")
		return
	if game.turn_zero_system != null and game.turn_zero_system.holding_time():
		game.turn_zero_system._finish()
	for modal_name in ["blackout_intro_modal", "contest_intro_modal",
			"attribute_cell_intro_modal", "comeback_lane_intro_modal", "event_intro_modal"]:
		var modal = game.get(modal_name)
		if modal != null and is_instance_valid(modal) and modal.visible:
			modal.visible = false
	game.reveal_until_ms = 0
	game.freeze_until_ms = 0
	# A FAIXA DE VIRADA congela o mundo em PHASE_ANNOUNCE e reafirma
	# `Engine.time_scale = 0` TODO quadro até alguém confirmar o modal. Esconder
	# o modal não basta: sem este confirm a bancada roda pra sempre a t=0s
	# (delta zero), que é o "travou depois de semear" das rodadas de 17/09.
	var lane_sys = game.get("comeback_lane_system")
	if lane_sys != null and int(lane_sys.phase) == 1:
		lane_sys.on_intro_confirmed()
	if lane_sys != null and int(lane_sys.phase) == 2:
		lane_sys._finish_reveal()
	_elapsed += delta
	var beat: int = int(game.beat)
	if beat != _last_beat:
		_last_beat = beat
		print("  virada %d  tropas=%d torres=%d ouro=%d/%d nucleo=%d/%d" % [
			beat, game.troops.size(), game.towers.size(),
			int(game.blue_gold), int(game.red_gold),
			int(game.blue_core), int(game.red_core)])
	if _shot < _shot_at.size() and _elapsed >= float(_shot_at[_shot]):
		# Headless usa o renderer dummy: não há textura de viewport para salvar.
		# Mantém os snapshots no smoke visual sem spammar erro em CI/CLI.
		var viewport_texture := get_viewport().get_texture()
		if viewport_texture != null:
			var screenshot := viewport_texture.get_image()
			if screenshot != null:
				screenshot.save_png("user://smoke_%s_%d.png" % [MatchConfig.player_hero, _shot])
		_shot += 1
	# Modo FIM DE PARTIDA: derruba o núcleo vermelho perto do fim pra a tela de
	# vitória (MatchUIGameOver) também entrar no teste.
	if _kill_at > 0.0 and _elapsed >= _kill_at:
		_kill_at = -1.0
		game.match_ui._show_game_over_screen(true)
		print("  tela de fim de partida aberta")
	if _elapsed >= _limit:
		_finish("tempo")

func _finish(motivo: String) -> void:
	print("SMOKE FIM (%s): %d viradas, %d tropas vivas" % [
		motivo, _last_beat, game.troops.size() if is_instance_valid(game) else -1])
	Engine.time_scale = 1.0
	get_tree().quit()

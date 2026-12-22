extends RefCounted
class_name MatchSetup
## match_setup.gd — AJUSTES E SERVIÇOS da partida (quebra de
## arcane_feint_match.gd, 2026-09-09). O que não é nem régua nem efeito:
## handicap de veterano, roster de tropa do herói, ícone/
## id do herói no dock, sorteio de provocação, renda do turno, reforço de base,
## o HUD de depuração, a pausa do menu online e a grade de referência.
## ver docs/notas/match__match_setup.md#cabecalho
var game: Node2D

func _init(match_node: Node2D) -> void:
	game = match_node

## ver arcane_feint_match_notes.md → _apply_debug_start_beat
func _apply_debug_start_beat() -> void:
	var start_beat: int = int(MatchConfig.debug_start_beat)
	if start_beat <= 0:
		return
	game.beat = start_beat
	game.match_started_ms -= int(float(start_beat) * game.BEAT_LENGTH * 1000.0)
	# SOMA da renda até esta virada, não uma multiplicação: com a renda em
	# degrau (ver EconomyTuning) o valor de uma virada não vale pras anteriores.
	var carried: int = game.economy.tuning.income_through_beat(start_beat)
	game.blue_gold += carried
	game.red_gold += carried
	game.economy.apply_to_beat(game.beat)

## Grade fraca de referência: ver comentário em _grid_ref. SÓ no toque, onde
## não há hover pra revelar a grade. No desktop ela fica sempre desligada — a
## única grade visível ali é a célula sob o mouse + vizinhas (_draw_grid_hover).
func _update_grid_reference() -> void:
	if game._grid_ref == null:
		return
	game._grid_ref.visible = game._has_touchscreen and not game.game_over and game.capture_contest.is_empty()

## ver arcane_feint_match_notes.md → _apply_veteran_handicap
func _apply_veteran_handicap() -> void:
	# SÓ NO ONLINE. MatchConfig é autoload e sobrevive à troca de cena: sem esta
	# linha, quem jogasse uma sala mista e depois fosse jogar sozinho contra a
	# IA continuaria pagando o desconto pra sempre.
	if MatchConfig.mode != MatchConfig.Mode.ONLINE:
		return
	var team := str(MatchConfig.veteran_handicap_team)
	if team == "":
		return
	var penalty: int = maxi(Progression.tuning.veteran_gold_handicap, 0)
	if penalty <= 0:
		return
	if team == "blue":
		game.blue_gold = maxi(game.blue_gold - penalty, 0)
	elif team == "red":
		game.red_gold = maxi(game.red_gold - penalty, 0)

## Resolve a escolha de herói da tela HeroSelect.tscn (MatchConfig.player_hero pro…
## ver docs/notas/match__match_setup.md#build-hero-troop-roster
func _build_hero_troop_roster() -> void:
	var rosters: Dictionary = MatchConfig.HERO_ROSTERS
	var blue_id: String = MatchConfig.player_hero
	var red_id: String = MatchConfig.ai_hero
	game.HERO_TROOP_ROSTER = {
		"blue": rosters.get(blue_id, rosters["orc"]),
		"red": rosters.get(red_id, rosters["vampire"]),
	}

## ver arcane_feint_match_notes.md → _pick_taunt
func _pick_taunt(bank: Array, last: String) -> String:
	if bank.size() <= 1:
		return str(bank[0]) if not bank.is_empty() else ""
	var choice := str(bank[randi() % bank.size()])
	while choice == last:
		choice = str(bank[randi() % bank.size()])
	return choice

func _hero_id_for_team(team: String) -> String:
	if team == "blue":
		return str(MatchConfig.player_hero)
	if team == "red":
		return str(MatchConfig.ai_hero)
	return ""

## ver arcane_feint_match_notes.md → _hero_button_icon
func _hero_button_icon(slot: String, arq: String, fallback: String) -> String:
	var stem: String = game.TowerStats.SLOT_ICON_STEM.get(slot, "base")
	return game.TowerStats.hero_button_icon(_hero_id_for_team(game.match_geometry._local_build_team()), stem, arq, fallback)

func _toggle_debug_hud() -> void:
	if game._debug_hud == null:
		var layer := CanvasLayer.new()
		layer.layer = 200
		layer.name = "DebugHudLayer"
		game._debug_hud = Label.new()
		game._debug_hud.position = Vector2(8, 8)
		game._debug_hud.add_theme_font_size_override("font_size", 14)
		game._debug_hud.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6))
		game._debug_hud.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		game._debug_hud.add_theme_constant_override("outline_size", 4)
		game._debug_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(game._debug_hud)
		game.add_child(layer)
	else:
		game._debug_hud.get_parent().visible = not game._debug_hud.get_parent().visible

func _update_debug_hud() -> void:
	if game._debug_hud == null or not game._debug_hud.get_parent().visible:
		return
	var sons := 0
	for c in AudioManager.get_children():
		if c is AudioStreamPlayer:
			sons += 1
	var text := "FPS %d   Nós %d   Sons %d   %s" % [
		Engine.get_frames_per_second(),
		game.get_tree().get_node_count(),
		sons,
		PerformanceGovernor.quality_name(),
	]
	# Linha de rede (só online) — ver NetMatch.debug_hud_line: é onde se lê a
	# IDADE do retrato no cliente e a janela de envio no host.
	if game.net_match != null:
		var net_line: String = game.net_match.debug_hud_line()
		if not net_line.is_empty():
			text += "\n" + net_line
	game._debug_hud.text = text

func _deposit_turn_income() -> void:
	# Reescreve renda e custos ANTES de depositar: a virada que cruza o degrau
	# já paga o valor novo, e os botões da HUD já mostram o preço novo no mesmo
	# quadro em que o ouro entra (ver EconomySystem.apply_to_beat).
	game.economy.apply_to_beat(game.beat)
	# ABERTURA SEM RENDA (ver EconomyTuning.first_income_beat): a virada 1 depositava em…
	# ver docs/notas/match__match_setup.md#bloco-3
	if not game.economy.tuning.pays_income(game.beat):
		return
	game.blue_gold += game.TURN_INCOME
	var red_income: int = game.TURN_INCOME
	if not game.wide_central_lane:
		red_income += game.AI_INCOME_BONUS
	game.red_gold += red_income
	# MINA DE OURO (10-02): cada mina pronta paga o dono junto da renda (ver gold_mine.gd).
	if game.gold_mine != null:
		game.gold_mine.pay_turn()

func _spawn_base_reinforcements() -> void:
	## ver arcane_feint_match_notes.md → central
	var central: Array = [game.FIELD_LANE] if game.wide_central_lane else game.CENTRAL_LANES
	var lane: int = int(central[game.base_reinforcement_number % central.size()])
	## ver arcane_feint_match_notes.md → slot
	var slot := "melee_base"
	game.base_reinforcement_number += 1
	# NASCE FORA DA BORDA e entra marchando (2026-09-06, pedido do usuário: "está feio…
	# ver docs/notas/match__match_setup.md#lead
	var lead: float = TroopEntryFade.TUNING.base_lead_cells
	var blue_spawn_x := -lead
	var red_spawn_x := float(game.COLS - 1) + lead
	game.troop_system._queue_troop_spawn("blue", lane, blue_spawn_x, str(game.HERO_TROOP_ROSTER.blue.get(slot, "orc_grunt")))
	game.troop_system._queue_troop_spawn("red", lane, red_spawn_x, str(game.HERO_TROOP_ROSTER.red.get(slot, "zombie")))

extends Node
## BANCADA DE UI (2026-09-09) — abre cena2 e CUTUCA na mão tudo que só o
## jogador dispara: menu de contexto da torre, fantasma de construção, blefe,
## as cinco janelas de aviso, a confirmação dupla e o botão de velocidade.
##
##     "$GODOT" --path . res://tools/UiPoke.tscn
##
## Existe pelo mesmo motivo do SmokeRun: o parser não pega chamada
## `game.<nome>` pra função que mudou de dono — só rodando ela estoura.
var game: Node2D
var _warm := 0.0
var _step := 0
var _wait := 0.0

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	MatchConfig.player_hero = args[0] if args.size() > 0 else "orc"
	MatchConfig.ai_hero = args[1] if args.size() > 1 else "vampire"
	MatchConfig.online_active = false
	MatchConfig.debug_start_beat = 12
	game = load("res://scenes/cena2.tscn").instantiate()
	add_child(game)

func _process(delta: float) -> void:
	if _warm < 6.0:
		Engine.time_scale = 8.0
		_warm += delta
		if game.turn_zero_system != null and game.turn_zero_system.holding_time():
			game.turn_zero_system._finish()
		game.reveal_until_ms = 0
		game.freeze_until_ms = 0
		return
	Engine.time_scale = 1.0
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.35
	_step += 1
	match _step:
		1:
			var cell: Vector2i = _own_tower()
			print("POKE menu de torre em ", cell)
			game.tower_system._open_tower_menu(cell, "blue")
		2:
			print("POKE fechar menu")
			game.tower_system._close_tower_menu()
		3:
			print("POKE menu da torre neutra (o menu do portal saiu em 2026-09-13)")
			game.tower_system._open_tower_menu(game.neutral_tower_cell)
		4:
			game.tower_system._close_tower_menu()
			print("POKE construir (fantasma)")
			game.blue_gold = 999
			game.tower_system._start_tower_build("melee_base")
		5:
			print("POKE mover o fantasma")
			game.tower_system._update_tower_ghost()
		6:
			print("POKE cancelar mira")
			game.order_planning._cancel_targeting()
		7:
			print("POKE blefe")
			game.tower_system._start_tower_feint("alcance")
		8:
			game.order_planning._cancel_targeting()
			print("POKE janelas de aviso")
			game.match_ui._show_contest_intro()
			game.match_ui._show_attribute_cell_intro()
			game.match_ui._show_blackout_intro()
			game.match_ui._show_comeback_lane_intro()
			game.match_ui._show_event_intro()
		9:
			print("POKE confirmação dupla")
			game.match_ui._begin_dual_confirm("blackout", game.blackout_intro_modal, 3.0)
		10:
			print("POKE botão de velocidade")
			game.match_ui._toggle_game_speed()
			game.match_ui._toggle_game_speed()
		11:
			print("POKE ação + planejar")
			game._select_action("wave")
			game._plan_at(Vector2i(game.FIELD_LANE, 3))
		12:
			print("POKE codex/hud redesenho")
			game.match_ui._update_ui()
			game._redraw_world()
			get_viewport().get_texture().get_image().save_png("user://uipoke.png")
		13:
			print("POKE OK")
			get_tree().quit()

func _own_tower() -> Vector2i:
	for cell in game.towers.keys():
		if str(game.towers[cell]) == "blue":
			return cell
	return game.towers.keys()[0] if game.towers.size() > 0 else Vector2i(2, 2)

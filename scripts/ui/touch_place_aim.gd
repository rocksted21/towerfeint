extends RefCounted
class_name TouchPlaceAim
## touch_place_aim.gd — colocação de torre em duas ações no celular:
## o botão da dock arma a torre em uma célula livre, toques no tabuleiro
## reposicionam o fantasma e a barra do meio sela: CONSTRUIR ou MENTIR
## (os botões moram na VerbBar desde 2026-09-23).
## ver docs/notas/ui__touch_aim_tuning.md#cabecalho
const TUNING: TouchAimTuning = preload("res://tuning/touch_aim_tuning.tres")

var game: Node2D
var _notice: Label = null
var _prepared_slot := ""
var _no_space_reported := false

## Célula MIRADA agora. {-1,-1} = ninguém mirando.
var aim_cell := Vector2i(-1, -1)
## A célula que o ANEL já escolheu (ver board_ring.gd): a mira nasce nela em
## vez da primeira livre. Sobrevive à escolha GUARDADA do combate.
var _wanted_cell := Vector2i(-1, -1)


func _init(match_node: Node2D) -> void:
	game = match_node


## A mira de toque vale AGORA? Só com ação de footprint armada e janela aberta.
func armed() -> bool:
	if not TUNING.enabled:
		return false
	# Com o anel no tabuleiro a célula vem do toque, então a mira de duas
	# etapas vale no PC também (é ela que prende o fantasma na célula).
	var ring_on: bool = game.board_ring != null and game.board_ring.active()
	if not (game._has_touchscreen or TUNING.force_on_desktop or ring_on):
		return false
	if game.game_over or not game.capture_contest.is_empty():
		return false
	if game.order_sealed or game.pending_tower_slot.is_empty():
		return false
	return game.selected_action in TUNING.actions


func aiming() -> bool:
	return aim_cell.x >= 0 and armed()


## Repasse de 1 linha: quem sabe onde a barra está é a VerbBar.
func confirm_button_contains(screen_pos: Vector2) -> bool:
	return game.verb_bar != null and game.verb_bar.contains(screen_pos)


## Prepara uma nova torre. A primeira célula livre só é escolhida quando a
## prévia nasce, porque o TowerGhost já conhece a cena/slot que será exibida.
func prepare_for_build(slot: String) -> void:
	_prepared_slot = slot
	aim_cell = Vector2i(-1, -1)
	_no_space_reported = false
	if _notice != null:
		_notice.visible = false


## Garante que a construção começou numa célula utilizável, sem exigir um
## toque inicial no tabuleiro. Se nenhuma âncora couber, a dock continua ativa
## para o jogador escolher outro arquétipo.
func ensure_initial_aim() -> void:
	if not armed() or aim_cell.x >= 0:
		return
	if _prepared_slot != game.pending_tower_slot:
		prepare_for_build(game.pending_tower_slot)
	if _take_wanted_cell():
		return
	var anchor := _first_free_anchor()
	if anchor.x < 0:
		if not _no_space_reported:
			_no_space_reported = true
			AudioManager.play_ui("Erro")
			game.status = "SEM ESPAÇO, ESCOLHA OUTRA"
			if game.match_ui != null:
				game.match_ui._update_ui()
		return
	aim_cell = _raw_cell_for_anchor(anchor)
	_no_space_reported = false
	game.status = "Toque em outra célula para reposicionar — CONSTRUIR ou MENTIR para selar."


## O anel escolheu a célula antes da torre: guarda até a mira nascer.
## {-1,-1} esquece.
func want(raw_cell: Vector2i) -> void:
	_wanted_cell = raw_cell


## Usa a célula do anel, se a torre armada ainda cabe nela. Consome sempre.
func _take_wanted_cell() -> bool:
	if _wanted_cell.x < 0:
		return false
	var raw := _wanted_cell
	_wanted_cell = Vector2i(-1, -1)
	var anchor: Vector2i = game.tower_system._resolve_tower_anchor(game.pending_tower_slot, raw, game._local_build_team())
	if anchor.x < 0 or not game.tower_system._is_tower_footprint_free(anchor, game.pending_tower_slot):
		return false
	aim_cell = raw
	_no_space_reported = false
	game.status = "Toque em outra célula para reposicionar — CONSTRUIR ou MENTIR para selar."
	return true


func _first_free_anchor() -> Vector2i:
	var team: String = game._local_build_team()
	var xs: Array[int] = []
	if team == "blue":
		for x in range(game.blue_zone_max_x(), -1, -1):
			xs.append(x)
	else:
		for x in range(game.red_zone_min_x(), game.COLS):
			xs.append(x)
	var seen := {}
	for y in game.tower_rows:
		for x in xs:
			var raw := Vector2i(x, int(y))
			var anchor: Vector2i = game.tower_system._resolve_tower_anchor(game.pending_tower_slot, raw, team)
			if anchor.x < 0 or seen.has(anchor):
				continue
			seen[anchor] = true
			if game.tower_system._is_tower_footprint_free(anchor, game.pending_tower_slot):
				return anchor
	return Vector2i(-1, -1)


func _raw_cell_for_anchor(anchor: Vector2i) -> Vector2i:
	# A torre sempre fica apoiada na fileira inferior da sua zona; usar o pé
	# também faz a primeira prévia obedecer exatamente à regra de construção.
	return game.tower_system._tower_foot_cell(anchor, game.pending_tower_slot, 1)


## Larga a mira sem alterar a ação armada. O cancelamento completo continua
## sendo responsabilidade de order_planning.
func stop() -> void:
	aim_cell = Vector2i(-1, -1)
	if _notice != null:
		_notice.visible = false


## Um toque no tabuleiro reposiciona; nunca confirma. Assim um missclick não
## gasta ouro, turno ou slot. O botão CONSTRUIR é a única confirmação.
func on_board_press(raw_cell: Vector2i) -> bool:
	if not armed():
		return false
	_move_aim_to_cell(raw_cell, true)
	return true


## Arraste com o dedo continua útil para escolher rapidamente outra célula.
func on_board_drag() -> void:
	if not aiming():
		return
	_move_aim_to_cell(_aim_cell_under_pointer(), false)


func _aim_cell_under_pointer() -> Vector2i:
	return game._world_to_cell(game.get_global_mouse_position())


func _move_aim_to_cell(next: Vector2i, refresh_ui: bool) -> void:
	if not game._valid_cell(next):
		_report_no_space(refresh_ui)
		return
	var anchor: Vector2i = game.tower_system._resolve_tower_anchor(game.pending_tower_slot, next, game._local_build_team())
	if anchor.x < 0 or not game.tower_system._is_tower_footprint_free(anchor, game.pending_tower_slot):
		_report_no_space(refresh_ui)
		return
	aim_cell = next
	_no_space_reported = false
	game.status = "Toque em outra célula para reposicionar — CONSTRUIR ou MENTIR para selar."
	game.tower_system._update_tower_ghost()
	if refresh_ui and game.match_ui != null:
		game.match_ui._update_ui()


func _report_no_space(refresh_ui: bool) -> void:
	_no_space_reported = true
	AudioManager.play_ui("Erro")
	game.status = "SEM ESPAÇO, ESCOLHA OUTRA"
	if refresh_ui and game.match_ui != null:
		game.match_ui._update_ui()


func aim_is_valid() -> bool:
	if aim_cell.x < 0:
		return false
	var anchor: Vector2i = game.tower_system._resolve_tower_anchor(game.pending_tower_slot, aim_cell, game._local_build_team())
	return anchor.x >= 0 and game.tower_system._is_tower_footprint_free(anchor, game.pending_tower_slot)


## Cria o aviso SEM ESPAÇO. Os botões da barra do meio são da VerbBar.
func build() -> void:
	if game.hud == null:
		return
	_notice = Label.new()
	_notice.name = "TouchAimNotice"
	_notice.theme = game.ARCANE_THEME
	_notice.text = "SEM ESPAÇO, ESCOLHA OUTRA"
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_notice.add_theme_font_size_override("font_size", 18)
	_notice.add_theme_color_override("font_color", Color("ff9b91"))
	_notice.add_theme_color_override("font_outline_color", Color("24121c"))
	_notice.add_theme_constant_override("outline_size", 5)
	_notice.size = Vector2(380.0, 30.0)
	_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notice.z_index = 20
	_notice.visible = false
	game.hud.add_child(_notice)


## O que a barra do meio mostra pra esta mira (ver VerbBar._state).
func bar_state() -> Dictionary:
	var slot: String = game.pending_tower_slot
	var team: String = game._local_build_team()
	var anchor: Vector2i = game.tower_system._resolve_tower_anchor(slot, aim_cell, team)
	var hint: String = str(TUNING.verb_hints.get("tower", ""))
	# Na aula, antes de ensinar o MENTIR, a frase não fala dele (2026-09-23).
	if game.feint_coached_out():
		hint = str(TUNING.build_hint_no_lie)
	if team == "red":
		hint = hint.replace("AZUL", "VERMELHO")
	return {
		"mode": "build",
		"verb": "tower",
		"hint": hint,
		"label": "%s %d" % [TUNING.confirm_label, game.tower_system._tower_cost_for_slot(slot)],
		"cost": game.tower_system._tower_cost_for_slot(slot),
		"coin": true,
		"truth_ok": aim_is_valid(),
		"lie_kind": "feint",
		"cell": anchor,
		"slot": slot,
	}


## VERDADE da barra: sela a torre na célula mirada.
func confirm() -> void:
	if not aiming():
		return
	if not aim_is_valid():
		_report_no_space(true)
		return
	game.order_planning.place_pending_tower_at(aim_cell)


## MENTIRA da barra (2026-09-23): o MESMO fantasma, na MESMA célula, vira o
## blefe dessa torre — era isso que o MENTIR da dock + menu de cartões fazia.
func lie() -> void:
	if not aiming():
		return
	if not aim_is_valid():
		_report_no_space(true)
		return
	game.selected_action = "feint_tower"
	game.order_planning.place_pending_tower_at(aim_cell)


## Uma vez por quadro, do fim de MatchUI._update_ui.
func tick() -> void:
	if _notice == null:
		return
	if not armed():
		stop()
		return
	ensure_initial_aim()
	var view := game.get_viewport_rect().size
	_notice.visible = _no_space_reported
	if not aiming():
		if _no_space_reported:
			game.status = "SEM ESPAÇO, ESCOLHA OUTRA"
			_notice.position = Vector2((view.x - _notice.size.x) * 0.5, (view.y - _notice.size.y) * 0.5 - 44.0)
		return
	var bar_top: float = game.verb_bar.top_y() if game.verb_bar != null else view.y * 0.5
	_notice.position = Vector2((view.x - _notice.size.x) * 0.5, bar_top - _notice.size.y - 8.0)

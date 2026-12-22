extends RefCounted
class_name TargetVerbAim
## target_verb_aim.gd — a mira dos verbos que agem numa torre que JÁ EXISTE
## (EVOLUIR, ENVIAR, CAPTURAR, VENDER), 2026-09-23. Mesma gramática da
## construção: a dock arma o verbo, uma torre já nasce marcada, tocar em outra
## troca a marcada e só a barra do meio (VerbBar) sela, VERDADE ou MENTIRA.
## ver docs/notas/ui__target_verb_aim.md#cabecalho
const TUNING: TouchAimTuning = preload("res://tuning/touch_aim_tuning.tres")

## Os verbos que passam por aqui.
const VERBS := ["upgrade", "send", "capture", "sell"]
## Verbo -> id da MENTIRA dele (os mesmos ids que _plan_at e o host já entendem).
const LIE_ACTION := {"upgrade": "feint", "capture": "feint", "send": "feint_send", "sell": "feint_sell"}
## Verbo -> tipo de blefe pra FeintAffordability / FeintStake.
const LIE_KIND := {"upgrade": "feint_upgrade", "capture": "feint_capture", "send": "feint_send", "sell": "feint_sell"}
## Tocar numa torre SUA sem nada armado arma o EVOLUIR nela. ENVIAR e VENDER
## ficam de fora de propósito (só pela dock, pra ninguém perder uma torre sem
## querer), e a Forja continua sem reagir a toque solto — CAPTURAR é da dock.
const SHORTCUT_VERBS := ["upgrade"]
## Frase quando o verbo foi armado e não há torre nenhuma pra ele.
const NO_TARGET_STATUS := {
	"upgrade": "NADA PRA EVOLUIR — suas torres já estão no nível máximo.",
	"send": "NADA PRA ENVIAR — só a torre base de pé pode marchar.",
	"capture": "NADA PRA CAPTURAR agora.",
	"sell": "NADA PRA VENDER.",
}
## Revalida a torre marcada a cada meio segundo, nunca por quadro
## ([[feedback_checagem_a_cada_meio_segundo]]).
const CHECK_MS := 500

var game: Node2D
## Torre marcada agora. {-1,-1} = ninguém.
var aim_cell := Vector2i(-1, -1)
## Pra qual verbo a marca foi escolhida — trocou o verbo, escolhe de novo.
var _aim_action := ""
## A torre que o toque pediu (atalho), usada na próxima escolha.
var _wanted_cell := Vector2i(-1, -1)
var _next_check_ms := 0


func _init(match_node: Node2D) -> void:
	game = match_node


func armed() -> bool:
	return str(game.selected_action) in VERBS and not game.game_over \
		and game.capture_contest.is_empty() and not game.order_sealed


func aiming() -> bool:
	return armed() and aim_cell.x >= 0 and _aim_action == game.selected_action


## Todas as torres que servem de alvo pra `action` agora, na ordem em que
## foram erguidas (a primeira é a marcada de saída).
static func targets(match_node: Node2D, action: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cell in match_node.towers.keys():
		if match_node.order_planning.is_valid_target(action, cell):
			out.append(cell)
	return out


## Existe alguma torre-alvo pra `action`? A dock apaga o verbo sem alvo.
## Resposta guardada por meio segundo, por verbo.
var _has_cache := {}
func has_target(action: String) -> bool:
	var now: int = Time.get_ticks_msec()
	var entry: Array = _has_cache.get(action, [])
	if entry.size() == 2 and now < int(entry[0]):
		return bool(entry[1])
	var found := false
	for cell in game.towers.keys():
		if game.order_planning.is_valid_target(action, cell):
			found = true
			break
	_has_cache[action] = [now + CHECK_MS, found]
	return found


## Uma vez por quadro, do fim de MatchUIHud._update_ui.
func tick() -> void:
	if not armed():
		if aim_cell.x >= 0 or _aim_action != "":
			stop()
		return
	if _aim_action != game.selected_action:
		_aim_action = game.selected_action
		aim_cell = Vector2i(-1, -1)
	if aim_cell.x < 0:
		_pick_initial()
		return
	var now: int = Time.get_ticks_msec()
	if now < _next_check_ms:
		return
	_next_check_ms = now + CHECK_MS
	# A torre marcada deixou de valer (caiu, foi enviada, virou nível 3...).
	if not game.order_planning.is_valid_target(game.selected_action, aim_cell):
		aim_cell = Vector2i(-1, -1)
		_pick_initial()


func stop() -> void:
	aim_cell = Vector2i(-1, -1)
	_aim_action = ""
	_wanted_cell = Vector2i(-1, -1)


func _pick_initial() -> void:
	var action: String = game.selected_action
	if _wanted_cell.x >= 0 and game.order_planning.is_valid_target(action, _wanted_cell):
		aim_cell = _wanted_cell
	else:
		var cells := targets(game, action)
		aim_cell = cells[0] if not cells.is_empty() else Vector2i(-1, -1)
	_wanted_cell = Vector2i(-1, -1)
	_next_check_ms = Time.get_ticks_msec() + CHECK_MS
	if aim_cell.x < 0:
		game.order_planning._cancel_targeting()
		game.status = str(NO_TARGET_STATUS.get(action, "Nenhum alvo pra isso agora."))
		return
	_aim_action = action
	game.status = "Toque na torre acesa para vender." if action == "sell" else "Toque em outra torre acesa pra trocar — %s ou MENTIR pra selar." % str(TUNING.verb_labels.get(action, action.to_upper()))


## Toque no tabuleiro com o verbo armado: torre acesa troca a marca e devolve
## true; qualquer outra coisa devolve false (quem chamou cancela).
func on_board_press(raw_cell: Vector2i) -> bool:
	if not armed():
		return false
	var cell: Vector2i = _target_under(raw_cell, game.selected_action)
	if cell.x < 0:
		return false
	if cell != aim_cell or _aim_action != game.selected_action:
		aim_cell = cell
		_aim_action = game.selected_action
		_next_check_ms = Time.get_ticks_msec() + CHECK_MS
	if game.selected_action == "sell":
		commit(false)
		return true
	game.match_ui._update_ui()
	return true


## A torre-alvo de `action` debaixo do dedo, {-1,-1} se não há. O corpo da
## torre sobe acima do pé (a moldura da barra também): o toque nessa faixa
## conta como toque nela.
func _target_under(raw_cell: Vector2i, action: String) -> Vector2i:
	var rise: int = ceili(TUNING.target_frame_rise_cells)
	for k in rise + 1:
		var probe: Vector2i = raw_cell + Vector2i(0, k)
		if not game._valid_cell(probe):
			continue
		var cell: Vector2i = game._resolve_cell(probe)
		if game.order_planning.is_valid_target(action, cell):
			return cell
	return Vector2i(-1, -1)


## ATALHO: tocar numa torre sua sem nada armado arma o EVOLUIR já com ela
## marcada. false = não é caso de atalho.
func try_shortcut(raw_cell: Vector2i) -> bool:
	for action in SHORTCUT_VERBS:
		var cell: Vector2i = _target_under(raw_cell, action)
		if cell.x < 0:
			continue
		# A guia da 1ª partida manda em quem pode ser tocado (a mesma trava do menu).
		if game.coach_menu_blocked(cell):
			return false
		_wanted_cell = cell
		game.order_planning._select_action(action)
		# Recusado lá dentro (atordoado, aula, fase): a frase já foi dita.
		if game.selected_action != action:
			_wanted_cell = Vector2i(-1, -1)
			return true
		tick()
		game.match_ui._update_ui()
		return true
	return false


## O ANEL (ver board_ring.gd) arma `action` já com a torre dele marcada. Igual
## ao atalho, sem a lista de verbos: o anel já mostrou só o que vale ali. No
## combate a jogada fica GUARDADA e a torre espera a janela abrir.
func arm_on(action: String, raw_cell: Vector2i) -> bool:
	var cell: Vector2i = _target_under(raw_cell, action)
	if cell.x < 0:
		return false
	_wanted_cell = cell
	game.order_planning._select_action(action)
	if game.selected_action != action:
		var buffered: bool = game.turn_phase != null and game.turn_phase.buffered_matches("action", action)
		if not buffered:
			_wanted_cell = Vector2i(-1, -1)
		return true
	tick()
	if action == "sell" and aiming():
		commit(false)
		return true
	game.match_ui._update_ui()
	return true


## O que a barra do meio mostra pra esta mira (ver VerbBar._state).
func bar_state() -> Dictionary:
	var action: String = game.selected_action
	var team: String = game._local_build_team()
	var label: String = str(TUNING.verb_labels.get(action, action.to_upper()))
	var coin := false
	var cost := 0
	match action:
		"upgrade":
			var level: int = game.tower_system._tower_upgrade_effective_level(aim_cell, team)
			cost = game.tower_system._tower_upgrade_cost(aim_cell, level)
			label = "%s %d" % [label, cost]
			coin = true
		"capture":
			cost = game.CAPTURE_COST
			label = "%s %d" % [label, cost]
			coin = true
		"send":
			cost = game.tower_march.send_cost(aim_cell)
			label = "%s %d" % [label, cost]
			coin = true
		"sell":
			label = "%s +%d" % [label, TowerSell.refund_for(game, aim_cell)]
			coin = true
	return {
		"mode": "verb",
		"verb": action,
		"hint": str(TUNING.verb_hints.get(action, "")),
		"label": label,
		"coin": coin,
		"cost": cost,
		"truth_ok": true,
		"lie_kind": str(LIE_KIND.get(action, "")),
		"cell": aim_cell,
		"slot": "",
	}


## A barra foi apertada: VERDADE (lie = false) ou MENTIRA. Sela na torre marcada
## pelo mesmo caminho que o menu da torre usava (ver _queue_tower_menu_action).
func commit(lie: bool) -> void:
	if not aiming():
		return
	var action: String = game.selected_action
	var cell: Vector2i = aim_cell
	if not game.order_planning.is_valid_target(action, cell):
		game.order_planning._cancel_targeting()
		return
	var team: String = game._local_build_team()
	if lie and not FeintAffordability.can_bluff(game, team, str(LIE_KIND.get(action, "")), cell):
		AudioManager.play_ui("Erro")
		return
	var order_action: String = str(LIE_ACTION.get(action, action)) if lie else action
	# O upgrade HERDA a variante que a torre já tem — ele nunca troca.
	if action == "upgrade" and not lie:
		game.pending_tower_variant = game.tower_system._tower_variant_key(cell)
	AudioManager.play_ui("Clique")
	stop()
	game.selected_action = order_action
	game.queued_order = {}
	game.order_sealed = false
	# CLIENTE online: a ordem vai pro host, que traduz (NetMatch._translate_intent).
	if game.net_match != null and game.net_match.is_client():
		game.net_match.client_send_click(order_action, cell)
		return
	game.order_planning._plan_at(cell)

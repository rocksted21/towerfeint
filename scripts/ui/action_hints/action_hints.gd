extends Control
## action_hints.gd — DICAS DE AÇÃO no lugar do tutorial (2026-09-28): uma caixa
## por vez ao lado do botão da ação, com o custo desenhado. DEFENDA é reação (rival
## vindo bater numa torre sua); ATAQUE / CAPTURE / EVOLUA revezam de tempos em
## tempos. Fez a ação uma vez = aquela dica nunca mais volta. Só do jogador local.
## ver docs/notas/ui__action_hints__action_hints.md#cabecalho
const TUNING = preload("res://tuning/action_hints_tuning.tres")
const Watch = preload("res://scripts/ui/action_hints/action_hints_watch.gd")
const Card = preload("res://scripts/ui/action_hints/action_hint_card.gd")
const Memory = preload("res://scripts/ui/action_hints/action_hints_memory.gd")
const Affordable = preload("res://scripts/ui/board_ring/invite/invite_affordable.gd")
const SpectateMatch = preload("res://scripts/net/spectate_match.gd")
const CardHand = preload("res://scripts/ui/card_hand/card_hand.gd")
## Dicas que dormem com a MÃO DE CARTAS. Vazio desde 09-29: DEFENDA/ATAQUE voltaram junto com as cartas.
const CARD_VERBS := []
const NONE := Vector2i(-1, -1)
const VERBS := ["defend", "attack", "capture", "evolve"]
## Ordem do revezamento das periódicas.
const ROTATION := ["attack", "evolve", "capture"]
## Varredura do estado: nunca por quadro (regra de FPS do projeto).
const SCAN_MS := 500

var game: Node2D
var _memory
var _verb := ""
var _cell := NONE
var _cost := {}
## Segundos de partida (delta escalado: congelou, não conta).
var _clock := 0.0
var _next_at := 0.0
## Verbo -> segundo de partida em que ele pode voltar (relógio próprio de cada dica).
var _due := {}
var _left := 0.0
var _turn := 0
var _k := 0.0
var _last_ms := 0
var _scan_ms := 0
var _refresh := UiRefresh.new()


## Só nasce quando vale: chave ligada, anel no tabuleiro, fora do TUTORIAL/aula e da plateia.
static func build(host: Node2D) -> Control:
	if not TUNING.enabled or host.hud == null or host.board_ring == null or not host.board_ring.active():
		return null
	if MatchConfig.first_match_coached or MatchConfig.teaching_match or SpectateMatch.watching():
		return null
	var node = load("res://scripts/ui/action_hints/action_hints.gd").new()
	node.name = "ActionHints"
	node.game = host
	host.hud.add_child(node)
	return node


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_memory = Memory.new(TUNING.remember, TUNING.forget_on_start)
	_next_at = TUNING.first_delay
	_last_ms = Time.get_ticks_msec()
	modulate.a = 0.0
	if _all_learned():
		queue_free()


func _process(delta: float) -> void:
	if game.game_over:
		_drop()
	else:
		_clock += delta
		if _verb != "" and _verb != "defend" and _button_rect(_verb).size.x > 0.0:
			_left -= delta
			if _left <= 0.0:
				_drop()
	var now: int = Time.get_ticks_msec()
	if now >= _scan_ms and not game.game_over:
		_scan_ms = now + SCAN_MS
		_scan()
	_fade(now)


func _scan() -> void:
	var team: String = game._local_build_team()
	for verb in Watch.done_now(game, team):
		if not _memory.knows(verb):
			_memory.learn(verb)
			if verb == _verb:
				_drop()
	if _all_learned():
		_drop()
		queue_free()
		return
	# DEFENDA passa na frente de qualquer periódica.
	if not _knows("defend"):
		var threat: Vector2i = Watch.defend_cell(game, team)
		if threat != NONE and not _shield_queued(threat):
			if _verb != "defend" or _cell != threat:
				_show("defend", threat, team)
			return
		if _verb == "defend":
			_drop()
	if _verb != "":
		if _button_rect(_verb).size.x <= 0.0 or not _still_valid(team):
			_drop()
		else:
			_cost = Watch.cost_for(game, team, _verb, _cell)
		return
	if _clock < _next_at:
		return
	for i in ROTATION.size():
		var verb: String = ROTATION[(_turn + i) % ROTATION.size()]
		# Cada dica tem o próprio relógio: não feita = volta a cada `repeat_seconds`.
		if _knows(verb) or _clock < float(_due.get(verb, 0.0)):
			continue
		var cell: Vector2i = Watch.cell_for(game, team, verb)
		if cell != NONE and _button_rect(verb).size.x > 0.0:
			_turn = (_turn + i + 1) % ROTATION.size()
			_show(verb, cell, team)
			_left = TUNING.show_seconds
			_due[verb] = _clock + TUNING.show_seconds + TUNING.repeat_seconds
			return


## A torre mostrada continua valendo, mesmo que outra tenha virado a "melhor" (sem pular de torre).
func _still_valid(team: String) -> bool:
	match _verb:
		"attack":
			return Watch.attack_cell(game, team) != NONE and game.tower_assault.can_target(team, _cell)
		"capture":
			return Affordable.capturable(game, team).has(_cell)
		"evolve":
			return Affordable.evolvable(game, team).has(_cell)
	return false


func _show(verb: String, cell: Vector2i, team: String) -> void:
	if _verb != "" and _verb != "defend":
		_next_at = _clock + TUNING.gap_seconds
	_verb = verb
	_cell = cell
	_cost = Watch.cost_for(game, team, verb, cell)
	queue_redraw()


func _drop() -> void:
	if _verb == "":
		return
	if _verb != "defend":
		_next_at = _clock + TUNING.gap_seconds
	_verb = ""
	_cell = NONE


## Chamado pelo clique que escolhe uma ação: registra e apaga a dica no mesmo frame.
func action_clicked(verb: String) -> void:
	if verb not in VERBS:
		return
	_memory.learn(verb)
	if _verb == verb:
		_verb = ""
		_cell = NONE
		_k = 0.0
		modulate.a = 0.0
		queue_redraw()


func _shield_queued(cell: Vector2i) -> bool:
	var sq = game.board_ring.shield_queue
	return sq != null and sq.pending(cell)


func _fade(now: int) -> void:
	var dt: float = float(now - _last_ms) / 1000.0
	_last_ms = now
	var want: bool = _verb != "" and _button_rect(_verb).size.x > 0.0
	if not want and _k <= 0.0:
		if modulate.a > 0.0:
			modulate.a = 0.0
		return
	_k = clampf(_k + dt / maxf(TUNING.fade_seconds, 0.01) * (1.0 if want else -1.0), 0.0, 1.0)
	modulate.a = _k
	if _refresh.due():
		queue_redraw()


func _all_learned() -> bool:
	for verb in VERBS:
		if not _knows(verb):
			return false
	return true


func _knows(verb: String) -> bool:
	return _memory.knows(verb) or (verb in CARD_VERBS and CardHand.owns(game, verb))


func _draw() -> void:
	if _verb == "":
		return
	var button: Rect2 = _button_rect(_verb)
	if button.size.x <= 0.0:
		return
	var team: String = game._local_build_team()
	Card.draw(self, TUNING, button, _text(), _color(), _cost, Watch.have(game, team, _cost))


## Ataque/defesa ficam junto das cartas; captura/evolução junto da opção aberta no anel.
func _button_rect(verb: String) -> Rect2:
	if verb == "attack" or verb == "defend":
		var hand = game.board_ring.card_hand
		if hand == null:
			return Rect2()
		var card = hand.card(verb)
		return card.get_global_rect() if card != null and card.visible else Rect2()
	var option := "verb:capture" if verb == "capture" else "verb:upgrade"
	return game.board_ring.option_rect(option)


func _text() -> String:
	match _verb:
		"defend": return TUNING.defend_text
		"attack": return TUNING.attack_text
		"capture": return TUNING.capture_text
	return TUNING.evolve_text


func _color() -> Color:
	match _verb:
		"defend": return TUNING.defend_color
		"attack": return TUNING.attack_color
		"capture": return TUNING.capture_color
	return TUNING.evolve_color

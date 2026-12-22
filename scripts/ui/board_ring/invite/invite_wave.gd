extends RefCounted
## invite_wave.gd — O CONVITE DA JANELA (2026-09-25): a janela de decisão abre e
## uma onda sai do SEU herói acendendo, por distância, tudo que dá pra tocar.
## Parado sem tocar, ela sai de novo; o que o ouro paga continua brilhando.
## ver docs/notas/ui__board_ring__invite__invite_wave.md#cabecalho
const TUNING = preload("res://tuning/invite_tuning.tres")
const Affordable = preload("res://scripts/ui/board_ring/invite/invite_affordable.gd")
const LayerScript = preload("res://scripts/ui/board_ring/invite/invite_layer.gd")
const GroundScript = preload("res://scripts/ui/board_ring/invite/ground_desaturate.gd")

var game: Node2D
## As MESMAS curvas do religamento (lit/burst) num relógio só do convite: a
## onda repete no ocioso sem fazer a dock religar junto.
var clock := RelightWave.new()
## Torres que dá pra EVOLUIR / relíquias que dá pra CAPTURAR (célula -> true).
var evolvable: Dictionary = {}
var capturable: Dictionary = {}
## O que a onda acende: [{rect (mundo), keep}] — ver Affordable.targets.
var targets: Array = []
## Onde o herói estava (mundo) quando a onda atual saiu.
var _origin := Vector2.ZERO
var _was_open := false
var _last_frame := -1
var _last_press_ms := 0
var _next_scan_ms := 0


## Nasce do BoardRing.build (só com o anel ligado): monta o desenho e o chão.
func _init(match_node: Node2D) -> void:
	game = match_node
	var layer: Node2D = LayerScript.new()
	layer.name = "InviteLayer"
	layer.game = game
	layer.invite = self
	# Mesmo degrau do grid azul: acima da frente do penhasco, abaixo das torres.
	layer.z_as_relative = false
	layer.z_index = 1
	game.add_child(layer)
	var ground: Node = GroundScript.new()
	ground.name = "GroundDesaturate"
	ground.game = game
	ground.invite = self
	game.add_child(ground)


## O convite vale nesta partida? Anel ligado e, na aula, só se o tuning deixar.
func on() -> bool:
	if not TUNING.enabled or game.board_ring == null or not game.board_ring.active():
		return false
	var lesson: bool = MatchConfig.first_match_coached or MatchConfig.teaching_match
	return TUNING.in_lessons or not lesson


## A janela em que se joga está aberta?
func window_open() -> bool:
	return not game.game_over and game.turn_phase != null and game.turn_phase.planning_open()


## UMA vez por quadro, de quem desenha (idempotente, igual ao RelightWave.tick).
func tick() -> void:
	var frame := int(Engine.get_process_frames())
	if frame == _last_frame:
		return
	_last_frame = frame
	if not on():
		_was_open = false
		return
	var open: bool = window_open()
	if open and not _was_open:
		_last_press_ms = Time.get_ticks_msec()
		_rescan()
		_start()
	elif open and _idle_due():
		_start()
	_was_open = open
	if open and Time.get_ticks_msec() >= _next_scan_ms:
		_rescan()


## Qualquer toque/clique/tecla: o jogador está mexendo, a onda espera.
func touched() -> void:
	_last_press_ms = Time.get_ticks_msec()


## O brilho que FICA (torre que o ouro evolui, Forja que dá pra tomar) vale agora?
## Só na janela e só enquanto o herói ainda não tem jogada comprometida.
func calling() -> bool:
	if not on() or not window_open():
		return false
	var phase = game.turn_phase
	return not phase.local_committed_this_beat() and not phase._local_commitment_in_flight()


## Quando a onda chega num ponto do mundo (segundos desde a saída dela).
func delay_for(world: Vector2) -> float:
	return TUNING.lead + _origin.distance_to(world) / maxf(TUNING.speed, 1.0)


## A onda ainda está passando por alguma coisa? `span` = quanto dura o clarão.
func running(span: float) -> bool:
	return clock.active(TUNING.lead + TUNING.ring_reach / maxf(TUNING.speed, 1.0), span)


## Raio do anel que sai do herói agora (mundo), ou -1 sem onda.
func ring_radius() -> float:
	var t: float = clock.elapsed()
	return -1.0 if t < 0.0 else t * TUNING.speed


func origin() -> Vector2:
	return _origin


## O pulinho dos selos (mundo, pra cima) — relógio de parede.
func bob() -> float:
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	return -TUNING.chip_bob * absf(sin(PI * TUNING.chip_bob_hz * t))


## 0..1 da respiração do brilho que fica.
func pulse() -> float:
	var t: float = float(Time.get_ticks_msec()) / 1000.0
	return 0.5 + 0.5 * sin(TAU * TUNING.glow_pulse_hz * t)


## Escala do selo da Forja chamando (1 = normal), no mesmo compasso do brilho.
func pop() -> float:
	return 1.0 + TUNING.chip_pop * pulse()


func _start() -> void:
	clock.start()
	_origin = HeroMotion.draw_pos(game, game._local_build_team())


## Parado há idle_seconds, com a mão livre e a última onda já terminada.
func _idle_due() -> bool:
	if TUNING.idle_seconds <= 0.0 or not _free_hand():
		return false
	if Time.get_ticks_msec() - _last_press_ms < int(TUNING.idle_seconds * 1000.0):
		return false
	var t: float = clock.elapsed()
	return t < 0.0 or t >= TUNING.repeat_seconds


## Nada em curso: sem anel/leque aberto, sem mira armada, sem jogada selada.
func _free_hand() -> bool:
	if not game.capture_contest.is_empty() or game.tutorial_input_locked():
		return false
	if game.board_ring.is_open() or game.emote_system._flyout != null or not game.selected_action.is_empty():
		return false
	if (game.touch_place_aim != null and game.touch_place_aim.armed()) \
			or (game.target_verb_aim != null and game.target_verb_aim.armed()):
		return false
	return calling()


func _rescan() -> void:
	_next_scan_ms = Time.get_ticks_msec() + int(TUNING.scan_seconds * 1000.0)
	var team: String = game._local_build_team()
	evolvable = Affordable.evolvable(game, team)
	capturable = Affordable.capturable(game, team)
	targets = Affordable.targets(game, team, evolvable, capturable)

extends RefCounted
class_name TowerCaptureLure
## tower_capture_lure.gd — O CHAMARIZ DA RELÍQUIA (2026-09-21): a torre neutra
## (ou a neutra que o rival tomou) respira ouro e incha de leve enquanto ela
## PODE ser capturada por este jogador, pra o dedo ir até ela.
## ver docs/notas/towers__tower_capture_lure.md#cabecalho

const TUNING: TowerCaptureLureTuning = preload("res://tuning/tower_capture_lure_tuning.tres")

var game: Node2D
var core: TowerSystem

## Célula -> escala ORIGINAL do nó, guardada na entrada do chamariz. O
## modulate não precisa de cópia: ele é recalculado por TowerNodes.base_modulate
## na saída, senão uma torre capturada no meio da respirada voltaria cinza.
## ver docs/notas/towers__tower_capture_lure.md#lit
var _lit: Dictionary = {}

## Torres que merecem chamariz AGORA, refeita a cada TUNING.rescan_seconds.
var _cells: Array[Vector2i] = []
var _next_scan_ms: int = 0


func _init(match_node: Node2D, tower_system: TowerSystem) -> void:
	game = match_node
	core = tower_system


## Chamado no COMEÇO de TowerNodes._update_disabled_tower_fx, antes do apagão e
## da torre selada: os dois mexem no mesmo modulate/escala e têm precedência.
## ver docs/notas/towers__tower_capture_lure.md#tick
func tick() -> void:
	var now: int = Time.get_ticks_msec()
	if now >= _next_scan_ms:
		_next_scan_ms = now + int(maxf(TUNING.rescan_seconds, 0.1) * 1000.0)
		_rescan()
	# Relógio de PAREDE, não game.animation_clock: a janela de decisão pode
	# estar sustentada por um congelamento (revelação, aula da primeira
	# partida) e lá o relógio de animação não anda — ver
	# feedback_frozen_block_wall_clock / tower_hint_chips._blink.
	var wave: float = 0.5 - 0.5 * cos(float(now) * TUNING.blink_speed)
	for cell in _lit.keys():
		if not _cells.has(cell) or _muted(cell):
			_restore(cell)
	for cell in _cells:
		if _muted(cell):
			continue
		var node: Node2D = game.tower_nodes.get(cell)
		if node == null or not is_instance_valid(node):
			continue
		if not _lit.has(cell):
			_lit[cell] = node.scale
		var base_scale: Vector2 = _lit[cell]
		var base: Color = core.nodes.base_modulate(cell)
		node.modulate = base.lerp(TUNING.glow_color, TUNING.glow_strength * wave)
		node.scale = base_scale * (1.0 + TUNING.scale_pulse * wave)


## Torre calada (selada ou apagada) não convida ninguém: ela já tem o pisca-pisca
## dela em _update_disabled_tower_fx, e o chamariz por cima embaralharia os dois.
## Testa a CONDIÇÃO, não o dicionário de bases do outro efeito — o tick roda
## antes dele e o dicionário ainda é o do quadro passado.
func _muted(cell: Vector2i) -> bool:
	return core.state._is_tower_disabled(cell) or core.nodes._blackout_dims(cell)


func _restore(cell: Vector2i) -> void:
	var node: Node2D = game.tower_nodes.get(cell)
	if node != null and is_instance_valid(node):
		node.modulate = core.nodes.base_modulate(cell)
		node.scale = _lit[cell]
	_lit.erase(cell)


## A lista só muda quando muda a FASE, o OURO ou o dono de uma relíquia — nada
## disso acontece dentro de um quadro. Meio segundo, como manda a regra de ouro.
## ver docs/notas/towers__tower_capture_lure.md#rescan
func _rescan() -> void:
	_cells.clear()
	if not TUNING.enabled or game.game_over:
		return
	# Só na fase de DECISÃO: é a única em que o menu da torre abre com o botão
	# CAPTURAR. Piscar no combate seria convite pra um clique que não faz nada.
	if game.turn_phase == null or not game.turn_phase.can_act():
		return
	# Aula da primeira partida com o mundo parado: a tela já está explicando
	# outra coisa: o chamariz espera a vez dele.
	if game.first_match_coach != null and game.first_match_coach.holding_time():
		return
	var team: String = game._local_build_team()
	if team.is_empty():
		return
	if TUNING.only_when_affordable and GoldLedger.gold_of(game, team) < int(game.CAPTURE_COST):
		return
	# Já mandou capturar esta torre: o convite virou ordem, para de chamar.
	var own_project: Dictionary = game.ritual_system._project(team)
	var own_target: Vector2i = own_project.get("target", Vector2i(-1, -1))
	for cell in game.towers.keys():
		if cell == own_target:
			continue
		# Filtro barato antes do caro: só relíquia (neutra ou neutra-capturada)
		# chega a pagar o _is_capturable_tower, que vai ler o projeto do rival.
		if str(game.towers[cell]) != "neutral" and not game.captured_towers.has(cell):
			continue
		if not core.state._is_capturable_tower(cell, team):
			continue
		_cells.append(cell)

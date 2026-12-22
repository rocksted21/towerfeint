extends RefCounted
## core_dock_anchor.gd — o núcleo mora no VÃO DA DOCK, e o vão é TELA.
## ver docs/notas/rendering__core_dock_anchor.md#cabecalho

## A câmera em que CORE_POS_BLUE/RED foram medidos. Não são números novos: são
## os mesmos que arcane_feint_match usa pra montar o repouso do mapa de campo
## único. Se um dia o repouso de referência mudar, muda aqui.
const REFERENCE_X := 176.0
const CoreRelocation = preload("res://scripts/rendering/core_relocation.gd")
const GATE = preload("res://tuning/core_gate_tuning.tres")


## A calibragem do time, já com a subida do núcleo (CoreGateTuning.core_raise).
static func calibration(game: Node2D, team: String) -> Vector2:
	var base: Vector2 = game.CORE_POS_BLUE if team == "blue" else game.CORE_POS_RED
	return base - Vector2(0.0, float(GATE.core_raise))


## Posição de desenho do núcleo daquele time, já corrigida pra câmera de
## repouso atual. `game.CORE_POS_*` continua sendo o valor de calibragem.
static func core_world(game: Node2D, team: String) -> Vector2:
	var calibrated: Vector2 = calibration(game, team)
	var zoom: Vector2 = game.camera_base_zoom
	# Antes do primeiro quadro de câmera o repouso ainda é o Vector2.ONE de
	# nascença (ver arcane_feint_match.camera_base_zoom): sem repouso montado
	# não há o que corrigir, e a calibragem já é a resposta certa.
	if zoom.x <= 0.001 or zoom.y <= 0.001 or not _rest_ready(game):
		return calibrated
	var reference := Vector2(REFERENCE_X, float(game.CAMERA_Y_BOTH_LANES))
	var reference_zoom: float = float(game.CAMERA_ZOOM_CLASSIC)
	# Offset em PIXEL DE TELA que o usuário mediu, e o mesmo offset relido na
	# escala de agora. O centro do viewport some dos dois lados da conta, então
	# ele não precisa ser consultado.
	var screen_offset: Vector2 = (calibrated - reference) * reference_zoom
	# TRAVADO (2026-09-16): o zoom out da faixa de virada (turno 15) não move
	# mais o núcleo. Vale a posição do primeiro repouso montado.
	var key := "core_world_locked_" + team
	if game.has_meta(key):
		return CoreRelocation.apply(game, team, game.get_meta(key))
	var pos: Vector2 = game.camera_base_position + screen_offset / zoom
	game.set_meta(key, pos)
	return pos


## Faixa de virada abrindo (2026-09-17): o núcleo pula pro vão da dock da câmera
## NOVA e trava lá. `reveal_start_ms` é o mesmo relógio no host e no cliente.
static func begin_jump(game: Node2D, cam_pos: Vector2, cam_zoom: Vector2, reveal_start_ms: int, reframe_seconds: float) -> void:
	if not bool(CoreRelocation.TUNING.enabled) or cam_zoom.x <= 0.001:
		return
	var from := {}
	var to := {}
	for team in ["blue", "red"]:
		from[team] = core_world(game, team)
		var calibrated: Vector2 = calibration(game, team)
		var screen_offset: Vector2 = (calibrated - Vector2(REFERENCE_X, float(game.CAMERA_Y_BOTH_LANES))) * float(game.CAMERA_ZOOM_CLASSIC)
		to[team] = cam_pos + screen_offset / cam_zoom
	var start_ms: int = reveal_start_ms + int(reframe_seconds * float(CoreRelocation.TUNING.start_ratio) * 1000.0)
	CoreRelocation.store(game, from, to, start_ms)
	for team in ["blue", "red"]:
		game.set_meta("core_world_locked_" + team, to[team])


## O repouso já foi montado alguma vez? `camera_base_zoom` nasce em ONE e só
## vira o zoom de verdade quando a partida arma a câmera.
static func _rest_ready(game: Node2D) -> bool:
	return game.camera_base_position != Vector2.ZERO

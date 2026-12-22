extends Control
class_name DockRelightLayer
## dock_relight_layer.gd — os botões da dock RELIGANDO EM CASCATA quando a
## fase de combate acaba (2026-09-06).
## ver docs/notas/ui__dock_relight_layer.md#cabecalho

const TUNING: RelightTuning = preload("res://tuning/relight_tuning.tres")
## visual_theme.gd não tem class_name (é DADO puro, ver o cabeçalho lá) — todo
## mundo no projeto chega nele por preload.
const VisualTheme = preload("res://scripts/data/visual_theme.gd")

## O cinza de "não é a sua vez".
## ver docs/notas/ui__dock_relight_layer.md#locked
static func locked() -> Color:
	return TUNING.locked_tint

## Botões que participam: os 5 de cada dock. A engrenagem (SettingsButton, que
## desde 2026-09-06 também é filha do LeftDock) fica de fora — ela não é jogo,
## não apaga no combate e não teria por que religar.
const PLAYS_PREFIXES := ["Slot_", "Action_"]

## Dois botões estão no MESMO DEGRAU se os centros deles estão a menos disto de…
## ver docs/notas/ui__dock_relight_layer.md#step-tolerance-px
const STEP_TOLERANCE_PX := 8.0

var game: Node2D
## A lista de botões e o atraso de cada um.
## ver docs/notas/ui__dock_relight_layer.md#buttons-cache
var _buttons_cache: Array[Button] = []
var _delay: Dictionary = {}
## Escala/ícone precisam ser devolvidos ao normal UMA vez quando a onda acaba
## — sem isto o último quadro da animação ficaria congelado no botão.
var _needs_reset := false


static func build(match_node: Node2D, hud: CanvasLayer) -> DockRelightLayer:
	var node := DockRelightLayer.new()
	node.name = "DockRelight"
	node.game = match_node
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(node)
	# Depois do add_child: sem pai na árvore o preset não tem retângulo de
	# referência e o nó nasceria com size zero (mesma pegadinha da
	# TurnPhaseDock).
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	return node


func _process(_delta: float) -> void:
	if game == null or game.relight_wave == null:
		return
	if _delay.is_empty():
		# Primeira passada: mede os degraus ANTES do tick, senão a onda que
		# começar neste mesmo quadro sairia com a frente do quadro anterior.
		_rebuild_delays()
	game.relight_wave.tick(game)
	if not TUNING.enabled or not TUNING.buttons_enabled:
		if _needs_reset:
			_reset_buttons()
			_needs_reset = false
			queue_redraw()
		return
	if _running():
		_animate_buttons()
		_needs_reset = true
		queue_redraw()
	elif _needs_reset:
		_reset_buttons()
		_needs_reset = false
		queue_redraw()


## A onda ainda tem alguma coisa acontecendo na DOCK? (o chão termina depois,
## e tem a própria conta — ver build_zone_relight_layer.)
func _running() -> bool:
	return TUNING.enabled and TUNING.buttons_enabled \
		and game.relight_wave.active(game.relight_wave.front_span(), maxf(TUNING.flash_seconds, TUNING.rise_seconds))


## ─────────────────────── O QUE MATCHUI PERGUNTA ─────────────────────── Cor final do…
## ver docs/notas/ui__dock_relight_layer.md#tint
func tint(button: Button, base: Color) -> Color:
	if not TUNING.enabled or game == null or game.relight_wave == null or not _running():
		return base
	var delay: float = _delay_of(button)
	if delay < 0.0:
		return base
	var out: Color = locked().lerp(base, game.relight_wave.lit(delay))
	var burst: float = game.relight_wave.burst(delay, TUNING.flash_seconds)
	return out.lerp(TUNING.flash_tint, burst * TUNING.flash_tint_amount)


## ─────────────────────────── ESCALA E ÍCONE ───────────────────────────
func _animate_buttons() -> void:
	for button: Button in _buttons():
		# O botão de ULTIMATE tem dono próprio de escala/modulate (HeroUltimateButtonFx, que…
		# ver docs/notas/ui__dock_relight_layer.md#bloco-6
		if button == game.hero_skill_button:
			continue
		var delay: float = _delay_of(button)
		if delay < 0.0:
			continue
		var lit: float = game.relight_wave.lit(delay)
		var burst: float = game.relight_wave.burst(delay, TUNING.flash_seconds)
		button.pivot_offset = button.size * 0.5
		button.scale = Vector2.ONE * (lerpf(TUNING.button_scale_from, 1.0, lit) + TUNING.button_pop * burst)
		var icon := button.get_node_or_null("IconFace") as Control
		if icon != null:
			icon.pivot_offset = icon.size * 0.5
			icon.scale = Vector2.ONE * (1.0 + TUNING.icon_pop * burst)


func _reset_buttons() -> void:
	for button: Button in _buttons():
		if button == game.hero_skill_button:
			continue
		button.scale = Vector2.ONE
		var icon := button.get_node_or_null("IconFace") as Control
		if icon != null:
			icon.scale = Vector2.ONE


## ─────────────────────────────── AS CASCAS ───────────────────────────────
func _draw() -> void:
	if game == null or not TUNING.enabled or not TUNING.buttons_enabled or not _running():
		return
	var color: Color = VisualTheme.RED if game._local_build_team() == "red" else VisualTheme.BLUE
	color.a = TUNING.ring_alpha
	for button: Button in _buttons():
		var delay: float = _delay_of(button)
		if delay < 0.0:
			continue
		var burst: float = game.relight_wave.burst(delay, TUNING.flash_seconds)
		if burst <= 0.01:
			continue
		var rect: Rect2 = button.get_global_rect()
		rect.position -= global_position
		OnionRing.draw_burst(self, rect, color, burst, TUNING.ring_count,
			TUNING.ring_spread, TUNING.ring_width, TUNING.ring_corner_radius)


## ────────────────────────── QUEM É QUEM NA ONDA ──────────────────────────
## Atraso de um botão = o DEGRAU dele, contado de cima pra baixo (ver
## _rebuild_delays). -1 se o botão não está na onda.
func _delay_of(button: Button) -> float:
	return float(_delay.get(button, -1.0))


## Agrupa os 10 botões por ALTURA e dá um degrau a cada altura: o par de cima…
## ver docs/notas/ui__dock_relight_layer.md#rebuild-delays
func _rebuild_delays() -> void:
	_delay.clear()
	_buttons_cache = _scan_buttons()
	if _buttons_cache.is_empty():
		return
	var by_y: Array[Button] = _buttons_cache.duplicate()
	by_y.sort_custom(func(a: Button, b: Button) -> bool:
		return a.get_global_rect().get_center().y < b.get_global_rect().get_center().y)
	var step := 0
	var step_y: float = by_y[0].get_global_rect().get_center().y
	var first_y: float = step_y
	for button: Button in by_y:
		var y: float = button.get_global_rect().get_center().y
		if y - step_y > STEP_TOLERANCE_PX:
			step += 1
			step_y = y
		_delay[button] = float(step) * TUNING.step_seconds
	if game.relight_wave != null:
		game.relight_wave.set_front(first_y - global_position.y, step_y - global_position.y,
			float(step) * TUNING.step_seconds)


## Os 10 botões de jogo dos dois docks. Só é varrido de verdade uma vez (ver
## _rebuild_delays); no resto do tempo devolve o cache.
func _buttons() -> Array[Button]:
	if _buttons_cache.is_empty():
		_rebuild_delays()
	return _buttons_cache


func _scan_buttons() -> Array[Button]:
	var out: Array[Button] = []
	if game == null or game.hud == null:
		return out
	for dock_name: String in DockFrames.DOCKS:
		var dock := game.hud.get_node_or_null(dock_name) as Control
		if dock == null:
			continue
		for child in dock.get_children():
			var button := child as Button
			if button == null or not button.visible:
				continue
			for prefix: String in PLAYS_PREFIXES:
				if button.name.begins_with(prefix):
					out.append(button)
					break
	return out

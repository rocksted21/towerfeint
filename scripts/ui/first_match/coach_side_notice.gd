extends RefCounted
## coach_side_notice.gd — BASE das caixinhas do TUTORIAL que ficam de pé sem véu
## e sem parar o mundo (speed_hint_notice, neutral_tower_notice). Mesmo visual
## e mesma entrada/saída do aviso do INTERROMPER travado (interrupt_lock_notice,
## números em action_button_tuning.tres). Quem herda diz QUANDO (_wanted) e
## ONDE (_rest). SETINHA opcional (2026-09-25): _make_arrow + _arrow_tip/_arrow_dir.
const LOOK: ActionButtonTuning = preload("res://tuning/action_button_tuning.tres")
const TUNING: FirstMatchCoachTuning = preload("res://tuning/first_match_coach_tuning.tres")
const UIKit := preload("res://scripts/ui/kit/ui_kit.gd")
const GameLogo := preload("res://scripts/ui/kit/game_logo.gd")
## Sem alvo pra setinha (_arrow_tip devolve isto = seta escondida).
const NO_TIP := Vector2(-1.0, -1.0)

var game: Node2D
var _panel: PanelContainer = null
var _label: Label = null
## 0 = fora, 1 = de pé. Anda no relógio de parede (imune ao 2x/3x).
var _k := 0.0
var _last_ms := 0
## Quem herda pode trocar a entrada/saída: tempos próprios (<0 = os do
## INTERROMPER) e `soft` = só alpha, sem deslizar nem crescer.
var fade_in_seconds := -1.0
var fade_out_seconds := -1.0
var soft := false
## A setinha mora ao lado da caixa, no mesmo nó da HUD, e segue o alpha dela.
var _arrow: Control = null
var _arrow_color := Color.WHITE
var _drawn_dir := 0.0


func _make(node_name: String, text: String, color: Color) -> void:
	if game.hud == null:
		return
	_panel = PanelContainer.new()
	_panel.name = node_name
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.z_index = 20
	_panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = LOOK.interrupt_lock_backdrop
	style.set_corner_radius_all(8)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	_panel.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = UIKit.fold_accents(text)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", GameLogo.pixel_font())
	label.add_theme_font_size_override("font_size", LOOK.interrupt_lock_font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color("17151a"))
	_panel.add_child(label)
	game.hud.add_child(_panel)
	_label = label
	_arrow_color = color
	_last_ms = Time.get_ticks_msec()


## Troca texto e cor (caixa que muda de recado conforme o estado).
func _set_text(text: String, color: Color) -> void:
	if _label == null:
		return
	var folded: String = UIKit.fold_accents(text)
	if _label.text != folded:
		_label.text = folded
	if _arrow_color != color:
		_arrow_color = color
		_label.add_theme_color_override("font_color", color)
		if _arrow != null:
			_arrow.queue_redraw()


## Uma vez por quadro, do fim de MatchUIHud._update_ui.
func tick() -> void:
	if _panel == null:
		return
	var now := Time.get_ticks_msec()
	var dt: float = float(now - _last_ms) / 1000.0
	_last_ms = now
	var want: bool = not game.game_over and _wanted()
	if not want and _k <= 0.0:
		if _panel.visible:
			_panel.visible = false
		if _arrow != null and _arrow.visible:
			_arrow.visible = false
		return
	var t_in: float = fade_in_seconds if fade_in_seconds >= 0.0 else LOOK.interrupt_lock_in_seconds
	var t_out: float = fade_out_seconds if fade_out_seconds >= 0.0 else LOOK.interrupt_lock_out_seconds
	var span: float = t_in if want else t_out
	_k = clampf(_k + (dt / maxf(span, 0.01)) * (1.0 if want else -1.0), 0.0, 1.0)
	var alpha: float
	var slide := 0.0
	var grow: float
	if soft:
		alpha = _k * _k * (3.0 - 2.0 * _k)
		grow = 1.0
	elif want:
		var e: float = ease(_k, 0.35)  # sai rápido, pousa devagar
		alpha = e
		slide = (1.0 - e) * LOOK.interrupt_lock_slide
		grow = lerpf(0.9, 1.0, e)
	else:
		alpha = ease(_k, 0.5)
		grow = lerpf(0.96, 1.0, _k)
	_panel.size = _panel.get_combined_minimum_size()
	var rest: Vector2 = _rest()
	var view: Vector2 = _panel.get_viewport_rect().size
	rest = rest.clamp(Vector2(8.0, 8.0), view - _panel.size - Vector2(8.0, 8.0))
	_panel.visible = true
	_panel.modulate.a = alpha
	_panel.scale = Vector2.ONE * grow
	_panel.position = rest + Vector2(slide, 0.0)
	_place_arrow()


## Sobrescrever: a caixa deve estar de pé agora?
func _wanted() -> bool:
	return false


## Sobrescrever: canto de cima-esquerda da caixa em repouso (tela). Pode
## acertar _panel.pivot_offset — _panel.size já vem medido.
func _rest() -> Vector2:
	return _panel.position


## ─────────────── SETINHA (2026-09-25) ───────────────
## Números em first_match_coach_tuning.tres, subgrupo "Setinha das caixas".
func _make_arrow() -> void:
	if _panel == null:
		return
	_arrow = Control.new()
	_arrow.name = _panel.name + "Arrow"
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.z_index = 20
	_arrow.visible = false
	_arrow.draw.connect(_draw_arrow)
	game.hud.add_child(_arrow)


## Sobrescrever: onde a ponta bate, em TELA (NO_TIP = sem seta).
func _arrow_tip() -> Vector2:
	return NO_TIP


## Sobrescrever: +1 a seta aponta pra direita, -1 pra esquerda.
func _arrow_dir() -> float:
	return 1.0


## O vão entre a caixa e o alvo quando há setinha (quem herda usa no _rest).
func _arrow_room() -> float:
	return LOOK.interrupt_lock_gap + TUNING.hint_arrow_length + TUNING.hint_arrow_bob


## Só a POSIÇÃO anda por quadro (vaivém); o desenho refaz só quando a cor ou o
## lado mudam — regra de FPS do projeto.
func _place_arrow() -> void:
	if _arrow == null:
		return
	var tip: Vector2 = _arrow_tip()
	_arrow.visible = _panel.visible and tip != NO_TIP
	if not _arrow.visible:
		return
	var dir: float = _arrow_dir()
	if dir != _drawn_dir:
		_drawn_dir = dir
		_arrow.queue_redraw()
	var clock := float(Time.get_ticks_msec()) / 1000.0
	var push: float = (0.5 + 0.5 * sin(clock * TAU * TUNING.hint_arrow_hz)) * TUNING.hint_arrow_bob
	_arrow.size = Vector2(TUNING.hint_arrow_length, TUNING.hint_arrow_height)
	var tip_x: float = tip.x - dir * (4.0 + TUNING.hint_arrow_bob - push)
	var left: float = tip_x - _arrow.size.x if dir > 0.0 else tip_x
	_arrow.position = Vector2(left, tip.y - _arrow.size.y * 0.5)
	_arrow.modulate.a = _panel.modulate.a


## Seta chapada (cabo + cabeça) com contorno escuro, espelhada pelo lado.
func _draw_arrow() -> void:
	var w: float = _arrow.size.x
	var h: float = _arrow.size.y
	var cy := h * 0.5
	var shaft := h / 6.0
	var head := minf(w * 0.55, h * 0.8)
	var points := PackedVector2Array([
		Vector2(0.0, cy - shaft), Vector2(w - head, cy - shaft), Vector2(w - head, 0.0),
		Vector2(w, cy),
		Vector2(w - head, h), Vector2(w - head, cy + shaft), Vector2(0.0, cy + shaft),
	])
	if _drawn_dir < 0.0:
		for i in points.size():
			points[i] = Vector2(w - points[i].x, points[i].y)
	var outline := points.duplicate()
	outline.append(points[0])
	_arrow.draw_polyline(outline, Color("17151a"), 5.0)
	_arrow.draw_colored_polygon(points, _arrow_color)

extends RefCounted
## interrupt_lock_notice.gd — a caixinha AO LADO do INTERROMPER dizendo por que
## ele não responde mesmo com carga: há blefe seu de pé ("ou blefa, ou
## interrompe", ver FeintLock). Só aparece quando o jogador TOCA no botão
## travado, entra com transição e some sozinha. Texto/tempos em
## action_button_tuning.tres. ver docs/notas/ui__interrupt_lock_notice.md#cabecalho
## Desde 2026-09-23 serve também o ULTIMATE ("ou blefa, ou ultimate"): `kind`.
const TUNING: ActionButtonTuning = preload("res://tuning/action_button_tuning.tres")
const UIKit := preload("res://scripts/ui/kit/ui_kit.gd")
const GameLogo := preload("res://scripts/ui/kit/game_logo.gd")

var game: Node2D
## "interrupt" ou "ultimate" — qual botão esta caixa acompanha.
var kind := "interrupt"
var _panel: PanelContainer = null
var _label: Label = null
## Quando o toque aconteceu (relógio de parede). -1 = caixa fora da tela.
var _shown_ms: int = -1
## Posição de repouso (a entrada desliza até aqui).
var _rest := Vector2.ZERO


static func build(match_node: Node2D, notice_kind: String = "interrupt"):
	var notice = load("res://scripts/ui/interrupt_lock_notice.gd").new()
	notice.game = match_node
	notice.kind = notice_kind
	notice._make()
	return notice


func _make() -> void:
	if game.hud == null:
		return
	_panel = PanelContainer.new()
	_panel.name = "InterruptLockNotice"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.z_index = 20
	_panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = TUNING.interrupt_lock_backdrop
	style.set_corner_radius_all(8)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	_panel.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	_label = label
	_set_reason_text("feint")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", GameLogo.pixel_font())
	label.add_theme_font_size_override("font_size", TUNING.interrupt_lock_font_size)
	label.add_theme_color_override("font_color", TUNING.ultimate_lock_color if kind == "ultimate" else ActionButtonAccent.color_for("interrupt"))
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color("17151a"))
	_panel.add_child(label)
	game.hud.add_child(_panel)
	# Botão DESABILITADO não emite `pressed`, mas o gui_input continua chegando:
	# é por ele que se sabe que o dedo tentou.
	var button: Button = _button()
	if button != null:
		button.gui_input.connect(_on_button_input)


func _on_button_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
		or (event is InputEventScreenTouch and event.pressed)
	if not pressed or not _blocked():
		return
	_show_reason(_reason(), true, true)


## O ANEL do herói (sem dock): a mesma caixa, ao lado da opção tocada. false =
## não estava travado por isso (quem chamou dá o "não" comum).
var _anchor_override := Rect2()
func show_at(rect: Rect2) -> bool:
	if _panel == null or not _blocked():
		return false
	_anchor_override = rect
	_show_reason(_reason(), true, true)
	return true


func _show_reason(reason: String, play_error: bool, dedupe_synthetic_input: bool) -> void:
	if reason.is_empty() or _panel == null:
		return
	_set_reason_text(reason)
	# O toque sintético do mouse e o do dedo chegam juntos: um aviso só.
	var now := Time.get_ticks_msec()
	if dedupe_synthetic_input and _shown_ms >= 0 and now - _shown_ms < 120:
		return
	if play_error:
		AudioManager.play_ui("Erro")
	_place()
	_shown_ms = now


## Uma vez por quadro, do fim de MatchUIHud._update_ui. Parada = não faz nada.
func tick() -> void:
	if _panel == null or _shown_ms < 0:
		return
	var t: float = float(Time.get_ticks_msec() - _shown_ms) / 1000.0
	var t_in: float = TUNING.interrupt_lock_in_seconds
	var t_hold: float = TUNING.interrupt_lock_hold_seconds
	var t_out: float = TUNING.interrupt_lock_out_seconds
	# O blefe acabou no meio do aviso: pula direto pra saída.
	if not _blocked() and t < t_in + t_hold:
		_shown_ms = Time.get_ticks_msec() - int((t_in + t_hold) * 1000.0)
		t = t_in + t_hold
	if t >= t_in + t_hold + t_out:
		_shown_ms = -1
		_panel.visible = false
		return
	var alpha := 1.0
	var slide := 0.0
	var grow := 1.0
	if t < t_in:
		var k: float = ease(t / t_in, 0.35)  # sai rápido, pousa devagar
		alpha = k
		slide = (1.0 - k) * TUNING.interrupt_lock_slide
		grow = lerpf(0.9, 1.0, k)
	elif t > t_in + t_hold:
		var k: float = (t - t_in - t_hold) / t_out
		alpha = 1.0 - ease(k, 2.0)
		grow = lerpf(1.0, 0.96, k)
	_panel.visible = true
	_panel.modulate.a = alpha
	_panel.scale = Vector2.ONE * grow
	# O ULTIMATE mora na dock ESQUERDA: a caixa sai pro outro lado e desliza espelhada.
	_panel.position = _rest + Vector2(-slide if kind == "ultimate" else slide, 0.0)


func _button() -> Button:
	if kind == "ultimate":
		return game.hero_skill_button
	return game.buttons.get("interrupt")


func _blocked() -> bool:
	return not _reason().is_empty()


## Por que o botão está apagado: "feint" (blefe seu de pé) ou "" (motivo que
## a caixa não explica).
func _reason() -> String:
	if kind == "ultimate":
		return "feint" if _ultimate_blocked_by_lie() else ""
	if _blocked_with_charge():
		return "feint"
	return ""


func _set_reason_text(reason: String) -> void:
	if _label == null:
		return
	var text: String = TUNING.interrupt_lock_text
	if kind == "ultimate":
		text = TUNING.ultimate_lock_text
	_label.text = UIKit.fold_accents(text)


## Apagado SÓ por causa do blefe: combate, uso na mão e uma mentira sua de pé.
func _ultimate_blocked_by_lie() -> bool:
	if game.game_over or game.turn_phase == null or game.hero_ultimate_system == null:
		return false
	if game.turn_phase.deciding():
		return false
	var team: String = game._local_build_team()
	var hus = game.hero_ultimate_system
	if hus.is_used(team) or hus.is_armed(team):
		return false
	return FeintLock.blocks_ultimate(game, team)


## Apagado SÓ por causa do blefe: fase em que dá pra interromper, carga na mão,
## e uma mentira sua de pé. Sem carga o motivo já é a régua de recarga.
func _blocked_with_charge() -> bool:
	if game.game_over or game.turn_phase == null or game.interrupt_charges == null:
		return false
	if not game.turn_phase.can_interrupt():
		return false
	var team: String = game._local_build_team()
	return game.interrupt_charges.charges(team) > 0 and FeintLock.blocks_interrupt(game, team)


## Do lado de DENTRO do botão, centrada na altura dele (a dock é a borda da tela):
## à esquerda do INTERROMPER, à direita do ULTIMATE.
func _place() -> void:
	var button: Button = _button()
	if button == null and _anchor_override.size.x <= 0.0:
		return
	_panel.size = _panel.get_combined_minimum_size()
	var rect: Rect2 = _anchor_override if _anchor_override.size.x > 0.0 else button.get_global_rect()
	var y: float = rect.get_center().y - _panel.size.y * 0.5
	if kind == "ultimate":
		_panel.pivot_offset = Vector2(0.0, _panel.size.y * 0.5)
		_rest = Vector2(rect.end.x + TUNING.interrupt_lock_gap, y)
	else:
		_panel.pivot_offset = Vector2(_panel.size.x, _panel.size.y * 0.5)
		_rest = Vector2(rect.position.x - TUNING.interrupt_lock_gap - _panel.size.x, y)
	# Ancorada no anel (meio da tela), a caixa pode sair pela borda: volta pra dentro.
	if _anchor_override.size.x > 0.0:
		var view: Vector2 = _panel.get_viewport_rect().size
		_rest = _rest.clamp(Vector2(8.0, 8.0), view - _panel.size - Vector2(8.0, 8.0))

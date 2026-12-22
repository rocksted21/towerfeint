extends CanvasLayer
class_name UnlockRevealWindow
## unlock_reveal_window.gd — a janela de DESBLOQUEIO, que aparece
## ANTES da tela de fim de partida quando algo novo abriu: a tela de fim fica
## escondida e só aparece no OK.
## ver docs/notas/progression__unlock_reveal__unlock_reveal_window.md#cabecalho

const TUNING: UnlockRevealTuning = preload("res://tuning/unlock_reveal_tuning.tres")
const HERO_SELECT_SCENE := "res://scenes/ui/HeroSelect.tscn"
## Acima da tela de fim (camada 10, ver MatchUIGameOver).
const LAYER := 11
const PANEL_MIN_W := 560.0
const TITLE_SIZE := 28
const EXTRA_SIZE := 17
const BUTTON_FONT := 16
const JUMP_BUTTON := Vector2(240.0, 52.0)
const OK_BUTTON := Vector2(150.0, 52.0)

var _ids := PackedStringArray()
var _allow_jump := true
var _target := {}
var _panel: Control
var _title: Label
var _flash: ColorRect
var _cards: Array[Control] = []
## A tela de fim, escondida até o OK.
var _held_layer: CanvasLayer = null

## Chamada pela tela de fim. Sem novidade, não faz nada. `allow_jump` falso
## (online) tira o VER BUILDS: sair dali derrubaria a sala.
static func open_if_pending(host: Node, allow_jump: bool, game_over_layer: CanvasLayer = null) -> void:
	var ids := PackedStringArray()
	for id in Progression.pending_unlocks():
		if ProgressionCatalog.label_of(str(id)) != "":
			ids.append(str(id))
	if ids.is_empty():
		return
	var window := UnlockRevealWindow.new()
	window._ids = ids
	window._allow_jump = allow_jump
	if game_over_layer != null:
		game_over_layer.visible = false
		window._held_layer = game_over_layer
	host.add_child(window)

func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	get_tree().create_timer(TUNING.delay_s, true, false, true).timeout.connect(_reveal)

func _reveal() -> void:
	if not is_inside_tree():
		return
	_target = BuildsJump.target_for(_ids) if _allow_jump else {}
	_build()
	visible = true
	# Visto só DEPOIS de desenhado: quem saiu antes da janela subir vê na próxima.
	Progression.mark_unlocks_seen(_ids)
	_play(TUNING.open_sound)
	_animate_in()

func _build() -> void:
	var veil := ColorRect.new()
	veil.color = Color(0.0, 0.0, 0.0, 0.8)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(veil)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(PANEL_MIN_W, 0)
	panel.add_theme_stylebox_override("panel", _panel_style())
	center.add_child(panel)
	_panel = panel
	_center_pivot(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var first_win := _ids.has(ProgressionCatalog.event_unlock_id())
	_title = UIKit.pixel_label("PRIMEIRA VITORIA!" if first_win else "DESBLOQUEADO!", TITLE_SIZE, UIKit.TINT_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	vbox.add_child(_title)
	_center_pivot(_title)

	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	vbox.add_child(list)
	for id in _ids:
		if _cards.size() >= TUNING.max_cards:
			break
		var card := UnlockRevealCard.build(str(id))
		if card == null:
			continue
		card.modulate.a = 0.0
		list.add_child(card)
		_center_pivot(card)
		_cards.append(card)
	var extra := _ids.size() - _cards.size()
	if extra > 0:
		vbox.add_child(UIKit.pixel_label("+%d NO CODEX" % extra, EXTRA_SIZE, Color(0.78, 0.75, 0.88), HORIZONTAL_ALIGNMENT_CENTER))

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 14)
	vbox.add_child(buttons)
	if not _target.is_empty():
		var jump_text := "VER BUILDS" if str(_target.get("category", "")) != "" else UIKit.fold_accents("VER HERÓI")
		buttons.add_child(SolidButton.pill(jump_text, UIKit.TINT_GOLD, JUMP_BUTTON, BUTTON_FONT, _on_jump_pressed))
	buttons.add_child(UIKit.pixel_pill_button("OK", UIKit.TINT_IDLE, OK_BUTTON, BUTTON_FONT, _on_ok_pressed))

	# O clarão entra por último pra ficar POR CIMA de tudo.
	_flash = ColorRect.new()
	_flash.color = Color(UIKit.TINT_GOLD, TUNING.flash_alpha)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)

func _panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.025, 0.085, 0.97)
	sb.border_color = UIKit.TINT_GOLD
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(UIKit.BLOCK_CORNER)
	sb.shadow_color = Color(UIKit.TINT_GOLD, 0.25)
	sb.shadow_size = 18
	sb.content_margin_left = 28.0
	sb.content_margin_right = 28.0
	sb.content_margin_top = 24.0
	sb.content_margin_bottom = 24.0
	return sb

## Escala a partir do MEIO: o pivô acompanha o tamanho que o container dá.
func _center_pivot(control: Control) -> void:
	control.resized.connect(func() -> void: control.pivot_offset = control.size * 0.5)

func _animate_in() -> void:
	var flash_tween := _tween()
	flash_tween.tween_property(_flash, "modulate:a", 0.0, TUNING.flash_fade_s)
	flash_tween.tween_callback(_flash.queue_free)

	_panel.scale = Vector2.ONE * TUNING.panel_start_scale
	_panel.modulate.a = 0.0
	var pop := _tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(_panel, "scale", Vector2.ONE, TUNING.panel_pop_s)
	pop.tween_property(_panel, "modulate:a", 1.0, TUNING.panel_pop_s * 0.6)

	for i in _cards.size():
		var card := _cards[i]
		card.scale = Vector2.ONE * TUNING.card_start_scale
		var t := _tween()
		t.tween_interval(TUNING.card_first_delay_s + TUNING.card_stagger_s * i)
		t.tween_callback(_play.bind(TUNING.card_sound))
		t.set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(card, "scale", Vector2.ONE, TUNING.card_pop_s)
		t.tween_property(card, "modulate:a", 1.0, TUNING.card_pop_s * 0.6)

	if TUNING.title_pulses > 0:
		var pulse := _tween().set_loops(TUNING.title_pulses).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		pulse.tween_property(_title, "scale", Vector2.ONE * TUNING.title_pulse_scale, TUNING.title_pulse_s)
		pulse.tween_property(_title, "scale", Vector2.ONE, TUNING.title_pulse_s)

## Tween preso à janela (morre com ela) e surdo ao 3x/pausa.
func _tween() -> Tween:
	var t := create_tween()
	t.set_ignore_time_scale(true)
	return t

func _play(sound: String) -> void:
	if sound != "":
		AudioManager.play_ui_local(sound)

func _on_ok_pressed() -> void:
	if is_instance_valid(_held_layer):
		_held_layer.visible = true
	queue_free()

func _on_jump_pressed() -> void:
	BuildsJump.request(_target)
	MatchLoad.sair(get_tree(), HERO_SELECT_SCENE)

extends RefCounted
class_name VerbBar
## verb_bar.gd — a BARRA DO MEIO da lane (2026-09-23): o último toque de toda
## jogada é VERDADE (dourado, com preço) ou MENTIRA (ciano, máscara), igual pra
## construir, evoluir, enviar, capturar e vender. Quem mira é a TouchPlaceAim
## (torre nova) ou a TargetVerbAim (torre de pé); a barra só mostra e sela.
## ver docs/notas/ui__verb_bar.md#cabecalho
const TUNING: TouchAimTuning = preload("res://tuning/touch_aim_tuning.tres")
const UIKit := preload("res://scripts/ui/kit/ui_kit.gd")
const TargetFrameScript = preload("res://scripts/ui/verb_bar_target_frame.gd")
const GameLogo := preload("res://scripts/ui/kit/game_logo.gd")
const CaptionScript = preload("res://scripts/ui/verb_bar_caption.gd")
## A máscara do MENTIR, a mesma do botão que morava na dock.
const LIE_ICON_PATH := "res://ui/icones/botoes_ui/acao_feint.png"
## Ícones dentro dos botões, em pixel de tela.
const COIN_ICON_PX := 26
const MASK_ICON_PX := 40

var game: Node2D
var truth: Button = null
var lie: Button = null
## A frase embaixo da barra (TUNING.verb_hints), por ação.
var _hint: RichTextLabel = null
## "TORRE ATK RAPIDO"... em cima do CONSTRUIR (ver verb_bar_caption.gd).
var _caption = CaptionScript.new()
var _frame = null
## De quem é a barra agora: "build" (TouchPlaceAim), "verb" (TargetVerbAim) ou "".
var _mode := ""
## O que a barra mostrou da última vez (ver tick). Vazia = escondida.
var _key: Array = []


func _init(match_node: Node2D) -> void:
	game = match_node


## Monta os dois botões e a moldura do alvo na HUD. Chamada 1x, no _make_ui.
func build() -> void:
	if game.hud == null:
		return
	_frame = TargetFrameScript.new()
	_frame.name = "VerbBarTargetFrame"
	_frame.game = game
	_frame.visible = false
	game.hud.add_child(_frame)
	truth = _make_button("VerbBarTruth", TUNING.confirm_color, Color("d9b861"), Color("223b35"), Color("fff0c2"), _on_truth)
	var cyan: Color = ActionButtonAccent.color_for("feint")
	lie = _make_button("VerbBarLie", cyan, cyan, Color("12303a"), Color("dcf8ff"), _on_lie)
	lie.text = TUNING.lie_label
	if ResourceLoader.exists(LIE_ICON_PATH):
		lie.icon = load(LIE_ICON_PATH)
	lie.add_theme_constant_override("icon_max_width", MASK_ICON_PX)
	truth.add_theme_constant_override("icon_max_width", COIN_ICON_PX)
	# A moeda fica colada no PREÇO ("CONSTRUIR 20 ●"); a máscara abre o MENTIR.
	truth.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lie.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	# RichText pra palavra MENTIR sair no ciano do botão dela no meio da frase.
	_hint = RichTextLabel.new()
	_hint.name = "VerbBarHint"
	_hint.bbcode_enabled = true
	_hint.scroll_active = false
	_hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint.add_theme_font_override("normal_font", GameLogo.pixel_font())
	_hint.add_theme_font_size_override("normal_font_size", TUNING.hint_font_size)
	_hint.add_theme_constant_override("outline_size", 6)
	_hint.add_theme_color_override("font_outline_color", Color("17151a"))
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.z_index = 20
	_hint.visible = false
	game.hud.add_child(_hint)
	_caption.build(game.hud)


## O ponto (tela) cai num dos botões visíveis? A mira não reposiciona nem
## cancela em cima da barra.
func contains(screen_pos: Vector2) -> bool:
	for button in [truth, lie]:
		if button != null and button.visible and button.get_global_rect().has_point(screen_pos):
			return true
	return false


## Retângulos na tela pra guia da 1ª partida apontar/furar o véu (vazio = escondido).
func truth_rect() -> Rect2:
	return truth.get_global_rect() if truth != null and truth.visible else Rect2()


func lie_rect() -> Rect2:
	return lie.get_global_rect() if lie != null and lie.visible else Rect2()


func bar_rect() -> Rect2:
	var out := truth_rect()
	var other := lie_rect()
	if out.size.x <= 0.0:
		return other
	return out.merge(other) if other.size.x > 0.0 else out


## Uma vez por quadro, do fim de MatchUIHud._update_ui (depois das duas miras).
## Texto, estado e posição só são reescritos quando a chave muda.
func tick() -> void:
	if truth == null:
		return
	var state := _state()
	_mode = str(state.get("mode", ""))
	if _mode == "":
		if not _key.is_empty():
			_key = []
			truth.visible = false
			lie.visible = false
			_hint.visible = false
			_caption.show_text("")
		_frame.show_cell(Vector2i(-1, -1))
		return
	var team: String = game._local_build_team()
	var cell: Vector2i = state.cell
	var slot: String = str(state.get("slot", ""))
	var lie_kind: String = str(state.lie_kind)
	# VERDADE: construção e upgrade podem esperar o ouro; os outros verbos
	# continuam apagados até a carteira cobrir o preço. Alvo válido é outra trava.
	var truth_locked: bool = game.first_match_coach != null and game.first_match_coach.bar_truth_locked()
	var cost: int = int(state.get("cost", 0))
	var has_gold: bool = GoldLedger.gold_of(game, team) >= cost
	var order_type: String = str(state.get("verb", ""))
	var waits_for_gold: bool = MatchConfig.can_schedule_without_gold(order_type)
	var truth_off: bool = truth_locked or not bool(state.truth_ok) or (not has_gold and not waits_for_gold)
	# MENTIRA: some enquanto a guia não ensinou; apagada (alfa baixo = desligado)
	# quando a carteira não sustenta a aposta ou ninguém pode morder.
	var lie_shown: bool = not game.feint_coached_out()
	# A mentira também precisa de alvo válido (fantasma sem espaço apaga os dois).
	var lie_ok: bool = bool(state.truth_ok) and FeintAffordability.can_bluff(game, team, lie_kind, cell, slot)
	# Traduz ANTES de pintar a palavra MENTIR — com bbcode a frase não casa mais com a chave.
	var hint: String = UIKit.fold_accents(Lang.t(str(state.get("hint", ""))))
	var current_gold: int = GoldLedger.gold_of(game, team)
	var caption: String = CaptionScript.text_for(state)
	var key: Array = [_mode, caption, str(state.label), bool(state.get("coin", false)), cell, current_gold, truth_off, lie_shown, lie_ok, hint, game.get_viewport_rect().size]
	if key != _key:
		_key = key
		_set_text(truth, str(state.label))
		truth.icon = game.COIN_TEXTURE if bool(state.get("coin", false)) else null
		truth.disabled = truth_off
		truth.modulate = Color(1, 1, 1, 0.45) if truth_off else Color.WHITE
		truth.tooltip_text = "ouro insuficiente (%d/%d)" % [current_gold, cost] if not has_gold else ""
		lie.visible = lie_shown
		lie.disabled = not lie_ok
		lie.modulate = Color.WHITE if lie_ok else Color(1, 1, 1, 0.45)
		lie.tooltip_text = FeintAffordability.block_reason(game, team, lie_kind, cell, slot)
		truth.visible = true
		# A frase na cor do verbo — o mesmo par cor+palavra do botão da dock.
		var verb: String = str(state.get("verb", ""))
		var hint_color: Color = TUNING.build_hint_color if verb == "tower" else ActionButtonAccent.color_for(verb)
		_hint.add_theme_color_override("default_color", hint_color)
		var lie_word: String = UIKit.fold_accents(Lang.t(TUNING.lie_label))
		var lie_hex: String = ActionButtonAccent.color_for("feint").to_html(false)
		_hint.text = hint.replace("[", "[lb]").replace(lie_word, "[color=#%s]%s[/color]" % [lie_hex, lie_word])
		_hint.visible = hint != ""
		_caption.show_text(caption)
		_layout()
	_frame.show_cell(cell if _mode == "verb" else Vector2i(-1, -1))


## Qual mira está no ar e o que a barra diz sobre ela.
func _state() -> Dictionary:
	var place = game.touch_place_aim
	if place != null and place.aiming():
		return place.bar_state()
	var verb = game.target_verb_aim
	if verb != null and verb.aiming():
		return verb.bar_state()
	return {}


## VERDADE + MENTIRA centralizadas juntas no meio da lane.
func _layout() -> void:
	var view: Vector2 = game.get_viewport_rect().size
	var truth_size := Vector2(maxf(TUNING.confirm_button_size.x, truth.get_combined_minimum_size().x), TUNING.confirm_button_size.y)
	var lie_size := Vector2(maxf(TUNING.lie_button_size.x, lie.get_combined_minimum_size().x), TUNING.lie_button_size.y)
	var total: float = truth_size.x + ((TUNING.bar_gap + lie_size.x) if lie.visible else 0.0)
	var left: float = (view.x - total) * 0.5
	var top: float = (view.y - truth_size.y) * 0.5 + TUNING.confirm_center_offset_y
	truth.size = truth_size
	truth.position = Vector2(left, top)
	lie.size = lie_size
	lie.position = Vector2(left + truth_size.x + TUNING.bar_gap, top + (truth_size.y - lie_size.y) * 0.5)
	# Frase de ponta a ponta da tela, centralizada logo embaixo da barra.
	var hint_h: float = float(TUNING.hint_font_size) + 16.0
	_hint.size = Vector2(view.x, hint_h)
	_hint.position = Vector2(0.0, top + truth_size.y + TUNING.hint_gap)
	_caption.place_above(top, view.x)


## Topo da barra na tela — a TouchPlaceAim pendura o aviso SEM ESPAÇO acima dela.
func top_y() -> float:
	if truth == null or not truth.visible:
		return game.get_viewport_rect().size.y * 0.5 + TUNING.confirm_center_offset_y
	return _caption.top_or(truth.position.y)


func _on_truth() -> void:
	match _mode:
		"build":
			game.touch_place_aim.confirm()
		"verb":
			game.target_verb_aim.commit(false)


func _on_lie() -> void:
	match _mode:
		"build":
			game.touch_place_aim.lie()
		"verb":
			game.target_verb_aim.commit(true)


func _set_text(button: Button, text: String) -> void:
	var folded: String = UIKit.fold_accents(text)
	if button.text != folded:
		button.text = folded


func _make_button(node_name: String, glow: Color, border: Color, bg: Color, font_color: Color, handler: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.theme = game.ARCANE_THEME
	button.visible = false
	button.focus_mode = Control.FOCUS_NONE
	UIKit.pixel_button_font(button, 22)
	button.add_theme_color_override("font_color", font_color)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color("a8a08a"))
	button.add_theme_color_override("font_outline_color", Color("17151a"))
	button.add_theme_constant_override("h_separation", 10)
	for state in 4:
		button.add_theme_stylebox_override(["normal", "hover", "pressed", "disabled"][state], _style(state, glow, border, bg))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.z_index = 20
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.pressed.connect(handler)
	game.match_ui._add_ui_hover_sound(button)
	game.hud.add_child(button)
	return button


## Placa de pedra com aro: 0 normal, 1 dedo em cima, 2 apertado, 3 apagado.
## A VERDADE herdou o desenho do antigo botão CONSTRUIR (TouchPlaceAim).
func _style(state: int, glow: Color, border: Color, bg: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(9)
	style.set_border_width_all(3)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	match state:
		1:
			style.bg_color = bg.lightened(0.12)
			style.border_color = border.lightened(0.35)
			style.shadow_color = Color(glow.r, glow.g, glow.b, 0.78)
			style.shadow_size = 13
		2:
			style.bg_color = bg.darkened(0.3)
			style.border_color = border.lightened(0.5)
			style.shadow_color = Color(glow.r, glow.g, glow.b, 0.62)
			style.shadow_size = 4
		3:
			style.bg_color = Color("292d2c")
			style.border_color = Color("736d5d")
			style.shadow_color = Color(0, 0, 0, 0.28)
			style.shadow_size = 3
		_:
			style.bg_color = bg
			style.border_color = border
			style.shadow_color = Color(glow.r, glow.g, glow.b, 0.58)
			style.shadow_size = 8
	return style

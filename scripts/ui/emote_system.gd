extends RefCounted
class_name EmoteSystem
## emote_system.gd — 5º botão do dock DIREITO (RightDock/Slot_Emote em
## MatchHUD.tscn), simétrico ao ultimate de herói do dock esquerdo (ver
## HeroUltimateSystem). Pedido do usuário 2026-08-31: "um botão de emote,
## pra zoar o oponente ou até comunicação, cumprimento".
## ver docs/notas/ui__emote_system.md#cabecalho
var game: Node2D

## Mesmo ícone de moeda do resto do HUD (ver arcane_feint_match.COIN_TEXTURE,
## res://ui/icones/moeda.png) — usado no chip de custo do botão HINO (ver
## _build_hino_button).
const COIN_TEXTURE := preload("res://ui/icones/moeda.png")

## Números do cooldown adaptativo (ver _fire_emote/_process_cooldown) num
## Resource editável pelo Inspector — mesmo padrão de ComebackLaneSystem.TUNING.
const TUNING: EmoteTuning = preload("res://tuning/emote_tuning.tres")

func _init(match_node: Node2D) -> void:
	game = match_node
	if not NetManager.emote_received.is_connected(_on_remote_emote):
		NetManager.emote_received.connect(_on_remote_emote)

## A LISTA de reações saiu daqui em 2026-09-02 e mora em scripts/ui/emote_catalog.gd…
## ver docs/notas/ui__emote_system.md#equipped
func _equipped() -> Array:
	var out: Array = []
	for id in Progression.equipped_emotes():
		var emote: Dictionary = EmoteCatalog.by_id(str(id))
		if not emote.is_empty():
			out.append(emote)
	return out

func _color_for(key: String) -> Color:
	match key:
		"blue": return game.BLUE
		"red": return game.RED
		"gold": return game.GOLD
		_: return game.NEUTRAL

## ─── COOLDOWN COMPARTILHADO ENTRE OS EMOTES (2026-09-03, quarta tentativa) ───…
## ver docs/notas/ui__emote_system.md#flyout
var _flyout: Control = null
var _slot_button: Button = null
## Segundos restantes do cooldown compartilhado. <= 0 = pode disparar qualquer
## emote. Escorre em _process_cooldown, armado em _fire_emote.
var _cooldown_left := 0.0
## Botões de emote do leque ABERTO (NÃO inclui o HINO) — pra _update_slot_visual
## atualizar o véu de todos todo quadro. Esvaziado em _close_flyout.
var _emote_buttons: Array[Button] = []
## O botão do HINO do leque aberto (null com leque fechado). Ele é o único que
## não entra em _emote_buttons — tem trava PRÓPRIA: fica apagado enquanto há
## evento no centro do mapa (ver _anthem_available), não pelo cooldown de emote.
var _hino_button: Button = null
## Quando o leque abriu (relógio de parede). O toque no herói abre o leque NA
## DESCIDA do dedo, e o eco do mesmo toque (mouse<->dedo) não pode fechá-lo.
var opened_ms := -100000

## O HINO só pode ser cantado com o CENTRO DO MAPA LIVRE (pedido do usuário):
## sem marcador de relíquia/célula, sem leilão de captura, sem congelamento
## dramático. Espelhado no host em net_match._translate_intent.
func _anthem_available() -> bool:
	# O prazo da JANELA DE DECISÃO também usa freeze_until_ms (kind "reveal")
	# desde 2026-09-17 — sem esta exceção o HINO ficava apagado a janela inteira,
	# "tenho dinheiro e não consigo usar" (2026-09-24).
	var frozen: bool = game.freeze_until_ms != 0 and game.freeze_kind != "reveal"
	return game.map_event.is_empty() \
		and game.capture_contest.is_empty() \
		and not frozen \
		and not game.game_over

## Monta o botão fechado do dock (ver MatchUI._make_ui) — ícone + faixa "EMOTE", no…
## ver docs/notas/ui__emote_system.md#setup-slot-button
func _setup_slot_button(btn: Button) -> void:
	_slot_button = btn
	btn.clip_contents = true
	var icon_height := 44.0
	var icon := PixelWordFont.build("!", game.GOLD, icon_height)
	icon.anchor_left = 0.5
	icon.anchor_right = 0.5
	icon.anchor_top = 0.5
	icon.anchor_bottom = 0.5
	icon.offset_left = -icon.size.x / 2.0
	icon.offset_right = icon.size.x / 2.0
	# SEM tarja "EMOTE" (2026-09-08, pedido do usuário: nome só no ULTIMATE). O
	# "!" dourado no meio do botão já é o símbolo — a mesma marca do leque quando
	# ele abre. Ícone centrado, agora que não tem tarja pra desviar dele.
	icon.offset_top = -icon_height / 2.0
	icon.offset_bottom = icon_height / 2.0
	btn.add_child(icon)
	btn.pressed.connect(_on_slot_pressed)
	btn.pressed.connect(game.match_ui._flash_button_click.bind(btn))
	game.match_ui._add_ui_hover_sound(btn)

## Chamado todo frame por MatchUI._update_ui (mesmo lugar que…
## ver docs/notas/ui__emote_system.md#update-slot-visual
func _update_slot_visual() -> void:
	if _slot_button == null:
		return
	_slot_button.disabled = game.game_over or not game.capture_contest.is_empty()
	# Véu do cooldown COMPARTILHADO em TODOS os botões de emote do leque aberto
	# (o mesmo _cooldown_left pra todos). O botão do dock EMOTE NÃO ganha véu; o
	# HINO também não está aqui (fica sempre livre, ver _open_flyout).
	var ratio := _cooldown_ratio()
	var locked := _cooldown_left > 0.0
	for btn in _emote_buttons:
		if not is_instance_valid(btn):
			continue
		btn.disabled = locked
		_apply_cooldown_veil(btn, ratio)
	# HINO: trava PRÓPRIA (evento no centro), reavaliada todo quadro enquanto o
	# leque está aberto — o mesmo véu que encolhe dos emotes, mas cheio (0.0)
	# quando indisponível em vez de fração de cooldown.
	if _hino_button != null and is_instance_valid(_hino_button):
		var anthem_ok := _anthem_available()
		_hino_button.disabled = not anthem_ok
		_apply_cooldown_veil(_hino_button, 1.0 if anthem_ok else 0.0)
	if _flyout != null and (game.game_over or game.selected_action != "" or not game.capture_contest.is_empty()):
		_close_flyout()

## Fração 0..1 do cooldown compartilhado JÁ decorrida (0 = acabou de disparar,
## 1 = liberado). Alimenta o véu que encolhe.
func _cooldown_ratio() -> float:
	if _cooldown_left <= 0.0:
		return 1.0
	return clampf(1.0 - _cooldown_left / maxf(TUNING.shared_cooldown_seconds, 0.001), 0.0, 1.0)

## Chamado todo frame por game._process (ver arcane_feint_match.gd). Escorre o
## cooldown compartilhado.
func _process_cooldown(delta: float) -> void:
	if _cooldown_left > 0.0:
		_cooldown_left = maxf(_cooldown_left - delta, 0.0)

## Véu escuro cobrindo a fração AINDA em cooldown do botão, encolhendo da esquerda pra…
## ver docs/notas/ui__emote_system.md#apply-cooldown-veil
func _apply_cooldown_veil(btn: Button, filled: float) -> void:
	if btn == null:
		return
	var veil := btn.get_node_or_null("EmoteCooldownVeil") as ColorRect
	if filled >= 1.0:
		if veil != null:
			veil.visible = false
		return
	if veil == null:
		veil = ColorRect.new()
		veil.name = "EmoteCooldownVeil"
		veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		veil.color = Color(0.03, 0.02, 0.06, 0.72)
		btn.add_child(veil)
	veil.visible = true
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.offset_top = 0
	veil.offset_bottom = 0
	veil.offset_right = 0
	# custom_minimum_size como piso: no primeiro quadro do leque o container
	# ainda não deu size.x ao botão, e sem o piso o véu cobriria 100%.
	veil.offset_left = filled * maxf(btn.size.x, btn.custom_minimum_size.x)

func _on_slot_pressed() -> void:
	if game.game_over or not game.capture_contest.is_empty():
		return
	if _flyout != null:
		_close_flyout()
		return
	_open_flyout()

## Leque com um botão por reação, ancorado à ESQUERDA do dock direito (mesmo lado de…
## ver docs/notas/ui__emote_system.md#open-flyout
## `anchor` (tela): o ANEL do herói abre o leque ao lado dele em vez da dock.
func _open_flyout(anchor := Vector2(-1.0, -1.0)) -> void:
	AudioManager.play_ui("Clique")
	var dock := game.hud.get_node("RightDock") as Control
	var flyout := Panel.new()
	flyout.name = "EmoteFlyout"
	flyout.theme = game.ARCANE_THEME
	var emotes := _equipped()
	if emotes.is_empty():
		return
	var btn_w := 210.0
	var btn_h := 52.0
	var hino_h := 60.0
	var gap := 6.0
	var pad := 8.0
	var flyout_w := btn_w + pad * 2.0
	var flyout_h := emotes.size() * btn_h + hino_h + emotes.size() * gap + pad * 2.0
	# Bug corrigido 2026-09-02 (relato do usuário: leque "offset da tela", HINO cortado…
	# ver docs/notas/ui__emote_system.md#wanted-y
	var wanted_y := dock.position.y + _slot_button.position.y + _slot_button.size.y / 2.0 - flyout_h / 2.0
	var max_y := dock.get_viewport_rect().size.y - flyout_h - 8.0
	flyout.position = Vector2(dock.position.x - flyout_w - 4.0, maxf(minf(wanted_y, max_y), 8.0))
	if anchor.x >= 0.0:
		# Do lado de dentro da tela: à direita do herói, ou à esquerda se não cabe.
		var view_w: float = dock.get_viewport_rect().size.x
		var fx: float = anchor.x + 44.0
		if fx + flyout_w > view_w - 8.0:
			fx = anchor.x - 44.0 - flyout_w
		flyout.position = Vector2(clampf(fx, 8.0, view_w - flyout_w - 8.0), maxf(minf(anchor.y - flyout_h / 2.0, max_y), 8.0))
	flyout.size = Vector2(flyout_w, flyout_h)
	game.hud.add_child(flyout)
	_flyout = flyout
	opened_ms = Time.get_ticks_msec()
	_emote_buttons.clear()
	var list := VBoxContainer.new()
	list.position = Vector2(pad, pad)
	list.size = Vector2(btn_w, flyout_h - pad * 2.0)
	list.add_theme_constant_override("separation", gap)
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flyout.add_child(list)
	for emote in emotes:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(btn_w, btn_h)
		btn.theme = game.ARCANE_THEME
		btn.clip_contents = true
		list.add_child(btn)
		# Encolhe a fonte pra frase caber dentro do botão (ver PixelWordFont.fit_height)…
		# ver docs/notas/ui__emote_system.md#word-pad
		var word_pad := 12.0
		var word_height := PixelWordFont.fit_height(str(emote.text), btn_w - word_pad, 30.0)
		var word := PixelWordFont.build(str(emote.text), _color_for(str(emote.color)), word_height)
		word.anchor_left = 0.5
		word.anchor_top = 0.5
		word.anchor_right = 0.5
		word.anchor_bottom = 0.5
		word.offset_left = -word.size.x / 2.0
		word.offset_right = word.size.x / 2.0
		word.offset_top = -word_height / 2.0
		word.offset_bottom = word_height / 2.0
		btn.add_child(word)
		btn.pressed.connect(_fire_emote.bind(emote))
		btn.pressed.connect(game.match_ui._flash_button_click.bind(btn))
		game.match_ui._add_ui_hover_sound(btn)
		# Se o leque abriu DURANTE o cooldown compartilhado, o botão já nasce
		# indisponível com o véu na fração certa — sem esperar o próximo quadro
		# de _update_slot_visual, pra não piscar "aceso" por 1 frame.
		btn.disabled = _cooldown_left > 0.0
		_apply_cooldown_veil(btn, _cooldown_ratio())
		_emote_buttons.append(btn)
	list.add_child(_build_hino_button(btn_w, hino_h))

## O botão do HINO, sempre por último no leque (visual de "separado do resto"…
## ver docs/notas/ui__emote_system.md#build-hino-button
func _build_hino_button(btn_w: float, btn_h: float) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(btn_w, btn_h)
	btn.theme = game.ARCANE_THEME
	btn.clip_contents = true
	# Fundo + borda dourada num Panel só (StyleBoxFlat) — nada de ReferenceRect
	# (esse é um nó de DEBUG do editor, não pra aparecer no jogo publicado).
	var frame := Panel.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(game.GOLD.r, game.GOLD.g, game.GOLD.b, 0.14)
	frame_style.border_color = game.GOLD
	frame_style.set_border_width_all(2)
	frame.add_theme_stylebox_override("panel", frame_style)
	btn.add_child(frame)
	var word_height := 24.0
	var word := PixelWordFont.build("HINO", game.GOLD, word_height)
	word.anchor_left = 0.5
	word.anchor_right = 0.5
	word.anchor_top = 0.0
	word.anchor_bottom = 0.0
	word.offset_left = -word.size.x / 2.0
	word.offset_right = word.size.x / 2.0
	word.offset_top = 8.0
	word.offset_bottom = 8.0 + word_height
	btn.add_child(word)
	# Custo = moeda + número (pedido do usuário 2026-09-02: "HINO (ícone do nosso gold)…
	# ver docs/notas/ui__emote_system.md#cost-row
	var cost_row := HBoxContainer.new()
	cost_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cost_row.add_theme_constant_override("separation", 5)
	cost_row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	cost_row.offset_top = -30.0
	cost_row.offset_bottom = -4.0
	btn.add_child(cost_row)
	var cost_icon := TextureRect.new()
	cost_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost_icon.texture = COIN_TEXTURE
	cost_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cost_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cost_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cost_icon.custom_minimum_size = Vector2(24, 24)
	cost_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cost_row.add_child(cost_icon)
	var cost_number := Label.new()
	cost_number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost_number.text = str(game.ANTHEM_COST)
	cost_number.theme = game.ARCANE_THEME
	cost_number.add_theme_font_size_override("font_size", 24)
	cost_number.add_theme_color_override("font_color", game.GOLD)
	cost_number.add_theme_constant_override("outline_size", 4)
	cost_number.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	cost_number.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cost_row.add_child(cost_number)
	btn.pressed.connect(_on_hino_pressed)
	btn.pressed.connect(game.match_ui._flash_button_click.bind(btn))
	game.match_ui._add_ui_hover_sound(btn)
	# Nasce já apagado + com o véu cheio se há um evento rolando no centro
	# (relíquia/célula/leilão/congelamento) — _update_slot_visual reavalia todo
	# quadro enquanto o leque fica aberto.
	_hino_button = btn
	var anthem_ok := _anthem_available()
	btn.disabled = not anthem_ok
	_apply_cooldown_veil(btn, 1.0 if anthem_ok else 0.0)
	return btn

func _on_hino_pressed() -> void:
	# Trava do evento no centro (ver _anthem_available). O botão já nasce
	# `disabled` nessa situação, mas um clique no mesmo quadro em que um evento
	# acende ainda poderia furar.
	if not _anthem_available():
		AudioManager.play_ui("Erro")
		game.status = "Não dá pra cantar o hino com um evento rolando no centro."
		game.match_ui._update_ui()
		return
	_close_flyout()
	game.order_planning._select_action("hero_anthem")

func _close_flyout() -> void:
	if _flyout != null and is_instance_valid(_flyout):
		_flyout.queue_free()
	_flyout = null
	_emote_buttons.clear()
	_hino_button = null

func _fire_emote(emote: Dictionary) -> void:
	# Guarda de sobra — os botões já ficam `disabled` durante o cooldown (ver
	# _update_slot_visual), mas um clique no mesmo quadro em que ele zerou ainda
	# poderia furar.
	if _cooldown_left > 0.0:
		return
	_close_flyout()
	AudioManager.play_ui("Clique")
	_show_popup(str(emote.text), _color_for(str(emote.color)))
	NetManager.send_emote(str(emote.id))
	# Tranca TODAS as reações por TUNING.shared_cooldown_seconds — não dá pra
	# alternar entre elas pra furar a espera.
	_cooldown_left = TUNING.shared_cooldown_seconds

## Reproduz no meu HUD a reação que o rival enviou pela sala.
func _on_remote_emote(emote_id: String) -> void:
	var emote := EmoteCatalog.by_id(emote_id)
	if emote.is_empty() or game.game_over:
		return
	_show_popup(str(emote.text), _color_for(str(emote.color)))

## Estoura a palavra DENTRO da lane de combate (estilo "WASTED" do GTA) — nasce…
## ver docs/notas/ui__emote_system.md#show-popup
func _show_popup(text: String, color: Color) -> void:
	var rect := _combat_lane_screen_rect()
	var max_w: float = rect.size.x * 0.82  # margem simétrica + folga pro salto de escala (1.15)
	var max_h: float = minf(rect.size.y * 0.5, 72.0)
	var target_h: float = PixelWordFont.fit_height(text, max_w, max_h)  # mede sem desenhar
	var word := PixelWordFont.build(text, color, target_h)
	word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var center: Vector2 = rect.position + rect.size / 2.0
	word.anchor_left = 0.0
	word.anchor_right = 0.0
	word.anchor_top = 0.0
	word.anchor_bottom = 0.0
	word.offset_left = center.x - word.size.x / 2.0
	word.offset_right = center.x + word.size.x / 2.0
	word.offset_top = center.y - target_h / 2.0
	word.offset_bottom = center.y + target_h / 2.0
	word.pivot_offset = word.size / 2.0
	word.scale = Vector2.ONE * 0.4
	word.modulate = Color(1, 1, 1, 0)
	game.hud.add_child(word)
	var tween := game.create_tween()
	tween.tween_property(word, "scale", Vector2.ONE * 1.15, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(word, "modulate", Color(1, 1, 1, 1), 0.1)
	tween.tween_property(word, "scale", Vector2.ONE, 0.08)
	tween.tween_interval(0.9)
	tween.tween_property(word, "modulate", Color(1, 1, 1, 0), 0.35)
	tween.tween_callback(word.queue_free)

## Retângulo da FAIXA DE COMBATE em pixel de TELA (o mesmo espaço em que os filhos da…
## ver docs/notas/ui__emote_system.md#combat-lane-screen-rect
func _combat_lane_screen_rect() -> Rect2:
	var view_size: Vector2 = game.get_viewport_rect().size
	if not game.wide_central_lane:
		return Rect2(Vector2.ZERO, view_size)
	var left_world: float = game.ORIGIN.x
	var right_world: float = game.ORIGIN.x + game.COLS * game.CELL
	var top_world: float = game.ORIGIN.y + game.FIELD_LANE * game.CELL
	var bot_world: float = game.ORIGIN.y + (game.FIELD_LANE + game.FIELD_SPAN) * game.CELL
	var xform: Transform2D = game.get_viewport().get_canvas_transform()
	var tl: Vector2 = xform * Vector2(left_world, top_world)
	var br: Vector2 = xform * Vector2(right_world, bot_world)
	# Recorta no viewport: se a câmera afastou (faixa de virada) a faixa pode
	# passar da borda, e o texto tem que caber na TELA de qualquer jeito.
	var x0: float = maxf(minf(tl.x, br.x), 0.0)
	var y0: float = maxf(minf(tl.y, br.y), 0.0)
	var x1: float = minf(maxf(tl.x, br.x), view_size.x)
	var y1: float = minf(maxf(tl.y, br.y), view_size.y)
	return Rect2(x0, y0, maxf(x1 - x0, 1.0), maxf(y1 - y0, 1.0))

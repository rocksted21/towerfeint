extends RefCounted
class_name LobbyLayout
## Desenho da tela ONLINE: o cartaz da RANQUEADA ocupa o meio; a sala de amigo
## é uma porta no rodapé. ver docs/notas/ui__lobby__lobby_layout.md#a-fila-e-a-tela

const WebTextField = preload("res://scripts/ui/kit/web_text_field.gd")
const RankedBannerScript = preload("res://scripts/ui/lobby/ranked_banner.gd")
const GmGiftScript = preload("res://scripts/ui/lobby/gm_gift.gd")
const ReadyTickScript = preload("res://scripts/ui/lobby/ready_tick.gd")
const HeroAvatarArt := preload("res://scripts/data/hero_avatar_art.gd")

## Lado do retrato na sala: ~a altura do bloco de texto ao lado, pra não somar
## altura. ver docs/notas/ui__lobby__lobby_layout.md#retratos-da-sala
const ROOM_PORTRAIT_BOX := 152.0

const PAGE_MARGIN_H := 18
const PAGE_MARGIN_V := 12
const GAP := 10
const ACTION_SIZE := Vector2(0, 52)
const BACK_SIZE := Vector2(132, 48)
const NOTE_COLOR := Color(0.74, 0.72, 0.84)
const FAINT_COLOR := Color(0.6, 0.56, 0.75)
const OK_COLOR := Color(0.55, 0.95, 0.74)
const MODIFIERS_CLOSED := "MODIFICADORES +"
const MODIFIERS_OPEN := "MODIFICADORES -"
const MODIFIERS := [
	{"id": "celulas", "name": "CÉLULAS DE FORÇA", "description": "Capture células de atributo para fortalecer seu exército."},
	{"id": "wave", "name": "WAVE EXTRA", "description": "Conquiste a relíquia para ganhar ouro ou tropas grátis."},
	{"id": "apagao", "name": "APAGÃO", "description": "As torres são desligadas periodicamente por 2 turnos."},
]

static func build(root: Control, on: Dictionary) -> Dictionary:
	var refs := {}
	var page := MarginContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_theme_constant_override("margin_left", PAGE_MARGIN_H)
	page.add_theme_constant_override("margin_right", PAGE_MARGIN_H)
	page.add_theme_constant_override("margin_top", PAGE_MARGIN_V)
	page.add_theme_constant_override("margin_bottom", PAGE_MARGIN_V)
	root.add_child(page)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", GAP)
	page.add_child(column)
	column.add_child(_header(refs, on))
	column.add_child(_rule())

	# A FILA É A TELA (2026-09-22): a ranqueada deixou de ser mais uma pílula e
	# virou o cartaz do meio — emblema, pontos e UM botão preenchido.
	# ver docs/notas/ui__lobby__lobby_layout.md#a-fila-e-a-tela
	column.add_child(RankedBannerScript.build(refs, on))
	column.add_child(_fila_footer(refs, on))
	column.add_child(_friend_block(refs, on))

	var current_scroll := ScrollContainer.new()
	current_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	current_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	current_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	var current := _current_room(refs, on)
	current.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	current_scroll.add_child(current)
	current_scroll.visible = false
	refs["current"] = current_scroll
	column.add_child(current_scroll)

	var status := _game_label("", 18, OK_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	refs["status"] = status
	column.add_child(status)
	LobbySections.set_view(refs, LobbySections.FILA)
	return refs

## O rodapé da fila: prazo da temporada, ranking e a porta da sala de amigo.
## Três pílulas baixas — o contrário do cartaz logo acima, de propósito.
static func _fila_footer(refs: Dictionary, on: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", GAP)
	# A linha da temporada é um BOTÃO (2026-09-21, pedido dele: "tem que ter
	# um botão de temporada"). ver docs/notas/ui__season_screen.md#cabecalho
	var season := _action_button("", UIKit.TINT_IDLE, Vector2(0, 54), on.get("season", Callable()))
	season.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	refs["ranked_countdown"] = season
	row.add_child(season)
	var ranking := _action_button("RANKING", UIKit.TINT_IDLE, Vector2(0, 54), on.get("ranking", Callable()))
	ranking.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	refs["ranking"] = ranking
	row.add_child(ranking)
	var friend := _action_button("SALA DE AMIGO", UIKit.TINT_SELECTED, Vector2(0, 54), on.get("friend", Callable()))
	friend.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	refs["friend_open"] = friend
	row.add_child(friend)
	refs["fila_footer"] = row
	return row

## O outro lado da tela: criar sala, entrar por código e a lista de salas.
## Só aparece quando o jogador pede SALA DE AMIGO (ver LobbySections).
static func _friend_block(refs: Dictionary, on: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", GAP)
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var actions := HBoxContainer.new()
	refs["directory_actions"] = actions
	actions.add_theme_constant_override("separation", GAP)
	var create := _primary_button("+ CRIAR SALA", Vector2(0, 58), on.get("create", Callable()))
	create.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	refs["create"] = create
	actions.add_child(create)
	var code := _action_button("ENTRAR CÓDIGO", UIKit.TINT_SELECTED, Vector2(0, 58), on.get("code", Callable()))
	code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	refs["code_entry"] = code
	actions.add_child(code)
	box.add_child(actions)

	var list_head := HBoxContainer.new()
	refs["directory_head"] = list_head
	var back := _action_button("← FILA", UIKit.TINT_IDLE, Vector2(112, 48), on.get("fila", Callable()))
	refs["friend_back"] = back
	list_head.add_child(back)
	var list_title := _game_label("SALAS ABERTAS", 22, UIKit.TINT_SELECTED)
	list_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_head.add_child(list_title)
	var refresh := _action_button("↻", UIKit.TINT_IDLE, Vector2(58, 48), on.get("refresh", Callable()))
	refs["refresh"] = refresh
	list_head.add_child(refresh)
	box.add_child(list_head)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 130)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var rooms := VBoxContainer.new()
	rooms.add_theme_constant_override("separation", 8)
	rooms.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rooms)
	refs["rooms"] = rooms
	refs["directory_scroll"] = scroll
	box.add_child(scroll)

	refs["friend"] = box
	return box

static func _header(refs: Dictionary, on: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.add_child(_action_button("← VOLTAR", UIKit.TINT_IDLE, BACK_SIZE, on.get("back", Callable())))
	# NOME saiu do cabeçalho em 2026-09-22: a tela CONTA já tem "SALVAR NOME",
	# e dois caminhos pro mesmo nome só gastavam a linha de cima.
	# ver docs/notas/ui__lobby__lobby_layout.md#nome-saiu
	# CONTA: aparece quando existe alguma porta de conta configurada e o jogador
	# ainda é convidado. White Label funciona em qualquer plataforma; Google é
	# apenas uma alternativa no Android.
	if Account.can_upgrade() or Account.is_registered():
		var conta := _action_button("CONTA", UIKit.TINT_SELECTED, Vector2(92, 52), on.get("account", Callable()))
		refs["account"] = conta
		row.add_child(conta)
	var title := _game_label("ONLINE", 26, UIKit.TINT_SELECTED)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(title)
	return row

static func _rule() -> Control:
	var rule := Panel.new()
	rule.custom_minimum_size = Vector2(0, 2)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(UIKit.TINT_IDLE.r, UIKit.TINT_IDLE.g, UIKit.TINT_IDLE.b, 0.28)
	rule.add_theme_stylebox_override("panel", style)
	return rule

static func _current_room(refs: Dictionary, on: Dictionary) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _block_style(UIKit.TINT_GOLD))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	# Retratos (2026-09-24): meu herói | bloco de texto | herói do oponente. Eles
	# moram no VÃO LATERAL do texto — nunca somam altura à sala.
	# ver docs/notas/ui__lobby__lobby_layout.md#retratos-da-sala
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	box.add_child(top)
	# Tela de VS: P1 (host) sempre à esquerda, P2 à direita, nas duas janelas.
	# Só o retrato do jogador DESTE aparelho troca de herói.
	# ver docs/notas/ui__lobby__lobby_hero_picker.md#retrato-e-o-botao
	top.add_child(_portrait_side(refs, "p1", on))

	var info := VBoxContainer.new()
	# O emote da sala some com este bloco e estoura no lugar dele (room_emotes.gd).
	refs["room_info"] = info
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_theme_constant_override("separation", 6)
	top.add_child(info)
	var name := _game_label("", 22, UIKit.TINT_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	refs["current_name"] = name
	info.add_child(name)
	var code := _game_label("", 28, UIKit.TINT_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	refs["code"] = code
	info.add_child(code)
	var host_status := _game_label("", 18, NOTE_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
	host_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	refs["host_status"] = host_status
	info.add_child(host_status)
	var mode := _game_label("", 16, NOTE_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
	mode.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	refs["mode"] = mode
	info.add_child(mode)

	top.add_child(_portrait_side(refs, "p2", on))
	# MODIFICADORES virou SANFONA (2026-09-24): nasce fechado, o botão abre e
	# fecha os 3 eventos embaixo.
	var modifiers := VBoxContainer.new()
	modifiers.add_theme_constant_override("separation", 6)
	modifiers.visible = false
	var modifiers_title := _action_button(MODIFIERS_CLOSED, UIKit.TINT_IDLE, Vector2(0, 52), func(): pass)
	modifiers_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modifiers_title.pressed.connect(func():
		modifiers.visible = not modifiers.visible
		modifiers_title.text = MODIFIERS_OPEN if modifiers.visible else MODIFIERS_CLOSED)
	refs["modifiers_title"] = modifiers_title
	# EMOTE mora na mesma linha do MODIFICADORES (lobby/room_emotes.gd).
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 8)
	chips.add_child(modifiers_title)
	var emote := _action_button("EMOTE", UIKit.TINT_SELECTED, Vector2(150, 52), on.get("emote", Callable()))
	refs["emote_toggle"] = emote
	chips.add_child(emote)
	box.add_child(chips)
	var emote_row := HBoxContainer.new()
	emote_row.add_theme_constant_override("separation", 6)
	emote_row.visible = false
	refs["emote_row"] = emote_row
	box.add_child(emote_row)
	refs["modifiers"] = modifiers
	refs["modifier_buttons"] = {}
	for entry in MODIFIERS:
		var modifier_id := str(entry["id"])
		var button: RailButton = RailButton.build({
			"text": str(entry["name"]),
			"tint": UIKit.TINT_GOLD,
			"size": Vector2(0, 52),
			"font_size": 18,
		})
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var toggle: Callable = on.get("modifier_toggled", Callable())
		if toggle.is_valid():
			button.pressed.connect(toggle.bind(modifier_id))
		refs["modifier_buttons"][modifier_id] = button
		modifiers.add_child(button)
	box.add_child(modifiers)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var copy := _action_button("COPIAR CÓDIGO", UIKit.TINT_IDLE, Vector2(0, 48), on.get("copy", Callable()))
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	refs["copy"] = copy
	row.add_child(copy)
	# EXPULSAR mora no lugar do COPIAR quando o convidado já entrou (ver
	# lobby/room_ready.gd) — a linha nunca ganha um terceiro botão.
	var kick := _action_button("EXPULSAR", UIKit.TINT_IDLE, Vector2(0, 48), on.get("kick", Callable()))
	kick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kick.visible = false
	refs["kick"] = kick
	row.add_child(kick)
	# Só a conta GM enxerga (ver lobby/gm_gift.gd).
	var gift := _action_button("+%d CRISTAIS" % GmGiftScript.GIFT_STEP, UIKit.TINT_SELECTED, Vector2(0, 48), on.get("gift", Callable()))
	gift.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gift.visible = false
	refs["gift"] = gift
	row.add_child(gift)
	# PRONTO dos dois (2026-09-25): o host não começa sem o convidado topar.
	var start := _primary_button("PRONTO", Vector2(0, 48), on.get("start", Callable()))
	start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start.visible = false
	start.disabled = true
	refs["start"] = start
	row.add_child(start)
	box.add_child(row)
	return panel

## Retrato + nome embaixo (2026-09-25: saiu o "VOCÊ/OUTRO" do meio).
static func _portrait_side(refs: Dictionary, side: String, on: Dictionary) -> Control:
	var col := VBoxContainer.new()
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 2)
	var button := _portrait_button(refs, side + "_portrait", on)
	col.add_child(button)
	var tick: Control = ReadyTickScript.new()
	tick.name = "Tick"
	tick.position = Vector2(ROOM_PORTRAIT_BOX - 44.0, 4.0)
	button.add_child(tick)
	refs[side + "_tick"] = tick
	var label := _game_label("", 18, UIKit.TINT_SELECTED, HORIZONTAL_ALIGNMENT_CENTER)
	label.custom_minimum_size = Vector2(ROOM_PORTRAIT_BOX, 0)
	label.clip_text = true
	refs[side + "_name"] = label
	col.add_child(label)
	return col

static func _portrait_button(refs: Dictionary, key: String, on: Dictionary) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(ROOM_PORTRAIT_BOX, ROOM_PORTRAIT_BOX)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	# Meu retrato = trocar de herói; o do outro = CUTUCAR (lobby/room_nudge.gd).
	# Na PLATEIA os dois retratos são TORCER (lobby/room_watch.gd).
	button.pressed.connect(func():
		if bool(button.get_meta("cheer", false)):
			var cheer: Callable = on.get("cheer", Callable())
			if cheer.is_valid():
				cheer.call(key.substr(0, 2))
			return
		var action: Callable = on.get("hero" if bool(button.get_meta("mine", false)) else "nudge", Callable())
		if action.is_valid():
			action.call())
	UISound.wire_button(button)
	refs[key] = button
	return button

## Redesenha os retratos: P1 à esquerda, P2 à direita. `local_is_p1` diz qual
## é o meu (o único que abre a seleção). "" = ainda não sabemos (mostra "?").
## ver docs/notas/ui__lobby__lobby_layout.md#retratos-da-sala
static func set_hero_portraits(refs: Dictionary, p1_hero_id: String, p2_hero_id: String, local_is_p1: bool, p1_skin: String = "", p2_skin: String = "") -> void:
	_fill_portrait_slot(refs.get("p1_portrait"), p1_hero_id, local_is_p1, p1_skin)
	_fill_portrait_slot(refs.get("p2_portrait"), p2_hero_id, not local_is_p1, p2_skin)

## O tick de PRONTO de cada lado (P1 = host).
static func set_ready_ticks(refs: Dictionary, p1_ready: bool, p2_ready: bool) -> void:
	for pair in [["p1_tick", p1_ready], ["p2_tick", p2_ready]]:
		var tick: Control = refs.get(pair[0])
		if tick != null:
			tick.visible = pair[1]

static func _fill_portrait_slot(slot: Button, hero_id: String, mine: bool, skin_id: String = "") -> void:
	if slot == null:
		return
	slot.set_meta("mine", mine)
	slot.set_meta("cheer", false)
	# Retrato do outro só vira botão (CUTUCAR) quando tem alguém ali.
	var live := mine or not hero_id.is_empty()
	slot.mouse_filter = Control.MOUSE_FILTER_STOP if live else Control.MOUSE_FILTER_IGNORE
	slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if live else Control.CURSOR_ARROW
	var old := slot.get_node_or_null("Art")
	if old != null:
		old.name = "ArtOld"
		old.queue_free()
	var art := _hero_portrait(hero_id, skin_id)
	art.name = "Art"
	slot.add_child(art)
	slot.move_child(art, 0)  # o tick de PRONTO fica por cima

static func _hero_portrait(hero_id: String, skin_id: String = "") -> Control:
	if hero_id.is_empty():
		var empty := UIKit.portrait(null, ROOM_PORTRAIT_BOX, UIKit.TINT_IDLE, null)
		var mark := _game_label("?", 48, FAINT_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
		mark.set_anchors_preset(Control.PRESET_FULL_RECT)
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty.add_child(mark)
		return empty
	var tint: Color = HeroUltimates.color_for(hero_id)
	var preview := HeroSelectCard.build_preview(hero_id)
	# Skin de QUEM está naquele lado, explícita (a global de HeroAvatarArt é por herói).
	var skin_art := HeroSkinCatalog.art(hero_id, skin_id)
	preview.art_override = skin_art if not skin_art.is_empty() else HeroAvatarArt.base_art(hero_id)
	return UIKit.portrait(null, ROOM_PORTRAIT_BOX, tint, preview)

static func set_mode(refs: Dictionary, text: String) -> void:
	var label: Label = refs.get("mode")
	if label != null:
		label.text = text

static func set_modifiers(refs: Dictionary, selected_ids: Array, is_host: bool, can_edit: bool) -> void:
	var buttons: Dictionary = refs.get("modifier_buttons", {})
	var editable := is_host and can_edit
	for entry in MODIFIERS:
		var modifier_id := str(entry["id"])
		var button: RailButton = buttons.get(modifier_id)
		if button == null:
			continue
		var selected := selected_ids.has(modifier_id)
		button.set_label_text(("[X]  " if selected else "[ ]  ") + str(entry["name"]))
		button.disabled = not editable
		button.set_selected(selected)
		# Travado (não-editável) some do estado ligado normal; sem isto o botão
		# fica com a MESMA cara de "disponível pra clicar" e o usuário acha que
		# não está respondendo ao toque.
		button.modulate.a = 1.0 if editable else 0.55

static func set_rooms(refs: Dictionary, rooms: Array, join_room: Callable) -> void:
	var box: VBoxContainer = refs.get("rooms")
	if box == null:
		return
	for child in box.get_children():
		child.queue_free()
	if rooms.is_empty():
		var empty := _game_label("SEM SALAS\nCRIE UMA!", 20, FAINT_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
		empty.custom_minimum_size = Vector2(0, 72)
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		box.add_child(empty)
		return
	for room in rooms:
		box.add_child(_room_button(room, join_room))

## Sala da lista que se ASSISTE em vez de entrar (cheia ou já em partida).
## ver docs/notas/ui__lobby__room_watch.md#wants-watch
static func wants_watch(room: Dictionary) -> bool:
	return bool(room.get("playing", false)) or int(room.get("players", 0)) >= int(room.get("max_players", 2))

static func _room_button(room: Dictionary, join_room: Callable) -> Button:
	var locked := bool(room.get("locked", false))
	var title := str(room.get("title", "Sala de duelo")).substr(0, 18)
	var host_name := str(room.get("host_name", "")).substr(0, 12)
	var players := "%d/%d" % [int(room.get("players", 1)), int(room.get("max_players", 2))]
	if wants_watch(room):
		players = "ASSISTIR" if bool(room.get("watchable", true)) else "LOTADA"
	var button := Button.new()
	button.custom_minimum_size = Vector2(0, 68)
	button.focus_mode = Control.FOCUS_NONE
	button.text = ("🔒 " if locked else "⚔ ") + title
	if not host_name.is_empty():
		button.text += " · " + host_name
	button.text += "   " + players
	button.add_theme_font_override("font", GameLogo.pixel_font())
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", UIKit.TINT_GOLD if locked else UIKit.TINT_SELECTED)
	button.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	button.add_theme_constant_override("outline_size", 4)
	var tint := UIKit.TINT_GOLD if locked else UIKit.TINT_SELECTED
	button.add_theme_stylebox_override("normal", _block_style(tint))
	button.add_theme_stylebox_override("hover", _block_style(tint.lerp(Color.WHITE, 0.2), 0.25))
	button.add_theme_stylebox_override("pressed", _block_style(Color.WHITE, 0.34))
	button.add_theme_stylebox_override("disabled", _block_style(UIKit.TINT_LOCKED))
	button.pressed.connect(func(): join_room.call(room))
	UISound.wire_button(button)
	return button

static func set_room_state(refs: Dictionary, state: String, is_host: bool) -> void:
	var free := state == "livre"
	var create: Button = refs.get("create")
	var code: Button = refs.get("code_entry")
	var start: Button = refs.get("start")
	# Texto de UMA sala não sobrevive à troca de estado: quem chama escreve o
	# aviso novo logo depois (livre também apaga o rodapé).
	var host_note: Label = refs.get("host_status")
	if host_note != null:
		host_note.text = ""
	if free:
		var foot: Label = refs.get("status")
		if foot != null:
			foot.text = ""
	if create != null:
		create.disabled = not free
	if code != null:
		code.disabled = not free
	# Quem acende e apaga cada lado da tela é o LobbySections (a sala de amigo
	# e o cartaz da fila nunca aparecem juntos).
	LobbySections.set_room(refs, state, is_host)
	if start != null:
		start.visible = not free
		if free:
			start.disabled = true

static func set_current_room(refs: Dictionary, title: String, code: String, is_host: bool) -> void:
	var name: Label = refs.get("current_name")
	if name != null:
		name.text = title
	var code_label: Label = refs.get("code")
	if code_label != null:
		code_label.text = code if is_host else "CONECTADO"
	var copy: Button = refs.get("copy")
	if copy != null:
		copy.visible = is_host

## Nome embaixo de cada herói (P1 = host). Vazio = "..." (ninguém ainda).
static func set_player_names(refs: Dictionary, p1_name: String, p2_name: String) -> void:
	for pair in [["p1_name", p1_name], ["p2_name", p2_name]]:
		var label: Label = refs.get(pair[0])
		if label != null:
			label.text = str(pair[1]) if not str(pair[1]).is_empty() else "..."

static func build_create_prompt(root: Control, confirm: Callable, close: Callable) -> Dictionary:
	var modal := _modal(root, "CRIAR SALA", UIKit.TINT_GOLD)
	var box: VBoxContainer = modal["box"]
	box.add_child(_prompt_label("NOME DA SALA"))
	var title := _field("Minha sala", UIKit.TINT_GOLD, 24)
	box.add_child(title)
	box.add_child(_prompt_label("SENHA OPCIONAL"))
	var password := _field("Sem senha", UIKit.TINT_GOLD, 20)
	password.secret = true
	password.max_length = 24
	box.add_child(password)
	box.add_child(_modal_buttons("CRIAR", UIKit.TINT_GOLD, func(): confirm.call(title.text, password.text, true), close))
	return {"modal": modal["modal"], "title": title, "password": password}

static func build_password_prompt(root: Control, room: Dictionary, confirm: Callable, close: Callable) -> Dictionary:
	var modal := _modal(root, "SALA COM SENHA", UIKit.TINT_GOLD)
	var box: VBoxContainer = modal["box"]
	var name := _game_label(str(room.get("title", "Sala de duelo")), 22, UIKit.TINT_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(name)
	box.add_child(_prompt_label("DIGITE A SENHA"))
	var password := _field("Senha", UIKit.TINT_GOLD, 20)
	password.secret = true
	password.max_length = 24
	box.add_child(password)
	box.add_child(_modal_buttons("ENTRAR", UIKit.TINT_SELECTED, func(): confirm.call(password.text), close))
	return {"modal": modal["modal"], "password": password}

static func build_code_prompt(root: Control, confirm: Callable, close: Callable) -> Dictionary:
	var modal := _modal(root, "ENTRAR COM CÓDIGO", UIKit.TINT_SELECTED)
	var box: VBoxContainer = modal["box"]
	var code := _field("CÓDIGO DA SALA", UIKit.TINT_SELECTED, 8)
	box.add_child(code)
	box.add_child(_modal_buttons("ENTRAR", UIKit.TINT_SELECTED, func(): confirm.call(code.text), close))
	return {"modal": modal["modal"], "code": code}

static func _modal(root: Control, title_text: String, tint: Color) -> Dictionary:
	var veil := ColorRect.new()
	veil.color = Color(0, 0, 0, 0.76)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(veil)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(500, 0)
	panel.add_theme_stylebox_override("panel", _block_style(tint))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var title := _game_label(title_text, 26, tint, HORIZONTAL_ALIGNMENT_CENTER)
	box.add_child(title)
	return {"modal": veil, "box": box}

static func _modal_buttons(action: String, tint: Color, confirm: Callable, close: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var cancel := _action_button("CANCELAR", UIKit.TINT_IDLE, Vector2(0, 52), close)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(cancel)
	var ok := _primary_button(action, Vector2(0, 52), confirm) if tint == UIKit.TINT_GOLD \
		else _action_button(action, tint, Vector2(0, 52), confirm)
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(ok)
	return row

static func _prompt_label(text: String) -> Label:
	return _game_label(text, 20, NOTE_COLOR, HORIZONTAL_ALIGNMENT_CENTER)

static func _field(placeholder: String, tint: Color, max_length: int) -> LineEdit:
	var field := LineEdit.new()
	field.custom_minimum_size = Vector2(0, 52)
	field.placeholder_text = placeholder
	field.max_length = max_length
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.add_theme_font_override("font", GameLogo.pixel_font())
	field.add_theme_font_size_override("font_size", 18)
	_style_field(field, tint)
	WebTextField.wire(field, placeholder)
	return field

static func _style_field(field: LineEdit, tint: Color) -> void:
	var normal := UIKit.chip_style(tint)
	normal.content_margin_top = 8.0
	normal.content_margin_bottom = 8.0
	field.add_theme_stylebox_override("normal", normal)
	var focus := UIKit.chip_style(tint)
	focus.border_color = Color.WHITE
	field.add_theme_stylebox_override("focus", focus)
	field.add_theme_color_override("font_color", Color(0.96, 0.94, 0.99))
	field.add_theme_color_override("font_placeholder_color", FAINT_COLOR)

static func _block_style(tint: Color, glow: float = 0.08) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(tint.r * 0.1, tint.g * 0.08, tint.b * 0.16, 0.96)
	style.border_color = Color(tint.r, tint.g, tint.b, 0.78)
	style.set_border_width_all(2)
	style.set_corner_radius_all(UIKit.BLOCK_CORNER)
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	if glow > 0.1:
		style.shadow_color = Color(tint.r, tint.g, tint.b, glow)
		style.shadow_size = 8
	return style

static func _game_label(text: String, size: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := UIKit.label(text, size, color, align)
	label.add_theme_font_override("font", GameLogo.pixel_font())
	return label

## O botão PREENCHIDO: a ação principal da vista (regra de cor de 2026-09-25).
static func _primary_button(text: String, size: Vector2, pressed: Callable) -> Button:
	return SolidButton.pill(text, UIKit.TINT_GOLD, size, 18, pressed)

static func _action_button(text: String, tint: Color, size: Vector2, pressed: Callable) -> Button:
	var button := UIKit.pill_button(text, tint, size, 18, pressed)
	UIKit.pixel_button_font(button, 16)
	return button

## A linha da temporada, debaixo do botão RANQUEADA. Fica SEMPRE no ar: é a
## única coisa da tela que diz que a escada tem prazo.
## ver docs/notas/ranking__season.md#contagem
static func set_season(refs: Dictionary, text: String, cor: Color) -> void:
	var button: Button = refs.get("ranked_countdown")
	if button == null:
		return
	button.text = UIKit.fold_accents(text)
	button.add_theme_color_override("font_color", cor)
	button.visible = not text.is_empty()

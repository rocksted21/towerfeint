extends RefCounted
## room_watch.gd — a PLATEIA na tela da sala de amigo (2026-09-25). Pra quem
## JOGA: a linha "ASSISTINDO: ..." no painel da sala. Pra quem ASSISTE: entrar
## pela lista (sala cheia ou em partida), o painel da sala só de olhar (sem
## PRONTO/EXPULSAR/EMOTE), e cair na partida sozinho quando ela está no ar.
## ver docs/notas/ui__lobby__room_watch.md#cabecalho

const LobbyLayoutScript = preload("res://scripts/ui/lobby/lobby_layout.gd")
const SpectateMatch = preload("res://scripts/net/spectate_match.gd")

## Sem resposta do dono da sala nesse tempo = o jogo dele é de antes da plateia.
const ACCEPT_TIMEOUT := 8.0
## Quantos nomes a linha ASSISTINDO mostra antes de virar "+N".
const LINE_NAMES := 3
## Controles da sala que são de JOGADOR: a plateia não vê.
const PLAYER_KEYS := ["start", "kick", "copy", "gift", "modifiers_title", "emote_toggle", "modifiers", "emote_row"]

## Nome da sala que estou assistindo (a volta da partida repinta com ele).
static var _title := ""
## Cada tentativa de entrar tem número: o prazo de uma não derruba a seguinte.
static var _attempt := 0

## Toque numa sala da lista que é pra ASSISTIR: senha antes, se tiver.
static func pick(screen, room: Dictionary) -> void:
	if not bool(room.get("watchable", true)):
		screen._status("PLATEIA LOTADA")
		return
	if not bool(room.get("locked", false)):
		open(screen, room, "")
		return
	if screen.room_dialog != null and is_instance_valid(screen.room_dialog):
		return
	var dialog := LobbyLayoutScript.build_password_prompt(screen, room,
		func(password: String): open(screen, room, password), Callable(screen, "_close_room_dialog"))
	screen.room_dialog = dialog.get("modal")
	var field: LineEdit = dialog.get("password")
	if field != null:
		field.grab_focus()

static func open(screen, room: Dictionary, password: String) -> void:
	MatchConfig.ranked = false
	screen._close_room_dialog()
	_title = str(room.get("title", "Sala de duelo"))
	screen.current_room_title = _title
	LobbyLayoutScript.set_room_state(screen.ui, "sala", false)
	paint_room(screen.ui, {})
	screen._status("Entrando pra assistir...")
	NetManager.watch(str(room.get("code", "")), password)
	_attempt += 1
	var attempt := _attempt
	screen.get_tree().create_timer(ACCEPT_TIMEOUT).timeout.connect(func():
		if attempt == _attempt and is_instance_valid(screen) \
				and NetManager.is_spectator and not NetManager.watch_accepted():
			ended(screen, "Dono da sala precisa atualizar o jogo."))

## Voltei da partida pra sala (ainda na plateia): repinta e, se a próxima já
## está no ar, entra direto.
static func restore(screen) -> void:
	screen.current_room_title = _title
	LobbyLayoutScript.set_room_state(screen.ui, "sala", false)
	var roster: Dictionary = NetManager.spectators.roster
	paint_room(screen.ui, roster)
	screen._status(SpectateMatch.note if not SpectateMatch.note.is_empty() else "Esperando a próxima partida.")
	_maybe_enter(screen, roster)

## A lista da sala mudou: jogador só atualiza a linha; plateia repinta tudo.
static func on_roster(screen, roster: Dictionary) -> void:
	if not NetManager.is_spectator:
		paint_line(screen.ui, roster)
		return
	paint_room(screen.ui, roster)
	_maybe_enter(screen, roster)

## O dono me aceitou.
static func on_started(screen) -> void:
	AudioManager.play_ui("EntrouJogador")
	screen._status("Toque num herói pra torcer.")
	_maybe_enter(screen, NetManager.spectators.roster)

## A partida começou (o mesmo aviso que os dois jogadores recebem).
static func on_match_starting(screen, payload: Dictionary) -> void:
	if _already_watched(payload):
		return
	screen._status("Partida começando...")
	SpectateMatch.enter(screen.get_tree(), payload)

## Acabou a plateia (sala fechou, senha errada, caiu): volta pra lista.
static func ended(screen, reason: String) -> void:
	NetManager.stop()
	LobbyLayoutScript.set_room_state(screen.ui, "livre", false)
	LobbySections.set_view(screen.ui, LobbySections.AMIGO)
	screen._status(reason if not reason.is_empty() else "Saiu da sala.", screen.STATUS_TTL)
	AudioManager.play_ui("Erro")
	screen._refresh_room_list()

static func _maybe_enter(screen, roster: Dictionary) -> void:
	var live: Dictionary = roster.get("m", {})
	if live.is_empty() or not NetManager.watch_accepted() or _already_watched(live):
		return
	screen._status("Entrando na partida...")
	SpectateMatch.enter(screen.get_tree(), live)

## A partida que acabei de assistir não reabre (o dono ainda pode estar no placar).
static func _already_watched(payload: Dictionary) -> bool:
	var seed := int(payload.get("map_seed", 0))
	return seed != 0 and seed == SpectateMatch.watched_seed

## Painel da sala pra quem assiste: os dois jogadores, sem nada clicável.
static func paint_room(ui: Dictionary, roster: Dictionary) -> void:
	LobbyLayoutScript.set_current_room(ui, _title, "", false)
	var code: Label = ui.get("code")
	if code != null:
		code.text = "ASSISTINDO"
	for key in PLAYER_KEYS:
		var node: Control = ui.get(key)
		if node != null:
			node.visible = false
	LobbyLayoutScript.set_mode(ui, "")
	LobbyLayoutScript.set_player_names(ui, str(roster.get("p1", "")), str(roster.get("p2", "")))
	LobbyLayoutScript.set_hero_portraits(ui, str(roster.get("h1", "")), str(roster.get("h2", "")), true)
	# Tocar num herói = TORCER por ele (o tick marca a escolha).
	for key in ["p1_portrait", "p2_portrait"]:
		var slot: Button = ui.get(key)
		if slot != null:
			slot.set_meta("mine", false)
			slot.set_meta("cheer", true)
			slot.mouse_filter = Control.MOUSE_FILTER_STOP
			slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var side: String = NetManager.spectators.my_side
	LobbyLayoutScript.set_ready_ticks(ui, side == "p1", side == "p2")
	paint_line(ui, roster)

## PLATEIA tocou num herói: torce por ele (tocar de novo larga).
static func cheer(screen, side: String) -> void:
	if not NetManager.watch_accepted():
		return
	var mine := "" if NetManager.spectators.my_side == side else side
	NetManager.send_watch_cheer(mine)
	LobbyLayoutScript.set_ready_ticks(screen.ui, mine == "p1", mine == "p2")
	AudioManager.play_ui("Clique")
	if mine.is_empty():
		screen._status("Toque num herói pra torcer.")
	else:
		var roster: Dictionary = NetManager.spectators.roster
		screen._status("TORCENDO: %s" % str(roster.get(mine, "")).to_upper())

## A linha "ASSISTINDO: ANA, BIA +2" embaixo do nome da sala (some sem plateia).
static func paint_line(ui: Dictionary, roster: Dictionary) -> void:
	var names: Array = []
	for pair in roster.get("w", []):
		if pair is Array and pair.size() >= 2:
			names.append(str(pair[1]))
	var label: Label = ui.get("watch_line")
	if label == null or not is_instance_valid(label):
		var info: Control = ui.get("room_info")
		if info == null:
			return
		label = UIKit.label("", 18, UIKit.TINT_SELECTED, HORIZONTAL_ALIGNMENT_CENTER)
		label.add_theme_font_override("font", GameLogo.pixel_font())
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(label)
		ui["watch_line"] = label
	var shown: Array = names.slice(0, LINE_NAMES)
	var text := "ASSISTINDO: " + ", ".join(PackedStringArray(shown))
	if names.size() > LINE_NAMES:
		text += " +%d" % (names.size() - LINE_NAMES)
	label.text = UIKit.fold_accents(text.to_upper())
	label.visible = not names.is_empty()

## Sala nova (criar/entrar): a linha da sala anterior não vale mais.
static func clear_line(ui: Dictionary) -> void:
	var label: Label = ui.get("watch_line")
	if label != null and is_instance_valid(label):
		label.visible = false

extends Control
## Tela Online — hospedar (mostra um código de 4 dígitos pro amigo digitar) ou
## entrar com esse código. Quando os dois aparelhos estão na sala, o HOST
## aperta COMEÇAR e os dois caem juntos na cena da partida, com o mesmo
## herói/mapa/dificuldade (ver MatchConfig.net_payload / NetManager.start_match).
## ver docs/notas/ui__lobby_screen.md#cabecalho

const LobbyLayoutScript = preload("res://scripts/ui/lobby/lobby_layout.gd")
const NewPlayerPromptScript = preload("res://scripts/ui/lobby/new_player_prompt.gd")
const TeachingRoomScript = preload("res://scripts/ui/lobby/teaching_room.gd")
const RankedBannerScript = preload("res://scripts/ui/lobby/ranked_banner.gd")
const HeroPickerScript = preload("res://scripts/ui/lobby/lobby_hero_picker.gd")
const RoomReadyScript = preload("res://scripts/ui/lobby/room_ready.gd")
const GmGiftScript = preload("res://scripts/ui/lobby/gm_gift.gd")
const RoomNudgeScript = preload("res://scripts/ui/lobby/room_nudge.gd")
const RoomEmotesScript = preload("res://scripts/ui/lobby/room_emotes.gd")
const RoomWatchScript = preload("res://scripts/ui/lobby/room_watch.gd")
const SpectateMatchScript = preload("res://scripts/net/spectate_match.gd")

## Os nós montados por LobbyLayout.build (host/join/code/start/status...).
var ui := {}

## O código da sala atual — o que o COPIAR manda pra área de transferência.
var copyable_code := ""

## O OUTRO LADO já venceu alguma partida (ou seja: joga com evento e com
## variantes)? Enquanto ele não disser — build antiga, pacote atrasado — vale
## "já", o mesmo padrão otimista do herói do convidado.
var peer_full := true
var peer_first_match_coached := false
## O OUTRO LADO, quando é ELE o veterano, aceitou a partida simplificada?
var peer_accepted := false
## EXCEÇÃO desta sala: eu disse NÃO na preferência da conta, mas topei ESTA partida no…
## ver docs/notas/ui__lobby_screen.md#local-accepted
var local_accepted := false
## O aviso NOVO JOGADOR no ar (ver NewPlayerPrompt). Um por vez.
var prompt: Control = null
## Janela de criar sala ou de senha, uma por vez.
var room_dialog: Control = null
var current_room_title := ""
var remote_player_name := ""
## O herói do OUTRO LADO desta sala, pro retrato à direita. "" = ainda não
## sabemos (host: convidado não anunciou; convidado: host não anunciou).
## ver docs/notas/ui__lobby_screen.md#opponent-hero-id
var opponent_hero_id := ""
## Seleção do host: os eventos marcados formam o rolo da abertura online.
var selected_modifiers: Array[String] = []
## PRONTO dos dois + EXPULSAR (ver lobby/room_ready.gd).
var room_ready = RoomReadyScript.new()

## Segundos que um aviso de evento fica na tela.
const STATUS_TTL := 4.0

func _ready() -> void:
	# A tela da sala nasceu: nenhuma partida de plateia está no ar (ver spectate_match.gd).
	SpectateMatchScript.clear()
	# MÚSICA SOB DEMANDA: ver docs/notas/audio__lazy_audio.md.
	MusicManager.preparar_menu()
	MusicManager.play("Menu")
	_dismiss_scene_panel()
	if NetManager.has_remote_peer() and NetManager.is_host:
		selected_modifiers = MatchConfig.online_event_modifiers.duplicate()
	else:
		selected_modifiers.clear()
	ui = LobbyLayoutScript.build(self, {
		"back": _on_back_pressed,
		"create": _open_create_room,
		"code": _open_code_room,
		"copy": _on_copy_pressed,
		"start": _on_ready_pressed,
		"kick": _on_kick_pressed,
		"gift": _on_gift_pressed,
		"refresh": _refresh_room_list,
		"account": _on_account_pressed,
		"ranked": _on_ranked_pressed,
		"friend": _on_friend_pressed,
		"fila": _on_fila_pressed,
		"season": _on_season_pressed,
		"ranking": _on_ranking_pressed,
		"modifier_toggled": _on_modifier_toggled,
		"hero": _open_hero_picker,
		"nudge": func(): RoomNudgeScript.send(ui),
		"cheer": func(side: String): RoomWatchScript.cheer(self, side),
		"emote": func(): RoomEmotesScript.toggle(ui),
	})
	LobbyLayoutScript.set_room_state(ui, "livre", false)
	_update_modifier_ui()
	LobbyLayoutScript.set_rooms(ui, [], _on_listed_room_pressed)
	_update_player_names()
	opponent_hero_id = ""
	_update_hero_portraits()

	NetManager.hosting_started.connect(_on_hosting_started)
	NetManager.hosting_failed.connect(_on_hosting_failed)
	NetManager.peer_joined.connect(_on_peer_joined)
	NetManager.peer_left.connect(_on_peer_left)
	NetManager.connected_to_host.connect(_on_connected_to_host)
	NetManager.connection_failed.connect(_on_connection_failed)
	NetManager.disconnected.connect(_on_disconnected)
	NetManager.match_starting.connect(_on_match_starting)
	NetManager.client_hero_received.connect(_on_client_hero_received)
	NetManager.host_hero_received.connect(_on_host_hero_received)
	NetManager.client_profile_received.connect(_on_client_profile_received)
	NetManager.player_name_received.connect(_on_remote_player_name_received)
	NetManager.room_note_received.connect(_on_room_note_received)
	NetManager.room_list_changed.connect(_on_room_list_changed)
	NetManager.room_entry_rejected.connect(_on_room_entry_rejected)
	NetManager.peer_ready_changed.connect(_on_peer_ready_changed)
	NetManager.ready_cleared.connect(_on_ready_cleared)
	NetManager.crystals_gifted.connect(_on_crystals_gifted)
	NetManager.nudged.connect(func(): RoomNudgeScript.receive(ui))
	# PLATEIA (ver lobby/room_watch.gd).
	NetManager.roster_changed.connect(func(roster: Dictionary): RoomWatchScript.on_roster(self, roster))
	NetManager.watch_started.connect(func(): RoomWatchScript.on_started(self))
	NetManager.watch_ended.connect(func(reason: String): RoomWatchScript.ended(self, reason))
	NetManager.emote_received.connect(func(emote_id: String): RoomEmotesScript.receive(ui, emote_id))
	# O cartaz da fila mostra pontos e faixa: repinta quando a partida muda a
	# pontuação ou quando a conta entra/sai.
	Ranking.changed.connect(_refresh_ranked_banner)
	Account.changed.connect(_refresh_ranked_banner)
	_refresh_room_list()
	LobbySections.keep_list_fresh(self, ui, _refresh_room_list)
	VersionMark.attach(self)
	# A conta principal é a White Label do LootLocker: funciona no Android,
	# iPhone, PC e web. Google só aparece como alternativa se o White Label não
	# estiver configurado no console.
	if not Account.is_registered():
		if Account.email_enabled():
			EmailPrompt.maybe_open(self)
		else:
			GooglePrompt.maybe_open(self)
	# TEMPORADA: a virada roda aqui dentro (maybe_open chama refresh_season),
	# então a contagem já sai com o número novo.
	# ver docs/notas/ranking__season.md#anuncio
	SeasonPrizeModal.maybe_open(self)
	LobbyLayoutScript.set_season(ui, RankedSeason.banner_text(),
		UIKit.TINT_GOLD if RankedSeason.urgent() else UIKit.TINT_IDLE)

	# VOLTAMOS PRO LOBBY COM A SALA AINDA ABERTA.
	# ver docs/notas/ui__lobby_screen.md#bloco-3
	if NetManager.has_remote_peer():
		_restore_open_room_ui()
	elif NetManager.is_spectator and NetManager.in_room():
		RoomWatchScript.restore(self)
	elif not SpectateMatchScript.note.is_empty():
		LobbySections.set_view(ui, LobbySections.AMIGO)
		_status(SpectateMatchScript.note)
	SpectateMatchScript.note = ""

## A cena continua sendo a do usuário: em vez de editar Lobby.tscn, o painel
## antigo dela é tirado do ar aqui. O fundo (ColorRect) fica — é a mesma tinta
## que o título e o codex usam.
func _dismiss_scene_panel() -> void:
	var center := get_node_or_null("Center")
	if center != null:
		center.queue_free()

## ─────────────────────────── ATALHOS DE TELA ───────────────────────────
## Cada aviso novo tem número: o prazo de um aviso velho não apaga o seguinte.
var _status_serial := 0
var _host_status_serial := 0

## `ttl` > 0 = aviso de EVENTO ("Saiu da sala."): some sozinho. Sem ttl é
## ESTADO ("Conectado.") e fica até outro texto ou o fim da sala.
func _status(text: String, ttl: float = 0.0) -> void:
	_status_serial += 1
	var label: Label = ui.get("status")
	if label != null:
		label.text = text
	if ttl > 0.0 and not text.is_empty():
		var serial := _status_serial
		get_tree().create_timer(ttl).timeout.connect(func():
			if serial == _status_serial and is_instance_valid(self):
				_status(""))

func _host_status(text: String, ttl: float = 0.0) -> void:
	_host_status_serial += 1
	var label: Label = ui.get("host_status")
	if label != null:
		label.text = text
	if ttl > 0.0 and not text.is_empty():
		var serial := _host_status_serial
		get_tree().create_timer(ttl).timeout.connect(func():
			# Sala ainda de pé e vazia: volta pro estado dela, não pro branco.
			if serial == _host_status_serial and is_instance_valid(self):
				_host_status("ESPERANDO JOGADOR" if NetManager.is_host and NetManager.in_room() \
						and not NetManager.has_remote_peer() else ""))

func _mode(text: String) -> void:
	LobbyLayoutScript.set_mode(ui, text)

func _update_modifier_ui() -> void:
	LobbyLayoutScript.set_modifiers(ui, selected_modifiers, NetManager.is_host, _can_edit_modifiers())

func _can_edit_modifiers() -> bool:
	if not NetManager.is_host or not Progression.events_unlocked() or TeachingRoomScript.local_is_learner() or peer_first_match_coached:
		return false
	return not (NetManager.has_remote_peer() and _simplified_for_match())

func _on_modifier_toggled(modifier_id: String) -> void:
	if not _can_edit_modifiers() or not MatchConfig.ONLINE_EVENT_MODIFIER_IDS.has(modifier_id):
		return
	if selected_modifiers.has(modifier_id):
		selected_modifiers.erase(modifier_id)
	else:
		selected_modifiers.append(modifier_id)
	MatchConfig.online_event_modifiers = selected_modifiers.duplicate()
	room_ready.invalidate()
	_update_modifier_ui()
	_refresh_room_gate()
	AudioManager.play_ui("Clique")

## HOST: o portão da sala abriu/fechou. O botão é o PRONTO (room_ready.paint);
## se os dois já estavam prontos e o portão abriu agora, a partida sai.
func _set_start_enabled(value: bool) -> void:
	room_ready.gate_open = value
	room_ready.paint(ui)
	if value:
		_try_start.call_deferred()

## Reconstrói o estado de "já conectado" sem passar pelos sinais — ver a
## chamada em _ready(). Espelha o que _on_hosting_started + _on_peer_joined
## (host) e _on_connected_to_host (convidado) deixariam na tela.
func _restore_open_room_ui() -> void:
	room_ready.reset()
	_announce_player_name()
	LobbyLayoutScript.set_room_state(ui, "pronto", NetManager.is_host)
	LobbyLayoutScript.set_current_room(ui, "Sala aberta", copyable_code, NetManager.is_host)
	RoomWatchScript.paint_line(ui, NetManager.spectators.roster)
	if NetManager.is_host:
		_status("Sala aberta.")
		opponent_hero_id = NetManager.post_match_peer_hero_id
		_update_hero_portraits()
		NetManager.send_host_hero(str(MatchConfig.player_hero), MatchConfig.player_ultimate_index)
		_refresh_room_gate()
	else:
		_status("Conectado.")
		room_ready.paint(ui)
		# Reenvia a escolha de herói: voltando da tela de seleção com a sala ainda aberta…
		# ver docs/notas/ui__lobby_screen.md#bloco-4
		_send_client_state()

## CONVIDADO: tudo que o host precisa saber antes de apertar COMEÇAR — o herói
## escolhido, se este lado já saiu do aprendizado, e (quando o veterano é ele)
## se já aceitou a partida simplificada.
func _send_client_state() -> void:
	NetManager.send_client_hero(str(MatchConfig.player_hero), MatchConfig.player_ultimate_index)
	NetManager.send_client_profile(Progression.events_unlocked(), _i_accept(), MatchConfig.first_match_coached)

## ─────────────────────────── HERÓI ───────────────────────────
## Troca o herói com a sala aberta (ver lobby/lobby_hero_picker.gd). O convidado reenvia
## a escolha pro host; o herói do host já viaja no payload do COMEÇAR.
func _open_hero_picker() -> void:
	if room_dialog != null and is_instance_valid(room_dialog):
		return
	room_dialog = HeroPickerScript.open(self, _on_hero_picked)

func _on_hero_picked() -> void:
	room_ready.invalidate()
	room_ready.paint(ui)
	_update_player_names()
	_update_hero_portraits()
	AudioManager.play_ui("Sucesso")
	if NetManager.is_host:
		if NetManager.has_remote_peer():
			NetManager.send_host_hero(str(MatchConfig.player_hero), MatchConfig.player_ultimate_index)
	elif NetManager.has_remote_peer():
		_send_client_state()

## Redesenha os dois retratos da sala (ver LobbyLayout.set_hero_portraits).
func _update_hero_portraits() -> void:
	var mine := str(MatchConfig.player_hero)
	# Skin: a minha do save; a do outro chega junto do herói (NetManager.remote_skin_for).
	var my_skin := Progression.selected_cosmetic(HeroSkinCatalog.KIND, mine)
	var their_skin := NetManager.remote_skin_for(opponent_hero_id)
	if NetManager.is_host:
		LobbyLayoutScript.set_hero_portraits(ui, mine, opponent_hero_id, true, my_skin, their_skin)
	else:
		LobbyLayoutScript.set_hero_portraits(ui, opponent_hero_id, mine, false, their_skin, my_skin)

## ─────────────────────────── CRIAR SALA ───────────────────────────
func _open_create_room() -> void:
	if room_dialog != null and is_instance_valid(room_dialog):
		return
	var dialog := LobbyLayoutScript.build_create_prompt(self, _create_room, _close_room_dialog)
	room_dialog = dialog.get("modal")
	var title: LineEdit = dialog.get("title")
	if title != null:
		title.grab_focus()

func _close_room_dialog() -> void:
	if room_dialog != null and is_instance_valid(room_dialog):
		room_dialog.queue_free()
	room_dialog = null

func _create_room(title: String, password: String, accepts_novices: bool) -> void:
	MatchConfig.ranked = false  # sala com amigo nunca mexe em ponto de ranking
	selected_modifiers.clear()
	MatchConfig.online_event_modifiers.clear()
	_update_modifier_ui()
	current_room_title = title.strip_edges()
	if current_room_title.is_empty():
		current_room_title = "Sala de duelo"
	_close_room_dialog()
	RoomWatchScript.clear_line(ui)
	LobbyLayoutScript.set_room_state(ui, "sala", true)
	LobbyLayoutScript.set_current_room(ui, current_room_title, "", true)
	_status("Abrindo sala...")
	var code := NetManager.host(current_room_title, password, "", accepts_novices)
	# Só agora is_host vale: o nome vai pro lado certo (P1 = host).
	_update_player_names()
	_update_hero_portraits()
	# host() já chama _on_hosting_started via sinal quando a sala confirmar;
	# mostra o código de cara pro jogador não ficar olhando pra tela vazia.
	_set_code(code)

func _set_code(code: String) -> void:
	copyable_code = code
	var label: Label = ui.get("code")
	if label != null:
		label.text = code
	LobbyLayoutScript.set_current_room(ui, current_room_title, code, true)
	var copy: Button = ui.get("copy")
	if copy != null:
		copy.text = "COPIAR CÓDIGO"
		copy.visible = not code.is_empty()

func _on_hosting_started(_port: int) -> void:
	_host_status("ESPERANDO JOGADOR")
	room_ready.paint(ui)
	_refresh_room_list()
	AudioManager.play_ui("Sucesso")

func _on_copy_pressed() -> void:
	if copyable_code.is_empty():
		return
	DisplayServer.clipboard_set(copyable_code)
	var copy: Button = ui.get("copy")
	if copy != null:
		copy.text = "COPIADO!"
	AudioManager.play_ui("Sucesso")
	# Volta o rótulo pra "COPIAR CÓDIGO" depois de 1,2s.
	get_tree().create_timer(1.2).timeout.connect(func():
		var button: Button = ui.get("copy")
		if is_instance_valid(button):
			button.text = "COPIAR CÓDIGO")

func _on_hosting_failed(_error: int) -> void:
	LobbyLayoutScript.set_room_state(ui, "livre", false)
	_status("Não abriu a sala. Sem internet?", STATUS_TTL)
	_set_code("")
	AudioManager.play_ui("Erro")

func _refresh_room_list() -> void:
	NetManager.refresh_room_list()

func _on_room_list_changed(rooms: Array) -> void:
	var visible_rooms: Array = []
	for room in rooms:
		if Progression.events_unlocked() or bool(room.get("accepts_novices", true)):
			visible_rooms.append(room)
	LobbyLayoutScript.set_rooms(ui, visible_rooms, _on_listed_room_pressed)

func _on_listed_room_pressed(room: Dictionary) -> void:
	# Sala cheia ou em partida: entra na PLATEIA (ver lobby/room_watch.gd).
	if LobbyLayoutScript.wants_watch(room):
		RoomWatchScript.pick(self, room)
		return
	if bool(room.get("locked", false)):
		_open_password_prompt(room)
	else:
		_begin_join(room, "")

func _open_password_prompt(room: Dictionary) -> void:
	if room_dialog != null and is_instance_valid(room_dialog):
		return
	var dialog := LobbyLayoutScript.build_password_prompt(self, room,
		func(password: String): _begin_join(room, password), _close_room_dialog)
	room_dialog = dialog.get("modal")
	var password: LineEdit = dialog.get("password")
	if password != null:
		password.grab_focus()

func _open_code_room() -> void:
	if room_dialog != null and is_instance_valid(room_dialog):
		return
	var dialog := LobbyLayoutScript.build_code_prompt(self, _join_by_code, _close_room_dialog)
	room_dialog = dialog.get("modal")
	var code: LineEdit = dialog.get("code")
	if code != null:
		code.grab_focus()

func _join_by_code(code: String) -> void:
	var clean_code := code.strip_edges()
	if clean_code.is_empty():
		_close_room_dialog()
		_status("DIGITE O CÓDIGO")
		return
	_begin_join({"code": clean_code, "title": "Sala por código"}, "")

func _begin_join(room: Dictionary, password: String) -> void:
	MatchConfig.ranked = false
	_close_room_dialog()
	current_room_title = str(room.get("title", "Sala de duelo"))
	RoomWatchScript.clear_line(ui)
	LobbyLayoutScript.set_current_room(ui, current_room_title, "", false)
	LobbyLayoutScript.set_room_state(ui, "sala", false)
	_status("Conectando...")
	NetManager.join(str(room.get("code", "")), password)
	_update_player_names()
	room_ready.reset()
	room_ready.paint(ui)
	_update_hero_portraits()

## HOST: chegou a escolha de herói do convidado — vira o herói VERMELHO da
## partida. Se por algum motivo não chegar antes do COMEÇAR (host apressado,
## pacote perdido), vale o sorteio de sempre e ninguém trava.
func _on_client_hero_received(hero_id: String, ultimate_index: int) -> void:
	if not NetManager.is_host or hero_id.is_empty():
		return
	MatchConfig.ai_hero = hero_id
	# Golpe de ultimate que o convidado escolheu no loadout dele (ver
	# MatchConfig.ai_ultimate_index) — mesmo canal do herói, feature de
	# ultimate pro vermelho (2026-09-03).
	MatchConfig.ai_ultimate_index = ultimate_index
	opponent_hero_id = hero_id
	_update_hero_portraits()
	# Responde com o MEU: o convidado só fica sabendo do herói do host por aqui.
	NetManager.send_host_hero(str(MatchConfig.player_hero), MatchConfig.player_ultimate_index)
	_refresh_room_gate("Convidado: %s." % hero_id.capitalize())

## CONVIDADO: chegou o herói que o HOST escolheu — só pro retrato do
## oponente aqui na sala; a partida em si sempre usa o herói mais recente do
## host (payload do COMEÇAR), este aviso é só cosmético.
func _on_host_hero_received(hero_id: String, _ultimate_index: int) -> void:
	if NetManager.is_host or hero_id.is_empty():
		return
	opponent_hero_id = hero_id
	_update_hero_portraits()

## HOST: o convidado se apresentou (já saiu do aprendizado? já aceitou?).
func _on_client_profile_received(events_unlocked: bool, accepted: bool, first_match_coached: bool) -> void:
	if not NetManager.is_host:
		return
	if not events_unlocked and not NetManager.room_accepts_novices:
		NetManager.reject_remote_peer("Esta sala não aceita novatos.")
		return
	peer_full = events_unlocked
	peer_accepted = accepted
	peer_first_match_coached = first_match_coached
	_refresh_room_gate()

## CONVIDADO: o host contou como está a sala. `simplified` já é a conta dos
## DOIS lados — se ela é true e EU sou o veterano, o novato é o host e a
## pergunta é minha.
func _on_room_note_received(text: String, simplified: bool, modifiers_csv: String) -> void:
	if NetManager.is_host:
		return
	_set_selected_modifiers_from_csv(modifiers_csv)
	_update_modifier_ui()
	_mode(text)
	if simplified and Progression.events_unlocked() and not _i_accept():
		_ask_new_player()

func _set_selected_modifiers_from_csv(modifiers_csv: String) -> void:
	selected_modifiers.clear()
	for modifier_id in modifiers_csv.split(",", false):
		if MatchConfig.ONLINE_EVENT_MODIFIER_IDS.has(modifier_id) and not selected_modifiers.has(modifier_id):
			selected_modifiers.append(modifier_id)

func _on_peer_joined(id: int) -> void:
	remote_player_name = ""
	_announce_player_name()
	_update_player_names()
	opponent_hero_id = ""
	_update_hero_portraits()
	LobbyLayoutScript.set_room_state(ui, "pronto", true)
	# Convidado novo: nada do jogador anterior vale mais — nem o estado dele,
	# nem a resposta que eu tinha dado pra ele.
	peer_full = true
	peer_accepted = false
	peer_first_match_coached = false
	local_accepted = false
	room_ready.reset()
	_close_prompt()
	AudioManager.play_ui("EntrouJogador")
	_refresh_room_gate("Jogador conectado.")

func _on_peer_left(id: int) -> void:
	remote_player_name = ""
	_update_player_names()
	opponent_hero_id = ""
	_update_hero_portraits()
	LobbyLayoutScript.set_room_state(ui, "sala", true)
	room_ready.reset()
	# set_room_state só apaga o PRONTO no estado "livre" — aqui a sala
	# continua de pé, então o botão fica visível e é este quem o trava.
	_set_start_enabled(false)
	peer_full = true
	peer_accepted = false
	peer_first_match_coached = false
	local_accepted = false
	_close_prompt()
	_mode("")
	_host_status("Jogador saiu.", STATUS_TTL)
	_update_modifier_ui()

## ─── O PORTÃO DO COMEÇAR ─── Junta as duas metades numa resposta só.
## ver docs/notas/ui__lobby_screen.md#refresh-room-gate
func _refresh_room_gate(prefix: String = "") -> void:
	if not NetManager.is_host:
		return
	if not NetManager.has_remote_peer():
		_set_start_enabled(false)
		_mode("")
		_update_modifier_ui()
		return
	var mine_full: bool = Progression.events_unlocked()
	var simplified: bool = not (mine_full and peer_full)
	# UM DE CADA: é o único caso que precisa de permissão.
	var mixed: bool = simplified and (mine_full or peer_full)
	var accepted: bool = true
	if mixed:
		accepted = _i_accept() if mine_full else peer_accepted
	_set_start_enabled(accepted)
	_update_modifier_ui()

	# Frases de CELULAR (2026-09-03, mesma queixa que encolheu o aviso NOVO
	# JOGADOR): uma linha curta, sem oração subordinada. O detalhe de por que a
	# partida está assim já foi dado no aviso; aqui é só o estado.
	var handicap: int = maxi(Progression.tuning.veteran_gold_handicap, 0)
	var mode_line := ""
	# SALA DE AULA: a aula já é simplificada por definição, então a conta de
	# evento/variante não tem o que dizer aqui — o que o convidado precisa
	# saber é que ele vai assistir.
	if TeachingRoomScript.local_is_learner():
		# `accepted` continua valendo: se o convidado é veterano, ele ainda tem
		# que topar o handicap no aviso NOVO JOGADOR antes de o COMEÇAR acender.
		_mode(TeachingRoomScript.room_note())
		_host_status(prefix)
		NetManager.send_room_note(TeachingRoomScript.room_note(), simplified, "")
		return
	if not simplified:
		mode_line = "Partida completa."
	elif not mixed:
		mode_line = "Sem evento · sem variante."
	elif accepted:
		mode_line = "Sem evento · sem variante · −%d de ouro pro veterano." % handicap
	elif mine_full:
		mode_line = "Responda o aviso pra começar."
	else:
		mode_line = "O outro jogador ainda não aceitou."
	_mode(mode_line)
	_host_status(prefix)
	# O convidado não tem como chegar nesta conta sozinho (ele só conhece o
	# próprio save), então ela vai pronta pra ele — é isto que faz o aviso
	# aparecer quando o veterano é quem ENTROU na sala.
	NetManager.send_room_note(mode_line, simplified, _modifier_csv(simplified or peer_first_match_coached))
	if mixed and mine_full and not _i_accept():
		_ask_new_player()

## A partida desta sala é a simplificada? Vale o MENOR dos dois lados — é esta
## resposta que viaja no payload (MatchConfig.run_full_systems) pros dois
## montarem a mesma partida.
func _simplified_for_match() -> bool:
	return not (Progression.events_unlocked() and peer_full)

## A minha resposta pra ESTA sala.
## ver docs/notas/ui__lobby_screen.md#i-accept
func _i_accept() -> bool:
	return local_accepted


func _modifier_csv(simplified: bool = false) -> String:
	if simplified or TeachingRoomScript.local_is_learner() or peer_first_match_coached:
		return ""
	return ",".join(PackedStringArray(selected_modifiers))

## Qual time leva o desconto de ouro (ver ProgressionTuning
## .veteran_gold_handicap). "" quando os dois estão no mesmo pé — aí não há
## veterano pra frear.
func _handicap_team() -> String:
	var mine_full: bool = Progression.events_unlocked()
	if mine_full == peer_full:
		return ""
	# O MEU time já foi escolhido em _on_start_pressed — e ele nem sempre é o
	# azul: na sala de aula quem simula (e leva o azul) é o novato.
	var mine: String = MatchConfig.online_local_team
	var theirs: String = "red" if mine == "blue" else "blue"
	return mine if mine_full else theirs

## ─── O AVISO NOVO JOGADOR ───
## Só o veterano chega aqui (ver _refresh_room_gate e _on_room_note_received).
func _ask_new_player() -> void:
	if prompt != null and is_instance_valid(prompt):
		return
	prompt = NewPlayerPromptScript.build(
		self, Progression.tuning.veteran_gold_handicap,
		_on_new_player_accepted, _on_new_player_refused)

func _close_prompt() -> void:
	if prompt != null and is_instance_valid(prompt):
		prompt.queue_free()
	prompt = null

func _on_new_player_accepted() -> void:
	prompt = null
	local_accepted = true
	AudioManager.play_ui("Sucesso")
	if NetManager.is_host:
		_refresh_room_gate()
	else:
		# Convidado: a decisão é minha, mas quem destrava o COMEÇAR é o host —
		# ele precisa saber que eu topei.
		NetManager.send_client_profile(Progression.events_unlocked(), true, MatchConfig.first_match_coached)
		_status("Aceito. Esperando o host.")

func _on_new_player_refused() -> void:
	prompt = null
	local_accepted = false
	if NetManager.is_host:
		_refresh_room_gate()
		_host_status("Você recusou. Saia com ← Voltar.")
	else:
		NetManager.send_client_profile(Progression.events_unlocked(), false, MatchConfig.first_match_coached)
		_status("Você recusou. O host não consegue começar.")

## ─────────────────────────── ENTRAR ───────────────────────────
func _on_connected_to_host() -> void:
	LobbyLayoutScript.set_room_state(ui, "pronto", false)
	LobbyLayoutScript.set_current_room(ui, current_room_title, "", false)
	_status("Conectado.")
	room_ready.reset()
	room_ready.paint(ui)
	# Manda o herói QUE ESTE JOGADOR escolheu na tela de seleção.
	# ver docs/notas/ui__lobby_screen.md#bloco-7
	_send_client_state()
	_announce_player_name()
	AudioManager.play_ui("EntrouJogador")

func _announce_player_name() -> void:
	NetManager.send_player_name(PlayerProfile.player_name)

func _on_remote_player_name_received(player_name: String) -> void:
	remote_player_name = player_name
	_update_player_names()

## Nome embaixo de cada herói: P1 é sempre o host.
func _update_player_names() -> void:
	var mine := PlayerProfile.player_name
	if NetManager.is_host:
		LobbyLayoutScript.set_player_names(ui, mine, remote_player_name)
	else:
		LobbyLayoutScript.set_player_names(ui, remote_player_name, mine)

func _on_connection_failed() -> void:
	LobbyLayoutScript.set_room_state(ui, "livre", false)
	_status("Não conectou. Confere o código.", STATUS_TTL)
	AudioManager.play_ui("Erro")

func _on_room_entry_rejected(reason: String) -> void:
	LobbyLayoutScript.set_room_state(ui, "livre", false)
	_status(reason, STATUS_TTL)
	AudioManager.play_ui("Erro")

func _on_disconnected() -> void:
	# O CONVIDADO saiu mas a MINHA sala continua de pé: o NetManager avisa
	# `disconnected` junto do peer_left, e isto fechava a sala do host
	# (2026-09-25). Quem cuida desse caso é _on_peer_left.
	if NetManager.is_host and NetManager.in_room():
		return
	room_ready.reset()
	remote_player_name = ""
	_update_player_names()
	opponent_hero_id = ""
	_update_hero_portraits()
	LobbyLayoutScript.set_room_state(ui, "livre", false)
	_set_code("")
	_status("Desconectado.", STATUS_TTL)

## ─────────────────────────── COMEÇAR ───────────────────────────
## HOST: apertou COMEÇAR. Trava os times e manda o payload; a troca de cena
## acontece pelos dois lados em _on_match_starting. O time do host é "blue",
## MENOS na sala de aula, onde quem simula (e leva o azul) é o novato — ver
## TeachingRoom.apply_sim_swap.
func _on_start_pressed() -> void:
	if not NetManager.is_host:
		return
	if not NetManager.has_remote_peer():
		_status("Ninguém na sala ainda.")
		return
	if not room_ready.both():
		return
	_status("Começando...")
	_set_start_enabled(false)
	# SALA DE AULA: quem simula é o NOVATO, mesmo quando foi o veterano que abriu
	# a sala (ver TeachingRoom.swaps_sim_roles). O time sai daí: azul é sempre o
	# lado de quem simula.
	var peer_is_learner: bool = peer_first_match_coached or not peer_full
	TeachingRoomScript.apply_sim_swap(peer_is_learner)
	MatchConfig.choose_online_map()
	# A decisão é do host e viaja no payload (ver MatchConfig.run_full_systems): as duas…
	# ver docs/notas/ui__lobby_screen.md#bloco-8
	MatchConfig.run_full_systems = not _simplified_for_match()
	# HANDICAP: só na sala MISTA, e sempre no lado do veterano (ver
	# _handicap_team, que lê o time já escolhido logo acima).
	MatchConfig.veteran_handicap_team = _handicap_team()
	# SALA DE AULA: carimba a partida como aula nos DOIS lados antes do payload.
	# O perfil antigo não trazia o bit "Primeira vez"; nesse caso, o progresso
	# ainda bloqueado (`peer_full == false`) é o fallback inequívoco de novato.
	TeachingRoomScript.stamp_on_start(peer_is_learner)
	MatchConfig.online_event_modifiers = selected_modifiers.duplicate()
	if not MatchConfig.run_full_systems or MatchConfig.teaching_match or MatchConfig.first_match_coached:
		MatchConfig.online_event_modifiers.clear()
	var payload: Dictionary = MatchConfig.net_payload()
	# A TROCA DE QUEM SIMULA viaja aqui: é a única pista que o outro aparelho
	# tem de que ele é quem vai simular esta partida.
	payload["swap"] = NetManager.sim_roles_swapped
	NetManager.start_match(payload)

## ─── PRONTO / EXPULSAR ─── ver lobby/room_ready.gd
func _on_ready_pressed() -> void:
	if not NetManager.has_remote_peer():
		return
	room_ready.toggle()
	room_ready.paint(ui)
	AudioManager.play_ui("Clique")
	if room_ready.mine and not room_ready.theirs:
		_waiting_status("Esperando o outro jogador.")
	_try_start.call_deferred()

func _on_peer_ready_changed(is_ready: bool) -> void:
	room_ready.theirs = is_ready
	room_ready.paint(ui)
	_try_start.call_deferred()

func _on_ready_cleared() -> void:
	room_ready.mine = false
	room_ready.paint(ui)
	_waiting_status("Partida mudou.")

## HOST: os dois prontos e o portão aberto = a partida sai (o último clique sela).
func _try_start() -> void:
	if NetManager.is_host and room_ready.both() and room_ready.gate_open and NetManager.has_remote_peer():
		_on_start_pressed()

func _on_kick_pressed() -> void:
	if not NetManager.is_host or not NetManager.has_remote_peer():
		return
	NetManager.kick_remote_peer()
	AudioManager.play_ui("Clique")
	_host_status("Jogador expulso.", STATUS_TTL)

## GM: cada toque manda GmGift.GIFT_STEP cristais pro outro lado.
func _on_gift_pressed() -> void:
	var sent: int = GmGiftScript.give()
	if sent > 0:
		AudioManager.play_ui("Clique")
		_waiting_status("Enviou +%d cristais." % sent, STATUS_TTL)

func _on_crystals_gifted(amount: int) -> void:
	var got: int = GmGiftScript.receive(amount)
	if got > 0:
		AudioManager.play_ui("Sucesso")
		_waiting_status("GANHOU %d CRISTAIS!" % got, STATUS_TTL)

func _waiting_status(text: String, ttl: float = 0.0) -> void:
	if NetManager.is_host:
		_host_status(text, ttl)
	else:
		_status(text, ttl)

## Disparado nos dois lados: no host localmente, no cliente via RPC.
func _on_match_starting(payload: Dictionary) -> void:
	if NetManager.is_spectator:
		RoomWatchScript.on_match_starting(self, payload)
		return
	# Prova visível (útil no celular, onde não dá pra ver o console): se esta
	# mensagem aparecer e a cena não trocar, o problema é carregar a cena da
	# partida, não a rede.
	_status("Partida começando...")
	MatchConfig.mode = MatchConfig.Mode.ONLINE
	MatchConfig.online_active = true
	# O DONO DA SALA já carimbou tudo em _on_start_pressed; o convidado recebe o
	# payload, inclusive a troca de quem simula ("swap", ver
	# TeachingRoom.swaps_sim_roles).
	if not NetManager.is_host:
		MatchConfig.apply_net_payload(payload)
		NetManager.sim_roles_swapped = bool(payload.get("swap", false))
	# O time sai de QUEM SIMULA, e não de quem abriu a sala: na aula o novato
	# simula (e é o azul) mesmo tendo entrado na sala do veterano.
	MatchConfig.online_local_team = "blue" if NetManager.sim_is_host() else "red"
	MatchLoad.abrir(get_tree())

## Botão CONTA. A porta por E-MAIL vem na frente: é a única que funciona em
## todo aparelho (o Google depende do Play Services da marca, e em 2026-09-22
## falhou nos dois celulares de teste, com erro diferente em cada um).
## ver docs/notas/account__doors.md#email
func _on_account_pressed() -> void:
	_close_prompt()
	if EmailPrompt.maybe_open(self, true) != null:
		return
	GooglePrompt.maybe_open(self, true)

## FILA RANQUEADA: antes da fila, a escolha de herói de novo (pedido dele em
## 2026-09-29) — mesma janela do botão HERÓI, com JOGAR RANQUEADA no lugar do
## ESCOLHER. Só o JOGAR RANQUEADA leva pra tela de procurar.
## DESLIGADO em 2026-09-29 ("deixe desligada por enquanto"): com a chave em
## false a RANQUEADA vai direto pra fila, como antes.
const RANKED_PICKS_HERO := false
func _on_ranked_pressed() -> void:
	_close_prompt()
	# CONVIDADO NÃO ENTRA NA RANQUEADA (ver Account.is_registered). Em vez de
	# um "não pode" seco, abre a porta que resolve: a tela de conta.
	if not Account.is_registered():
		_status("RANQUEADA PRECISA DE CONTA")
		if EmailPrompt.maybe_open(self, true) == null:
			GooglePrompt.maybe_open(self, true)
		return
	if not RANKED_PICKS_HERO:
		_enter_ranked_queue()
		return
	if room_dialog != null and is_instance_valid(room_dialog):
		return
	room_dialog = HeroPickerScript.open(self, func(): pass, "JOGAR RANQUEADA", _enter_ranked_queue)

func _enter_ranked_queue() -> void:
	NetManager.stop()  # larga qualquer sala de amigo antes de entrar na fila
	get_tree().change_scene_to_file("res://scenes/ui/Ranked.tscn")

## SALA DE AMIGO: troca o cartaz da fila pela lista de salas, na mesma tela.
## ver docs/notas/ui__lobby__lobby_sections.md#cabecalho
func _on_friend_pressed() -> void:
	_close_prompt()
	LobbySections.set_view(ui, LobbySections.AMIGO)
	_refresh_room_list()

## E a porta de volta pra fila.
func _on_fila_pressed() -> void:
	_close_prompt()
	LobbySections.set_view(ui, LobbySections.FILA)

## O cartaz da ranqueada acompanha o que o jogador fez (partida, conta nova).
func _refresh_ranked_banner() -> void:
	RankedBannerScript.refresh(ui)

## Tela da TEMPORADA: prazo, prêmio pelo pico e top 3.
func _on_season_pressed() -> void:
	_close_prompt()
	get_tree().change_scene_to_file("res://scenes/ui/Season.tscn")

## Só aparece sem sala aberta (ver lobby_layout.set_room_state).
func _on_ranking_pressed() -> void:
	_close_prompt()
	get_tree().change_scene_to_file("res://scenes/ui/Ranking.tscn")

## VOLTAR desce UMA camada por vez (2026-09-22, queixa dele: da sala de amigo
## ele caía direto na tela inicial). Sala aberta -> lista de salas -> fila ->
## tela inicial. ver docs/notas/ui__lobby_screen.md#voltar-em-camadas
func _on_back_pressed() -> void:
	_close_prompt()
	if not LobbySections.sala_livre(ui) or NetManager.has_remote_peer():
		_leave_room()
		return
	if LobbySections.view(ui) == LobbySections.AMIGO:
		LobbySections.set_view(ui, LobbySections.FILA)
		return
	NetManager.stop()
	MatchConfig.online_active = false
	get_tree().change_scene_to_file("res://scenes/ui/Title.tscn")

## Larga a sala mas FICA na tela, do lado do amigo, com a lista atualizada.
func _leave_room() -> void:
	NetManager.stop()
	room_ready.reset()
	remote_player_name = ""
	_update_player_names()
	opponent_hero_id = ""
	_update_hero_portraits()
	_set_code("")
	LobbyLayoutScript.set_room_state(ui, "livre", false)
	LobbySections.set_view(ui, LobbySections.AMIGO)
	_status("Saiu da sala.", STATUS_TTL)
	_refresh_room_list()

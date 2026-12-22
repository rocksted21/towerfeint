extends Node
## NetManager — camada de rede pública. Por baixo usa o RELAY próprio via
## WebSocket (ver scripts/net_relay/relay_connection.gd e relay/ na raiz do
## repositório); pro resto do jogo continua sendo a mesma API de sempre
## (host/join/peer_joined/send_order/send_snapshot...), então
## arcane_feint_match.gd e net_match.gd não precisaram mudar nada.
## ver docs/notas/net__NetManager.md#cabecalho

signal hosting_started(port: int)   # port sempre 0 aqui (não existe mais LAN/IP); mantido pela assinatura antiga
signal hosting_failed(error: int)
signal connected_to_host
signal connection_failed
signal disconnected
signal peer_joined(id: int)
signal peer_left(id: int)
## O host apertou "comecar". payload = MatchConfig.net_payload(). Disparado nos
## DOIS lados (local no host; via RPC no cliente). O Lobby aplica o payload e
## troca de cena.
signal match_starting(payload: Dictionary)
## HOST recebeu uma ordem do cliente (o "red"). Ver arcane_feint_match.
signal order_received(order: Dictionary)
## CLIENTE recebeu um retrato do tabuleiro do host.
signal snapshot_received(snapshot: Dictionary)
## HOST recebeu a confirmação de que o cliente APLICOU o retrato de número `seq` (ver…
## ver docs/notas/net__NetManager.md#snapshot-ack-received
signal snapshot_ack_received(seq: int)
## QUALQUER UM DOS DOIS lados abriu ou fechou o menu de opções durante a partida (ver…
## ver docs/notas/net__NetManager.md#peer-pause-changed
signal peer_pause_changed(paused: bool)
## HOST escolheu a música que está tocando agora.
## ver docs/notas/net__NetManager.md#music-received
signal music_received(track_name: String, index: int)
## O OUTRO lado escolheu algo na tela de fim de partida: "rematch" (quer
## revanche), "hero_select" (vai trocar de personagem — arrasta os dois pra
## tela de seleção) ou "quit" (saiu). Ver scripts/net/net_endgame.gd.
signal endgame_received(choice: String)
## CLIENTE avisou o host qual herói ELE escolheu (na tela de seleção, antes do lobby).
## ver docs/notas/net__NetManager.md#client-hero-received
signal client_hero_received(hero_id: String, ultimate_index: int)
## HOST avisou o cliente qual herói ELE escolheu — pro retrato do oponente na sala…
## ver docs/notas/net__NetManager.md#host-hero-received
signal host_hero_received(hero_id: String, ultimate_index: int)
## CLIENTE avisou o host se JÁ DESTRAVOU o evento da abertura (turno zero).
## ver docs/notas/net__NetManager.md#client-profile-received
signal client_profile_received(events_unlocked: bool, accepts_beginners: bool, first_match_coached: bool)
## O outro jogador informou o nome para a sala atual.
signal player_name_received(player_name: String)
## RANQUEADA: o outro jogador informou quantos pontos ele tem. É o que faz a
## vitória contra alguém mais forte pagar mais. ver docs/notas/ranking__ranking.md#forca-do-rival
signal ranked_profile_received(points: int)
## HOST contou ao cliente em que pé a SALA está: se a partida vai ter evento e, quando…
## ver docs/notas/net__NetManager.md#room-note-received
signal room_note_received(text: String, events_enabled: bool, modifiers_csv: String)
## Um emote cosmético recebido do outro jogador (ID do EmoteCatalog).
signal emote_received(emote_id: String)
## O OUTRO lado terminou de carregar a partida e já está esperando na tela de
## loading (ver scripts/ui/loading/loading_peer_gate.gd).
signal peer_loading_ready

## FILA RANQUEADA: estou na fila do servidor esperando alguém.
signal queue_waiting
## FILA RANQUEADA: o servidor juntou o par; já estou indo pra sala dele.
signal queue_matched(as_host: bool)

## SALA DE AMIGO: o outro lado marcou/desmarcou PRONTO (ver lobby/room_ready.gd).
signal peer_ready_changed(is_ready: bool)
## O outro lado mudou a partida (herói/evento): o MEU pronto caiu.
signal ready_cleared
## A conta GM mandou cristais (ver lobby/gm_gift.gd).
signal crystals_gifted(amount: int)
## O outro jogador me CUTUCOU na sala (ver lobby/room_nudge.gd).
signal nudged

## A lista pública mudou; cada item tem code, title, locked e ocupação.
signal room_list_changed(rooms: Array)
## O host recusou a entrada desta sala antes de a partida começar.
signal room_entry_rejected(reason: String)

## PLATEIA (2026-09-25, ver net_spectators.gd): a lista da sala mudou (nomes,
## heróis, quem assiste, partida no ar). Chega pra todo mundo da sala.
signal roster_changed(roster: Dictionary)
## PLATEIA: o dono da sala me aceitou (senha conferida).
signal watch_started
## PLATEIA: acabou (sala fechou, fui expulso, caí, senha errada).
signal watch_ended(reason: String)
## TORCIDA: alguém da plateia reagiu (o dono já conferiu o teto por virada).
signal watch_reaction(spectator_id: int, reaction_id: String)

var is_host := false
## QUEM ABRIU A SALA nem sempre é quem SIMULA a partida. Na partida de ensino
## quem simula é o NOVATO — o congelamento das lições roda no match_loop de
## quem simula, e o outro lado é thin-client (ver teaching_room.gd e
## scripts/ui/first_match/opponent_coach.gd). Como agora é o VETERANO que abre
## a sala e espera o novato entrar, os dois papéis se separaram:
##   • `is_host`      = dono da sala no relay (lobby, senha, lista, payload);
##   • `sim_is_host()` = quem manda na PARTIDA (ordens, retratos, música).
## Fora da aula os dois são a mesma coisa, e nada muda.
var sim_roles_swapped := false
## id (na sala do relay) do OUTRO jogador. 0 = ninguém ainda.
var remote_peer_id := 0
## CLIENTE: true enquanto ele está DENTRO de uma sala. Existe porque
## `remote_peer_id` nunca é preenchido do lado do convidado — ver
## has_remote_peer() pro caso inteiro. Sempre false no host (lá o id vale).
var client_in_room := false
## O outro lado já apertou JOGAR na tela de personagens pós-partida?
## ver docs/notas/net__NetManager.md#post-match-peer-ready
var post_match_peer_ready := false
## Último herói/ultimate que o CONVIDADO anunciou (mesmo trinco, ver
## _rx_client_hero). "" = nada anunciado nesta sala ainda.
var post_match_peer_hero_id := ""
var post_match_peer_ultimate_index := 0
## Senha não viaja para a lista pública nem fica em save. Só vive durante a
## criação/entrada desta sala e libera o segundo jogador antes do lobby.
var _room_password := ""
var _joining_password := ""
var _remote_peer_verified := false
var _remote_profile_received := false
var room_accepts_novices := true
## O convidado selecionou PRIMEIRA VEZ nesta sessão. Isto determina o lado da
## guia; não é a mesma coisa que ter eventos ainda bloqueados.
var remote_peer_first_match_coached := false
## SKIN DE HERÓI do outro lado (2026-09-25): `remote_hero_skin` vale pro
## herói `remote_skin_hero`. Chega junto do herói (MSG_CLIENT_HERO/HOST_HERO)
## e no payload do COMEÇAR. ver docs/notas/net__NetManager.md#remote-hero-skin
var remote_skin_hero := ""
var remote_hero_skin := ""
## O outro aparelho roda no NAVEGADOR? (2026-09-24, ver TeachingRoom.swaps_sim_roles)
var remote_peer_is_web := false

## Estou nesta sala como PLATEIA (ver watch()). Plateia nunca manda nada de
## jogo — a trava é o _send. Só stop() desliga.
## ver docs/notas/net__net_spectators.md#is-spectator
var is_spectator := false
## Nome que o outro jogador anunciou (o dono põe na lista da plateia).
var remote_player_name := ""
## A plateia da sala (lista, atraso de quem assiste) — ver net_spectators.gd.
var spectators: Node
var _watch_host_id := 0
var _watch_accepted := false
var _watch_over := false

## O outro lado já avisou que terminou o loading DESTA partida? Trinco (e não
## só o sinal) porque o aviso pode chegar antes de a tela de loading nascer
## aqui — quem chega primeiro varia com a velocidade do aparelho. Zerado no
## começo de cada partida, nos dois lados.
var peer_loading_ready_latched := false

## DIAGNÓSTICO: tamanho (em bytes, já com gzip) do último retrato que saiu…
## ver docs/notas/net__NetManager.md#last-snapshot-bytes
var last_snapshot_bytes := 0

## Toggles de log — ver res://tuning/net_match_tuning.tres (Inspector).
const TUNING: NetMatchTuning = preload("res://tuning/net_match_tuning.tres")
const RELAY_TUNING = preload("res://tuning/net_relay_tuning.tres")
const RelayConnection = preload("res://scripts/net_relay/relay_connection.gd")
const NetSpectators = preload("res://scripts/net/net_spectators.gd")

## TIPOS DE MENSAGEM do jogo (byte que abre o corpo de cada quadro). O relay
## não lê isto — só repassa. Ver _send/_on_frame.
const MSG_MATCH_START := 1
const MSG_ORDER := 2
const MSG_SNAPSHOT := 3
const MSG_SNAPSHOT_ACK := 4
const MSG_LOADING_READY := 5
const MSG_PAUSE_STATE := 6
const MSG_MUSIC := 7
const MSG_ENDGAME := 8
const MSG_CLIENT_HERO := 9
const MSG_CLIENT_PROFILE := 10
const MSG_PLAYER_NAME := 11
const MSG_RANKED_PROFILE := 12
const MSG_ROOM_NOTE := 13
const MSG_ROOM_PASSWORD := 14
const MSG_ROOM_PASSWORD_RESULT := 15
const MSG_ROOM_ENTRY_RESULT := 16
const MSG_EMOTE := 17
const MSG_HOST_HERO := 18
const MSG_READY := 19
const MSG_READY_CLEAR := 20
const MSG_GIFT_CRYSTALS := 21
const MSG_NUDGE := 22
## PLATEIA (ver net_spectators.gd): apresentação (senha+nome), lista da sala,
## retrato da plateia e pedido de tabuleiro inteiro.
const MSG_WATCH_HELLO := 23
const MSG_ROSTER := 24
const MSG_WATCH_SNAPSHOT := 25
const MSG_WATCH_KEYFRAME := 26
## TORCIDA: plateia escolhe lado / manda reação (pro dono); dono espalha a reação.
const MSG_WATCH_CHEER := 27
const MSG_WATCH_REACT := 28
const MSG_WATCH_REACT_SHOW := 29
## O que a plateia pode mandar (o resto o _send segura).
const _WATCH_SENDABLE := [MSG_WATCH_HELLO, MSG_WATCH_KEYFRAME, MSG_WATCH_CHEER, MSG_WATCH_REACT]

## PAREAMENTO em curso: no balcão o papel (host/cliente) só se conhece ao
## entrar na sala, então `is_host` é preenchido lá, não aqui.
var _queueing := false

var _relay: RelayConnection

func _ready() -> void:
	_relay = RelayConnection.new()
	_relay.name = "RelayConnection"
	add_child(_relay)
	_relay.connected_as_host.connect(_on_connected_as_host)
	_relay.connected_as_client.connect(_on_connected_as_client)
	_relay.join_failed.connect(_on_join_failed)
	_relay.peer_joined.connect(_on_relay_peer_joined)
	_relay.peer_left.connect(_on_peer_left)
	_relay.frame_received.connect(_on_frame)
	_relay.room_list_changed.connect(func(rooms: Array): room_list_changed.emit(rooms))
	_relay.queue_waiting.connect(func(): queue_waiting.emit())
	_relay.queue_matched.connect(_on_queue_matched)
	_relay.spectator_left.connect(func(id: int): spectators.forget(id))
	spectators = NetSpectators.new()
	spectators.name = "Spectators"
	add_child(spectators)
	spectators.setup(self, _send)
	# A rede não pode parar quando a ÁRVORE para (menu de opções — ver…
	# ver docs/notas/net__NetManager.md#bloco-10
	process_mode = Node.PROCESS_MODE_ALWAYS

## Estou numa sala COM o outro jogador dentro?
## ver docs/notas/net__NetManager.md#has-remote-peer
func has_remote_peer() -> bool:
	# A VERDADE É O SOCKET, não o trinco. Sem esta pergunta, uma sessão que
	# morreu sem passar por stop() deixava os trincos ligados e o lobby nascia
	# em "NA SALA" — com HOSPEDAR e ENTRAR DESABILITADOS, o clique não fazia
	# nada e nem som saía. ver docs/notas/net__NetManager.md#has-remote-peer
	if not _relay.in_room():
		remote_peer_id = 0
		client_in_room = false
		return false
	return (remote_peer_id != 0 and _remote_peer_verified and _remote_profile_received) if is_host else client_in_room

## Cria a sala com esse código (host). Se room_code vier vazio, gera um PIN de
## 6 dígitos — quem hospeda manda esse código pro amigo digitar em join().
func host(room_title: String = "", room_password: String = "", room_code: String = "", accepts_novices: bool = true) -> String:
	if room_code.is_empty():
		room_code = str(randi() % 1000000).pad_zeros(6)
	_queueing = false
	_reset_watch()
	is_host = true
	sim_roles_swapped = false
	remote_peer_id = 0
	client_in_room = false
	_remote_peer_verified = false
	_remote_profile_received = false
	remote_peer_first_match_coached = false
	remote_peer_is_web = false
	room_accepts_novices = accepts_novices
	_clear_remote_skin()
	_room_password = _password_fingerprint(room_password, room_code)
	var title := room_title.strip_edges().substr(0, 24)
	if title.is_empty():
		title = "Sala de duelo"
	# `true` = eu sou quem ABRE a sala (só o host cria — ver RelayConnection.join_room).
	_relay.join_room(room_code, true, {
		"title": title,
		"host_name": PlayerProfile.player_name,
		"locked": not _room_password.is_empty(),
		"novices": room_accepts_novices,
		"build": "arcane-feint",
	})
	return room_code

## Entra na sala com esse código (convidado). Código vem de quem hospedou.
func join(room_code: String, room_password: String = "") -> bool:
	if room_code.strip_edges().is_empty():
		connection_failed.emit()
		return false
	_queueing = false
	_reset_watch()
	is_host = false
	sim_roles_swapped = false
	remote_peer_id = 0
	client_in_room = false
	_remote_peer_verified = false
	_remote_profile_received = false
	remote_peer_first_match_coached = false
	remote_peer_is_web = false
	_clear_remote_skin()
	_joining_password = _password_fingerprint(room_password, room_code.strip_edges())
	_relay.join_room(room_code.strip_edges(), false)
	return true

## PLATEIA: entra numa sala (cheia ou em partida) só pra assistir. A senha,
## quando tem, é conferida pelo dono da sala (MSG_WATCH_HELLO).
## ver docs/notas/net__net_spectators.md#watch
func watch(room_code: String, room_password: String = "") -> bool:
	var code := room_code.strip_edges()
	if code.is_empty():
		return false
	stop()
	is_spectator = true
	_joining_password = _password_fingerprint(room_password, code)
	_relay.watch_room(code)
	return true

## PLATEIA: o dono da sala já me aceitou (senha conferida)?
func watch_accepted() -> bool:
	return is_spectator and _watch_accepted

## PLATEIA: a sessão de assistir acabou. `is_spectator` fica até o stop() da
## tela — assim nada de jogo sai daqui no meio da volta.
func _end_watch(reason: String) -> void:
	if _watch_over:
		return
	_watch_over = true
	spectators.reset()
	_relay.leave()
	watch_ended.emit(reason)

func _reset_watch() -> void:
	is_spectator = false
	remote_player_name = ""
	_watch_host_id = 0
	_watch_accepted = false
	_watch_over = false
	if spectators != null:
		spectators.reset()

## FILA RANQUEADA: entra na fila do SERVIDOR. Ele junta dois e devolve uma
## sala nova só deles (_on_queue_matched): quem esperava abre, o outro entra.
## O resultado usa os sinais de sempre (hosting_started / connected_to_host).
## ver docs/notas/net__matchmaking.md#fila-no-servidor
func enter_queue(timeout: float) -> void:
	_reset_watch()
	_queueing = true
	is_host = false
	sim_roles_swapped = false
	remote_peer_id = 0
	client_in_room = false
	_remote_peer_verified = false
	_remote_profile_received = false
	remote_peer_first_match_coached = false
	remote_peer_is_web = false
	room_accepts_novices = true
	_room_password = ""
	_joining_password = ""
	_clear_remote_skin()
	_relay.queue_lobby(timeout)

## O servidor juntou o par: vai pra sala nova. `mm` tira a sala da vitrine de
## salas de amigo.
func _on_queue_matched(code: String, as_host: bool) -> void:
	if not _queueing:
		return
	_queueing = false
	is_host = as_host
	queue_matched.emit(as_host)
	if as_host:
		_relay.join_room(code, true, {
			"title": "Ranqueada",
			"host_name": PlayerProfile.player_name,
			"locked": false,
			"novices": true,
			"build": "arcane-feint",
			"mm": "1",
		})
	else:
		_relay.join_room(code, false)

## A MINHA conexão caiu dentro da sala (e não o rival que saiu)?
func local_link_lost() -> bool:
	return _relay != null and _relay.dropped_code != 0

func local_drop_code() -> int:
	return _relay.dropped_code if _relay != null else 0

## Diagnóstico pra tela (ver RelayConnection.status_label).
func connection_label() -> String:
	# ver docs/notas/net__matchmaking.md#rede-fora
	if _relay == null:
		return "REDE FORA"
	return _relay.status_label()

func stop() -> void:
	_relay.leave()
	_reset_watch()
	_queueing = false
	is_host = false
	sim_roles_swapped = false
	remote_peer_id = 0
	client_in_room = false
	post_match_peer_ready = false
	post_match_peer_hero_id = ""
	peer_loading_ready_latched = false
	_room_password = ""
	_joining_password = ""
	_remote_peer_verified = false
	_remote_profile_received = false
	remote_peer_first_match_coached = false
	remote_peer_is_web = false
	_clear_remote_skin()

## Atualiza a vitrine de salas sem entrar em nenhuma delas.
func refresh_room_list() -> void:
	_relay.refresh_room_list()

## Host: recusa um convidado antes de ele poder iniciar a partida.
func reject_remote_peer(reason: String) -> void:
	if not is_host or remote_peer_id == 0:
		return
	_remote_peer_verified = false
	_remote_profile_received = false
	_send(MSG_ROOM_ENTRY_RESULT, [reason])

## Host: EXPULSAR. O convidado recebe o motivo e sai (_rx_room_entry_result);
## o relay novo também derruba o socket dele, pro caso de o aparelho travar.
func kick_remote_peer() -> void:
	if not is_host or remote_peer_id == 0:
		return
	var id := remote_peer_id
	reject_remote_peer("Você foi expulso.")
	_relay.kick(id)

## O socket da sala ainda está aberto (mesmo sem ninguém do outro lado)?
func in_room() -> bool:
	return _relay.in_room()

## PRONTO da sala de amigo. O host só começa com os dois prontos.
func send_ready(is_ready: bool) -> void:
	_send_lobby(MSG_READY, [is_ready])

## "Mudei a partida": o pronto do outro lado cai.
func clear_peer_ready() -> void:
	_send_lobby(MSG_READY_CLEAR, [])

## GM -> outro lado: presente de cristais (quem pode é o lobby/gm_gift.gd).
func send_gift_crystals(amount: int) -> void:
	_send_lobby(MSG_GIFT_CRYSTALS, [amount])

## CUTUCAR o outro jogador da sala.
func send_nudge() -> void:
	_send_lobby(MSG_NUDGE, [])

## Mensagem de sala pro outro lado: host só com convidado já conferido,
## convidado só depois de liberado pela senha.
func _send_lobby(kind: int, args: Array) -> void:
	if is_host:
		if remote_peer_id != 0 and _remote_peer_verified:
			_send(kind, args)
	elif client_in_room:
		_send(kind, args, RelayConnection.TARGET_MASTER)

## Eu sou quem SIMULA a partida? Ver `sim_roles_swapped` lá em cima.
func sim_is_host() -> bool:
	return is_host != sim_roles_swapped

## Tem alguém do outro lado pra receber? Só o dono da sala conhece o id do
## outro; o convidado sabe apenas que entrou. Quem simula pode ser qualquer um
## dos dois (ver sim_roles_swapped), então a pergunta vale pelos dois caminhos.
func _peer_reachable() -> bool:
	return remote_peer_id != 0 or client_in_room

# ─────────────────────────── inicio da partida ───────────────────────────

## HOST: manda as escolhas pro cliente e dispara match_starting nos dois lados.
func start_match(payload: Dictionary) -> void:
	if not is_host or remote_peer_id == 0:
		return
	post_match_peer_ready = false
	peer_loading_ready_latched = false
	# Meu herói é o azul, menos quando a aula/navegador trocou quem simula.
	var mine := str(MatchConfig.ai_hero if sim_roles_swapped else MatchConfig.player_hero)
	payload["host_skin"] = [mine, _my_skin(mine)]
	match_starting.emit(payload)
	_send(MSG_MATCH_START, [payload])
	# PLATEIA: quem chegar no meio carrega esta partida (lista da sala) e a
	# vitrine mostra "em partida".
	spectators.set_live(payload)
	_relay.set_room_property("playing", true)

## DONO: a partida acabou (fim de jogo ou saí da cena): plateia nova não entra
## mais nela. ver docs/notas/net__net_spectators.md#note-match-over
func note_match_over() -> void:
	if not is_host or spectators.live_payload.is_empty():
		return
	spectators.set_live({})
	_relay.set_room_property("playing", false)

func _rx_match_start(payload: Dictionary) -> void:
	if is_host:
		return
	var host_skin = payload.get("host_skin", [])
	if host_skin is Array and host_skin.size() >= 2:
		_set_remote_skin(str(host_skin[0]), str(host_skin[1]))
	post_match_peer_ready = false
	peer_loading_ready_latched = false
	match_starting.emit(payload)

# ──────────────────────────── durante a partida ───────────────────────────

## CLIENTE: manda uma ordem do "red" pro host resolver.
## ver docs/notas/net__NetManager.md#send-order
func send_order(order: Dictionary) -> void:
	if sim_is_host():
		return
	# TARGET_PLAYERS (os outros jogadores) e não TARGET_MASTER: quem simula pode
	# NÃO ser o dono da sala — ver sim_roles_swapped. A plateia não precisa.
	_send(MSG_ORDER, [order], RelayConnection.TARGET_PLAYERS)

func _rx_order(order: Dictionary) -> void:
	if not sim_is_host():
		return
	order_received.emit(order)

## HOST: manda um retrato do tabuleiro pro cliente. Frequente e descartavel.
func send_snapshot(snapshot: Dictionary) -> void:
	if not sim_is_host() or not _peer_reachable():
		return
	# Só pros jogadores: a plateia tem retrato próprio (send_watch_snapshot).
	last_snapshot_bytes = _send(MSG_SNAPSHOT, [snapshot], RelayConnection.TARGET_PLAYERS)

## QUEM SIMULA: retrato da PLATEIA (sem segredo, ritmo próprio — ver
## net_spectator_stream.gd). Sem ninguém assistindo, não sai nada.
func send_watch_snapshot(packet: Dictionary) -> void:
	if not sim_is_host() or not has_watchers():
		return
	_send(MSG_WATCH_SNAPSHOT, [packet], RelayConnection.TARGET_SPECTATORS)

## Tem plateia nesta sala? (o relay conta; vale pros dois jogadores)
func has_watchers() -> bool:
	return not is_spectator and _relay.in_room() and not _relay.spectator_ids.is_empty()

## QUEM SIMULA: alguém da plateia pediu o tabuleiro inteiro?
func watch_keyframe_pending() -> bool:
	return spectators.keyframe_wanted

func clear_watch_keyframe() -> void:
	spectators.keyframe_wanted = false

## PLATEIA: pede o tabuleiro inteiro (entrou agora ou perdeu o fio).
func request_watch_keyframe() -> void:
	if is_spectator and _relay.in_room():
		spectators.ask_keyframe()

## PLATEIA: torce pro dono da sala ("p1"), pro convidado ("p2") ou ninguém ("").
func send_watch_cheer(side: String) -> void:
	if watch_accepted():
		spectators.my_side = side
		_send(MSG_WATCH_CHEER, [side], RelayConnection.TARGET_MASTER)

## PLATEIA: reação num lance (o dono confere o teto e espalha).
func send_watch_react(reaction_id: String) -> void:
	if watch_accepted():
		_send(MSG_WATCH_REACT, [reaction_id], RelayConnection.TARGET_MASTER)

## Pedido de tabuleiro inteiro chegou: quem simula atende; o dono que não
## simula (aula) repassa pro outro jogador.
func _want_watch_keyframe() -> void:
	if sim_is_host():
		spectators.keyframe_wanted = true
	elif is_host:
		_send(MSG_WATCH_KEYFRAME, [], RelayConnection.TARGET_PLAYERS)

func _rx_snapshot(snapshot: Dictionary) -> void:
	if sim_is_host():
		return
	snapshot_received.emit(snapshot)

## CLIENTE: "apliquei o retrato `seq`". Um int, sem compressão — é a mensagem
## mais frequente do jogo depois do próprio retrato, e ela precisa ser barata.
## Mesmo alvo de send_order (quem simula pode não ser o dono da sala).
func send_snapshot_ack(seq: int) -> void:
	if sim_is_host():
		return
	_send(MSG_SNAPSHOT_ACK, [seq], RelayConnection.TARGET_PLAYERS)

func _rx_snapshot_ack(seq: int) -> void:
	if not sim_is_host():
		return
	snapshot_ack_received.emit(int(seq))

## "TERMINEI DE CARREGAR" (ver LoadingPeerGate). Rara e reliable, como as
## outras mensagens de fronteira — a partida inteira espera por ela.
func send_loading_ready() -> void:
	if is_host:
		if remote_peer_id == 0:
			return
		_send(MSG_LOADING_READY, [])
	else:
		_send(MSG_LOADING_READY, [], RelayConnection.TARGET_MASTER)

func _rx_loading_ready() -> void:
	peer_loading_ready_latched = true
	peer_loading_ready.emit()

## Avisa o OUTRO lado que o menu de opções abriu/fechou aqui (ver options_screen.gd).
## ver docs/notas/net__NetManager.md#send-pause-state
func send_pause_state(paused: bool) -> void:
	if TUNING.debug_log_pause:
		print("[net_pause] ENVIANDO pause=%s (sou %s, peer=%d)" % [str(paused), "host" if is_host else "cliente", remote_peer_id])
	if is_host:
		if remote_peer_id == 0:
			return
		_send(MSG_PAUSE_STATE, [paused])
	else:
		_send(MSG_PAUSE_STATE, [paused], RelayConnection.TARGET_MASTER)

func _rx_pause_state(paused: bool) -> void:
	# Log do lado de QUEM RECEBE — é a peça que faltava pra fechar o caso "o cliente…
	# ver docs/notas/net__NetManager.md#bloco-14
	if TUNING.debug_log_pause:
		print("[net_pause] RECEBIDO pause=%s (sou %s) t=%d" % [str(paused), "host" if is_host else "cliente", Time.get_ticks_msec()])
	peer_pause_changed.emit(paused)

## HOST: avisa o cliente qual música está tocando agora (contexto + posição na…
## ver docs/notas/net__NetManager.md#send-music
func send_music(track_name: String, index: int) -> void:
	if not sim_is_host() or not _peer_reachable():
		return
	_send(MSG_MUSIC, [track_name, index])

func _rx_music(track_name: String, index: int) -> void:
	if sim_is_host():
		return
	music_received.emit(track_name, index)

## Manda a escolha de fim de partida pro OUTRO lado.
## ver docs/notas/net__NetManager.md#send-endgame
func send_endgame(choice: String) -> void:
	if is_host:
		if remote_peer_id == 0:
			return
		_send(MSG_ENDGAME, [choice])
	else:
		_send(MSG_ENDGAME, [choice], RelayConnection.TARGET_MASTER)

func _rx_endgame(choice: String) -> void:
	# TRINCO do "ready" pós-partida (2026-09-05).
	# ver docs/notas/net__NetManager.md#bloco-17
	if choice == "ready":
		post_match_peer_ready = true
	elif choice == "quit":
		post_match_peer_ready = false
	endgame_received.emit(choice)

## CLIENTE: diz ao host qual herói (e qual golpe de ultimate dele) escolheu.
## ver docs/notas/net__NetManager.md#send-client-hero
func send_client_hero(hero_id: String, ultimate_index: int) -> void:
	if is_host:
		return
	_send(MSG_CLIENT_HERO, [hero_id, ultimate_index, _my_skin(hero_id)], RelayConnection.TARGET_MASTER)

func _rx_client_hero(hero_id: String, ultimate_index: int) -> void:
	if not is_host:
		return
	# Mesmo trinco do "ready" logo acima, e pelo mesmo motivo: no recomeço pós-partida o…
	# ver docs/notas/net__NetManager.md#bloco-19
	post_match_peer_hero_id = hero_id
	post_match_peer_ultimate_index = ultimate_index
	spectators.queue_roster()
	client_hero_received.emit(hero_id, ultimate_index)

## CLIENTE: diz ao host em que pé está a metaprogressão dele.
## ver docs/notas/net__NetManager.md#send-client-profile
func send_client_profile(events_unlocked: bool, accepts_beginners: bool, first_match_coached: bool = false) -> void:
	if is_host:
		return
	# 4º campo: rodo no navegador? O host usa pra decidir quem simula (o
	# navegador como cliente fica lento demais). Versão velha manda só 3.
	_send(MSG_CLIENT_PROFILE, [events_unlocked, accepts_beginners, first_match_coached, OS.has_feature("web")], RelayConnection.TARGET_MASTER)

func _rx_client_profile(events_unlocked: bool, accepts_beginners: bool, first_match_coached: bool = false) -> void:
	if not is_host:
		return
	_remote_profile_received = true
	remote_peer_first_match_coached = first_match_coached
	client_profile_received.emit(events_unlocked, accepts_beginners, first_match_coached)

## Envia meu nome ao outro jogador enquanto estamos no lobby.
func send_player_name(player_name: String) -> void:
	var clean_name := player_name.strip_edges().substr(0, PlayerProfile.NAME_MAX_LENGTH)
	if clean_name.is_empty():
		return
	if is_host:
		if remote_peer_id == 0 or not _remote_peer_verified:
			return
		_send(MSG_PLAYER_NAME, [clean_name])
	elif client_in_room:
		_send(MSG_PLAYER_NAME, [clean_name], RelayConnection.TARGET_MASTER)

## RANQUEADA: conta ao rival quantos pontos eu tenho. Os dois mandam ao parear.
func send_ranked_profile(value: int) -> void:
	if is_host:
		if remote_peer_id == 0 or not _remote_peer_verified:
			return
		_send(MSG_RANKED_PROFILE, [value])
	elif client_in_room:
		_send(MSG_RANKED_PROFILE, [value], RelayConnection.TARGET_MASTER)

func _rx_ranked_profile(value: int) -> void:
	ranked_profile_received.emit(value)

## Atualiza o nome público da sala atual quando o anfitrião muda o cadastro.
func update_room_host_name(player_name: String) -> void:
	if not is_host or not _relay.in_room():
		return
	var clean_name := player_name.strip_edges().substr(0, PlayerProfile.NAME_MAX_LENGTH)
	if not clean_name.is_empty():
		_relay.set_room_property("host_name", clean_name)
		spectators.queue_roster()

func _rx_player_name(player_name: String) -> void:
	if is_host and (remote_peer_id == 0 or not _remote_peer_verified):
		return
	var clean_name := player_name.strip_edges().substr(0, PlayerProfile.NAME_MAX_LENGTH)
	if not clean_name.is_empty():
		remote_player_name = clean_name
		spectators.queue_roster()
		player_name_received.emit(clean_name)

## HOST -> CLIENTE: a linha de estado da sala (ver room_note_received). Rara e
## reliable, igual às outras mensagens de lobby.
func send_room_note(text: String, events_enabled: bool, modifiers_csv: String = "") -> void:
	if not is_host or remote_peer_id == 0:
		return
	_send(MSG_ROOM_NOTE, [text, events_enabled, modifiers_csv])

## HOST -> CLIENTE: qual herói (e ultimate) o host escolheu — o convidado não…
## ver docs/notas/net__NetManager.md#send-host-hero
func send_host_hero(hero_id: String, ultimate_index: int) -> void:
	if not is_host or remote_peer_id == 0:
		return
	spectators.queue_roster()
	_send(MSG_HOST_HERO, [hero_id, ultimate_index, _my_skin(hero_id)])

func _rx_host_hero(hero_id: String, ultimate_index: int) -> void:
	if is_host:
		return
	host_hero_received.emit(hero_id, ultimate_index)

## A skin de herói que EU equipei pra esse herói ("padrao" = nenhuma).
func _my_skin(hero_id: String) -> String:
	return Progression.selected_cosmetic(HeroSkinCatalog.KIND, hero_id)

func _set_remote_skin(hero_id: String, skin_id: String) -> void:
	remote_skin_hero = hero_id
	remote_hero_skin = skin_id

func _clear_remote_skin() -> void:
	remote_skin_hero = ""
	remote_hero_skin = ""

## A skin que o OUTRO lado usa nesse herói ("" = não sei / padrão).
func remote_skin_for(hero_id: String) -> String:
	return remote_hero_skin if hero_id == remote_skin_hero else ""

## Envia a reação aos outros jogadores da sala. O próprio remetente já a mostra
## localmente; o relay entrega este quadro apenas aos pares.
func send_emote(emote_id: String) -> void:
	if not _peer_reachable():
		return
	_send(MSG_EMOTE, [emote_id])

func _rx_emote(emote_id: String) -> void:
	if not _peer_reachable() or emote_id.is_empty() or emote_id.length() > 40:
		return
	emote_received.emit(emote_id)

func _rx_room_note(text: String, events_enabled: bool, modifiers_csv: String) -> void:
	if is_host:
		return
	room_note_received.emit(text, events_enabled, modifiers_csv)

# ─────────────────────────── quadros do jogo ───────────────────────────

## Monta e manda um quadro: [flag][var_to_bytes([tipo, args])], flag 1 = corpo
## gzip. Retrato e payload de partida passam do piso e saem comprimidos; ack
## de retrato (um int) nunca. Devolve os bytes que saíram (0 = fora da sala).
## ver docs/notas/net__NetManager.md#encode
func _send(kind: int, args: Array, target: int = RelayConnection.TARGET_OTHERS) -> int:
	# PLATEIA só se apresenta, pede tabuleiro, torce e reage: ordem, ack, pronto... não saem.
	if is_spectator and kind not in _WATCH_SENDABLE:
		return 0
	var body := var_to_bytes([kind, args])
	var flag := 0
	if body.size() > int(RELAY_TUNING.compress_over_bytes):
		body = body.compress(FileAccess.COMPRESSION_GZIP)
		flag = 1
	var frame := PackedByteArray([flag])
	frame.append_array(body)
	return _relay.send(target, frame)

## Quadro que chegou do relay (já sem o byte do remetente). Abre e despacha
## pro _rx_* do tipo — a guarda de papel (host/cliente/quem simula) fica em
## cada _rx_*, igual antes.
func _on_frame(sender_id: int, payload: PackedByteArray) -> void:
	if payload.size() < 2:
		return
	var body := payload.slice(1)
	if payload[0] == 1:
		body = body.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
		if body.is_empty():
			return
	var parsed: Variant = bytes_to_var(body)
	if typeof(parsed) != TYPE_ARRAY or parsed.size() != 2 or typeof(parsed[1]) != TYPE_ARRAY:
		return
	var kind := int(parsed[0])
	var args: Array = parsed[1]
	# PLATEIA: quem assiste só ouve a lista, o retrato dela e o começo da partida;
	# quem joga só ouve da plateia a apresentação e o pedido de tabuleiro.
	if is_spectator:
		_on_frame_as_spectator(kind, args)
		return
	if _relay.spectator_ids.has(sender_id):
		_on_frame_from_spectator(sender_id, kind, args)
		return
	match kind:
		MSG_ROSTER:
			if not is_host and args.size() >= 1 and typeof(args[0]) == TYPE_DICTIONARY:
				spectators.on_roster(args[0])
		MSG_WATCH_KEYFRAME:
			if sim_is_host():
				spectators.keyframe_wanted = true
		MSG_WATCH_REACT_SHOW:
			if not is_host and args.size() >= 2:
				watch_reaction.emit(int(args[0]), str(args[1]))
		MSG_MATCH_START:
			if args.size() >= 1 and typeof(args[0]) == TYPE_DICTIONARY:
				_rx_match_start(args[0])
		MSG_ORDER:
			if args.size() >= 1 and typeof(args[0]) == TYPE_DICTIONARY:
				_rx_order(args[0])
		MSG_SNAPSHOT:
			if args.size() >= 1 and typeof(args[0]) == TYPE_DICTIONARY:
				_rx_snapshot(args[0])
		MSG_SNAPSHOT_ACK:
			if args.size() >= 1:
				_rx_snapshot_ack(int(args[0]))
		MSG_LOADING_READY:
			_rx_loading_ready()
		MSG_PAUSE_STATE:
			if args.size() >= 1:
				_rx_pause_state(bool(args[0]))
		MSG_MUSIC:
			if args.size() >= 2:
				_rx_music(str(args[0]), int(args[1]))
		MSG_ENDGAME:
			if args.size() >= 1:
				_rx_endgame(str(args[0]))
		MSG_CLIENT_HERO:
			if args.size() >= 3 and is_host:
				_set_remote_skin(str(args[0]), str(args[2]))
			if args.size() >= 2:
				_rx_client_hero(str(args[0]), int(args[1]))
		MSG_CLIENT_PROFILE:
			if args.size() >= 3:
				remote_peer_is_web = args.size() > 3 and bool(args[3])
				_rx_client_profile(bool(args[0]), bool(args[1]), bool(args[2]))
		MSG_PLAYER_NAME:
			if args.size() >= 1:
				_rx_player_name(str(args[0]))
		MSG_RANKED_PROFILE:
			if args.size() >= 1:
				_rx_ranked_profile(int(args[0]))
		MSG_ROOM_NOTE:
			if args.size() >= 3:
				_rx_room_note(str(args[0]), bool(args[1]), str(args[2]))
		MSG_EMOTE:
			if args.size() >= 1:
				_rx_emote(str(args[0]))
		MSG_HOST_HERO:
			if args.size() >= 3 and not is_host:
				_set_remote_skin(str(args[0]), str(args[2]))
			if args.size() >= 2:
				_rx_host_hero(str(args[0]), int(args[1]))
		MSG_READY:
			if args.size() >= 1 and _peer_reachable():
				peer_ready_changed.emit(bool(args[0]))
		MSG_READY_CLEAR:
			if _peer_reachable():
				ready_cleared.emit()
		MSG_NUDGE:
			if _peer_reachable():
				nudged.emit()
		MSG_GIFT_CRYSTALS:
			if args.size() >= 1 and _peer_reachable():
				crystals_gifted.emit(int(args[0]))
		MSG_ROOM_PASSWORD:
			if args.size() >= 1:
				_rx_room_password(str(args[0]))
		MSG_ROOM_PASSWORD_RESULT:
			if args.size() >= 1:
				_rx_room_password_result(bool(args[0]))
		MSG_ROOM_ENTRY_RESULT:
			if args.size() >= 1:
				_rx_room_entry_result(str(args[0]))

## PLATEIA: o que chega pra quem assiste. ver docs/notas/net__net_spectators.md#whitelist
func _on_frame_as_spectator(kind: int, args: Array) -> void:
	if kind == MSG_WATCH_REACT_SHOW:
		if args.size() >= 2 and _watch_accepted:
			watch_reaction.emit(int(args[0]), str(args[1]))
		return
	if args.is_empty() or typeof(args[0]) != TYPE_DICTIONARY:
		return
	match kind:
		MSG_ROSTER:
			spectators.on_roster(args[0])
			if not _watch_accepted and spectators.accepted(_relay.my_id):
				_watch_accepted = true
				watch_started.emit()
		MSG_WATCH_SNAPSHOT:
			if _watch_accepted:
				spectators.push_snapshot(args[0])
		MSG_MATCH_START:
			if _watch_accepted:
				spectators.clear_feed()
				match_starting.emit(args[0])

## Quadro de alguém da plateia (o relay só entrega ao master).
func _on_frame_from_spectator(sender_id: int, kind: int, args: Array) -> void:
	match kind:
		MSG_WATCH_HELLO:
			if not is_host or args.size() < 2:
				return
			if not spectators.accept(sender_id, str(args[0]), str(args[1]), _room_password):
				_relay.kick(sender_id, "Senha errada.")
		MSG_WATCH_KEYFRAME:
			if spectators.names.has(sender_id):
				_want_watch_keyframe()
		MSG_WATCH_CHEER:
			if is_host and args.size() >= 1:
				spectators.set_cheer(sender_id, str(args[0]))
		MSG_WATCH_REACT:
			if is_host and args.size() >= 1 and spectators.try_react(sender_id, str(args[0])):
				_send(MSG_WATCH_REACT_SHOW, [sender_id, str(args[0])])
				watch_reaction.emit(sender_id, str(args[0]))

# ─────────────────────────────── sinais ───────────────────────────────

func _on_connected_as_host() -> void:
	if _queueing:
		is_host = true  # cheguei primeiro no balcão: eu abro a partida
	hosting_started.emit(0)

func _on_connected_as_client() -> void:
	if is_spectator:
		# Plateia se apresenta ao dono (senha + nome) e espera a lista chegar.
		_watch_host_id = _relay.master_id
		_send(MSG_WATCH_HELLO, [_joining_password, PlayerProfile.player_name], RelayConnection.TARGET_MASTER)
		_joining_password = ""
		return
	if _queueing:
		is_host = false
	# Entrei numa sala que já existia = o host está lá dentro. É a única
	# confirmação de "tem alguém do outro lado" que o convidado recebe — ver
	# has_remote_peer().
	# O host só libera a sala depois de conferir a senha. Mesmo sala sem senha
	# passa por este aperto de mão, para o fluxo ser idêntico e previsível.
	_send(MSG_ROOM_PASSWORD, [_joining_password], RelayConnection.TARGET_MASTER)

func _rx_room_password(password: String) -> void:
	if not is_host or remote_peer_id == 0:
		return
	if password != _room_password:
		_send(MSG_ROOM_PASSWORD_RESULT, [false])
		return
	_remote_peer_verified = true
	peer_joined.emit(remote_peer_id)
	_send(MSG_ROOM_PASSWORD_RESULT, [true])

func _rx_room_password_result(accepted: bool) -> void:
	if is_host:
		return
	if not accepted:
		_joining_password = ""
		connection_failed.emit()
		_relay.leave()
		return
	client_in_room = true
	_joining_password = ""
	connected_to_host.emit()

func _rx_room_entry_result(reason: String) -> void:
	if is_host:
		return
	client_in_room = false
	room_entry_rejected.emit(reason)
	_relay.leave()

## Só o resumo SHA-256, ligado ao código desta sala, viaja no quadro. A senha
## nunca aparece na vitrine pública nem fica guardada depois da tentativa.
func _password_fingerprint(password: String, room_code: String) -> String:
	if password.is_empty():
		return ""
	var hasher := HashingContext.new()
	hasher.start(HashingContext.HASH_SHA256)
	hasher.update(("arcane-feint:" + room_code + ":" + password).to_utf8_buffer())
	return hasher.finish().hex_encode()

func _on_join_failed(error: String) -> void:
	if is_spectator:
		_end_watch(error)
		return
	client_in_room = false
	if is_host:
		hosting_failed.emit(-1)
	else:
		connection_failed.emit()

func _on_relay_peer_joined(id: int) -> void:
	if is_spectator:
		return  # jogador novo: a lista do dono conta
	remote_peer_id = id
	_remote_peer_verified = false
	_remote_profile_received = false
	remote_peer_first_match_coached = false
	remote_peer_is_web = false

func _on_peer_left(id: int) -> void:
	if is_spectator:
		# Minha conexão caiu (expulso/sala fechou) ou o dono saiu: acabou.
		if not _relay.in_room() or id == _watch_host_id:
			_end_watch(_relay.last_error_text() if local_link_lost() else "A sala fechou.")
		return
	if is_host:
		remote_player_name = ""
		spectators.queue_roster()
	# No CLIENTE, `remote_peer_id` é sempre 0 (ver has_remote_peer()), então a comparação…
	# ver docs/notas/net__NetManager.md#was-remote
	var was_remote: bool = (id == remote_peer_id) if is_host else client_in_room
	if was_remote:
		remote_peer_id = 0
		client_in_room = false
		_remote_peer_verified = false
		_remote_profile_received = false
		remote_peer_first_match_coached = false
	remote_peer_is_web = false
	peer_left.emit(id)
	if was_remote:
		disconnected.emit()

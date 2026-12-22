extends Node
## relay_connection.gd — a única camada que fala com o RELAY (Worker do
## Cloudflare em relay/ na raiz do repositório). Não sabe nada de herói/mapa/
## partida; só resolve "entrar numa sala com esse código, saber quem é o
## master, saber quando o outro entrou/saiu, repassar quadros". WebSocketPeer
## puro do Godot: roda igual em Android, iOS, web e desktop, sem plugin.
## Sem class_name de propósito: quem usa faz preload (regra em net_stream_pacer.gd).
## ver docs/notas/net_relay__relay_connection.md#cabecalho

## Só quem CRIOU a sala (master) recebe isto.
signal connected_as_host
## Só quem ENTROU numa sala já existente recebe isto.
signal connected_as_client
## Falhou em conectar/entrar (sem internet, sala cheia, código errado...).
signal join_failed(error: String)
## Outro jogador entrou (quem já estava lá recebe; quem chega recebe um por
## jogador que já estava).
signal peer_joined(id: int)
## Alguém saiu da sala — ou a MINHA conexão caiu (aí sai um por jogador).
signal peer_left(id: int)
## Vitrine: salas públicas abertas neste instante.
signal room_list_changed(rooms: Array)
## Chegou um quadro de jogo de `sender_id`. Payload já sem o byte do remetente.
signal frame_received(sender_id: int, payload: PackedByteArray)
## FILA: estou na fila do servidor, esperando alguém.
signal queue_waiting
## FILA: o servidor juntou um par. `code` é uma sala nova só dos dois; quem
## esperava (`as_host`) abre, o outro entra.
signal queue_matched(code: String, as_host: bool)
## PLATEIA (2026-09-25): um espectador entrou/saiu (só jogador recebe).
## ver docs/notas/net__net_spectators.md#relay
signal spectator_joined(id: int)
signal spectator_left(id: int)

const TUNING = preload("res://tuning/net_relay_tuning.tres")
const BUILD := "arcane-feint"

const MODO_ENTRAR := 0
const MODO_ABRIR := 1
const MODO_ASSISTIR := 2
const MODO_FILA := 3

## Byte 0 do quadro que SAI: todo mundo menos eu, só o master, só a plateia ou
## só os jogadores. Quadro de espectador o relay sempre entrega só ao master.
const TARGET_OTHERS := 0
const TARGET_MASTER := 1
const TARGET_SPECTATORS := 2
const TARGET_PLAYERS := 3

enum State { IDLE, CONNECTING, HANDSHAKE, IN_ROOM, QUEUED }

var state: int = State.IDLE
var is_master := false
var my_id := 0
var master_id := 0
## id do OUTRO jogador (sala de 2). 0 = ninguém confirmado ainda.
var remote_player_id := 0
var peer_ids: Array[int] = []
var room_code := ""
var room_max_players := 2
## Entrei como PLATEIA (hello "watch")? E, pra quem joga, os ids da plateia.
var is_spectator := false
var spectator_ids: Array[int] = []

var _ws: WebSocketPeer
## Sockets que pedi pra fechar e ainda estou drenando (ver leave()).
var _closing: Array = []
var _pending_code := ""
var _pending_mode := MODO_ENTRAR
var _pending_props: Dictionary = {}
var _pending_max := 2
var _deadline := 0.0
var _retry_at := 0.0
## Erro que o relay mandou antes de fechar (vira o motivo do join_failed).
var _last_error := ""
var _last_error_code := ""
var _ping_at := 0.0
var _http: HTTPRequest
var _list_poll_until := 0.0
var _list_next_at := 0.0
## Estou na fila do servidor (MODO_FILA) e ainda não fui pareado.
var _queue_on := false
## Código de fechamento da MINHA conexão quando ela caiu dentro da sala
## (0 = não caiu). Separa "o rival saiu" de "eu caí" — sem isso quem cai
## ganhava a partida por W.O.
var dropped_code := 0

func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 8.0
	_http.request_completed.connect(_on_rooms_response)
	add_child(_http)
	set_process(true)

# ─────────────────────────────── API ───────────────────────────────

## Entra na sala com esse código. `as_host` = criar (só o host cria; quem
## ENTRA nunca cria — um código errado não pode virar sala vazia).
func join_room(room_code_in: String, as_host: bool = false, room_properties: Dictionary = {}, max_players: int = 2) -> void:
	_begin(room_code_in, MODO_ABRIR if as_host else MODO_ENTRAR, room_properties, TUNING.join_timeout_seconds, max_players)

## FILA RANQUEADA do servidor (objeto Queue do relay): fica esperando até ele
## devolver um par. Cai a conexão no meio? Reabre sozinho enquanto não sair.
## ver docs/notas/net__matchmaking.md#fila-no-servidor
func queue_lobby(timeout: float = 10.0) -> void:
	_begin("", MODO_FILA, {}, timeout, 2)

## PLATEIA: entra numa sala que já existe sem ocupar vaga de jogador.
func watch_room(room_code_in: String) -> void:
	_begin(room_code_in, MODO_ASSISTIR, {}, TUNING.join_timeout_seconds, 2)

## O motivo que o relay mandou antes de fechar (ex.: "Senha errada.").
func last_error_text() -> String:
	return _last_error

func leave() -> void:
	_clear_pending()
	if _ws != null:
		if _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
			_ws.send_text(JSON.stringify({"t": "leave"}))
			_ws.close(1000, "leave")
		_closing.append({"ws": _ws, "until": _now() + 2.0})
		_ws = null
	_reset_room()
	state = State.IDLE

## Estou DENTRO de uma sala agora? (NetManager.has_remote_peer usa isto pra
## não confiar em trinco de sessão morta.)
func in_room() -> bool:
	return state == State.IN_ROOM and _ws != null and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN

## DIAGNÓSTICO DE TELA: em que pé está a conexão, em duas palavras. No
## celular não há console — sem isto "não acha ninguém" pode ser qualquer
## coisa entre não ter internet e não ter sala.
func status_label() -> String:
	match state:
		State.IDLE:
			return "ERRO DE REDE" if not _last_error.is_empty() else "SEM CONEXAO"
		State.CONNECTING:
			return "CONECTANDO"
		State.HANDSHAKE:
			return "ENTRANDO"
		State.IN_ROOM:
			return "NA SALA"
		State.QUEUED:
			return "NA FILA"
	return "?"

## Manda um quadro de jogo. `target` = TARGET_OTHERS ou TARGET_MASTER.
## Devolve quantos bytes saíram (0 = não estava em sala).
func send(target: int, payload: PackedByteArray) -> int:
	if not in_room():
		return 0
	var frame := PackedByteArray([target])
	frame.append_array(payload)
	if _ws.send(frame) != OK:
		return 0
	return frame.size()

## Master atualiza a vitrine (ex.: host_name quando o cadastro muda).
func set_room_property(key: String, value: Variant) -> void:
	if not in_room() or not is_master:
		return
	_ws.send_text(JSON.stringify({"t": "props", "props": {key: value}}))

## Master tira um jogador da sala (EXPULSAR). Relay antigo ignora — o convidado
## já sai sozinho quando recebe o aviso do jogo (NetManager.kick_remote_peer).
## `reason` chega pro expulso como o motivo (plateia com senha errada).
func kick(id: int, reason: String = "") -> void:
	if not in_room() or not is_master or id <= 0:
		return
	var msg := {"t": "kick", "id": id}
	if not reason.is_empty():
		msg["msg"] = reason
	_ws.send_text(JSON.stringify(msg))

## Pede a vitrine agora e continua pedindo sozinho por um tempo (ver tuning).
func refresh_room_list() -> void:
	_list_poll_until = _now() + TUNING.room_list_poll_window_seconds
	_list_next_at = 0.0

# ─────────────────────────────── laço ───────────────────────────────

func _process(_delta: float) -> void:
	_drain_closing()
	if _ws != null:
		_poll_socket()
	_tick_pending()
	_tick_room_list()

func _poll_socket() -> void:
	_ws.poll()
	match _ws.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			if state == State.CONNECTING:
				state = State.HANDSHAKE
				_send_hello()
			while _ws != null and _ws.get_available_packet_count() > 0:
				var packet := _ws.get_packet()
				if _ws.was_string_packet():
					_on_control(packet.get_string_from_utf8())
				else:
					_on_frame(packet)
			if _ws != null and _now() >= _ping_at:
				# Na fila o ping é curto: o servidor só pareia quem deu sinal
				# de vida nos últimos 15 s.
				_ping_at = _now() + (TUNING.queue_ping_seconds if _pending_mode == MODO_FILA else TUNING.ping_seconds)
				_ws.send_text(JSON.stringify({"t": "ping"}))
		WebSocketPeer.STATE_CLOSED:
			var code := _ws.get_close_code()
			_ws = null
			_on_closed(code)
		_:
			pass  # CONNECTING/CLOSING: a caminho.

func _drain_closing() -> void:
	if _closing.is_empty():
		return
	var now := _now()
	var still: Array = []
	for item in _closing:
		var ws: WebSocketPeer = item["ws"]
		ws.poll()
		if ws.get_ready_state() != WebSocketPeer.STATE_CLOSED and now < float(item["until"]):
			still.append(item)
	_closing = still

## Prazo e nova tentativa do ENTRAR (o host pode estar criando a sala neste
## exato segundo — "não achei" não é derrota enquanto a janela está aberta).
func _tick_pending() -> void:
	if _pending_code.is_empty() and _pending_mode != MODO_FILA:
		return
	if _pending_mode == MODO_FILA and not _queue_on:
		return
	var now := _now()
	if now >= _deadline:
		_fail("A sala não respondeu." if _last_error.is_empty() else _last_error)
		return
	if _ws == null and now >= _retry_at:
		_retry_at = now + TUNING.join_retry_seconds
		_open_socket()

func _tick_room_list() -> void:
	if state != State.IDLE and state != State.CONNECTING:
		return  # dentro de sala (ou entrando) a vitrine não interessa
	var now := _now()
	if now >= _list_poll_until or now < _list_next_at:
		return
	if _http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return  # pedido anterior ainda no ar
	_list_next_at = now + TUNING.room_list_poll_seconds
	# ?watch=1: sala cheia também vem (dá pra assistir). Relay antigo ignora.
	_http.request("https://%s/rooms?watch=1" % TUNING.relay_host)

# ───────────────────────────── conexão ─────────────────────────────

func _begin(room_code_in: String, mode: int, room_properties: Dictionary, timeout: float, max_players: int) -> void:
	leave()
	dropped_code = 0
	_pending_code = room_code_in.strip_edges()
	_pending_mode = mode
	_queue_on = mode == MODO_FILA
	_pending_props = room_properties.duplicate()
	_pending_max = clampi(max_players, 2, 8)
	_last_error = ""
	_last_error_code = ""
	_deadline = _now() + timeout
	_retry_at = _now() + TUNING.join_retry_seconds
	_open_socket()

func _open_socket() -> void:
	var ws := WebSocketPeer.new()
	ws.inbound_buffer_size = TUNING.buffer_bytes
	ws.outbound_buffer_size = TUNING.buffer_bytes
	var url := "wss://%s/room/%s" % [TUNING.relay_host, _pending_code.uri_encode()]
	if _pending_mode == MODO_FILA:
		url = "wss://%s/queue" % TUNING.relay_host
	var err := ws.connect_to_url(url)
	if err != OK:
		_last_error = "Sem conexão."
		return  # _tick_pending tenta de novo até o prazo
	_ws = ws
	state = State.CONNECTING
	_ping_at = _now() + (TUNING.queue_ping_seconds if _pending_mode == MODO_FILA else TUNING.ping_seconds)

func _send_hello() -> void:
	if _pending_mode == MODO_FILA:
		_ws.send_text(JSON.stringify({"t": "hello", "build": BUILD}))
		return
	var mode := "join"
	if _pending_mode == MODO_ABRIR:
		mode = "create"
	elif _pending_mode == MODO_ASSISTIR:
		mode = "watch"
	_ws.send_text(JSON.stringify({
		"t": "hello",
		"mode": mode,
		"build": BUILD,
		"max": _pending_max,
		"props": _pending_props,
	}))

func _on_control(text: String) -> void:
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var msg: Dictionary = parsed
	match str(msg.get("t", "")):
		"joined":
			_on_joined(msg)
		"peer_joined":
			var id := int(msg.get("id", 0))
			if id > 0 and not peer_ids.has(id):
				peer_ids.append(id)
			remote_player_id = id
			peer_joined.emit(id)
		"peer_left":
			var id := int(msg.get("id", 0))
			peer_ids.erase(id)
			master_id = int(msg.get("master", master_id))
			is_master = (my_id == master_id)
			if id == remote_player_id:
				remote_player_id = 0
			peer_left.emit(id)
		"spectator_joined":
			var id := int(msg.get("id", 0))
			if id > 0 and not spectator_ids.has(id):
				spectator_ids.append(id)
				spectator_joined.emit(id)
		"spectator_left":
			var id := int(msg.get("id", 0))
			if spectator_ids.has(id):
				spectator_ids.erase(id)
				spectator_left.emit(id)
		"error":
			_last_error_code = str(msg.get("code", ""))
			_last_error = str(msg.get("msg", "Erro de rede."))
			# O relay fecha o socket logo depois; quem decide se tenta de novo
			# é _on_closed, com o código na mão.
		"waiting":
			if _pending_mode == MODO_FILA:
				state = State.QUEUED
				_deadline = INF  # na fila espera o quanto for; o prazo era só pra conectar
				queue_waiting.emit()
		"match":
			if _pending_mode == MODO_FILA:
				_on_queue_match(str(msg.get("code", "")), str(msg.get("role", "")) == "host")
		"pong":
			pass

func _on_joined(msg: Dictionary) -> void:
	room_code = _pending_code
	room_max_players = _pending_max
	_clear_pending()
	# Erro de uma tentativa anterior (not_found enquanto o host abria) não vale mais.
	_last_error = ""
	_last_error_code = ""
	my_id = int(msg.get("me", 0))
	master_id = int(msg.get("master", 1))
	is_master = (my_id == master_id)
	is_spectator = bool(msg.get("spectator", false))
	peer_ids.clear()
	for raw in msg.get("peers", []):
		var id := int(raw)
		if id > 0:
			peer_ids.append(id)
	spectator_ids.clear()
	for raw in msg.get("spectators", []):
		var id := int(raw)
		if id > 0:
			spectator_ids.append(id)
	remote_player_id = peer_ids[0] if not peer_ids.is_empty() else 0
	state = State.IN_ROOM
	if bool(msg.get("created", false)):
		connected_as_host.emit()
	else:
		connected_as_client.emit()
	# Quem chega recebe um peer_joined por jogador que já estava — é o mesmo
	# aviso que o outro lado recebeu quando EU entrei.
	for id in peer_ids.duplicate():
		peer_joined.emit(id)

## O servidor juntou o par. Larga a fila e avisa no quadro seguinte — quem
## ouve já abre outro socket, e isso não pode acontecer no meio do laço que
## está lendo este.
func _on_queue_match(code: String, as_host: bool) -> void:
	if code.is_empty():
		return
	_queue_on = false
	leave()
	_emit_queue_matched.call_deferred(code, as_host)

func _emit_queue_matched(code: String, as_host: bool) -> void:
	queue_matched.emit(code, as_host)

func _on_frame(packet: PackedByteArray) -> void:
	if state != State.IN_ROOM or packet.size() < 2:
		return
	frame_received.emit(int(packet[0]), packet.slice(1))

func _on_closed(close_code: int) -> void:
	if state == State.IN_ROOM:
		# MINHA conexão caiu no meio: pro jogo é o mesmo que o outro ter saído.
		var gone := peer_ids.duplicate()
		_reset_room()
		state = State.IDLE
		dropped_code = close_code if close_code > 0 else 1
		# Expulso/sala fechada: o motivo que o relay mandou fica (a plateia mostra).
		if _last_error_code.is_empty():
			_last_error = "Conexão caiu."
		for id in gone:
			peer_left.emit(id)
		return
	state = State.IDLE
	if _pending_mode == MODO_FILA and _queue_on:
		# A fila caiu: reabre em join_retry_seconds (_tick_pending). Se nunca
		# chegou a entrar, o prazo de conexão ainda vale.
		if _last_error_code == "bad" or _now() >= _deadline:
			_fail(_last_error if not _last_error.is_empty() else "Fila fora do ar.")
		return
	if _pending_code.is_empty():
		return
	# Tentativa em curso. "not_found" no ENTRAR e no balcão só é derrota quando
	# o prazo estoura (o host pode estar abrindo a sala agora); o resto é
	# derrota na hora.
	# Plateia não espera a sala nascer: "não achei" já é a resposta.
	var retryable := (_last_error_code == "not_found" and _pending_mode != MODO_ASSISTIR) or _last_error_code.is_empty()
	if retryable and close_code != 4400 and _now() < _deadline:
		return  # _tick_pending reabre o socket em join_retry_seconds
	_fail(_last_error if not _last_error.is_empty() else "A sala não respondeu.")

func _fail(reason: String) -> void:
	_clear_pending()
	_reset_room()
	state = State.IDLE
	_last_error = reason
	join_failed.emit(reason)

func _clear_pending() -> void:
	_queue_on = false
	_pending_code = ""
	_pending_props.clear()

func _reset_room() -> void:
	is_master = false
	my_id = 0
	master_id = 0
	remote_player_id = 0
	peer_ids.clear()
	room_code = ""
	is_spectator = false
	spectator_ids.clear()

# ───────────────────────────── vitrine ─────────────────────────────

func _on_rooms_response(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var rooms: Array = []
	for raw in parsed.get("rooms", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		rooms.append({
			"code": str(raw.get("code", "")),
			"title": str(raw.get("title", "Sala de duelo")),
			"host_name": str(raw.get("host_name", "")),
			"locked": bool(raw.get("locked", false)),
			"accepts_novices": bool(raw.get("accepts_novices", true)),
			"players": int(raw.get("players", 0)),
			"max_players": int(raw.get("max_players", 2)),
			"playing": bool(raw.get("playing", false)),
			"spectators": int(raw.get("spectators", 0)),
			"watchable": bool(raw.get("watchable", false)),
		})
	room_list_changed.emit(rooms)

## Relógio de parede (imune a time_scale/pause).
func _now() -> float:
	return Time.get_ticks_msec() / 1000.0

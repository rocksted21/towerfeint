extends Node
## matchmaking.gd — autoload Matchmaking. A FILA RANQUEADA: aperta PROCURAR e
## ele acha outro jogador procurando. Não sabe nada de herói, mapa ou pontos —
## entrega só "achei, e você é o host" (ou não). Quem monta a partida é a tela.
## Quem junta o par é o SERVIDOR (objeto Queue do relay); aqui só se entra na
## fila e se recomeça quando o par não fecha.
## ver docs/notas/net__matchmaking.md#cabecalho

## Entrou ou saiu da fila.
signal searching_changed(active: bool)
## Estou na fila do servidor, esperando alguém chegar.
signal waiting
## Par formado. `as_host` = eu sou quem manda na partida.
signal paired(as_host: bool)
## Desisti (prazo estourado ou o jogador cancelou).
signal gave_up(reason: String)

const TUNING: RankedTuning = preload("res://tuning/ranked_tuning.tres")

var active := false
## Segundos procurando — a tela mostra isto.
var elapsed := 0.0

var _ligado := false
## Relógio de parede em que o servidor juntou o par. A sala não fechou até
## pair_timeout_seconds (o outro caiu entre a fila e a sala)? Volta pra fila.
var _sala_aberta_em := -1.0

func _ready() -> void:
	set_process(false)

func start() -> void:
	if active:
		return
	active = true
	elapsed = 0.0
	_ligar()
	set_process(true)
	searching_changed.emit(true)
	_tentar()

## Sai da fila. `manter_sala` = acabei de parear e a sala vira a partida.
func stop(manter_sala: bool = false) -> void:
	if not active:
		return
	active = false
	_sala_aberta_em = -1.0
	set_process(false)
	_desligar()
	if not manter_sala:
		NetManager.stop()
	searching_changed.emit(false)

func _process(delta: float) -> void:
	elapsed += delta
	if TUNING.give_up_seconds > 0.0 and elapsed >= TUNING.give_up_seconds:
		stop()
		gave_up.emit("Ninguém na fila agora.")
		return
	if _sala_aberta_em >= 0.0 and _agora() - _sala_aberta_em >= TUNING.pair_timeout_seconds:
		_tentar()

func _tentar() -> void:
	if not active:
		return
	_sala_aberta_em = -1.0
	NetManager.enter_queue(TUNING.queue_connect_timeout_seconds)

func _on_queue_waiting() -> void:
	if active:
		waiting.emit()

func _on_queue_matched(_as_host: bool) -> void:
	if active:
		_sala_aberta_em = _agora()

func _on_hosting_failed(_error: int) -> void:
	_tentar()

func _on_connection_failed() -> void:
	_tentar()

## HOST: o par entrou na sala.
func _on_peer_joined(_id: int) -> void:
	if not active:
		return
	stop(true)
	paired.emit(true)

## CLIENTE: entrei na sala do par.
func _on_connected_to_host() -> void:
	if not active:
		return
	stop(true)
	paired.emit(false)

## O outro saiu da sala antes de fechar par: volta pra fila.
func _on_disconnected() -> void:
	if active:
		_tentar()

func _agora() -> float:
	return Time.get_ticks_msec() / 1000.0

func _ligar() -> void:
	if _ligado:
		return
	_ligado = true
	NetManager.queue_waiting.connect(_on_queue_waiting)
	NetManager.queue_matched.connect(_on_queue_matched)
	NetManager.hosting_failed.connect(_on_hosting_failed)
	NetManager.connection_failed.connect(_on_connection_failed)
	NetManager.connected_to_host.connect(_on_connected_to_host)
	NetManager.peer_joined.connect(_on_peer_joined)
	NetManager.disconnected.connect(_on_disconnected)

## A fila só escuta a rede enquanto procura: fora disso quem manda nesses
## sinais é a sala de amigo, e os dois não podem responder juntos.
func _desligar() -> void:
	if not _ligado:
		return
	_ligado = false
	NetManager.queue_waiting.disconnect(_on_queue_waiting)
	NetManager.queue_matched.disconnect(_on_queue_matched)
	NetManager.hosting_failed.disconnect(_on_hosting_failed)
	NetManager.connection_failed.disconnect(_on_connection_failed)
	NetManager.connected_to_host.disconnect(_on_connected_to_host)
	NetManager.peer_joined.disconnect(_on_peer_joined)
	NetManager.disconnected.disconnect(_on_disconnected)

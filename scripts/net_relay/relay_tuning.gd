extends Resource
## relay_tuning.gd — onde mora o relay e os prazos da conexão, editável pelo
## Inspector (res://tuning/net_relay_tuning.tres). Sem class_name de propósito:
## quem usa faz preload (ver a regra em net_stream_pacer.gd).
## ver docs/notas/net_relay__relay_connection.md#tuning

## Endereço do relay (Worker em relay/ na raiz do repositório), SEM esquema.
## O socket usa wss://<host>/room/<codigo>; a vitrine usa https://<host>/rooms.
@export var relay_host: String = "tower-feint-relay.leandro-rocksted.workers.dev"

## Quanto tempo o ENTRAR insiste antes de desistir (o host pode estar criando a
## sala neste segundo), e de quanto em quanto tenta de novo nessa janela.
@export var join_timeout_seconds: float = 10.0
@export var join_retry_seconds: float = 1.5

## Vitrine: de quanto em quanto tempo pede a lista, e por quanto tempo depois
## do último refresh_room_list() continua pedindo sozinho.
@export var room_list_poll_seconds: float = 3.0
@export var room_list_poll_window_seconds: float = 90.0

## Sinal de vida do socket (o relay responde sem acordar a sala).
@export var ping_seconds: float = 20.0
## Na FILA o ping é curto: o servidor só pareia quem deu sinal de vida nos
## últimos 15 s (QUEUE_STALE_MS em relay/src/index.js).
@export var queue_ping_seconds: float = 5.0

## Quadro maior que isto sai comprimido (gzip). Retrato e payload da partida
## passam; ack de retrato (um int) nunca.
@export var compress_over_bytes: int = 160

## Buffers do WebSocketPeer. O padrão do Godot (64 KB) é apertado pra um
## keyframe do tabuleiro em partida cheia.
@export var buffer_bytes: int = 1048576

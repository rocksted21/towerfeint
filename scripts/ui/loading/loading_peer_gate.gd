extends RefCounted
class_name LoadingPeerGate
## loading_peer_gate.gd — a ETAPA 2 da tela de loading: a partida online só é
## solta quando os DOIS aparelhos terminaram de carregar. Cada lado avisa o
## outro (NetManager.send_loading_ready) e espera o trinco do outro chegar.
## Fora do online nada disto existe e o portão já nasce aberto.
##
## Vale pra AULA também: o novato não pode cair sozinho num mapa que o
## veterano ainda está montando — a primeira lição começaria com o boneco dele
## parado. ver docs/notas/ui__loading__loading_peer_gate.md#cabecalho

const TUNING: LoadingScreenTuning = preload("res://tuning/loading_screen_tuning.tres")
const SpectateMatch = preload("res://scripts/net/spectate_match.gd")

var _local_ready := false
var _started_ms := 0

## Só existe portão em partida online com os dois lados. A PLATEIA não espera
## ninguém (e ninguém espera por ela).
func needed() -> bool:
	return MatchConfig.online_active and not SpectateMatch.watching()

func begin() -> void:
	_started_ms = Time.get_ticks_msec()

## Etapa 1 acabou AQUI: conta pro outro lado. O aviso é reliable e o outro lado
## guarda o trinco (ver NetManager.peer_loading_ready_latched), então não
## importa quem chega primeiro.
func mark_local_ready() -> void:
	if _local_ready:
		return
	_local_ready = true
	if needed():
		NetManager.send_loading_ready()

func peer_ready() -> bool:
	return NetManager.peer_loading_ready_latched

func peer_present() -> bool:
	return NetManager.has_remote_peer()

## Relógio de PAREDE: a tela pode nascer com time_scale 0 (ver LoadingPanel.tick).
func waited_seconds() -> float:
	return (Time.get_ticks_msec() - _started_ms) / 1000.0

## A espera desistiu? Sem isto, um aparelho com build antiga (que não manda o
## aviso) deixaria o outro preso na tela pra sempre.
func timed_out() -> bool:
	if TUNING.peer_wait_timeout <= 0.0:
		return false
	return waited_seconds() >= TUNING.peer_wait_timeout

## Pode soltar a partida?
func open() -> bool:
	if not needed():
		return true
	return (_local_ready and peer_ready()) or timed_out()

## 0..1 pra barra do JOGADOR.
func ratio() -> float:
	if not needed():
		return 1.0
	if _local_ready and peer_ready():
		return 1.0
	if _local_ready:
		return TUNING.peer_ratio_local_ready
	if peer_present():
		return TUNING.peer_ratio_connected
	return 0.12

## Uma palavra, grande (REGRA ZERO do CLAUDE.md).
func note() -> String:
	if not needed():
		return "PRONTO"
	if _local_ready and peer_ready():
		return "PRONTO"
	if not peer_present():
		return "CAIU"
	if _local_ready:
		return "ESPERANDO"
	return "CONECTADO"

extends RefCounted
## room_ready.gd — PRONTO dos dois e EXPULSAR na sala de amigo (2026-09-25).
## O botão da direita virou PRONTO nos dois aparelhos; o host não tem mais
## COMEÇAR: quando os dois estão prontos a partida sai sozinha (o último
## clique sela). Mudou herói/evento = o pronto dos dois cai.
## ver docs/notas/ui__lobby__room_ready.md#cabecalho

const GmGiftScript = preload("res://scripts/ui/lobby/gm_gift.gd")
const LobbyLayoutScript = preload("res://scripts/ui/lobby/lobby_layout.gd")

## Eu marquei PRONTO.
var mine := false
## O outro lado marcou PRONTO.
var theirs := false
## HOST: o portão da sala (novato/handicap aceito — ver lobby_screen._refresh_room_gate).
var gate_open := false

func reset() -> void:
	mine = false
	theirs = false

func both() -> bool:
	return mine and theirs

## Aperto no PRONTO: vira o meu e conta pro outro lado.
func toggle() -> void:
	mine = not mine
	NetManager.send_ready(mine)

## Eu mudei a partida: os dois prontos caem, nos dois aparelhos.
func invalidate() -> void:
	var had := mine or theirs
	reset()
	if had:
		NetManager.send_ready(false)
		NetManager.clear_peer_ready()

## Pinta PRONTO / EXPULSAR / COPIAR conforme o estado.
func paint(ui: Dictionary) -> void:
	var peer := NetManager.has_remote_peer()
	var start: Button = ui.get("start")
	if start != null:
		start.text = "DESMARCAR" if mine else "PRONTO"
		start.disabled = not peer or (NetManager.is_host and not gate_open and not mine)
	var kick: Button = ui.get("kick")
	if kick != null:
		kick.visible = NetManager.is_host and peer
	var copy: Button = ui.get("copy")
	if copy != null:
		copy.visible = NetManager.is_host and not peer
	GmGiftScript.paint(ui)
	# Tick de PRONTO no canto de cada herói (P1 = host).
	var host_ready := mine if NetManager.is_host else theirs
	var guest_ready := theirs if NetManager.is_host else mine
	LobbyLayoutScript.set_ready_ticks(ui, host_ready and peer, guest_ready and peer)

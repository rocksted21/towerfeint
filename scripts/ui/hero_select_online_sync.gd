extends RefCounted
## hero_select_online_sync.gd — o que a tela de personagens faz quando ainda
## existe uma sessão online viva por baixo dela (fluxo pós-partida):
## sincronizar a escolha dos dois lados sem passar pelo lobby de novo, e
## cortar a sessão de verdade só quando alguém aperta VOLTAR.
## ver docs/notas/ui__hero_select_online_sync.md#cabecalho

signal both_ready
signal peer_gone(message: String)

var in_active_session: bool
var _local_ready := false
var _peer_ready := false
var _peer_gone_notified := false
## Herói/ultimate que o CONVIDADO anunciou.
## ver docs/notas/ui__hero_select_online_sync.md#peer-hero-id
var _peer_hero_id := ""
var _peer_ultimate_index := 0

func _init() -> void:
	in_active_session = NetManager.has_remote_peer()
	if in_active_session:
		# Recados que podem ter chegado ANTES desta tela existir (ver os trincos post_match_*…
		# ver docs/notas/ui__hero_select_online_sync.md#bloco-3
		_peer_ready = NetManager.post_match_peer_ready
		_peer_hero_id = NetManager.post_match_peer_hero_id
		_peer_ultimate_index = NetManager.post_match_peer_ultimate_index
		NetManager.endgame_received.connect(_on_endgame_received)
		NetManager.client_hero_received.connect(_on_client_hero_received)
		NetManager.match_starting.connect(_on_match_starting)
		NetManager.peer_left.connect(_on_peer_left)
		NetManager.disconnected.connect(_on_disconnected)

func teardown() -> void:
	for pair in [
		[NetManager.endgame_received, _on_endgame_received],
		[NetManager.client_hero_received, _on_client_hero_received],
		[NetManager.match_starting, _on_match_starting],
		[NetManager.peer_left, _on_peer_left],
		[NetManager.disconnected, _on_disconnected],
	]:
		var sig: Signal = pair[0]
		var callable: Callable = pair[1]
		if sig.is_connected(callable):
			sig.disconnect(callable)

## Chamado pelo botão JOGAR quando `in_active_session` é true, no lugar da
## navegação direta pro Lobby.
func mark_ready() -> void:
	if _local_ready:
		return
	_local_ready = true
	if not NetManager.is_host:
		# Mesmo canal que lobby_screen._send_client_state usa ao conectar: sem o herói, o…
		# ver docs/notas/ui__hero_select_online_sync.md#bloco-4
		NetManager.send_client_hero(str(MatchConfig.player_hero), MatchConfig.player_ultimate_index)
	NetManager.send_endgame("ready")
	_start_if_both_ready()

func _on_endgame_received(choice: String) -> void:
	match choice:
		"ready":
			_peer_ready = true
			_start_if_both_ready()
		"quit":
			_notify_peer_gone("O outro jogador saiu da partida.")

## HOST: o convidado anunciou o personagem dele (mesmo canal do lobby).
func _on_client_hero_received(hero_id: String, ultimate_index: int) -> void:
	if hero_id.is_empty():
		return
	_peer_hero_id = hero_id
	_peer_ultimate_index = ultimate_index

## Só o HOST dispara a partida — ele é a autoridade do payload. Nos dois lados
## `both_ready` sobe junto, pra tela poder trocar a mensagem de "esperando" por
## "começando" (a troca de cena de verdade é em _on_match_starting).
func _start_if_both_ready() -> void:
	if not (_local_ready and _peer_ready):
		return
	both_ready.emit()
	if not NetManager.is_host:
		return
	if not _peer_hero_id.is_empty():
		MatchConfig.ai_hero = _peer_hero_id
		MatchConfig.ai_ultimate_index = _peer_ultimate_index
	MatchConfig.choose_online_map()
	# SALA DE AULA: a revanche sem passar pelo lobby tambem precisa do carimbo —
	# senao o novato apertaria PRIMEIRA VEZ de novo e o veterano cairia numa
	# partida sem placa nenhuma e com o dock solto (ver
	# scripts/ui/lobby/teaching_room.gd).
	# A TROCA DE QUEM SIMULA vem ANTES do carimbo e do payload: ela mexe no time
	# e nos heróis deste aparelho (ver TeachingRoom.apply_sim_swap).
	TeachingRoom.apply_sim_swap(NetManager.remote_peer_first_match_coached)
	TeachingRoom.stamp_on_start(NetManager.remote_peer_first_match_coached)
	var payload: Dictionary = MatchConfig.net_payload()
	payload["swap"] = NetManager.sim_roles_swapped
	NetManager.start_match(payload)

## Disparado nos dois lados (local no host, via RPC no cliente) — cópia fiel de
## lobby_screen._on_match_starting, que é quem sempre soube montar a partida
## online direito.
func _on_match_starting(payload: Dictionary) -> void:
	MatchConfig.mode = MatchConfig.Mode.ONLINE
	MatchConfig.online_active = true
	if not NetManager.is_host:
		MatchConfig.apply_net_payload(payload)
		NetManager.sim_roles_swapped = bool(payload.get("swap", false))
	MatchConfig.online_local_team = "blue" if NetManager.sim_is_host() else "red"
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		MatchLoad.abrir(tree)

func _on_peer_left(_id: int) -> void:
	_notify_peer_gone("O outro jogador desconectou.")

func _on_disconnected() -> void:
	_notify_peer_gone("A conexão com o outro jogador caiu.")

func _notify_peer_gone(message: String) -> void:
	if _peer_gone_notified:
		return
	_peer_gone_notified = true
	peer_gone.emit(message)

## VOLTAR desta tela é a única saída que derruba a sala de verdade — ver cabeçalho.
## ver docs/notas/ui__hero_select_online_sync.md#leave-session
static func leave_session() -> void:
	if NetManager.is_host or NetManager.has_remote_peer():
		# O "quit" viaja ANTES do stop(): é ele que faz o outro lado mostrar
		# "o outro jogador desconectou" na hora, sem depender do peer_left da
		# Fusion (que só chega quando a sala percebe a saída, e pode demorar).
		NetManager.send_endgame("quit")
		NetManager.stop()
	MatchConfig.online_active = false

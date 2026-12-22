extends Control
## ranked_screen.gd — a tela da FILA. Aperta PROCURAR e ela fica de pé até
## achar rival; achou, monta a partida sozinha (sem lobby, sem COMEÇAR).
## Quem acha o rival é o autoload Matchmaking; aqui só se decide o que a
## partida vai ser. ver docs/notas/ui__ranked_screen.md#cabecalho

const RankedLayoutScript = preload("res://scripts/ui/ranked/ranked_layout.gd")

## O host espera no máximo isto pelo herói do convidado. Passou, começa assim
## mesmo — vale o sorteio de sempre, ninguém trava numa tela parada.
const ESPERA_HEROI := 2.0

var ui := {}
var _pareado := false
var _comecando := false
var _heroi_do_rival := false

func _ready() -> void:
	ui = RankedLayoutScript.build(self, {"cancel": _on_cancel})
	# A virada de temporada roda antes de desenhar os pontos — senão a tela
	# mostraria o número velho. ver docs/notas/ranking__season.md#cabecalho
	Ranking.refresh_season()
	RankedLayoutScript.set_points(ui, Ranking.tier_name(), Ranking.points)
	RankedLayoutScript.set_season(ui, RankedSeason.label(), RankedSeason.days_text(), RankedSeason.urgent())

	Ranking.forget_rival()
	VersionMark.attach(self)
	Matchmaking.paired.connect(_on_paired)
	Matchmaking.gave_up.connect(_on_gave_up)
	NetManager.match_starting.connect(_on_match_starting)
	NetManager.client_hero_received.connect(_on_client_hero_received)
	NetManager.player_name_received.connect(_on_rival_name)
	NetManager.disconnected.connect(_on_disconnected)
	Matchmaking.start()

func _process(_delta: float) -> void:
	if not _pareado:
		RankedLayoutScript.set_clock(ui, Matchmaking.elapsed)
	RankedLayoutScript.set_rede(ui, NetManager.connection_label())

func _on_paired(as_host: bool) -> void:
	_pareado = true
	RankedLayoutScript.set_state(ui, "ACHOU", UIKit.TINT_GOLD)
	NetManager.send_player_name(PlayerProfile.player_name)
	# A força de cada lado viaja agora: é ela que faz ganhar de alguém mais
	# forte pagar mais. Os dois mandam, cada um guarda a do outro.
	NetManager.send_ranked_profile(Ranking.points)
	if as_host:
		_esperar_heroi()
	else:
		# Sem o perfil o host acha que a sala está vazia (has_remote_peer) e
		# a tela de fim dele nasce com "o outro jogador desconectou".
		NetManager.send_client_profile(Progression.events_unlocked(), true, false)
		NetManager.send_client_hero(str(MatchConfig.player_hero), MatchConfig.player_ultimate_index)

func _on_client_hero_received(hero_id: String, ultimate_index: int) -> void:
	if not NetManager.is_host or hero_id.is_empty():
		return
	MatchConfig.ai_hero = hero_id
	MatchConfig.ai_ultimate_index = ultimate_index
	_heroi_do_rival = true

func _on_rival_name(player_name: String) -> void:
	RankedLayoutScript.set_rival(ui, player_name)

func _esperar_heroi() -> void:
	var passou := 0.0
	while passou < ESPERA_HEROI and not _heroi_do_rival and is_inside_tree():
		await get_tree().process_frame
		passou += get_process_delta_time()
	if is_inside_tree():
		_comecar_como_host()

## RANQUEADA É SEMPRE A MESMA PARTIDA: sem aula, sem partida simplificada e sem
## handicap. Se cada uma pudesse ter regra diferente, os pontos não
## comparariam nada.
## SEM EVENTO por enquanto (pedido dele em 2026-09-20: "não estou certo sobre o
## funcionamento deles ainda"). Variante de torre continua valendo — o que sai
## é só o rolo de eventos. Pra ligar depois: encher online_event_modifiers com
## MatchConfig.ONLINE_EVENT_MODIFIER_IDS.
func _comecar_como_host() -> void:
	if _comecando or not NetManager.is_host:
		return
	_comecando = true
	RankedLayoutScript.set_state(ui, "COMEÇANDO", UIKit.TINT_GOLD)
	NetManager.sim_roles_swapped = false
	MatchConfig.ranked = true
	MatchConfig.teaching_match = false
	MatchConfig.teaching_learner_team = ""
	MatchConfig.first_match_coached = false
	MatchConfig.veteran_handicap_team = ""
	MatchConfig.run_full_systems = true
	MatchConfig.online_event_modifiers.clear()
	MatchConfig.choose_online_map()
	# Sem aula na ranqueada: a única troca possível é a do NAVEGADOR (ver
	# TeachingRoom.web_wants_swap) — ela também troca os heróis de lado.
	TeachingRoom.apply_sim_swap(false)
	var payload: Dictionary = MatchConfig.net_payload()
	payload["swap"] = NetManager.sim_roles_swapped
	NetManager.start_match(payload)

## Chega nos dois lados (local no host, RPC no cliente). Mesmo caminho da sala
## de amigo — ver lobby_screen._on_match_starting.
func _on_match_starting(payload: Dictionary) -> void:
	_comecando = true
	set_process(false)
	MatchConfig.mode = MatchConfig.Mode.ONLINE
	MatchConfig.online_active = true
	if not NetManager.is_host:
		MatchConfig.apply_net_payload(payload)
		NetManager.sim_roles_swapped = bool(payload.get("swap", false))
	# Ranqueada nunca tem guia, nos DOIS lados (o host já zerou o dele).
	MatchConfig.first_match_coached = false
	MatchConfig.online_local_team = "blue" if NetManager.sim_is_host() else "red"
	MatchLoad.abrir(get_tree())

## O rival caiu antes de a partida montar: volta pra fila em vez de morrer numa
## tela parada.
func _on_disconnected() -> void:
	if _comecando:
		return
	_pareado = false
	_heroi_do_rival = false
	RankedLayoutScript.set_rival(ui, "")
	RankedLayoutScript.set_state(ui, "PROCURANDO", UIKit.TINT_SELECTED)
	Matchmaking.start()

func _on_gave_up(reason: String) -> void:
	RankedLayoutScript.set_state(ui, "NINGUÉM AGORA", UIKit.TINT_LOCKED)
	RankedLayoutScript.set_rival(ui, reason)

func _on_cancel() -> void:
	Matchmaking.stop()
	NetManager.stop()
	get_tree().change_scene_to_file("res://scenes/ui/Lobby.tscn")

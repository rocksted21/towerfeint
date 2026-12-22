extends CanvasLayer
## spectate_match.gd — a PARTIDA vista pela PLATEIA (2026-09-25). A plateia roda
## a partida como o convidado (thin-client, time "red"), só que: sem toque
## nenhum (tampa de tela), sem dock, sem prêmio no fim, com o retrato NEUTRO
## (net_spectator_redact.gd) chegando `watch_delay_seconds` atrasado
## (net_spectators.gd). Esta camada é a tampa + o selo ASSISTINDO + SAIR.
## Sem class_name de propósito (regra em net_stream_pacer.gd): quem usa faz preload.
## ver docs/notas/net__spectate_match.md#cabecalho

const LOBBY_SCENE := "res://scenes/ui/Lobby.tscn"
const TUNING: NetMatchTuning = preload("res://tuning/net_match_tuning.tres")
const WatchMoments = preload("res://scripts/net/watch_moments.gd")
const NetSpectators = preload("res://scripts/net/net_spectators.gd")
## Varredura da tampa (esconde dock, liga/desliga a tampa no fim de jogo).
const CHECK_SECONDS := 0.5
## Fim de jogo: quanto tempo o placar fica antes de voltar pra sala.
const END_RETURN_SECONDS := 6.0
## Acima de tudo da partida (turno zero 20, cancelar agendado 30, pausa 129).
const LAYER := 150
## Nós da HUD que são do JOGADOR: plateia não vê.
const HUD_HIDDEN := ["LeftDock", "RightDock", "Speed2x", "ContestPanel", "TowerMenu"]

## Esta cena de partida é da plateia? (liga em enter, desliga na sala)
static var _on := false
## map_seed da última partida assistida: a sala não reabre a mesma.
static var watched_seed := 0
## Recado pra tela da sala mostrar quando a volta foi forçada.
static var note := ""
static var _saved_coached := false
## Já pedi a volta pra sala (botão + relógio + queda não trocam de cena duas vezes).
static var _leaving := false
## Na partida assistida o dono da sala joga de VERMELHO (aula: quem simula é o
## convidado)? A torcida usa pra pôr cada nome do lado certo (watch_crowd.gd).
static var host_swapped := false

var game: Node2D
var _cover: Control
var _beat_label: Label
## TORCIDA: botões de reação (só aparecem num lance) e o teto por virada.
var _react_bar: HBoxContainer
var _react_until_ms := 0
var _react_beat := -1
var _react_used := 0
var _moments = WatchMoments.new()

static func watching() -> bool:
	return _on and MatchConfig.online_active

## A sala avisa que não é mais plateia em partida (tela da sala nasceu).
static func clear() -> void:
	if _on:
		MatchConfig.first_match_coached = _saved_coached
	_on = false
	_leaving = false

## Sala -> partida: carimba a plateia e abre a partida. Sem aula, ranking nem
## placar de rival — quem assiste não é nenhum dos dois.
static func enter(tree: SceneTree, payload: Dictionary) -> void:
	var clean := payload.duplicate(true)
	clean.erase("h2h")
	clean["rk"] = false
	# Aula vira partida simplificada comum: mesmo tabuleiro, sem placa de lição.
	if bool(clean.get("teach", false)):
		clean["full"] = false
	clean["teach"] = false
	clean["teach_learner"] = ""
	MatchConfig.apply_net_payload(clean)
	if not _on:
		_saved_coached = MatchConfig.first_match_coached
	MatchConfig.first_match_coached = false
	MatchConfig.mode = MatchConfig.Mode.ONLINE
	MatchConfig.online_active = true
	MatchConfig.online_local_team = "red"
	NetManager.sim_roles_swapped = false
	_on = true
	_leaving = false
	host_swapped = bool(payload.get("swap", false))
	watched_seed = int(payload.get("map_seed", 0))
	note = ""
	MatchLoad.abrir(tree)

## Partida -> sala. `keep_watching` = continua na plateia esperando a próxima.
static func exit_to_room(tree: SceneTree, keep_watching: bool, reason: String = "") -> void:
	if _leaving:
		return
	_leaving = true
	note = reason
	if not keep_watching:
		NetManager.stop()
	MatchLoad.sair(tree, LOBBY_SCENE)

## net_match.setup chama (adiado, depois da HUD) quando a partida é da plateia.
static func attach(match_node: Node2D) -> void:
	if not watching() or not is_instance_valid(match_node):
		return
	var view = load("res://scripts/net/spectate_match.gd").new()
	view.game = match_node
	match_node.add_child(view)

func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cover = Control.new()
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_cover)
	add_child(_top_bar())
	_react_bar = _reaction_bar()
	add_child(_react_bar)
	var timer := Timer.new()
	timer.wait_time = CHECK_SECONDS
	timer.autostart = true
	timer.process_mode = Node.PROCESS_MODE_ALWAYS
	timer.timeout.connect(_check)
	add_child(timer)
	NetManager.watch_ended.connect(_on_watch_ended)
	NetManager.match_starting.connect(_on_match_starting)
	_check()

func _exit_tree() -> void:
	for pair in [[NetManager.watch_ended, _on_watch_ended], [NetManager.match_starting, _on_match_starting]]:
		var sig: Signal = pair[0]
		if sig.is_connected(pair[1]):
			sig.disconnect(pair[1])

## Selo ASSISTINDO + virada + SAIR, no alto da tela.
func _top_bar() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.position = Vector2(16, 10)
	row.add_child(UIKit.pixel_pill_button("SAIR", UIKit.TINT_IDLE, Vector2(120, 52), 18,
		func(): exit_to_room(get_tree(), false)))
	row.add_child(UIKit.chip("ASSISTINDO", 18, UIKit.TINT_SELECTED, UIKit.TINT_SELECTED, true))
	_beat_label = UIKit.pixel_label("", 18, UIKit.TINT_GOLD)
	_beat_label.custom_minimum_size = Vector2(0, 52)
	_beat_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_beat_label)
	return row

## As reações da torcida, no canto de baixo (onde era a dock do jogador).
func _reaction_bar() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	row.offset_left = 16.0
	row.offset_top = -72.0
	row.offset_bottom = -16.0
	for reaction_id in NetSpectators.REACTIONS:
		row.add_child(UIKit.pixel_pill_button(str(NetSpectators.REACTIONS[reaction_id]), UIKit.TINT_SELECTED,
			Vector2(120, 56), 18, _on_react.bind(str(reaction_id))))
	row.visible = false
	return row

func _on_react(reaction_id: String) -> void:
	var beat := int(game.get("beat")) if is_instance_valid(game) else -1
	if beat != _react_beat:
		_react_beat = beat
		_react_used = 0
	_react_used += 1
	NetManager.send_watch_react(reaction_id)
	_react_until_ms = 0  # uma reação por lance; o próximo lance acende de novo
	_react_bar.visible = false

## Lance novo e ainda sobra reação nesta virada: acende os botões por um tempo.
func _tick_reactions(now: int) -> void:
	var beat := int(game.get("beat"))
	if beat != _react_beat:
		_react_beat = beat
		_react_used = 0
	var over := bool(game.get("game_over"))
	if _moments.tick(game, now) and not over and _react_used < TUNING.watch_reacts_per_beat:
		_react_until_ms = now + int(TUNING.watch_react_window_seconds * 1000.0)
	_react_bar.visible = not over and now < _react_until_ms and _react_used < TUNING.watch_reacts_per_beat

## A cada meio segundo: dock do jogador escondida, tampa só enquanto a partida
## corre (no fim a tela de placar precisa do toque), virada no selo.
func _check() -> void:
	if not is_instance_valid(game):
		return
	var hud: Node = game.get("hud")
	if hud != null:
		for key in HUD_HIDDEN:
			var node := hud.get_node_or_null(key) as CanvasItem
			if node != null and node.visible:
				node.visible = false
	_cover.visible = not bool(game.get("game_over"))
	# A sala caiu enquanto eu carregava (o aviso chegou antes desta tampa existir).
	if not NetManager.in_room():
		exit_to_room(get_tree(), false, "A sala fechou.")
		return
	var beat := int(game.get("beat"))
	_beat_label.text = "VIRADA %d" % beat if beat > 0 else ""
	_tick_reactions(Time.get_ticks_msec())

## ESC / voltar do celular = SAIR (o menu de opções é do jogador).
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		exit_to_room(get_tree(), false)

func _on_watch_ended(reason: String) -> void:
	exit_to_room(get_tree(), false, reason)

## A próxima partida começou antes de eu sair desta: vai direto pra ela.
func _on_match_starting(payload: Dictionary) -> void:
	enter(get_tree(), payload)

## Tela de fim da plateia: sem prêmio, sem revanche. Volta pra sala sozinha.
static func build_end(match_node: Node2D, vbox: VBoxContainer) -> void:
	vbox.add_child(UIKit.pixel_label("VOLTANDO PRA SALA", 18, UIKit.TINT_SELECTED, HORIZONTAL_ALIGNMENT_CENTER))
	var tree := match_node.get_tree()
	vbox.add_child(UIKit.pixel_pill_button("SAIR", UIKit.TINT_IDLE, Vector2(0, 52), 18,
		func(): exit_to_room(tree, false)))
	tree.create_timer(END_RETURN_SECONDS, true, false, true).timeout.connect(func():
		if watching() and is_instance_valid(match_node):
			exit_to_room(tree, true))

## Subtítulo de desistência sem "você" (ver NetSurrender.subtitle).
static func surrender_line(team: String, reason: String) -> String:
	# O lado já traduzido: o molde "%s desistiu." só traduz a parte fixa.
	var side := Lang.t("AZUL" if team == "blue" else "VERMELHO")
	if reason == "lost":
		return "%s caiu da partida." % side
	return "%s desistiu." % side

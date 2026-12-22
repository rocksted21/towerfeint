extends RefCounted
## net_endgame.gd — o que acontece DEPOIS do apito final numa partida online.
## ver docs/notas/net__net_endgame.md#cabecalho

const AUTO_ADVANCE_DELAY := 4.0
const HERO_SELECT_SCENE := "res://scenes/ui/HeroSelect.tscn"
const TITLE_SCENE := "res://scenes/ui/Title.tscn"

var game: Node2D
var _peer_gone := false
var _gone_message := "O outro jogador desconectou."
var _status_label: Label = null

func _init(match_node: Node2D) -> void:
	game = match_node
	# O outro lado já tinha sumido ANTES desta tela nascer (desconexão no meio da partida…
	# ver docs/notas/net__net_endgame.md#bloco-2
	_peer_gone = not NetManager.has_remote_peer()
	if NetManager.local_link_lost():
		_gone_message = "Sua conexão caiu."
	NetManager.peer_left.connect(_on_peer_left)
	NetManager.disconnected.connect(_on_disconnected)
	# "quit" do outro lado ("Sair do Jogo" aqui, ou VOLTAR na tela de personagens dele).
	# ver docs/notas/net__net_endgame.md#bloco-3
	NetManager.endgame_received.connect(_on_endgame_received)

func teardown() -> void:
	for pair in [
		[NetManager.peer_left, _on_peer_left],
		[NetManager.disconnected, _on_disconnected],
		[NetManager.endgame_received, _on_endgame_received],
	]:
		var sig: Signal = pair[0]
		var callable: Callable = pair[1]
		if sig.is_connected(callable):
			sig.disconnect(callable)

## Monta o único botão que sobrou (SAIR) e dispara a espera automática pra
## seleção de personagem — ver cabeçalho.
func build_buttons(vbox: VBoxContainer, theme: Theme) -> void:
	_status_label = Label.new()
	_status_label.theme = theme
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.custom_minimum_size = Vector2(240, 0)
	_status_label.add_theme_font_size_override("font_size", 13)
	_status_label.add_theme_color_override("font_color", game.GOLD)
	_status_label.visible = false
	vbox.add_child(_status_label)

	_add_button(vbox, theme, "Sair do Jogo", _on_quit_pressed)
	if _peer_gone:
		_show_status(_gone_message + " Toque em Sair do Jogo.")
		return
	_wait_then_advance()

func _add_button(vbox: VBoxContainer, theme: Theme, text: String, handler: Callable) -> Button:
	var btn := Button.new()
	btn.theme = theme
	btn.text = text
	btn.custom_minimum_size = Vector2(0, 36)
	UISound.wire_button(btn)
	btn.pressed.connect(handler)
	vbox.add_child(btn)
	return btn

## Espera o dançarino da vitória aparecer e manda os dois pra seleção de personagem…
## ver docs/notas/net__net_endgame.md#wait-then-advance
func _wait_then_advance() -> void:
	# Janela de DESBLOQUEIO na frente (2026-09-25): o relógio só conta depois do OK.
	var layer := game.game_over_screen as CanvasLayer
	if layer != null and not layer.visible:
		await layer.visibility_changed
	if _peer_gone or not is_instance_valid(game):
		return
	await game.get_tree().create_timer(AUTO_ADVANCE_DELAY, true, false, true).timeout
	if _peer_gone or not is_instance_valid(game):
		return
	_go_to(HERO_SELECT_SCENE)

func _on_quit_pressed() -> void:
	NetManager.send_endgame("quit")
	NetManager.stop()
	MatchConfig.online_active = false
	_go_to(TITLE_SCENE)

func _on_endgame_received(choice: String) -> void:
	if choice == "quit":
		_peer_left_ui("O outro jogador saiu da partida.")

func _on_peer_left(_id: int) -> void:
	# A MINHA conexão caiu também chega como peer_left (RelayConnection._on_closed):
	# dizer "o outro desconectou" ao lado de "sua conexão caiu" confundia.
	_peer_left_ui("Sua conexão caiu." if NetManager.local_link_lost() else "O outro jogador desconectou.")

func _on_disconnected() -> void:
	_peer_left_ui("A conexão com o outro jogador caiu.")

func _peer_left_ui(message: String) -> void:
	if _peer_gone:
		return
	_peer_gone = true
	_gone_message = message
	_show_status(message + " Toque em Sair do Jogo.")

func _show_status(text: String) -> void:
	if not is_instance_valid(_status_label):
		return
	_status_label.text = text
	_status_label.visible = true

func _go_to(scene_path: String) -> void:
	MatchLoad.sair(game.get_tree(), scene_path)

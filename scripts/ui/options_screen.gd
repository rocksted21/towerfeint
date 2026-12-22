extends CanvasLayer
## Painel de opções instanciado por cima da cena atual (ver settings_button.gd) —
## por isso é um CanvasLayer solto, não uma cena trocada com change_scene_to_file:
## assim "REINICIAR" recarrega a partida sem perder este overlay no meio do
## caminho, e "FECHAR" só remove o painel e devolve o jogo exatamente onde
## estava.
## ver docs/notas/ui__options_screen.md#cabecalho
##
## O DESENHO saiu daqui em 2026-09-09 (refeito no padrão UIKit, em páginas):
## mora em scripts/ui/options/options_layout.gd. Aqui ficou só o comportamento
## — pausa, rede, reiniciar, desistir. A cena Options.tscn é casca.

## DESISTIR de uma partida online no VOLTAR — ver _on_back_pressed e
## scripts/net/net_surrender.gd.
const NetSurrender = preload("res://scripts/net/net_surrender.gd")
## Pergunta de "tem certeza?" antes de desistir — ver _on_back_pressed.
const ConfirmPrompt = preload("res://scripts/ui/confirm_prompt.gd")

var _layout: OptionsLayout

func _ready() -> void:
	# Enquanto o painel de opções está aberto o jogo inteiro congela (pedido do usuário…
	# ver docs/notas/ui__options_screen.md#bloco-3
	process_mode = Node.PROCESS_MODE_ALWAYS
	# ONLINE NÃO PAUSA (2026-10-13, pedido do usuário: "o pause não pode pausar nada"):
	# o menu abre por cima e a partida segue andando dos DOIS lados. Fora do online
	# congela como sempre. Ver docs/notas/ui__options_screen.md#online-nao-pausa
	if not MatchConfig.online_active:
		get_tree().paused = true
		# Congela o relógio de PAREDE da partida enquanto este menu está aberto — senão os…
		# ver docs/notas/ui__options_screen.md#bloco-5
		_set_match_paused(true)
	# REINICIAR bloqueado em partida ONLINE (pedido do usuário 2026-09-03, depois de…
	# ver docs/notas/ui__options_screen.md#bloco-7
	# O BOTÃO É "HERÓIS", NÃO "SAIR" (2026-09-10, cobrança do usuário: "SAIR tá
	# saindo do jogo"). Ele nunca fechou o jogo — sempre devolveu pra seleção de
	# personagens —, mas o rótulo dizia outra coisa. Existe nos DOIS modos; no
	# online passa pela pergunta de DESISTIR (ver _on_back_pressed).
	var match_node := get_tree().current_scene
	var show_force_turn: bool = match_node != null \
		and match_node.has_method("can_request_force_turn") \
		and bool(match_node.call("can_request_force_turn"))
	_layout = OptionsLayout.build(not MatchConfig.online_active, "HERÓIS", show_force_turn)
	_layout.restart_pressed.connect(_on_restart_pressed)
	_layout.exit_pressed.connect(_on_back_pressed)
	_layout.close_pressed.connect(_on_close_pressed)
	_layout.force_turn_pressed.connect(_on_force_turn_pressed)
	add_child(_layout)

func _on_restart_pressed() -> void:
	queue_free()
	MatchLoad.abrir(get_tree())

## VOLTAR. Fora do online é o que sempre foi: sai da partida pra tela de personagens.
## ver docs/notas/ui__options_screen.md#on-back-pressed
func _on_back_pressed() -> void:
	var match_node := get_tree().current_scene as Node2D
	if MatchConfig.online_active and NetSurrender.available(match_node):
		# Um clique passou a valer a PARTIDA (pedido do usuário 2026-09-05):
		# nada de sair sem perguntar. O menu continua aberto por trás da
		# pergunta — CANCELAR devolve o jogador exatamente onde ele estava.
		ConfirmPrompt.build(
			self,
			"DESISTIR?",
			"Sair agora encerra a partida e conta como DERROTA pra você.\n"
			+ "O outro jogador ganha.",
			"DESISTIR", "CANCELAR",
			_on_surrender_confirmed)
		return
	queue_free()
	MatchLoad.sair(get_tree(), "res://scenes/ui/HeroSelect.tscn")

## Respondeu DESISTIR. Fecha o menu e deixa a partida acabar sozinha — quem
## troca de cena daqui em diante é a tela de fim (ver net_endgame.gd).
func _on_surrender_confirmed() -> void:
	var match_node := get_tree().current_scene as Node2D
	if not NetSurrender.request(match_node):
		# A partida acabou entre a pergunta e a resposta (o outro derrubou meu
		# núcleo enquanto eu lia). Não há mais o que desistir: só fecha.
		queue_free()
		return
	queue_free()

func _on_close_pressed() -> void:
	queue_free()

func _on_force_turn_pressed() -> void:
	var match_node := get_tree().current_scene
	if match_node == null or not match_node.has_method("request_force_turn"):
		return
	# Fecha o menu antes de abrir o modal: assim o modal fica sozinho na tela e
	# o _exit_tree devolve o relogio da partida ao fluxo normal.
	queue_free()
	match_node.call("request_force_turn")

## Um único ponto de "despausar": some qual for o caminho de saída (botão,
## ESC, troca de cena). change_scene_to_file/reload_current_scene não mexem em
## get_tree().paused sozinhos, então tem que ser aqui.
func _exit_tree() -> void:
	# Espelha o _ready(): online nunca pausou, então não tem o que soltar.
	if MatchConfig.online_active:
		return
	get_tree().paused = false
	_set_match_paused(false)

## Avisa a partida (se for este menu aberto DENTRO de uma partida) pra congelar/soltar…
## ver docs/notas/ui__options_screen.md#set-match-paused
func _set_match_paused(paused: bool) -> void:
	var match_node := get_tree().current_scene
	if match_node != null and match_node.has_method("set_match_paused"):
		match_node.set_match_paused(paused)

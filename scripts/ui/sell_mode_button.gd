extends RefCounted
class_name SellModeButton
## sell_mode_button.gd — a MOEDA do VENDER (2026-09-18). VENDER saiu do menu da
## torre e virou MODO: toca a moeda, o tabuleiro acende as torres vendáveis,
## toca a torre. A MENTIRA de venda continuou no menu (ver
## TowerUpgradeIconRow._sell_column).
##
## Desde 2026-09-22 ela não flutua mais no canto: mora DENTRO da dock esquerda,
## no mesmo retângulo do ULTIMATE, e os dois se revezam por fase (ver
## PhaseSlotSwap).
## ver docs/notas/ui__sell_mode_button.md#cabecalho
## O cifrão dourado do PixelLab, 64×64, mesma família dos acao_*.png (a moeda
## de 32px que estava aqui antes subia 2x e ficava borrada).
const ICON_PATH := "res://ui/icones/botoes_ui/acao_vender.png"
## Mesmo apagado do resto do jogo (TowerUpgradeIconRow.DIMMED).
const DIMMED := Color(0.42, 0.38, 0.5, 0.75)
## Armado: a moeda esquenta pra dizer que o próximo toque é no tabuleiro.
const ARMED := Color(1.4, 1.2, 0.7, 1.0)
## Varredura de torres a cada meio segundo, NUNCA por quadro
## ([[feedback_checagem_a_cada_meio_segundo]]).
const SCAN_MS := 500

var game: Node2D
var button: Button
## Hop/hover/flash, os MESMOS do SPEED2X (ver scripts/ui/floating_button_fx.gd).
var fx: FloatingButtonFx
var _next_scan_ms: int = 0
var _sellable: bool = false
## O botão está fora da tela agora? (fase do ULTIMATE ou guia da 1ª partida) —
## serve só pra apagar o FX uma vez na borda.
var _hidden: bool = false


## Veste o nó "LeftDock/SellMode" do MatchHUD e devolve o controlador (null se
## a cena não tiver o botão — build antiga).
## `match_ui` chega por parâmetro (e não por game.match_ui) porque isto roda
## DENTRO do _make_ui — o repasse em game ainda pode não existir.
## `ui` é a CanvasLayer do MatchHUD (não um Control) — daí o tipo solto.
static func build(match_node: Node2D, ui: Node, match_ui) -> SellModeButton:
	var btn := ui.get_node_or_null("LeftDock/SellMode") as Button
	if btn == null:
		return null
	# O RETÂNGULO É DO SLOT, NÃO DO VESTUÁRIO (2026-09-22): `dress` planta o
	# tamanho dos botões flutuantes (100×70) e a moeda agora divide o slot do
	# ULTIMATE (100×62). Guarda os offsets da cena antes e devolve depois — é o
	# que garante que a área de clique dos dois seja a MESMA, sem sobrar borda
	# roubando o toque do slot de baixo. O ícone de 64 continua em escala 1.0,
	# centralizado, vazando 1px pra cima e pra baixo (clip_contents é false).
	var slot_left: float = btn.offset_left
	var slot_top: float = btn.offset_top
	var slot_right: float = btn.offset_right
	var slot_bottom: float = btn.offset_bottom
	FloatingIconButton.dress(btn, ICON_PATH)
	btn.custom_minimum_size = Vector2.ZERO
	btn.offset_left = slot_left
	btn.offset_top = slot_top
	btn.offset_right = slot_right
	btn.offset_bottom = slot_bottom
	btn.size = Vector2(btn.offset_right - btn.offset_left, btn.offset_bottom - btn.offset_top)
	# Só DEPOIS de o retângulo estar no lugar: o FX guarda a posição de repouso
	# no _init e levaria o botão de volta pro lugar errado a cada hop.
	var control := SellModeButton.new()
	control.game = match_node
	control.button = btn
	control.fx = FloatingButtonFx.new(match_node, btn)
	btn.pressed.connect(control._on_pressed)
	match_ui._add_ui_hover_sound(btn)
	return control


## Liga/desliga o modo. Clicar de novo com ele armado desarma — o botão é o
## mesmo lugar pra entrar e pra sair.
func _on_pressed() -> void:
	fx.flash()
	if game.selected_action == "sell":
		game.order_planning._cancel_targeting()
		return
	game.order_planning._select_action("sell")


## Chamado pelo _update_ui: apagado sem torre de pé, quente quando armado.
func tick() -> void:
	if button == null:
		return
	# GUIA DA PRIMEIRA PARTIDA: vender não existe enquanto o novato está sendo
	# ensinado (mesma trava do menu, game.sell_coached_out).
	button.visible = not game.sell_coached_out()
	# SEM DOCK (anel no tabuleiro): VENDER mora no anel da torre.
	if game.board_ring != null and game.board_ring.active():
		button.visible = false
	# A FASE MANDA NO SLOT (2026-09-22): fora do ritual quem ocupa este
	# retângulo é o ULTIMATE. Esconder é melhor que apagar — o slot tem um dono
	# só de cada vez, e um botão cinza ali só faria o jogador tentar.
	var swap: PhaseSlotSwap = game.phase_slot_swap
	if swap != null and not swap.shows_sell():
		button.visible = false
	if not button.visible:
		# Sem hop e sem tween rodando atrás de um botão invisível — e UMA vez
		# só, na borda, não todo quadro da fase inteira.
		if not _hidden:
			_hidden = true
			fx.rest()
		return
	_hidden = false
	# TROCA ESFRIA (ver PhaseSlotSwap.cooling): a fase vira sozinha, e o dedo
	# que já estava descendo no ULTIMATE não pode armar uma venda por engano —
	# nem o contrário, que é o caro dos dois.
	if swap != null and swap.cooling():
		button.disabled = true
		fx.rest()
		fx.set_base_color(DIMMED)
		return
	var now: int = Time.get_ticks_msec()
	if now >= _next_scan_ms:
		_next_scan_ms = now + SCAN_MS
		_sellable = _has_sellable_tower()
	var armed: bool = game.selected_action == "sell"
	button.disabled = not _sellable
	if not _sellable:
		fx.rest()
		fx.set_base_color(DIMMED)
	else:
		fx.set_base_color(ARMED if armed else Color(1, 1, 1, 1))
		# Disponível = o botão pulsa suavemente; armado continua usando a mesma
		# animação para preservar o feedback de "agora toque numa torre".
		fx.set_pulsing(true)
	button.tooltip_text = "VENDER uma torre sua — toque aqui e depois na torre" if _sellable else "Nenhuma torre sua pra vender"


## Existe pelo menos UMA torre vendável do time local? (Sai no primeiro achado
## — a varredura inteira só acontece quando não há nenhuma.)
func _has_sellable_tower() -> bool:
	if game.game_over:
		return false
	var team: String = game._local_build_team()
	for cell in game.towers.keys():
		if TowerSell.can_sell(game, cell, team):
			return true
	return false

extends RefCounted
class_name TowerUpgradeIconRow
## tower_upgrade_icon_row.gd — a dupla de botões do menu de uma torre sua:
## EVOLUIR (real) e MENTIR (o blefe do mesmo upgrade). Substitui os dois
## botões de texto que ficavam ali ("Upgrade Lvl 2" + "MENTIR: EVOLUIR • 40").
## ver docs/notas/towers__tower_upgrade_icon_row.md#cabecalho
const UPGRADE_ICON_PATH := "res://ui/icones/diversos/buff-skill-pixel-art-icons/PNG/Icon46.png"
const FEINT_ICON_PATH := "res://ui/icones/botoes_ui/acao_feint.png"
const UIKit := preload("res://scripts/ui/kit/ui_kit.gd")
const GameLogo := preload("res://scripts/ui/kit/game_logo.gd")
## Medidas do botão. 104×84 é o botão do dock (100×62) esticado pro dedo — o
## jogo é pra celular ([[project_padrao_layout_telas]]) e este menu abre no
## meio do tabuleiro, longe do polegar apoiado na borda.
# Molde único de ação do menu de torre. Construir, evoluir, capturar e
# sabotar precisam ler como a mesma família de botões (inclusive no celular).
const BUTTON_W := 104.0
const BUTTON_H := 84.0
const BUTTON_GAP := 8.0
const ROW_MARGIN_X := 12.0
const ROW_GAP := 20.0
# Menus de Evoluir/Capturar/Sabotar agora têm uma coluna vertical. O cartão
# fica centralizado dentro da largura mínima comum do painel (190px).
const SINGLE_ROW_MARGIN_X := (190.0 - BUTTON_W) * 0.5
## Tarja do nome: os mesmos 25px do dock (MatchUI.NAME_BAND_H).
const NAME_BAND_H := 25.0
const DIMMED := Color(0.42, 0.38, 0.5, 0.75)

## Largura que as colunas exigem do menu: uma coluna cabe nos 190 de sempre;
## duas ou mais (EVOLUIR, ENVIAR, MENTIR-venda) ficam lado a lado.
static func row_width(columns: int = 1) -> float:
	if columns >= 2:
		return BUTTON_W * float(columns) + BUTTON_GAP * float(columns - 1) + ROW_MARGIN_X * 2.0
	return 190.0

## Quantas colunas o `data` do tower_context_menu liga.
static func column_count(data: Dictionary, include_feint: bool = true) -> int:
	return _column_kinds(data, include_feint).size()

## A ordem é a de leitura: as duas ações REAIS primeiro, e a coluna da mentira
## de venda na ponta — desde 2026-09-18 o VENDER de verdade não mora mais aqui
## (ver scripts/ui/sell_mode_button.gd), então a coluna "sell" é só o MENTIR e
## some inteira enquanto a mentira não foi ensinada.
static func _column_kinds(data: Dictionary, include_feint: bool = true) -> Array[String]:
	var kinds: Array[String] = []
	if bool(data.get("can_upgrade", true)):
		kinds.append("upgrade")
	if not (data.get("send", {}) as Dictionary).is_empty():
		kinds.append("send")
	if include_feint and not (data.get("sell", {}) as Dictionary).is_empty():
		kinds.append("sell")
	return kinds

## A moeda de VENDER mudou de casa em 2026-09-18: ela é o botão de modo na
## HUD agora (SellModeButton.ICON_PATH), e não mais um ícone desta fileira.
## ENVIAR (2026-09-17): a bota alada do buff de velocidade — "sai andando".
const SEND_ICON_PATH := "res://ui/icones/buff_velocidade.png"
## A PLACA da coluna de venda: o mesmo ícone do botão de vender da HUD (ver
## SellModeButton.ICON_PATH), aqui só como rótulo apagado.
const SELL_SIGN_ICON_PATH := "res://ui/icones/botoes_ui/acao_vender.png"
## Mais apagada que DIMMED: placa não é botão bloqueado, é cenário.
const SIGN_DIMMED := Color(0.55, 0.52, 0.62, 0.55)

## Desenha a(s) coluna(s) em `menu` começando em `y` e devolve a altura ocupada.
## `data` é o que tower_context_menu montou: next_level, cost, feint_stake,
## feint_blocked, variant — mais, desde 2026-09-14, `can_upgrade` e o
## sub-dicionário `sell` (a segunda coluna).
## ver docs/notas/towers__tower_sell.md#a-coluna-no-menu
static func build(game: Node2D, core: TowerSystem, menu: Control, cell: Vector2i, data: Dictionary, y: float, on_press: Callable, include_feint: bool = true) -> float:
	# EVOLUIR, VENDER e ENVIAR lado a lado, nessa ordem — cada um com a sua
	# mentira logo abaixo. Coluna sozinha (nível 3 sem ENVIAR, por exemplo)
	# fica no meio do painel, no mesmo lugar em que o EVOLUIR estava.
	var kinds := _column_kinds(data, include_feint)
	var height := 0.0
	for index in kinds.size():
		var x: float = SINGLE_ROW_MARGIN_X if kinds.size() == 1 else ROW_MARGIN_X + float(index) * (BUTTON_W + BUTTON_GAP)
		match kinds[index]:
			"upgrade":
				height = maxf(height, _upgrade_column(game, menu, cell, data, x, y, on_press, include_feint))
			"sell":
				# Sozinha (nível 3 sem ENVIAR), a mentira sobe pra linha de cima:
				# não faz sentido um menu com uma linha vazia e um botão só.
				height = maxf(height, _sell_column(game, menu, cell, data.get("sell", {}), x, y, on_press, include_feint, kinds.size() == 1))
			"send":
				height = maxf(height, _send_column(game, menu, cell, data.get("send", {}), x, y, on_press, include_feint))
	return height


## A coluna EVOLUIR + MENTIR.
static func _upgrade_column(game: Node2D, menu: Control, cell: Vector2i, data: Dictionary, x: float, y: float, on_press: Callable, include_feint: bool) -> float:
	var next_level: int = int(data.get("next_level", 2))
	var variant: String = str(data.get("variant", ""))
	# ─── O REAL ─── Também apaga quando o ouro não cobre o custo, igual ao MENTIR.
	var real_tip := "EVOLUIR para Lvl %d" % next_level
	if variant != "":
		real_tip += " · %s" % variant
	var real_cost: int = int(data.get("cost", 0))
	var real_blocked: bool = GoldLedger.gold_of(game, game._local_build_team()) < real_cost
	if real_blocked:
		real_tip += " — ouro insuficiente (%d/%d)" % [GoldLedger.gold_of(game, game._local_build_team()), real_cost]
	var real_button := _dock_button(game, menu, Vector2(x, y), UPGRADE_ICON_PATH, "EVOLUIR", real_cost, real_tip)
	real_button.disabled = real_blocked
	if real_blocked:
		real_button.modulate = DIMMED
	else:
		real_button.pressed.connect(on_press.bind("upgrade", cell))
		game.match_ui._add_ui_hover_sound(real_button)
	# id "feint" e não "feint_upgrade": o identificador de ordem é resolvido
	# pelo alvo lá em _plan_at (a mesma coisa que o botão de texto fazia antes
	# desta dupla existir).
	return _stack_feint(game, menu, cell, x, y, "feint", FeintVocabulary.action("EVOLUIR"),
		"parece um upgrade, não é", data, on_press, include_feint)


## A coluna do VENDER, hoje SÓ a mentira (2026-09-18, relato do usuário: "já
## cliquei errado no vender sendo q queria enviar"). O botão real desceu do
## menu pra moeda da HUD (ver scripts/ui/sell_mode_button.gd): vender de
## verdade é decisão de fora, fingir que vende continua sendo decisão da torre.
## O topo desta coluna fica VAZIO de propósito — é o buraco que diz que o
## VENDER não mora mais aqui.
static func _sell_column(game: Node2D, menu: Control, cell: Vector2i, sell: Dictionary, x: float, y: float, on_press: Callable, include_feint: bool, alone: bool = false) -> float:
	if not include_feint:
		return 0.0
	var feint_blocked: bool = bool(sell.get("feint_blocked", false))
	var feint_stake: int = int(sell.get("feint_stake", 0))
	var feint_y: float = y if alone else y + BUTTON_H + ROW_GAP
	var tip := "%s — parece uma venda, não é" % FeintVocabulary.action("VENDER")
	if feint_blocked:
		tip = "%s — %s" % [FeintVocabulary.action("VENDER"), str(sell.get("feint_reason", "ouro insuficiente (%d)" % feint_stake))]
	# PLACA DO VENDER (2026-09-18, relato dele: "o último da direita não se sabe
	# direito o que é"). O buraco em cima não dizia que aquela mentira era a da
	# VENDA. Volta o ícone do VENDER — mas como PLACA: desabilitado, sem clique
	# e sem som, só pra nomear a coluna. Vender de verdade continua sendo a
	# moeda da HUD (SellModeButton), longe daqui de propósito.
	if not alone:
		var sign_button := _dock_button(game, menu, Vector2(x, y), SELL_SIGN_ICON_PATH, "VENDER", 0, "Vender de verdade é o botão da moeda, na barra lateral")
		sign_button.disabled = true
		sign_button.modulate = SIGN_DIMMED
		sign_button.focus_mode = Control.FOCUS_NONE
	var feint_button := _dock_button(game, menu, Vector2(x, feint_y), FEINT_ICON_PATH, FeintVocabulary.VERB, 0, tip)
	feint_button.disabled = feint_blocked
	if feint_blocked:
		feint_button.modulate = DIMMED
	else:
		feint_button.pressed.connect(on_press.bind("feint_sell", cell))
		game.match_ui._add_ui_hover_sound(feint_button)
	# Sem FeintLinkArrow: a flecha liga a mentira a um botão REAL, e a placa
	# acima não é botão.
	return BUTTON_H if alone else BUTTON_H * 2.0 + ROW_GAP


## A coluna ENVIAR + MENTIR: custo por nível da torre.
## ver docs/notas/towers__tower_march.md#menu
static func _send_column(game: Node2D, menu: Control, cell: Vector2i, send: Dictionary, x: float, y: float, on_press: Callable, include_feint: bool) -> float:
	var send_cost: int = game.tower_march.send_cost(cell)
	var real_button := _dock_button(game, menu, Vector2(x, y), SEND_ICON_PATH, "ENVIAR", send_cost,
		"ENVIAR a torre pra lane por %d de ouro — ela não volta" % send_cost)
	var real_blocked: bool = GoldLedger.gold_of(game, game._local_build_team()) < send_cost
	if real_blocked:
		real_button.disabled = true
		real_button.modulate = DIMMED
		real_button.tooltip_text = "ouro insuficiente (%d/%d)" % [GoldLedger.gold_of(game, game._local_build_team()), send_cost]
	else:
		real_button.pressed.connect(on_press.bind("send", cell))
		game.match_ui._add_ui_hover_sound(real_button)
	return _stack_feint(game, menu, cell, x, y, "feint_send", FeintVocabulary.action("ENVIAR"),
		"parece um envio, não é", send, on_press, include_feint)


## O MENTIR embaixo da ação real, com a flecha ligando os dois. Devolve a
## altura total da coluna.
static func _stack_feint(game: Node2D, menu: Control, cell: Vector2i, x: float, y: float, press_id: String, verb_tip: String, tail: String, data: Dictionary, on_press: Callable, include_feint: bool) -> float:
	# Guia da primeira partida: enquanto o MENTIR não foi ensinado, só a ação real.
	if not include_feint:
		return BUTTON_H
	var feint_blocked: bool = bool(data.get("feint_blocked", false))
	var feint_stake: int = int(data.get("feint_stake", 0))
	var feint_y: float = y + BUTTON_H + ROW_GAP
	var feint_tip := "%s — %s" % [verb_tip, tail]
	if feint_blocked:
		feint_tip = "%s — %s" % [verb_tip, str(data.get("feint_reason", "ouro insuficiente (%d)" % feint_stake))]
	# Sem número aqui: a aposta continua no tooltip e no apagado.
	var feint_button := _dock_button(game, menu, Vector2(x, feint_y), FEINT_ICON_PATH, FeintVocabulary.VERB, 0, feint_tip)
	feint_button.disabled = feint_blocked
	if feint_blocked:
		# Apagado, NÃO removido — mesma leitura da fileira de construção: a
		# mentira existe, é a carteira que ainda não alcança.
		feint_button.modulate = DIMMED
	else:
		feint_button.pressed.connect(on_press.bind(press_id, cell))
		game.match_ui._add_ui_hover_sound(feint_button)
	FeintLinkArrow.spawn(menu, x + BUTTON_W * 0.5, y + BUTTON_H + 3.0, y + BUTTON_H + ROW_GAP - 3.0, feint_blocked)
	return BUTTON_H * 2.0 + ROW_GAP

## Um botão no molde do dock: ícone inteiro, chip de preço no canto, tarja com a…
## ver docs/notas/towers__tower_upgrade_icon_row.md#dock-button
## `band_h` = altura da tarja do nome. O padrão é a do dock; a fileira do
## MENTIR (cartão grande, ver TowerBuildIconRow) pede uma tarja maior pra
## caber a palavra em corpo de celular.
static func _dock_button(game: Node2D, menu: Control, pos: Vector2, icon_path: String, word: String, price: int, tip: String, w: float = BUTTON_W, h: float = BUTTON_H, word_font: int = 15, coin_before: bool = false, band_h: float = NAME_BAND_H) -> Button:
	var button := Button.new()
	button.theme = game.ARCANE_THEME
	button.position = pos
	button.size = Vector2(w, h)
	button.tooltip_text = tip
	button.clip_contents = true
	menu.add_child(button)
	# Ícone INTEIRO, parando ACIMA da tarja (mesma razão do `whole_icon` do
	# dock: estas artes foram escolhidas pela SILHUETA, e cobrir o botão
	# cortando as bordas é jogar fora a única coisa que elas têm).
	var icon := TextureRect.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if icon_path != "" and ResourceLoader.exists(icon_path):
		icon.texture = load(icon_path)
	button.add_child(icon)
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 3
	icon.offset_top = 3
	icon.offset_right = -3
	icon.offset_bottom = -(band_h + 1.0)
	# Tarja do nome.
	var band := ColorRect.new()
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.color = Color(0, 0, 0, 0.78)
	button.add_child(band)
	band.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	band.offset_left = 3
	band.offset_top = -band_h
	band.offset_right = -3
	band.offset_bottom = -3
	# PREÇO 0 = SEM CHIP (2026-09-09): é assim que o MENTIR pede pra aparecer —
	# o número dourado no canto lia como preço de loja e fazia a pessoa achar
	# que ia pagar ouro pra blefar. Sem número, sobra a máscara e a palavra.
	if price <= 0:
		_word_band(game, button, word, word_font, band_h)
		return button
	# Chip escuro do preço — a "faixa atrás" que o número dourado pedia.
	var chip := ColorRect.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.color = Color(0, 0, 0, 0.72)
	button.add_child(chip)
	chip.anchor_left = 1.0
	chip.anchor_right = 1.0
	chip.offset_left = -MatchUI.PRICE_CHIP_W
	chip.offset_right = -4
	chip.offset_top = 4
	chip.offset_bottom = 4 + MatchUI.PRICE_CHIP_H
	var price_label := Label.new()
	price_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price_label.theme = game.ARCANE_THEME
	price_label.text = str(price)
	price_label.add_theme_font_override("font", GameLogo.pixel_font())
	price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	price_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# Fonte e chip vêm de MatchUI — é o dock que manda no tamanho do preço, e
	# duplicar o número aqui garantiria que os dois divergissem no próximo
	# ajuste.
	price_label.add_theme_font_size_override("font_size", MatchUI.PRICE_FONT_SIZE)
	price_label.add_theme_color_override("font_color", Color(1.0, 0.83, 0.42))
	price_label.add_theme_constant_override("outline_size", 4)
	price_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	button.add_child(price_label)
	price_label.anchor_left = 1.0
	price_label.anchor_right = 1.0
	price_label.offset_left = -MatchUI.PRICE_CHIP_W
	price_label.offset_right = -4
	price_label.offset_top = 4
	price_label.offset_bottom = 4 + MatchUI.PRICE_CHIP_H
	# MOEDA DE OURO antes do número (2026-09-09, pedido do usuário): a mesma
	# moeda do aviso "Pague em" da guia — associa o custo à plaquinha do herói.
	if coin_before and price > 0:
		var coin := TextureRect.new()
		coin.texture = game.COIN_TEXTURE
		coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		button.add_child(coin)
		coin.anchor_left = 1.0
		coin.anchor_right = 1.0
		coin.offset_left = -(MatchUI.PRICE_CHIP_W + MatchUI.PRICE_CHIP_H + 1.0)
		coin.offset_right = -(MatchUI.PRICE_CHIP_W + 1.0)
		coin.offset_top = 4
		coin.offset_bottom = 4 + MatchUI.PRICE_CHIP_H
	_word_band(game, button, word, word_font, band_h)
	return button


## A palavra por cima da tarja — sai daqui pra que o caminho "sem preço" (o
## MENTIR) termine no mesmo rodapé sem duplicar o Label.
static func _word_band(game: Node2D, button: Button, word: String, word_font: int, band_h: float = NAME_BAND_H) -> void:
	var word_label := Label.new()
	word_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	word_label.theme = game.ARCANE_THEME
	word_label.text = UIKit.fold_accents(word)
	word_label.add_theme_font_override("font", GameLogo.pixel_font())
	word_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# 15 = MatchUI.NAME_FONT_SIZE_MAX, o mesmo que "PORRADA" e "ELITE" usam no
	# dock (a função de encaixe de lá só desce disso quando a palavra não cabe,
	# e EVOLUIR/MENTIR cabem folgados nos 104px).
	word_label.add_theme_font_size_override("font_size", maxi(word_font, 13))
	# O nome da ação é o título do botão: amarelo do jogo, sem o texto branco
	# que antes competia com o ícone.
	word_label.add_theme_color_override("font_color", UIKit.TINT_GOLD)
	word_label.add_theme_constant_override("outline_size", 5)
	word_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	button.add_child(word_label)
	word_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	word_label.offset_left = 0
	word_label.offset_top = -band_h
	word_label.offset_right = 0
	word_label.offset_bottom = -3

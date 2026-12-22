extends RefCounted
class_name MatchUIDock
## match_ui_dock.gd — o DOCK (quebra de MatchUI.gd, 2026-09-09). Os botões de
## ação e de torre no rodapé: como cada um se veste (ícone do arquétipo, nome
## que encolhe pra caber, chip de preço), o pisca do clique, o preço de cada
## ação, o botão do ultimate, a fileira de buffs do herói e o botão de
## INTERROMPER.
## ver docs/notas/ui__match_ui_dock.md#cabecalho
var game: Node2D
var core: MatchUI
const UIKit := preload("res://scripts/ui/kit/ui_kit.gd")
const GameLogo := preload("res://scripts/ui/kit/game_logo.gd")
const CardHand := preload("res://scripts/ui/card_hand/card_hand.gd")

func _init(match_node: Node2D, match_ui: MatchUI) -> void:
	game = match_node
	core = match_ui

## `show_name`: escreve o nome na tarja embaixo do ícone.
## ver docs/notas/ui__match_ui_dock.md#style-dock-button
func _style_dock_button(btn: Button, icon_path: String, name_node: String, cost_node: String, show_cost: bool, wrap_name: bool = false, whole_icon: bool = false, show_name: bool = true) -> void:
	var band_h := core.NAME_BAND_H_WRAP if wrap_name else core.NAME_BAND_H
	# Também veste o próprio Button: além dos rótulos montados abaixo, qualquer
	# texto nativo que uma variação do dock adicionar no futuro já nasce pixel.
	UIKit.pixel_button_font(btn, 15)
	btn.clip_contents = true
	var swatch := btn.get_node_or_null("Swatch") as ColorRect
	if swatch != null:
		swatch.visible = false

	var icon := btn.get_node_or_null("IconFace") as TextureRect
	if icon == null:
		icon = TextureRect.new()
		icon.name = "IconFace"
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		btn.add_child(icon)
	btn.move_child(icon, 0)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if whole_icon else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 3
	icon.offset_top = 3
	icon.offset_right = -3
	# O ícone vai SEMPRE até o rodapé do botão — a tarja do nome corre POR CIMA dele…
	# ver docs/notas/ui__match_ui_dock.md#bloco-3
	icon.offset_bottom = -3.0
	if icon_path != "" and ResourceLoader.exists(icon_path):
		icon.texture = load(icon_path)

	var band := btn.get_node_or_null("NameBand") as ColorRect
	if band == null:
		band = ColorRect.new()
		band.name = "NameBand"
		band.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(band)
	# Alpha 0.5: a tarja agora fica EM CIMA do ícone inteiro (não mais num vão
	# vazio), então precisa deixar o desenho respirar por trás do texto. O
	# contorno preto de 5px do rótulo (ver mais abaixo) segura a leitura.
	band.color = Color(0, 0, 0, 0.5)
	btn.move_child(band, 1)
	band.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	band.offset_left = 3
	band.offset_top = -band_h
	band.offset_right = -3
	band.offset_bottom = -3

	var name_label := btn.get_node_or_null(name_node) as Label
	if name_label != null:
		btn.move_child(name_label, btn.get_child_count() - 1)
		name_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		# 2px de cada lado (2026-09-20): o rótulo ia de borda a borda e palavras
		# de 8 letras encostavam na moldura. `_fitted_name_font_size` mede a
		# mesma folga, então nada passa da caixa.
		name_label.offset_left = NAME_SIDE_PAD
		name_label.offset_top = -band_h
		name_label.offset_right = -NAME_SIDE_PAD
		name_label.offset_bottom = -3
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap_name else TextServer.AUTOWRAP_OFF
		# Todos os rótulos dos docks usam a fonte pixel do jogo. Aplicar a fonte
		# antes do ajuste permite que nomes longos sejam medidos com a métrica
		# correta, em vez de cortar depois de trocar a fonte.
		name_label.text = UIKit.fold_accents(name_label.text)
		name_label.add_theme_font_override("font", GameLogo.pixel_font())
		name_label.add_theme_font_size_override("font_size", _fitted_name_font_size(btn, name_label, wrap_name))
		name_label.add_theme_color_override("font_color", Color(1, 0.98, 0.92))
		name_label.add_theme_constant_override("outline_size", 5)
		name_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))

	# SEM NOME: esconde a tarja e o rótulo e devolve a altura toda pro ícone.
	# Feito depois de montar tudo pra o caminho COM nome ficar intocado.
	if not show_name:
		if band != null:
			band.visible = false
		if name_label != null:
			name_label.visible = false
		icon.offset_bottom = -3.0

	var cost := btn.get_node_or_null(cost_node) as Control
	if cost != null and not show_cost:
		cost.visible = false
	elif cost != null:
		# Chip de custo CENTRALIZADO, uma linha acima do título (pedido do usuário…
		# ver docs/notas/ui__match_ui_dock.md#chip
		var chip := btn.get_node_or_null("CostChip") as ColorRect
		if chip == null:
			chip = ColorRect.new()
			chip.name = "CostChip"
			chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(chip)
		# 2026-09-05: o preço saiu do MEIO do botão pro CANTO SUPERIOR DIREITO, e a moedinha…
		# ver docs/notas/ui__match_ui_dock.md#bloco-5
		chip.color = Color(0, 0, 0, 0.72)
		btn.move_child(chip, 2)
		chip.anchor_left = 1.0
		chip.anchor_right = 1.0
		chip.anchor_top = 0.0
		chip.anchor_bottom = 0.0
		chip.offset_left = -core.PRICE_CHIP_W
		chip.offset_right = -4
		chip.offset_top = 4
		chip.offset_bottom = 4 + core.PRICE_CHIP_H
		btn.move_child(cost, btn.get_child_count() - 1)
		cost.anchor_left = 1.0
		cost.anchor_right = 1.0
		cost.anchor_top = 0.0
		cost.anchor_bottom = 0.0
		cost.offset_left = -core.PRICE_CHIP_W
		cost.offset_right = -4
		cost.offset_top = 4
		cost.offset_bottom = 4 + core.PRICE_CHIP_H
		var cost_box := cost as HBoxContainer
		if cost_box != null:
			cost_box.alignment = BoxContainer.ALIGNMENT_CENTER
		# A moeda embutida do .tscn (CostIcon dentro do HBox) fica DESLIGADA — ela
		# espremia o número pra 1 dígito no chip estreito.
		var coin := cost.get_node_or_null("CostIcon") as Control
		if coin != null:
			coin.visible = false
		# MOEDINHA FORA (2026-09-20, pedido dele: "tira essas moedinhas do meio
		# dos botões, tá poluindo"). Ela morava à esquerda do chip desde
		# 2026-09-09 pra amarrar custo <-> ouro; hoje o número dourado no canto
		# já é lido como preço, e a moeda só sujava a arte do ícone. Se alguma
		# cena antiga ainda tiver o nó, ele some aqui.
		var side_coin := btn.get_node_or_null("TowerCostCoin") as TextureRect
		if side_coin != null:
			side_coin.visible = false
		var cnum := cost.get_node_or_null("CostNumber") as Label
		if cnum != null:
			cnum.add_theme_font_override("font", GameLogo.pixel_font())
			cnum.add_theme_font_size_override("font_size", core.PRICE_FONT_SIZE)
			cnum.add_theme_color_override("font_color", Color(1.0, 0.83, 0.42))
			cnum.add_theme_constant_override("outline_size", 4)
			cnum.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))

## Piscada rápida de confirmação de clique (pedido do usuário 2026-08-31: sem nenhum…
## ver docs/notas/ui__match_ui_dock.md#flash-button-click
func _flash_button_click(btn: Button) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	var prev_tween: Tween = btn.get_meta("_click_flash_tween", null)
	if prev_tween != null and prev_tween.is_valid():
		prev_tween.kill()
	btn.modulate = Color(1, 1, 1, 1)
	var tween := game.create_tween()
	btn.set_meta("_click_flash_tween", tween)
	tween.tween_property(btn, "modulate", Color(2.0, 2.0, 2.0, 1.0), 0.05)
	tween.tween_property(btn, "modulate", Color(1, 1, 1, 1), 0.16)

## Ícone do arquétipo (herói escolhido, ver game._hero_button_icon) no botão do dock…
## ver docs/notas/ui__match_ui_dock.md#apply-archetype-icon
func _apply_archetype_icon(btn: Button, slot: String) -> void:
	# PADRONIZADO ENTRE OS HERÓIS (2026-09-05, pedido do usuário: "deixar todos os botões…
	# ver docs/notas/ui__match_ui_dock.md#path
	var path: String = ProgressionCatalog.archetype_icon_path(slot)
	# show_name TRUE de novo (2026-09-08, 2ª passada): PORRADA/ELITE/DISTÂNCIA
	# voltam, agora na tarja translúcida por cima do ícone inteiro — ver o
	# cabeçalho de _style_dock_button.
	_style_dock_button(btn, path, "NameLabel", "CostLabel", true, false, true, true)
	ActionButtonAccent.apply_swatch(btn)

## Preço atual de cada ação do dock direito.
## ver docs/notas/ui__match_ui_dock.md#action-cost-text
func _action_cost_text(action: String) -> String:
	if action == "send":
		return "10/20/30"
	if action == "feint" and game.MATCH_TUNING.feint_costs_real_price:
		return "–"
	return "%d" % _action_cost(action)

## Preço em OURO usado pelas contas (afford, IA, auto-avanço).
## ver docs/notas/ui__match_ui_dock.md#action-cost
func _action_cost(action: String) -> int:
	match action:
		"feint":
			return game.FEINT_COST
		"capture":
			return game.CAPTURE_COST
		"profane":
			return game.PROFANAR_COST
		"interrupt":
			# Desde 2026-09-06 quase sempre ZERO: interromper custa CARGA, não ouro (ver…
			# ver docs/notas/ui__match_ui_dock.md#bloco-11
			return game.interrupt_charges.gold_cost(game._local_build_team()) if game.interrupt_charges != null else game.INTERRUPT_COST
	return 0

## Maior corpo de fonte em que o nome ainda CABE na largura do botão, de 15 pra baixo…
## ver docs/notas/ui__match_ui_dock.md#name-font-size-max
## Respiro do rótulo até a moldura, de cada lado. É pouco de propósito: a
## fonte pixel é quadrada e cada pixel a mais aqui é uma letra a menos lá.
const NAME_SIDE_PAD := 2.0
const NAME_FONT_SIZE_MAX := 16
const NAME_FONT_SIZE_MIN := 12

func _fitted_name_font_size(btn: Button, label: Label, wrap_name: bool) -> int:
	if wrap_name:
		return 13
	var font := label.get_theme_font("font")
	if font == null:
		return NAME_FONT_SIZE_MAX
	# A MESMA folga que o rótulo tem de margem (NAME_SIDE_PAD de cada lado):
	# medir com uma folga diferente da real era o que deixava CAPTURAR/ESPECIAL
	# colados na moldura e DISTÂNCIA passando por fora dela.
	var avail: float = maxf(btn.offset_right - btn.offset_left - NAME_SIDE_PAD * 2.0, 1.0)
	var size_px := NAME_FONT_SIZE_MAX
	while size_px > NAME_FONT_SIZE_MIN:
		if font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_CENTER, -1, size_px).x <= avail:
			break
		size_px -= 1
	return size_px

## Ícone da ação (feint/capturar/profanar/interromper, ver ACTION_ICONS) no
## botão do dock direito. COM chip de custo, igual aos arquétipos.
func _apply_action_icon(btn: Button, action: String) -> void:
	# show_name TRUE (2026-09-08, 2ª passada): mesma régua do dock esquerdo —
	# rótulo na tarja translúcida, ícone inteiro até o rodapé.
	# EVOLUIR tem preço por torre mostrado na barra; ENVIAR mostra sua escala
	# por nível no dock e o preço exato aparece ao mirar a torre.
	var show_cost: bool = action != "upgrade"
	_style_dock_button(btn, str(game.ACTION_ICONS.get(action, "")), "ActionName", "ActionCost", show_cost, false, true, true)
	# Anel de cor + selo de forma por CIMA de tudo (2026-09-05) — o que faz os quatro…
	# ver docs/notas/ui__match_ui_dock.md#bloco-13
	ActionButtonAccent.apply(btn, action)

## Dispatcher dos 4 botões de arquétipo (ver _make_ui) — constrói de verdade por…
## ver docs/notas/ui__match_ui_dock.md#on-tower-slot-pressed
func _on_tower_slot_pressed(slot: String) -> void:
	var team: String = game._local_build_team()
	if not game.tower_system._has_free_tower_footprint(slot, team):
		AudioManager.play_ui("Erro")
		game.status = "SEM ESPAÇO para essa torre na sua zona de construção."
		game.match_ui._update_ui()
		return
	# FASE DE COMBATE: guarda em vez de recusar (ver TurnPhase.buffer).
	# ver docs/notas/ui__match_ui_dock.md#bloco-15
	if game.turn_phase != null and not game.turn_phase.can_act():
		game.order_planning._buffer_out_of_phase("tower", slot, game.tower_system._tower_slot_label(slot))
		return
	if game.selected_action == "feint":
		game.tower_system._start_tower_feint(slot)
		return
	# Clique no arquétipo entra DIRETO na mira, com a variante que o jogador equipou na…
	# ver docs/notas/ui__match_ui_dock.md#bloco-16
	game.tower_system._start_tower_build(slot, MatchConfig.player_variant(slot))

## O BOTÃO JUNTAR (2026-09-14, ver scripts/match/wave_hold.gd): liga/desliga a
## virada em que as torres seguram a leva. Toggle, não ação — quem segura a
## leva ainda quer construir, então isto não passa por _select_action nem gasta
## a ação do turno.
## ver docs/notas/match__wave_hold.md#botao
func _on_wave_hold_pressed() -> void:
	if game.wave_hold == null or game.game_over or not game.capture_contest.is_empty():
		return
	# SEM TRAVA DE FASE (2026-09-14, 2ª passada — o usuário testou: "clica e nada
	# acontece"). Ele estava clicando durante o COMBATE, onde o dock inteiro fica
	# desligado, e o botão engolia o toque calado. O JUNTAR é o único verbo que
	# não precisa da janela: não gasta a ação do turno, não mira nada e só surte
	# efeito na virada. Pior: o combate é justamente QUANDO se vê a linha travar,
	# que é a hora de decidir segurar a leva.
	# ver docs/notas/match__wave_hold.md#sem-trava-de-fase
	# Time LOCAL, não "blue": no cliente online quem segura este dock é o
	# vermelho (ver arcane_feint_match._local_build_team).
	var me: String = game._local_build_team()
	if not game.wave_hold.available(me):
		return
	var want: bool = not game.wave_hold.armed(me)
	# ONLINE: o cliente acende na hora (senão o botão só responderia no retrato
	# seguinte) e manda a intenção; quem escreve o estado de verdade é o host, e
	# o próximo retrato confirma ou desfaz (ver NetMatch._on_order_received).
	if game.net_match != null and game.net_match.is_client():
		game.net_match.client_send_hold_wave(want)
	game.wave_hold.set_armed(me, want)


## O CHIP DO BOTÃO INTERROMPER (2026-09-06).
## ver docs/notas/ui__match_ui_dock.md#dress-interrupt-button
func _dress_interrupt_button(button: Button, cost_label: Label) -> void:
	var ammo: InterruptCharges = game.interrupt_charges
	# Time LOCAL, não "blue": no cliente online quem segura este dock é o
	# vermelho (ver arcane_feint_match._local_build_team).
	var me: String = game._local_build_team()
	InterruptChargeDockPips.apply(button, ammo, me)
	if cost_label != null and (ammo == null or not ammo.tuning.enabled):
		cost_label.modulate = Color.WHITE

## Botão do ULTIMATE de herói (5º slot do dock esquerdo, ver MatchHUD.tscn…
## ver docs/notas/ui__match_ui_dock.md#update-hero-skill-button
func _update_hero_skill_button() -> void:
	if game.hero_skill_button == null:
		return
	var btn: Button = game.hero_skill_button
	# SEM DOCK (anel no tabuleiro): o botão continua existindo, no canto de baixo
	# ao lado do INTERROMPER (ver DocklessHud) — "tá ruim ficar procurando o
	# herói, já perdi uma por causa disso" (2026-09-24). Segue as mesmas regras.
	# Desde 2026-09-03 o ultimate funciona pros dois times — este botão sempre lê o time…
	# ver docs/notas/ui__match_ui_dock.md#team
	# MÃO DE CARTAS: o ULTIMATE é uma carta; o botão dorme escondido (ver card_hand.gd).
	if CardHand.owns(game, "ultimate"):
		btn.visible = false
		HeroUltimateButtonFx.sleep(btn)
		return
	var team: String = game._local_build_team()
	var used: bool = game.hero_ultimate_system.is_used(team)
	var armed: bool = game.hero_ultimate_system.is_armed(team)
	var ready: bool = game.hero_ultimate_system.is_available(team)
	# TELA DE PREPARAÇÃO (Turno Zero): o botão SOME, dos dois lados (ver…
	# ver docs/notas/ui__match_ui_dock.md#bloco-20
	if game.hero_ultimate_system.in_preparation():
		btn.visible = false
		HeroUltimateButtonFx.sleep(btn)
		return
	# A FASE MANDA NO SLOT (2026-09-22): na fase de ritual este mesmo retângulo
	# é do VENDER (ver PhaseSlotSwap e SellModeButton). Some inteiro em vez de
	# apagar — dois donos no mesmo lugar não podem aparecer juntos nem por um
	# quadro.
	var swap: PhaseSlotSwap = game.phase_slot_swap
	if swap != null and not swap.shows_ultimate():
		btn.visible = false
		HeroUltimateButtonFx.sleep(btn)
		return
	btn.visible = true
	# O véu "ChargeDim" (a barra de carga que enchia da esquerda pra direita conforme o…
	# ver docs/notas/ui__match_ui_dock.md#stale-dim
	var stale_dim := btn.get_node_or_null("ChargeDim")
	if stale_dim != null:
		stale_dim.queue_free()
	# TROCA ESFRIA (2026-09-22): o combate começa sozinho e o VENDER vira
	# ULTIMATE debaixo do dedo. Como o clique JÁ ULTA e o uso é um por partida,
	# o botão nasce dormindo por PhaseSlotSwap.cooling() — apagado de verdade,
	# não só ignorando o toque, pra não parecer travado.
	if swap != null and swap.cooling():
		ready = false
	# `ready` já inclui a fase: o botão só aceita clique durante o combate, quando
	# _try_ultimate inicia o golpe imediatamente.
	btn.disabled = not ready
	# Brilho/pulso + partículas vazando da dock: agora valem a PARTIDA INTEIRA
	# enquanto sobrar o uso (antes só depois de encher a carga). Ver
	# scripts/ui/hero_ultimate_button_fx.gd.
	HeroUltimateButtonFx.update(btn, ready, used or armed, game.animation_clock)
	# Depois do FX, sempre: o selo escreve por cima. Ver hero_ultimate_seal.gd.
	HeroUltimateSeal.update(btn, used or armed, game.animation_clock, game.hero_ultimate_system.uses_left(team))

## Ícones de CÉLULA DE ATRIBUTO carregada (game.hero_buff[team]…
## ver docs/notas/ui__match_ui_dock.md#update-hero-buff-row
func _update_hero_buff_row() -> void:
	var local_team: String = game._local_build_team()
	var enemy_team: String = "red" if local_team == "blue" else "blue"
	for entry in [[local_team, "LeftDock/HeroBuffRow"], [enemy_team, "RightDock/HeroBuffRow"]]:
		var team: String = entry[0]
		var row: Node = game.hud.get_node_or_null(String(entry[1]))
		if row == null:
			continue
		var buffs: Dictionary = game.hero_buff.get(team, {})
		for attr in ["forca", "defesa", "velocidade"]:
			var icon := row.get_node_or_null("Icon_%s" % attr) as TextureRect
			if icon != null:
				icon.visible = buffs.has(attr)

## Cor final de um botão do dock, já contando o religamento em cascata (ver
## dock_relight_layer.gd). Fora da onda devolve `base` sem tocar em nada — é
## por isso que dá pra chamar isto em todo botão, todo quadro, sem pensar.
func _relit(button: Button, base: Color) -> Color:
	if core._dock_relight == null:
		return base
	return core._dock_relight.tint(button, base)

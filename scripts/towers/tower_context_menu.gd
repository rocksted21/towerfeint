extends RefCounted
class_name TowerContextMenu
## tower_context_menu.gd — o menu de contexto do tabuleiro (o painel
## game.tower_menu): monta a lista de ações pra uma célula/torre clicada,
## desenha o painel e o posiciona sem invadir os docks laterais. Tirado de
## tower_system.gd em 2026-08-31 — só reorganização, nenhum comportamento
## mudou.
## ver docs/notas/towers__tower_context_menu.md#cabecalho
const TowerBuildIconRowScript = preload("res://scripts/towers/tower_build_icon_row.gd")
const TowerUpgradeIconRowScript = preload("res://scripts/towers/tower_upgrade_icon_row.gd")
const TowerActionPairRowScript = preload("res://scripts/towers/tower_action_pair_row.gd")
const UIKit := preload("res://scripts/ui/kit/ui_kit.gd")

var game: Node2D
var core: TowerSystem

func _init(match_node: Node2D, tower_system: TowerSystem) -> void:
	game = match_node
	core = tower_system

## `team` = de qual lado é a leitura do menu.
## ver docs/notas/towers__tower_context_menu.md#open-tower-menu
## `feint_only` = veio do botão MENTIR do dock (2026-09-17): a célula vazia
## abre a fileira dos 4 arquétipos em modo blefe (ver TowerBuildIconRow.
## build_row). Desde 2026-09-22 é o ÚNICO menu que uma célula vazia abre.
func _open_tower_menu(cell: Vector2i, team: String = "blue", pointer_screen_position: Vector2 = Vector2(-1.0, -1.0), feint_only: bool = false) -> void:
	if game.tower_menu == null:
		return
	# GUIA DA PRIMEIRA PARTIDA: durante a aula o menu só abre onde a etapa
	# manda (ver game.coach_menu_blocked). Antes ele subia com os quatro
	# CONSTRUIR apagados, e isso lê como "dá pra construir".
	if game.coach_menu_blocked(cell):
		return
	var foe := "red" if team == "blue" else "blue"
	for child in game.tower_menu.get_children():
		game.tower_menu.remove_child(child)
		child.queue_free()
	var owner: String = game.towers.get(cell, "")
	# Torre ENVIADA (de saída ou marchando, ver TowerMarch): não tem menu.
	if game.tower_march != null and game.tower_march.away(cell):
		_close_tower_menu()
		return
	var enemy_project_here: bool = game.ritual_system._has_enemy_project_at(cell, team)
	# ─────────────── CLIQUE NO HERÓI INIMIGO (2026-09-05) ─────────────── Pedido do…
	# ver docs/notas/towers__tower_context_menu.md#foe-hero-ritual
	var foe_hero_ritual: Vector2i = Vector2i(-1, -1)
	var own_here_check: bool = game.ritual_system._has_blue_project_at(cell) if team == "blue" else game.ritual_system._has_enemy_project_at(cell, foe)
	if owner.is_empty() and not enemy_project_here and not own_here_check:
		foe_hero_ritual = game.ritual_system.interrupt_target_for_cell(cell, team)
	if foe_hero_ritual != Vector2i(-1, -1):
		game.tower_menu_target = cell
		var hero_actions: Array[Array] = [["interrupt", _interrupt_label(team)]]
		var no_badges: Array[Dictionary] = []
		# O alvo do botão é o RITUAL, não o herói: é o ritual que se cancela, e
		# é pra perto dele que a investida leva o nosso herói (o inimigo pode
		# estar a caminho, ainda longe da obra).
		_render_context_menu(cell, "HERÓI INIMIGO", no_badges, hero_actions, "", foe_hero_ritual, false, team, {}, true, {}, true, pointer_screen_position)
		return
	var own_project_here: bool = (game.ritual_system._has_blue_project_at(cell) if team == "blue" else game.ritual_system._has_enemy_project_at(cell, foe))
	var own_paused: Dictionary = game.blue_paused_project if team == "blue" else game.red_paused_project
	var own_active_project: Dictionary = game.blue_project if team == "blue" else game.red_project
	var paused_here_check: Dictionary = own_paused if not own_paused.is_empty() and own_paused.target == cell else own_active_project
	if own_project_here and str(paused_here_check.get("type", "")).begins_with("feint"):
		# Clicar no próprio blefe não abre menu nenhum (pedido do usuário 2026-08-26): não…
		# ver docs/notas/towers__tower_context_menu.md#bloco-4
		_close_tower_menu()
		return
	var buildable_x: bool = game.in_build_zone_x(cell.x, team)
	var empty_buildable_here: bool = owner.is_empty() and not enemy_project_here and not own_project_here and buildable_x and core._is_tower_cell(cell) and not game.tower_footprint_owner.has(cell)
	# CONSTRUIR SAIU DO TABULEIRO (2026-09-22): torre nova só nasce pelo dock.
	# ver docs/notas/towers__tower_context_menu.md#celula-vazia-so-mentir
	if empty_buildable_here and not feint_only:
		_close_tower_menu()
		return
	game.tower_menu_target = cell
	# UPGRADE/CONSTRUÇÃO PRÓPRIA EM ANDAMENTO (pedido do usuário 2026-09-01): clicar na…
	# ver docs/notas/towers__tower_context_menu.md#own-active-project-here
	var own_active_project_here: bool = own_project_here and not (not own_paused.is_empty() and own_paused.target == cell) and own_active_project.get("target", Vector2i(-1, -1)) == cell
	var own_active_upgrade_here: bool = own_active_project_here and str(own_active_project.get("type", "")) == "upgrade"
	var own_active_build_here: bool = own_active_project_here and str(own_active_project.get("type", "")) == "tower"
	# Dono/nível HIPOTÉTICOS pra torre ainda subindo: ela ainda não está em game.towers…
	# ver docs/notas/towers__tower_context_menu.md#effective-owner
	var effective_owner: String = team if (own_active_upgrade_here or own_active_build_here) else owner
	# TÍTULO DE QUALQUER TORRE = TIPO · NÍVEL (2026-09-08, pedido do usuário: "tira essa…
	# ver docs/notas/towers__tower_context_menu.md#tower-slot
	var tower_slot: String = core._tower_slot(cell)
	if tower_slot == "" and not str(own_active_project.get("slot", "")).is_empty():
		tower_slot = str(own_active_project.get("slot", ""))
	var tower_level: int = core._tower_upgrade_effective_level(cell, team) if (own_active_upgrade_here or own_active_build_here) else core._tower_level(cell)
	var tower_type: String = "FORJA" if cell == game.neutral_tower_cell else str(game.TOWER_SLOT_LABELS.get(tower_slot, "TORRE"))
	# A FORJA central não tem nível de arquétipo — só o nome (pedido de
	# 2026-09-03). As outras torres sobem "TIPO  ·  NV X".
	var tower_title: String = tower_type if cell == game.neutral_tower_cell else "%s · NV %d" % [tower_type, tower_level]
	var title: String
	var suppress_info := false
	if own_active_upgrade_here or own_active_build_here:
		title = tower_title
		suppress_info = true
	elif own_project_here:
		title = "RITUAL EM PAUSA"
	elif owner.is_empty() and enemy_project_here:
		title = "RITUAL INIMIGO"
	elif empty_buildable_here:
		# Só chega aqui com feint_only (ver a trava lá em cima).
		title = FeintVocabulary.VERB
	elif not owner.is_empty():
		# Neutra, neutra-capturada, aliada ou inimiga — todas dizem TIPO · NÍVEL.
		title = tower_title
		suppress_info = true
	else:
		title = "CÉLULA VAZIA"
	# Regra geral (pedido do usuário 2026-08-26): todo ícone que a torre mostra na base…
	# ver docs/notas/towers__tower_context_menu.md#badge-rows
	var badge_rows: Array[Dictionary] = core.support._tower_buff_menu_rows(cell)
	# PROTEÇÃO ANTI-CAPTURA (ver game.capture_immune_towers): torre que acabou de trocar…
	# ver docs/notas/towers__tower_context_menu.md#immunity-left
	var immunity_left := int(game.capture_immune_towers.get(cell, 0))
	if immunity_left > 0:
		badge_rows.append({"icon": "shield", "text": "Imune por: %d Turno%s" % [immunity_left, "" if immunity_left == 1 else "s"]})
	var actions: Array[Array] = []
	# Fileira de ícones de arquétipo (ver TowerBuildIconRow) — só a célula
	# vazia construível liga isto.
	var build_row_here := false
	# Dupla de ícones EVOLUIR + MENTIR (ver TowerUpgradeIconRow) — só a torre
	# sua, com nível pra subir, liga isto. Vazio = a dupla não existe aqui.
	var upgrade_row: Dictionary = {}
	# Dupla PROFANAR/CAPTURAR + MENTIR (ver TowerActionPairRow) — torre inimiga
	# ou neutra. Mesmo molde da dupla de upgrade; 2026-09-08, "padronizar os
	# botões". Vazio = não é o caso desta célula.
	var action_pair: Dictionary = {}
	# Blefe próprio já saiu sem abrir menu nenhum (early return logo no
	# início da função) — daqui pra baixo, own_project_here só cobre ritual
	# de verdade.
	var has_paused_here: bool = not own_paused.is_empty() and own_paused.target == cell
	if own_project_here:
		# O botão manual "DESISTIR DO RITUAL" foi removido (2026-08-28, pedido do usuário…
		# ver docs/notas/towers__tower_context_menu.md#bloco-10
		if has_paused_here:
			actions.append(["resume", "VOLTAR AO RITUAL  •  0"])
	if not own_project_here or own_active_upgrade_here or own_active_build_here:
		# Nível EFETIVO (ver tower_system._tower_upgrade_effective_level): se este upgrade é…
		# ver docs/notas/towers__tower_context_menu.md#base-level
		var base_level: int = core._tower_upgrade_effective_level(cell, team) if (own_active_upgrade_here or own_active_build_here) else core._tower_level(cell)
		if effective_owner == team and base_level < 3:
			var next_level := base_level + 1
			# Preço vira ícone de moeda + número ao lado do botão (pedido do usuário 2026-08-25)…
			# ver docs/notas/towers__tower_context_menu.md#up-slot
			var up_slot := core._tower_slot(cell)
			var cur_key := core._tower_variant_key(cell) if not own_active_build_here else ""
			# 2026-09-07: os dois botões de texto viraram uma DUPLA DE ÍCONES (ver…
			# ver docs/notas/towers__tower_context_menu.md#bloco-13
			upgrade_row = {
				"next_level": next_level,
				"cost": core._tower_upgrade_cost(cell, base_level),
				"variant": core._variant_label(up_slot, cur_key) if cur_key != "" else "",
				"feint_stake": FeintStake.of(game, "feint_upgrade", cell),
				"feint_blocked": not FeintAffordability.can_bluff(game, team, "feint_upgrade", cell),
				"feint_reason": FeintAffordability.block_reason(game, team, "feint_upgrade", cell),
				"can_upgrade": true,
			}
			# Upgrade Feint TAMBÉM entra aqui (pedido do usuário 2026-09-01, "esquecemos o Feint…
			# ver docs/notas/towers__tower_context_menu.md#bloco-14
		# VENDER (2026-09-14): a segunda coluna da mesma dupla — a torre de pé
		# do próprio time sempre pode virar ouro de novo, inclusive no nível 3
		# (aí a coluna do EVOLUIR nem existe e o VENDER fica sozinho).
		# ver docs/notas/towers__tower_sell.md#a-coluna-no-menu
		if effective_owner == team and not own_active_build_here \
				and not game.sell_coached_out() and TowerSell.can_sell(game, cell, team):
			if upgrade_row.is_empty():
				upgrade_row = {"can_upgrade": false}
			upgrade_row["sell"] = {
				"refund": TowerSell.refund_for(game, cell),
				"feint_stake": FeintStake.of(game, "feint_sell", cell),
				"feint_blocked": not FeintAffordability.can_bluff(game, team, "feint_sell", cell),
				"feint_reason": FeintAffordability.block_reason(game, team, "feint_sell", cell),
			}
		# ENVIAR (2026-09-17): a terceira coluna — a torre base vira tropa e não
		# volta. ver docs/notas/towers__tower_march.md#menu
		if effective_owner == team and not own_active_build_here \
				and not game.sell_coached_out() and game.tower_march.can_send(cell, team):
			if upgrade_row.is_empty():
				upgrade_row = {"can_upgrade": false}
			upgrade_row["send"] = {
				"feint_stake": FeintStake.of(game, "feint_send", cell),
				"feint_blocked": not FeintAffordability.can_bluff(game, team, "feint_send", cell),
				"feint_reason": FeintAffordability.block_reason(game, team, "feint_send", cell),
			}
	if not own_project_here:
		if enemy_project_here:
			# TORRE DISPUTADA NA CARA (2026-08-26): a única resposta é INTERROMPER, e NUNCA um…
			# ver docs/notas/towers__tower_context_menu.md#bloco-15
			if core._is_capturable_tower(cell, team):
				actions.append(["capture", "CAPTURAR  •  %d" % game.CAPTURE_COST])
			actions.append(["interrupt", _interrupt_label(team)])
		elif core._is_capturable_tower(cell, team):
			# TORRE NEUTRA (ou neutra já capturada pelo inimigo, fora da imunidade): CAPTURAR +…
			# ver docs/notas/towers__tower_context_menu.md#bloco-16
			action_pair = {
				"kind": "capture",
				"real_price": game.CAPTURE_COST,
				"feint_price": FeintStake.of(game, "feint_capture", cell),
				"feint_blocked": not FeintAffordability.can_bluff(game, team, "feint_capture", cell),
				"feint_reason": FeintAffordability.block_reason(game, team, "feint_capture", cell),
			}
		elif game.PROFANE_ACTION_ENABLED and core._is_profanable_tower(cell, team):
			# TORRE INIMIGA construída: PROFANAR + MENTIR, a mesma dupla.
			# ver docs/notas/towers__tower_context_menu.md#bloco-17
			action_pair = {
				"kind": "profane",
				"real_price": game.PROFANAR_COST,
				"feint_price": FeintStake.of(game, "feint_profane", cell),
				"feint_blocked": not FeintAffordability.can_bluff(game, team, "feint_profane", cell),
				"feint_reason": FeintAffordability.block_reason(game, team, "feint_profane", cell),
			}
		elif owner == "neutral":
			# Neutra que não dá pra capturar agora (imunidade recém-criada): só
			# o blefe de captura, botão de texto solto.
			if feint_only:
				action_pair = {
					"kind": "capture",
					"real_price": game.CAPTURE_COST,
					"feint_price": FeintStake.of(game, "feint_capture", cell),
					"feint_blocked": not FeintAffordability.can_bluff(game, team, "feint_capture", cell),
					"feint_reason": FeintAffordability.block_reason(game, team, "feint_capture", cell),
				}
			else:
				actions.append(_feint_action(FeintVocabulary.menu_label("", FeintStake.of(game, "feint_capture", cell)), team, "feint_capture", cell))
		elif game.captured_towers.has(cell) and immunity_left <= 0:
			# Neutra-capturada, fora da imunidade mas não capturável por outro
			# motivo: só o blefe de captura. Torre IMUNE de fato (immunity_left
			# > 0) não recebe nem isso (pedido do usuário 2026-08-31).
			actions.append(_feint_action(FeintVocabulary.menu_label("CAPTURAR", FeintStake.of(game, "feint_capture", cell)), team, "feint_capture", cell))
		elif empty_buildable_here:
			# CÉLULA VAZIA: só a fileira do MENTIR (ver tower_build_icon_row.
			# build_row). O CONSTRUIR real saiu daqui em 2026-09-22 — é do dock.
			build_row_here = true
	# A FORJA NEUTRA ABRE SÓ FICHA NA INSPEÇÃO (2026-09-22): no combate, o
	# clique continua mostrando nome e bônus, como nas outras torres, mas não
	# oferece CAPTURAR/MENTIR como se ainda fosse uma janela de ação.
	var neutral_inspection_only: bool = cell == game.neutral_tower_cell and not game.turn_phase.can_act()
	if neutral_inspection_only:
		actions.clear()
		build_row_here = false
		upgrade_row.clear()
		action_pair.clear()
	# OS VERBOS SAÍRAM DO MENU (2026-09-23): EVOLUIR, ENVIAR, CAPTURAR e as
	# MENTIRAS moram na dock + barra do meio (ver VerbBar / TargetVerbAim). O
	# menu virou FICHA — título e ícones da torre — e só guarda o que não tem
	# dono na dock. O código que monta os botões acima fica dormente.
	# ver docs/notas/towers__tower_context_menu.md#verbos-na-dock
	if not feint_only:
		upgrade_row.clear()
		action_pair.clear()
		var kept_actions: Array[Array] = []
		for entry in actions:
			if String(entry[0]) in ["resume", "interrupt"]:
				kept_actions.append(entry)
		actions = kept_actions
	# GUIA DA PRIMEIRA PARTIDA: o MENTIR só aparece no menu depois do jogo
	# ensinar INTERROMPER (ver game.feint_coached_out / FirstMatchCoach).
	_render_context_menu(cell, title, badge_rows, actions, "", Vector2i(-9999, -9999), build_row_here, team, upgrade_row, suppress_info, action_pair, not game.feint_coached_out(), pointer_screen_position, feint_only)

## PORTAL da faixa de virada (2026-09-01, ver comeback_lane_system.gd): clicar nele…
## ver docs/notas/towers__tower_context_menu.md#feint-action
func _feint_action(label: String, team: String, kind: String, cell: Vector2i) -> Array:
	return ["feint", label, 0, not FeintAffordability.can_bluff(game, team, kind, cell)]


## _open_portal_menu SAIU em 2026-09-13: a faixa de virada não tem mais portal
## (ver TroopRunnerRoute). Era o último menu de contexto que abria numa célula
## que não é torre.


## Desenha o menu de contexto do tabuleiro (o painel game.tower_menu) e o posiciona ao…
## ver docs/notas/towers__tower_context_menu.md#render-context-menu
func _render_context_menu(cell: Vector2i, title: String, badge_rows: Array[Dictionary], actions: Array[Array], empty_detail: String, action_cell: Vector2i = Vector2i(-9999, -9999), build_row: bool = false, team: String = "blue", upgrade_row: Dictionary = {}, show_info_line: bool = true, action_pair: Dictionary = {}, include_feint: bool = true, pointer_screen_position: Vector2 = Vector2(-1.0, -1.0), feint_only: bool = false) -> void:
	# O menu é uma caixa fechada: qualquer texto/ícone criado por uma linha
	# precisa desaparecer na borda, nunca continuar desenhado sobre o tabuleiro.
	game.tower_menu.clip_contents = true
	var target_cell: Vector2i = cell if action_cell == Vector2i(-9999, -9999) else action_cell
	# Guia da primeira partida: fora os pares (que recebem `include_feint`), o
	# MENTIR também aparece como botão de texto solto (torre neutra sem captura,
	# portal) — some junto.
	if not include_feint:
		var kept: Array[Array] = []
		for a in actions:
			if String(a[0]) != "feint":
				kept.append(a)
		actions = kept
	# LARGURA DO PAINEL (2026-09-06): 190 continua sendo o menu de sempre, mas a fileira…
	# ver docs/notas/towers__tower_context_menu.md#menu-width
	var menu_width: float = 190.0
	if build_row:
		menu_width = maxf(menu_width, TowerBuildIconRowScript.row_width())
	if not upgrade_row.is_empty():
		menu_width = maxf(menu_width, TowerUpgradeIconRowScript.row_width(TowerUpgradeIconRowScript.column_count(upgrade_row, include_feint)))
	if not action_pair.is_empty():
		menu_width = maxf(menu_width, TowerActionPairRowScript.row_width())
	var text_width: float = menu_width - 16.0
	# Menu só de MENTIR: título na cor do blefe, não no dourado de loja.
	var title_color: Color = ActionButtonAccent.color_for("feint") if feint_only else game.GOLD
	var title_label: Label = core.support._make_label("Title", Vector2(8, 6), Vector2(text_width, 24), 15, title_color, HORIZONTAL_ALIGNMENT_CENTER)
	title_label.text = title
	game.tower_menu.add_child(title_label)
	# Linha "Nv 2 · PORRADA · MURALHA" logo abaixo do título — nível, tipo e variante de…
	# ver docs/notas/towers__tower_context_menu.md#info-line
	# O título amarelo já identifica a torre; a linha branca abaixo era
	# redundante e empurrava a fileira de ações para fora da composição.
	var badge_row_height: float = BADGE_ROW_HEIGHT * float(badge_rows.size())
	if not badge_rows.is_empty():
		_add_tower_menu_badges(badge_rows)
	# Fileira de ícones de arquétipo, quando existe: entra entre as badges e os
	# botões de texto, e empurra os que vierem depois (Profanar, por exemplo)
	# pra baixo dela.
	var build_row_h := 0.0
	if build_row:
		build_row_h = TowerBuildIconRowScript.build_row(game, core, game.tower_menu, cell, team, 30.0 + badge_row_height, _queue_tower_menu_action)
	# A dupla EVOLUIR + MENTIR ocupa o mesmo lugar da fileira de arquétipos (as duas…
	# ver docs/notas/towers__tower_context_menu.md#bloco-23
	elif not upgrade_row.is_empty():
		build_row_h = TowerUpgradeIconRowScript.build(game, core, game.tower_menu, target_cell, upgrade_row, 30.0 + badge_row_height, _queue_tower_menu_action, include_feint)
	elif not action_pair.is_empty():
		# PROFANAR/CAPTURAR + MENTIR (torre inimiga/neutra) — mesmo lugar da
		# dupla de upgrade; com MENTIR armado na dock, mostra só o botão escolhido.
		if feint_only:
			build_row_h = TowerActionPairRowScript.build_feint_only(game, game.tower_menu, target_cell, action_pair, 30.0 + badge_row_height, _queue_tower_menu_action)
		else:
			build_row_h = TowerActionPairRowScript.build(game, core, game.tower_menu, target_cell, action_pair, 30.0 + badge_row_height, _queue_tower_menu_action, include_feint)
	# Não há texto de estado vazio aqui. A caixa mostra somente título, badges,
	# cartões e ações reais; frases auxiliares brancas eram redundantes e
	# escapavam da composição em torres sem ação disponível.
	for index in actions.size():
		var action: Array = actions[index]
		var action_button := Button.new()
		action_button.theme = game.ARCANE_THEME
		action_button.text = action[1]
		UIKit.pixel_button_font(action_button, 13 if action.size() > 2 and int(action[2]) > 0 else 15)
		action_button.add_theme_color_override("font_color", UIKit.TINT_GOLD)
		action_button.add_theme_color_override("font_hover_color", Color.WHITE)
		action_button.add_theme_color_override("font_pressed_color", Color.WHITE)
		action_button.position = Vector2(10, 30 + badge_row_height + build_row_h + index * 35)
		# Ação com preço em ícone (hoje só "upgrade", ver 3º elemento acima) encolhe o botão…
		# ver docs/notas/towers__tower_context_menu.md#has-icon-price
		var has_icon_price: bool = action.size() > 2 and int(action[2]) > 0
		var blocked: bool = action.size() > 3 and bool(action[3])
		var action_cost: int = game.CAPTURE_COST if String(action[0]) == "capture" else 0
		var real_blocked: bool = action_cost > 0 and GoldLedger.gold_of(game, team) < action_cost
		action_button.size = Vector2(122 if has_icon_price else 170, 30)
		# Fonte um ponto menor + corte de texto SÓ nos botões com preço em ícone (2026-08-31…
		# ver docs/notas/towers__tower_context_menu.md#bloco-25
		action_button.clip_text = true
		action_button.add_theme_font_size_override("font_size", 13 if has_icon_price else 15)
		# Apagado, NÃO removido — mesma leitura da fileira de ícones (ver TowerBuildIconRow)…
		# ver docs/notas/towers__tower_context_menu.md#bloco-26
		action_button.disabled = blocked or real_blocked
		if blocked or real_blocked:
			action_button.modulate = Color(0.42, 0.38, 0.5, 0.75)
			action_button.tooltip_text = "ouro insuficiente (%d/%d)" % [GoldLedger.gold_of(game, team), action_cost] if real_blocked else "Ouro insuficiente para blefar isto"
		else:
			action_button.pressed.connect(_queue_tower_menu_action.bind(String(action[0]), target_cell))
			game.match_ui._add_ui_hover_sound(action_button)
		game.tower_menu.add_child(action_button)
		if has_icon_price:
			var price_icon := TextureRect.new()
			price_icon.texture = game.COIN_TEXTURE
			price_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			price_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			price_icon.position = Vector2(138, 34 + badge_row_height + build_row_h + index * 35)
			price_icon.size = Vector2(18, 18)
			price_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			game.tower_menu.add_child(price_icon)
			var price_label: Label = core.support._make_label("UpgradePrice", Vector2(158, 34 + badge_row_height + build_row_h + index * 35), Vector2(24, 20), 16, game.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
			price_label.text = str(int(action[2]))
			price_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			game.tower_menu.add_child(price_label)
	var menu_height: float = badge_row_height + build_row_h + 36.0 + actions.size() * 35.0
	game.tower_menu.size = Vector2(menu_width, menu_height)
	# FICHA DE LEITURA durante o combate: buffs, título e cartões continuam
	# visíveis; toda ação fica disponível só visualmente, com modulação parcial.
	if game.turn_phase != null and game.turn_phase.can_inspect_towers():
		for child in game.tower_menu.get_children():
			if child is Button:
				(child as Button).disabled = true
				(child as Button).modulate = Color(0.75, 0.75, 0.82, 0.72)
	var viewport_size := game.get_viewport_rect().size
	# O menu nasce ao lado do ponto clicado/tocado (ou da torre quando aberto
	# por código), mas troca de lado e fica contido na área jogável perto das
	# bordas — sem invadir os docks laterais (128px cada).
	var menu_anchor_screen_pos: Vector2 = pointer_screen_position
	if menu_anchor_screen_pos.x < 0.0 or menu_anchor_screen_pos.y < 0.0:
		menu_anchor_screen_pos = game.get_global_transform_with_canvas() * game._cell_to_pos(cell)
	var min_x := 136.0
	var max_x: float = viewport_size.x - 136.0 - game.tower_menu.size.x
	var min_y := 12.0
	var max_y: float = viewport_size.y - 12.0 - game.tower_menu.size.y
	var menu_pos := menu_anchor_screen_pos + Vector2(12.0, -12.0)
	if menu_pos.x + game.tower_menu.size.x > viewport_size.x - 136.0:
		menu_pos.x = menu_anchor_screen_pos.x - game.tower_menu.size.x - 12.0
	if menu_pos.y + game.tower_menu.size.y > viewport_size.y - 12.0:
		menu_pos.y = menu_anchor_screen_pos.y - game.tower_menu.size.y - 12.0
	game.tower_menu.position = Vector2(clampf(menu_pos.x, min_x, maxf(min_x, max_x)), clampf(menu_pos.y, min_y, maxf(min_y, max_y)))
	game.tower_menu.visible = true

## Uma fileira de "[ícone] +6 Dano Total" por linha, logo abaixo do título e acima dos…
## ver docs/notas/towers__tower_context_menu.md#badge-row-height
const BADGE_ROW_HEIGHT := 20.0
const BADGE_ROW_ICON_SIZE := 14.0

func _add_tower_menu_badges(badge_rows: Array[Dictionary]) -> void:
	for index in badge_rows.size():
		var badge_row: Dictionary = badge_rows[index]
		var row_y: float = 27.0 + float(index) * BADGE_ROW_HEIGHT
		var icon := TextureRect.new()
		icon.texture = game.BUFF_ICON_TEXTURES.get(str(badge_row.get("icon", "dano")), game.BUFF_ICON_TEXTURES.dano)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(12.0, row_y)
		icon.size = Vector2(BADGE_ROW_ICON_SIZE, BADGE_ROW_ICON_SIZE)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		game.tower_menu.add_child(icon)
		var text: Label = core.support._make_label("Buff%d" % index, Vector2(32.0, row_y - 2.0), Vector2(150, 20), 13, Color("d8c6f7"), HORIZONTAL_ALIGNMENT_LEFT)
		text.text = str(badge_row.get("text", ""))
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		game.tower_menu.add_child(text)

## Rótulo do botão INTERROMPER, nos DOIS lugares em que ele aparece (o menu do herói…
## ver docs/notas/towers__tower_context_menu.md#interrupt-label
func _interrupt_label(team: String) -> String:
	var ammo: InterruptCharges = game.interrupt_charges
	if ammo == null or not ammo.tuning.enabled:
		return "INTERROMPER  •  %d" % game.INTERRUPT_COST
	var cost: int = ammo.gold_cost(team)
	if ammo.charges(team) > 0:
		return "INTERROMPER"
	if ammo.can_spend(team):
		# Válvula de ouro ligada (ver InterruptChargeTuning.overcharge_enabled):
		# aqui o número volta a ser ouro, e é o preço de furar a recarga.
		return "INTERROMPER  •  %d" % cost
	return "INTERROMPER  •  RECARGA %d" % ammo.cooldown_left(team)

func _queue_tower_menu_action(action: String, cell: Vector2i) -> void:
	# TRAVA DO LEILÃO (pedido do usuário 2026-09-04: "não é possível mais abandonar o…
	# ver docs/notas/towers__tower_context_menu.md#bloco-29
	if game.game_over or not game.capture_contest.is_empty():
		return
	# TRAVA DA FASE DE COMBATE (2026-09-06, ver scripts/match/turn_phase.gd) — pelo mesmo…
	# ver docs/notas/towers__tower_context_menu.md#bloco-30
	if not game.turn_phase.can_act():
		_close_tower_menu()
		game.order_planning._reject_out_of_phase()
		return
	AudioManager.play_ui("Clique")
	_close_tower_menu()
	# "feint_build:<slot>" (ver _open_tower_menu, empty_buildable_here) também não passa…
	# ver docs/notas/towers__tower_context_menu.md#bloco-32
	if action.begins_with("feint_build:"):
		core._start_tower_feint(action.substr("feint_build:".length()))
		# E SELA NA MESMA CÉLULA (2026-09-06, ver OrderPlanning.
		# ver docs/notas/towers__tower_context_menu.md#bloco-33
		game.order_planning.place_pending_tower_at(cell)
		return
	# VENDER e a mentira dele não têm variante nem slot pra herdar: são o alvo
	# e nada mais (ver TowerSell).
	# O upgrade HERDA a variante que a torre já tem — ele nunca troca.
	# ver docs/notas/towers__tower_context_menu.md#bloco-34
	if action == "upgrade":
		game.pending_tower_variant = core._tower_variant_key(cell)
	game.selected_action = action
	game.queued_order = {}
	game.order_sealed = false
	# CLIENTE online: o alvo já é a própria torre clicada, então a escolha do
	# menu vira ordem pro host na hora (ver net_match.client_send_click /
	# _translate_intent), em vez de virar mira local pendente.
	if game.net_match != null and game.net_match.is_client():
		game.net_match.client_send_click(action, cell)
		return
	game._plan_at(cell)

func _close_tower_menu() -> void:
	if game.tower_menu != null:
		game.tower_menu.visible = false
	game.tower_menu_target = Vector2i(-1, -1)

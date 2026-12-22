extends RefCounted
class_name TowerBuildIconRow
## tower_build_icon_row.gd — a fileira dos 4 arquétipos EM MODO BLEFE dentro do
## menu de contexto de uma célula vazia (ver tower_context_menu.
## _render_context_menu). O par CONSTRUIR + MENTIR saiu em 2026-09-22.
## ver docs/notas/towers__tower_build_icon_row.md#cabecalho

const SLOTS := ["melee_base", "melee_especial", "alcance", "especial"]
const TowerUpgradeIconRow = preload("res://scripts/towers/tower_upgrade_icon_row.gd")
## CARTÃO GRANDE, só desta fileira (2026-09-22, pedido dele: "to pensando em
## aumentar ainda mais esse menu de mentir, cada botão dele, jogo pra
## celular"). Não é mais o 104x84 do menu de torre.
## ver docs/notas/towers__tower_build_icon_row.md#cartao-grande
const BTN_W := 152.0
const BTN_H := 124.0
const BTN_GAP := TowerUpgradeIconRow.BUTTON_GAP
const ROW_MARGIN_X := TowerUpgradeIconRow.ROW_MARGIN_X
## Tarja mais alta que a do menu de torre (25) pra caber a palavra em corpo de
## botão de celular — REGRA ZERO do CLAUDE.md: rótulo de botão não desce de 18.
const BAND_H := 34.0
const WORD_FONT := 18
const DIMMED := Color(0.42, 0.38, 0.5, 0.75)

## Largura que a fileira EXIGE do menu (quem abre o painel pergunta isto e
## alarga — ver tower_context_menu._render_context_menu).
static func row_width() -> float:
	return ROW_MARGIN_X * 2.0 + BTN_W * float(SLOTS.size()) + BTN_GAP * float(SLOTS.size() - 1)

## Desenha a fileira em `menu` começando em `y` e devolve a altura ocupada.
## Cada cartão é o FANTASMA de um arquétipo com a máscara carimbada (ver
## FeintCardMark), e apaga se não cabe na célula ou se o ouro não sustenta a
## aposta.
## ver docs/notas/towers__tower_build_icon_row.md#build-row
static func build_row(game: Node2D, core: TowerSystem, menu: Control, cell: Vector2i, team: String, y: float, on_press: Callable) -> float:
	for index in SLOTS.size():
		var slot: String = String(SLOTS[index])
		var slot_name: String = core._tower_slot_label(slot)
		var fits: bool = _slot_fits(core, cell, slot, team)
		var affordable: bool = FeintAffordability.can_bluff(game, team, "feint", cell, slot)
		# GUIA DA PRIMEIRA PARTIDA: na preparação do novato só as duas torres
		# baratas existem (ver game.coach_slot_locked) — este menu era a porta
		# dos fundos por onde dava pra erguer a DISTÂNCIA mesmo com o dock
		# travado.
		var locked: bool = game.coach_slot_locked(slot)
		var usable: bool = fits and affordable and not locked
		var tip: String
		if locked:
			tip = "%s — não é pra agora" % slot_name
		elif not fits:
			tip = "%s — não cabe nesta célula" % slot_name
		elif not affordable:
			# O motivo mora em FeintAffordability (ouro curto OU inimigo
			# atordoado, que não morde blefe nenhum nesta virada).
			tip = "%s: %s — %s" % [FeintVocabulary.VERB, slot_name, FeintAffordability.block_reason(game, team, "feint", cell, slot)]
		else:
			tip = "%s: %s — parece uma construção, não é" % [FeintVocabulary.VERB, slot_name]
		var x: float = ROW_MARGIN_X + float(index) * (BTN_W + BTN_GAP)
		# SEM NÚMERO E SEM MOEDA (2026-09-09 e 2026-09-22): o número dourado no
		# canto era lido como PREÇO — "achei que tinha que pagar". A aposta
		# continua valendo; ela só não vira etiqueta de loja.
		var button: Button = TowerUpgradeIconRow._dock_button(game, menu, Vector2(x, y), ProgressionCatalog.archetype_icon_path(slot), FeintVocabulary.VERB, 0, tip, BTN_W, BTN_H, WORD_FONT, false, BAND_H)
		# O cartão vira o FANTASMA daquela torre (ver FeintCardMark) — sem isto
		# ele era o mesmo cartão do CONSTRUIR.
		FeintCardMark.apply(button)
		button.disabled = not usable
		if not usable:
			button.modulate = DIMMED
		else:
			button.pressed.connect(on_press.bind("feint_build:%s" % slot, cell))
			game.match_ui._add_ui_hover_sound(button)
	return BTN_H

## Cabe a torre deste arquétipo mirando esta célula? Mesma pergunta (e mesmas
## duas funções) que a construção real responde ao plantar.
static func _slot_fits(core: TowerSystem, cell: Vector2i, slot: String, team: String) -> bool:
	var anchor: Vector2i = core._resolve_tower_anchor(slot, cell, team)
	if anchor == Vector2i(-1, -1):
		return false
	return core._is_tower_footprint_free(anchor, slot)

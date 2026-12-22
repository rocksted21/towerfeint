extends RefCounted
class_name TowerActionPairRow
## tower_action_pair_row.gd — o par AÇÃO REAL + MENTIR pra torre INIMIGA
## (Profanar) e NEUTRA / neutra-capturada (Capturar), no mesmo molde de
## EVOLUIR + MENTIR do menu de upgrade (ver TowerUpgradeIconRow).
## ver docs/notas/towers__tower_action_pair_row.md#cabecalho

const MASK_ICON := TowerUpgradeIconRow.FEINT_ICON_PATH
const REAL_ICON := {
	"profane": "res://ui/icones/botoes_ui/acao_sabotar.png",
	"capture": "res://ui/icones/botoes_ui/acao_capturar.png",
}
const REAL_WORD := {
	"profane": "SABOTAR",
	"capture": "CAPTURAR",
}

## Largura que a dupla exige do menu — a mesma do menu de upgrade.
static func row_width() -> float:
	return TowerUpgradeIconRow.row_width()

## `data` = { "kind": "profane" | "capture", # decide ícone/palavra da ação real…
## ver docs/notas/towers__tower_action_pair_row.md#build
static func build(game: Node2D, core: TowerSystem, menu: Control, cell: Vector2i, data: Dictionary, y: float, on_press: Callable, include_feint: bool = true) -> float:
	var kind: String = str(data.get("kind", "profane"))
	var word: String = str(REAL_WORD.get(kind, "AGIR"))
	var icon: String = str(REAL_ICON.get(kind, MASK_ICON))
	var m: float = TowerUpgradeIconRow.SINGLE_ROW_MARGIN_X
	var w: float = TowerUpgradeIconRow.BUTTON_W
	var gap: float = TowerUpgradeIconRow.BUTTON_GAP
	var row_gap: float = TowerUpgradeIconRow.ROW_GAP
	# ─── A AÇÃO REAL ───
	var real_button := TowerUpgradeIconRow._dock_button(
		game, menu, Vector2(m, y), icon, word, int(data.get("real_price", 0)),
		"%s a torre" % word.capitalize())
	var real_cost: int = int(data.get("real_price", 0))
	var real_blocked: bool = GoldLedger.gold_of(game, game._local_build_team()) < real_cost
	if real_blocked:
		real_button.disabled = true
		real_button.modulate = TowerUpgradeIconRow.DIMMED
		real_button.tooltip_text = "ouro insuficiente (%d/%d)" % [GoldLedger.gold_of(game, game._local_build_team()), real_cost]
	else:
		real_button.pressed.connect(on_press.bind(kind, cell))
		game.match_ui._add_ui_hover_sound(real_button)
	# ─── A MENTIRA ───
	# Guia da primeira partida: só a ação real até o MENTIR ser ensinado.
	if not include_feint:
		return TowerUpgradeIconRow.BUTTON_H
	# O MENTIR fica abaixo da ação real, igual ao menu CONSTRUIR.
	var feint_y: float = y + TowerUpgradeIconRow.BUTTON_H + row_gap
	var feint_price: int = int(data.get("feint_price", 0))
	var feint_blocked: bool = bool(data.get("feint_blocked", false))
	var feint_tip: String = "%s — %s" % [FeintVocabulary.action(word), str(data.get("feint_reason", ""))] if feint_blocked \
		else "%s — parece %s, não é" % [FeintVocabulary.action(word), word.to_lower()]
	var feint_button := TowerUpgradeIconRow._dock_button(
		# Sem número no MENTIR (ver TowerUpgradeIconRow._dock_button): a aposta
		# vive no tooltip e no botão apagado, não num chip de preço.
		game, menu, Vector2(m, feint_y), MASK_ICON, FeintVocabulary.VERB, 0, feint_tip)
	feint_button.disabled = feint_blocked
	if feint_blocked:
		feint_button.modulate = TowerUpgradeIconRow.DIMMED
	else:
		feint_button.pressed.connect(on_press.bind("feint", cell))
		game.match_ui._add_ui_hover_sound(feint_button)
	FeintLinkArrow.spawn(menu, m + w * 0.5, y + TowerUpgradeIconRow.BUTTON_H + 3.0, y + TowerUpgradeIconRow.BUTTON_H + row_gap - 3.0, feint_blocked)
	return TowerUpgradeIconRow.BUTTON_H * 2.0 + row_gap

## Abriu pelo botão MENTIR da dock: mostra só o blefe de captura, sem oferecer
## CAPTURAR real em paralelo.
static func build_feint_only(game: Node2D, menu: Control, cell: Vector2i, data: Dictionary, y: float, on_press: Callable) -> float:
	var m: float = TowerUpgradeIconRow.SINGLE_ROW_MARGIN_X
	var feint_blocked: bool = bool(data.get("feint_blocked", false))
	var feint_tip: String = "%s — %s" % [FeintVocabulary.action("CAPTURAR"), str(data.get("feint_reason", ""))] if feint_blocked \
		else "%s — parece CAPTURAR, não é" % FeintVocabulary.VERB
	var feint_button := TowerUpgradeIconRow._dock_button(
		game, menu, Vector2(m, y), MASK_ICON, FeintVocabulary.VERB, 0, feint_tip)
	feint_button.disabled = feint_blocked
	if feint_blocked:
		feint_button.modulate = TowerUpgradeIconRow.DIMMED
	else:
		feint_button.pressed.connect(on_press.bind("feint", cell))
		game.match_ui._add_ui_hover_sound(feint_button)
	return TowerUpgradeIconRow.BUTTON_H

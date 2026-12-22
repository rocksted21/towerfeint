extends RefCounted
class_name UltimateVariantCards
## ultimate_variant_cards.gd — os cartões de VARIANTE do ultimate na janela de
## BUILDS (ver ultimate_loadout_row.gd). A linha de cima escolhe QUAL golpe o
## herói leva; estes escolhem COMO ele entra: a entrada normal (PADRÃO) ou um
## dos itens de loja — MAESTRO, ATIRADOR, SAQUE.
##
## Por que em BUILDS e não só em SKINS (pedido do usuário 2026-09-21): a
## janela SKINS é a LOJA, onde se compra; BUILDS é onde se monta o que vai pra
## partida, junto com torre e hino. A variante é loadout, como a das torres.
## ver docs/notas/ui__hero_select__ultimate_variant_cards.md#cabecalho

const Catalog := preload("res://scripts/data/ultimate_skin_catalog.gd")
const ICON := "res://ui/icones/shield.png"


## Os cartões do golpe `index` deste herói, na ordem do catálogo. Só entram os
## que ele TEM (o padrão sempre; os comprados, ou todos enquanto a liberação
## de obra estiver ligada — ver UltimateSkinCatalog.FREE_UNLOCK).
static func build(hero_id: String, index: int, on_change: Callable) -> Array[Control]:
	var out: Array[Control] = []
	var entries: Array = Catalog.entries(hero_id, index)
	if entries.size() <= 1:
		return out
	var kind := Catalog.kind(index)
	var chosen := Progression.selected_cosmetic(kind, hero_id)
	for entry in entries:
		var id := str(entry.get("id", ""))
		if not Progression.cosmetic_owned(kind, hero_id, id):
			continue
		out.append(_card(hero_id, kind, entry, id == chosen, on_change))
	return out


static func _card(hero_id: String, kind: String, entry: Dictionary, is_chosen: bool, on_change: Callable) -> Control:
	var tint: Color = entry.get("color", Color.WHITE)
	var entry_id := str(entry.get("id", ""))
	return MetaCard.build({
		"title": str(entry.get("label", "")),
		# A frase curta do catálogo ("TOMA A TORRE") é a descrição inteira: o
		# jogador precisa saber o VERBO, não a receita.
		"body": str(entry.get("tag", "")),
		"icon_path": ICON,
		"icon_tint": tint,
		"tint": tint,
		"unlocked": true,
		"badge": "EQUIPADO" if is_chosen else "",
		"selected": is_chosen,
		# Lambda (e não `_pick.bind`) porque tudo aqui é estático: ela captura
		# as três strings POR VALOR, que é o que se quer — cada cartão fica com
		# o próprio id (ver feedback_gdscript_lambda_capture).
		"on_pressed": func() -> void: _pick(hero_id, kind, entry_id, on_change),
	})


static func _pick(hero_id: String, kind: String, id: String, on_change: Callable) -> void:
	if Progression.set_selected_cosmetic(kind, hero_id, id) and on_change.is_valid():
		on_change.call()

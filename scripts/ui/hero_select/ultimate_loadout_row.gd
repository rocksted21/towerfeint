extends VBoxContainer
class_name UltimateLoadoutRow
## ultimate_loadout_row.gd — o seletor de ULTIMATE da janela de LOADOUT (ver
## loadout_modal.gd). Mostra os golpes do herói lado a lado; tocar num deles
## grava a escolha (Progression + MatchConfig.player_ultimate_index) e ela vai
## pra partida. Abaixo deles vêm as VARIANTES de entrada do golpe escolhido
## (ver ultimate_variant_cards.gd, 2026-09-21).
## ver docs/notas/ui__hero_select__ultimate_loadout_row.md#cabecalho
const UNLOCKED_ICON := "res://ui/icones/shield.png"

var hero_id := ""
var _list: GridContainer
## Foto dos ids com selo NOVO (ver AnthemLoadoutRow._news).
var _news := PackedStringArray()

## Montado no _ready (e não no _init) porque quem cria esta linha é o LoadoutModal…
## ver docs/notas/ui__hero_select__ultimate_loadout_row.md#ready
func _ready() -> void:
	add_theme_constant_override("separation", 8)
	# Grade de 2 colunas, e não HFlowContainer (2026-09-03): o flow empilhava cartões de…
	# ver docs/notas/ui__hero_select__ultimate_loadout_row.md#bloco-3
	_list = MetaCard.grid(1)
	add_child(_list)
	if hero_id != "":
		show_hero(hero_id)

## Redesenha a linha pro herói dado. Chamada toda vez que o jogador troca de
## card — reconstruir é barato aqui (dois ou três botões) e evita ter que
## sincronizar estado de slot a slot.
func show_hero(new_hero_id: String) -> void:
	hero_id = new_hero_id
	_news = LoadoutNews.new_ids("ultimates", hero_id)
	_redraw()

func _redraw() -> void:
	if _list == null:
		return
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var entries: Array = HeroUltimates.entries(hero_id)
	var chosen := Progression.selected_ultimate_index(hero_id)
	MatchConfig.player_ultimate_index = chosen
	# Quantos golpes ele pode escolher de fato. Com UM só, o cartão dele SAI da
	# lista: não é escolha, é o nome do ultimate — um botão que não faz nada
	# ("o botão que deveria sair não saiu, só dá pra clicar", usuário
	# 2026-09-21). Quem fica é a VARIANTE, que é a escolha de verdade. Slot
	# TRAVADO continua aparecendo: aquilo é promessa de progressão, não botão.
	var unlocked_count := 0
	for i in entries.size():
		if Progression.ultimate_unlocked(hero_id, i):
			unlocked_count += 1
	var choosable := unlocked_count > 1
	for i in entries.size():
		if not choosable and Progression.ultimate_unlocked(hero_id, i):
			continue
		_list.add_child(_build_slot(i, chosen, choosable))
	# AS VARIANTES do golpe escolhido (PADRÃO / MAESTRO / ATIRADOR / SAQUE).
	# Elas são LOADOUT, não loja — ver UltimateVariantCards.
	for card in UltimateVariantCards.build(hero_id, chosen, _redraw):
		_list.add_child(card)
	if Progression.tuning.show_upcoming_ultimate_slot and not _has_locked_slot(entries, chosen):
		var teaser := _build_upcoming_slot(entries.size())
		if not teaser.is_empty():
			_list.add_child(MetaCard.build(teaser))
	visible = _list.get_child_count() > 0

## Já existe um slot travado desenhado? Se sim, a promessa não entra — dois
## cadeados seguidos na mesma linha só confundem.
func _has_locked_slot(entries: Array, _chosen: int) -> bool:
	for i in entries.size():
		if not Progression.ultimate_unlocked(hero_id, i):
			return true
	return false

func _build_slot(index: int, chosen: int, choosable: bool = true) -> Control:
	var unlocked := Progression.ultimate_unlocked(hero_id, index)
	var goal: Dictionary = Progression.ultimate_goal(hero_id, index)
	var is_chosen := unlocked and index == chosen
	var data := {
		"title": HeroUltimates.name_for(hero_id, index) if unlocked else "???",
		# Sem descrição do golpe quando já liberado (pedido do usuário 2026-09-02…
		# ver docs/notas/ui__hero_select__ultimate_loadout_row.md#bloco-4
		"body": "" if unlocked else str(goal.get("text", "")),
		"icon_path": UNLOCKED_ICON,
		"icon_tint": HeroUltimates.color_for(hero_id),
		"unlocked": unlocked,
		"have": int(goal.get("have", 0)),
		"need": int(goal.get("need", 0)),
		"tint": HeroUltimates.color_for(hero_id),
		"badge": "EQUIPADO" if is_chosen and choosable else "",
		"selected": is_chosen and choosable,
	}
	if unlocked:
		data["on_pressed"] = _on_pick.bind(index)
		data["new"] = _news.has(ProgressionCatalog.ultimate_unlock_id(hero_id, index))
	return MetaCard.build(data)

## O slot de "vem aí": só existe enquanto o herói não tem a receita escrita.
## Devolve um dicionário VAZIO quando não há mais nada a prometer (todas as
## receitas já existem, ou a curva não define mais nenhum desbloqueio).
func _build_upcoming_slot(next_index: int) -> Dictionary:
	if next_index <= 0:
		return {}
	var goal: Dictionary = Progression.ultimate_goal(hero_id, next_index)
	var need := int(goal.get("need", 0))
	if need <= 0:
		return {}
	var have := int(goal.get("have", 0))
	# Meta já batida e receita ainda não escrita: fala a verdade em vez de
	# mostrar um cadeado que nunca vai abrir.
	var body := str(goal.get("text", "")) if have < need else "Em breve neste herói."
	return {"title": "???", "body": body, "unlocked": false, "have": have, "need": need}

func _on_pick(index: int) -> void:
	Progression.set_selected_ultimate_index(hero_id, index)
	MatchConfig.player_ultimate_index = Progression.selected_ultimate_index(hero_id)
	# Tocou nele: o selo NOVO daquele cartão sai na hora.
	_news = LoadoutNews.drop(_news, ProgressionCatalog.ultimate_unlock_id(hero_id, index))
	_redraw()

## Chamada pelo LoadoutModal quando a página fica VISÍVEL (ver
## _show_category): o selo já desenhado fica nesta visita e some na próxima.
func mark_news_seen() -> void:
	LoadoutNews.mark_seen("ultimates", hero_id)

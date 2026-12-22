extends VBoxContainer
class_name AnthemLoadoutRow
## anthem_loadout_row.gd — o seletor de HINO da janela de LOADOUT (ver
## loadout_modal.gd). Gêmeo de ultimate_loadout_row.gd: o hino usa exatamente
## a mesma moeda de desbloqueio do ultimate (vitórias com aquele herói, ver
## ProgressionTuning.anthem_unlock_wins), e o usuário pediu 2026-09-02 pra
## "encaixar as músicas na tela de cada herói pra metaprogressão" no mesmo
## ver docs/notas/ui__hero_select__anthem_loadout_row.md#cabecalho
const UNLOCKED_ICON := UltimateLoadoutRow.UNLOCKED_ICON
const WEB_ONLY_TEXT := "SÓ NO APP"

var hero_id := ""
var _list: GridContainer
## Os ids com selo NOVO desta página, fotografados quando ela foi montada.
## É uma FOTO e não uma consulta a cada redesenho: tocar num cartão tira só
## ELE da lista (ver LoadoutNews.drop) e os outros seguem marcados na visita.
var _news := PackedStringArray()

## O TÍTULO da seção não é desenhado aqui: quem desenha o cabeçalho da coluna
## é o LoadoutModal, que sabe qual categoria a trilha está mostrando — ver
## loadout_modal.gd.
func _ready() -> void:
	add_theme_constant_override("separation", 8)
	# UMA coluna, não duas (2026-09-08): são dois ou três cartões, e em duas colunas o…
	# ver docs/notas/ui__hero_select__anthem_loadout_row.md#bloco-2
	_list = MetaCard.grid(1)
	add_child(_list)
	if hero_id != "":
		show_hero(hero_id)

func show_hero(new_hero_id: String) -> void:
	hero_id = new_hero_id
	_news = LoadoutNews.new_ids("hino", hero_id)
	_redraw()

func _redraw() -> void:
	if _list == null:
		return
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var entries: Array = HeroAnthems.entries(hero_id)
	var chosen := Progression.selected_anthem_index(hero_id)
	MatchConfig.player_anthem_index = chosen
	# DUAS escolhas por página (2026-09-10): tocar no cartão equipa o hino
	# (selo EQUIPADO), e o tique ULT diz qual música toca no ultimate.
	var ultimate_music := Progression.ultimate_music_index(hero_id)
	# A faixa de fábrica vem PRIMEIRO (pedido do usuário 2026-09-10): é o
	# estado de origem do golpe, e a lista lê de cima pra baixo como "esta é a
	# que toca hoje; abaixo, com o que dá pra trocar".
	_list.add_child(_build_ultimate_music_slot(ultimate_music, chosen))
	# O cartão "HINO" (índice 0) SAIU (2026-09-25): tocava o mesmo que a faixa
	# de fábrica e nada destravava nele. O índice 0 vive como tique HINO do
	# cartão MÚSICA DO ULT; os cartões da lista são as variantes (1 em diante).
	for i in range(1, entries.size()):
		_list.add_child(_build_slot(i, chosen, ultimate_music))
	# Pela CONTAGEM DE HINOS, não de cartões: o cartão da faixa de fábrica
	# existe sempre, e sozinho ele não justifica a categoria na trilha.
	visible = not entries.is_empty()

func _build_slot(index: int, chosen: int, ultimate_music: int) -> Control:
	# NAVEGADOR: o hino 2 em diante não vai no pacote web (ver web_podar.py).
	if OS.has_feature("web"):
		return MetaCard.build({
			"title": HeroAnthems.short_name_for(hero_id, index),
			"body": WEB_ONLY_TEXT,
			"icon_path": UNLOCKED_ICON,
			"icon_tint": HeroUltimates.color_for(hero_id),
			"unlocked": false,
			"tint": HeroUltimates.color_for(hero_id),
			"selected": false,
		})
	var unlocked := Progression.anthem_unlocked(hero_id, index)
	var goal: Dictionary = Progression.anthem_goal(hero_id, index)
	var is_chosen := unlocked and index == chosen
	var data := {
		"title": HeroAnthems.short_name_for(hero_id, index) if unlocked else "???",
		"body": "" if unlocked else str(goal.get("text", "")),
		"icon_path": UNLOCKED_ICON,
		"icon_tint": HeroUltimates.color_for(hero_id),
		"unlocked": unlocked,
		"have": int(goal.get("have", 0)),
		"need": int(goal.get("need", 0)),
		"tint": HeroUltimates.color_for(hero_id),
		"selected": is_chosen,
	}
	if unlocked:
		data["on_pressed"] = _on_preview.bind(index)
		data["new"] = _news.has(ProgressionCatalog.anthem_unlock_id(hero_id, index))
		data["toggles"] = _toggles(ultimate_music == index, is_chosen, index)
	return MetaCard.build(data)

## O cartão da faixa DE FÁBRICA do golpe — o caminho de volta depois que o
## jogador põe um hino no lugar dela. Painel (sem `on_pressed`): só os tiques
## ULT e HINO (o hino padrão, índice 0) agem.
func _build_ultimate_music_slot(ultimate_music: int, chosen: int) -> Control:
	return MetaCard.build({
		"title": HeroAnthems.ULTIMATE_MUSIC_NAME,
		"icon_path": UNLOCKED_ICON,
		"icon_tint": HeroUltimates.color_for(hero_id),
		"unlocked": true,
		"tint": HeroUltimates.color_for(hero_id),
		"selected": chosen == 0,
		"toggles": _toggles(ultimate_music < 0, chosen == 0, 0, -1),
	})

## Dois tiques por cartão: ULT (música do golpe) e HINO (hino da partida).
## `ult_index` é o que o tique ULT grava (-1 = faixa de fábrica).
func _toggles(ult_on: bool, anthem_on: bool, index: int, ult_index: int = -999) -> Array:
	if ult_index == -999:
		ult_index = index
	return [
		{"text": "ULT", "on": ult_on, "tint": UIKit.TINT_GOLD,
			"on_pressed": _on_pick_ultimate_music.bind(ult_index)},
		{"text": "HINO", "on": anthem_on, "tint": UIKit.TINT_GOLD,
			"on_pressed": _on_pick.bind(index)},
	]

## Tocar no cartão só dá a prévia; quem escolhe são os tiques.
func _on_preview(index: int) -> void:
	MusicManager.play_hero_anthem(HeroAnthems.track_for(hero_id, index))
	_news = LoadoutNews.drop(_news, ProgressionCatalog.anthem_unlock_id(hero_id, index))
	_redraw()

## Índice -1 = a faixa de fábrica. Toca a escolha na hora, como o hino já faz:
## é a única forma de o jogador conferir que a música do golpe mudou sem
## entrar numa partida e gastar o ultimate.
func _on_pick_ultimate_music(index: int) -> void:
	Progression.set_ultimate_music_index(hero_id, index)
	var track := HeroAnthems.ultimate_track_of(hero_id)
	if index >= 0:
		track = HeroAnthems.track_for(hero_id, index)
	MusicManager.play_hero_anthem(track)
	if index >= 0:
		_news = LoadoutNews.drop(_news, ProgressionCatalog.anthem_unlock_id(hero_id, index))
	_redraw()

func _on_pick(index: int) -> void:
	Progression.set_selected_anthem_index(hero_id, index)
	MatchConfig.player_anthem_index = Progression.selected_anthem_index(hero_id)
	# Prévia: clicar num hino toca ele na hora, tomando a trilha do menu — pedido do…
	# ver docs/notas/ui__hero_select__anthem_loadout_row.md#bloco-3
	MusicManager.play_hero_anthem(HeroAnthems.track_for(hero_id, index))
	# Tocou nele: o selo NOVO daquele cartão sai na hora.
	_news = LoadoutNews.drop(_news, ProgressionCatalog.anthem_unlock_id(hero_id, index))
	_redraw()

## Chamada pelo LoadoutModal quando a página fica VISÍVEL (ver
## _show_category): o selo já desenhado fica nesta visita e some na próxima.
func mark_news_seen() -> void:
	LoadoutNews.mark_seen("hino", hero_id)

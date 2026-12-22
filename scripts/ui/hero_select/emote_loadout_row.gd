extends VBoxContainer
class_name EmoteLoadoutRow
## emote_loadout_row.gd — o conteúdo da seção EMOTES da janela de LOADOUT
## (2026-09-04, pedido do usuário: o loadout passou a ter um botão por eixo
## equipável, e provocação é um deles).
## ver docs/notas/ui__hero_select__emote_loadout_row.md#cabecalho

var _list: GridContainer
var _count_label: Label
## Foto dos ids com selo NOVO (ver AnthemLoadoutRow._news).
var _news := PackedStringArray()

func _ready() -> void:
	add_theme_constant_override("separation", 10)
	# Contador de vagas ("EQUIPADAS 2/3") centralizado e em corpo grande, e não a legenda…
	# ver docs/notas/ui__hero_select__emote_loadout_row.md#bloco-2
	_count_label = UIKit.pixel_label("", 12, UIKit.TINT_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_count_label)
	_list = MetaCard.grid(1)
	add_child(_list)
	refresh()

## Redesenha a lista inteira.
## ver docs/notas/ui__hero_select__emote_loadout_row.md#refresh
## `refresh_news` false = redesenho depois de um toque (ver _on_toggle).
func refresh(refresh_news: bool = true) -> void:
	if _list == null:
		return
	if refresh_news:
		_news = LoadoutNews.new_ids("emotes", "")
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var equipped: PackedStringArray = Progression.equipped_emotes()
	# "· TODOS OS HERÓIS" mora AQUI, nesta linha em corpo 18, e não numa legenda miúda ao…
	# ver docs/notas/ui__hero_select__emote_loadout_row.md#bloco-4
	# fold_accents na mão: o texto é atribuído DEPOIS que UIKit.pixel_label
	# montou o rótulo, então não passa pelo filtro de acento dele (a
	# PressStart2P não tem "Ó" maiúsculo — ver UIKit.ACCENT_FOLD).
	_count_label.text = UIKit.fold_accents(
		"EQUIPADAS  %d / %d   ·   TODOS OS HERÓIS" % [equipped.size(), Progression.emote_slots()])
	for id in EmoteCatalog.ids():
		var emote_id := str(id)
		var unlocked := Progression.emote_unlocked(emote_id)
		var goal: Dictionary = Progression.emote_goal(emote_id)
		var is_equipped := equipped.has(emote_id)
		var data := {
			"title": EmoteCatalog.text_of(emote_id) if unlocked else "???",
			"body": "" if unlocked else str(goal.get("text", "")),
			# Provocação não tem arte própria (o texto É a arte, montado glifo
			# a glifo — ver PixelWordFont). O cartão fica sem ícone e o nome
			# ocupa a linha inteira.
			"icon_path": "",
			"unlocked": unlocked,
			"have": int(goal.get("have", 0)),
			"need": int(goal.get("need", 0)),
			"tint": EmoteCatalog.color_of(emote_id),
			"new": unlocked and _news.has(ProgressionCatalog.emote_unlock_id(emote_id)),
			"badge": "EQUIPADA" if is_equipped else "",
			"selected": is_equipped,
		}
		if unlocked:
			data["on_pressed"] = _on_toggle.bind(emote_id)
		_list.add_child(MetaCard.build(data))

func _on_toggle(emote_id: String) -> void:
	CodexTabs.toggle_equipped(emote_id)
	# Tocou nela: o selo NOVO daquele cartão sai na hora.
	_news = LoadoutNews.drop(_news, ProgressionCatalog.emote_unlock_id(emote_id))
	refresh(false)

## Chamada pelo LoadoutModal quando a página fica VISÍVEL (ver
## _show_category): o selo já desenhado fica nesta visita e some na próxima.
func mark_news_seen() -> void:
	LoadoutNews.mark_seen("emotes", "")

extends VBoxContainer
class_name TowerLoadoutRow
## tower_loadout_row.gd — a seção TROPAS da janela de LOADOUT (ver
## loadout_modal.gd). Uma variante equipada por ARQUÉTIPO: é aqui, e só aqui,
## que a build do jogador é montada.
## ver docs/notas/ui__hero_select__tower_loadout_row.md#cabecalho

## Altura da fita e corpo do rótulo da aba: menores que os da trilha de
## categorias (206×56, corpo 19) de propósito — é o segundo nível da escolha,
## e dois níveis do mesmo tamanho voltariam a se confundir.
## SÓ O ÍCONE desde 2026-09-10: com a fonte do jogo (quadrada) "DISTANCIA" e
## "ESPECIAL" não cabem numa fita de quatro botões sem encolher a letra, e a
## regra da casa é a oposta — rótulo que não cabe vira ícone, e o espaço fica
## com um dono só. A arte de cada aba é a tropa daquele arquétipo NAQUELE
## herói, que é a marca mais legível que a fita podia ter.
const TAB_SIZE := Vector2(104.0, 56.0)
## 16 -> 18 em 2026-09-08 (REGRA ZERO do CLAUDE.md: nenhum rótulo de botão abaixo de…
## ver docs/notas/ui__hero_select__tower_loadout_row.md#tab-font
const TAB_ICON := 40.0
## Nome do arquétipo EM CIMA da aba (2026-09-26): toma o lugar do título
## TROPAS, que saiu do modal. Fora da fita, cabe inteiro em corpo de aba.
## ver docs/notas/ui__hero_select__tower_loadout_row.md#tab-caption
const TAB_CAPTION_FONT := 18
const TAB_CAPTION := {
	"melee_base": "RAPIDA",
	"melee_especial": "AREA",
	"alcance": "SNIPER",
	"especial": "ESPECIAL",
}

var hero_id := ""
## Sobrevive à troca de herói e ao fechar/abrir da janela: quem estava vendo a
## torre de DISTÂNCIA volta nela, em vez de ser jogado no primeiro arquétipo.
var _slot := ""
var _strip: HBoxContainer
var _grid: GridContainer
var _tabs := {}
var _captions := {}
## Só estas variantes precisam de espaço extra para revelar a explicação inteira.
const EXPANDABLE_VARIANTS := {"sombra": true, "eco_guerra": true, "vigia_cruzado": true, "polvora": true}
var _expanded_key := ""
## Os ids com selo NOVO do arquétipo aberto, calculados uma vez por grade (ver
## LoadoutNews) em vez de a cada cartão.
var _news := PackedStringArray()

## O TÍTULO ("TROPAS") não é desenhado aqui: quem desenha o cabeçalho da
## coluna é o LoadoutModal, que sabe qual categoria está aberta.
func _ready() -> void:
	add_theme_constant_override("separation", 10)
	_strip = HBoxContainer.new()
	_strip.add_theme_constant_override("separation", 8)
	_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_strip)
	_grid = MetaCard.grid(1)
	add_child(_grid)
	if _slot == "":
		var slots := ProgressionCatalog.archetype_slots()
		_slot = str(slots[0]) if slots.size() > 0 else ""
	# Os CARTÕES só nascem no primeiro `show_hero`: aqui a linha ainda não sabe
	# de quem é a build (o modal a monta antes de saber qual card foi tocado).
	if hero_id != "":
		show_hero(hero_id)

## Redesenha a fita e os cartões pro herói dado e sincroniza MatchConfig com o save…
## ver docs/notas/ui__hero_select__tower_loadout_row.md#show-hero
func show_hero(new_hero_id: String) -> void:
	if hero_id != new_hero_id:
		_expanded_key = ""
	hero_id = new_hero_id
	if _grid == null:
		return
	_build_strip()
	_build_grid()
	# Sincroniza a partida SÓ quando o herói desenhado é o que vai jogar. Sem
	# esta guarda, abrir o loadout de um herói que o jogador não vai levar
	# escreveria a build DELE em MatchConfig e a partida sairia errada.
	if hero_id == MatchConfig.player_hero:
		MatchConfig.player_tower_variants = Progression.selected_variants(hero_id)

func _build_strip() -> void:
	for child in _strip.get_children():
		_strip.remove_child(child)
		child.queue_free()
	_tabs.clear()
	_captions.clear()
	for entry in ProgressionCatalog.archetype_slots():
		var slot := str(entry)
		var tab := RailButton.build({
			# Ícone básico do arquétipo, igual ao usado nos docks durante a
			# partida. A aba não precisa variar a arte conforme o herói.
			"icon_path": ProgressionCatalog.archetype_icon_path(slot),
			"tint": UIKit.TINT_IDLE,
			"size": TAB_SIZE,
			"icon_box": TAB_ICON,
			"pad_h": 8.0,
			# O ícone da torre é pixel-art PINTADA (o mesmo PNG do dock).
			# Passá-lo pelo shader de neon do kit, que é feito pra ícone de
			# linha monocromático, apagaria a cor própria dele.
			"tint_icon": false,
			# Sem borda branca no segundo nível: ela é a marca mais forte da tela e já está em…
			# ver docs/notas/ui__hero_select__tower_loadout_row.md#bloco-5
			"strong": false,
		})
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.set_selected(slot == _slot)
		tab.pressed.connect(_on_tab.bind(slot))
		_strip.add_child(captioned(slot, tab, _captions))
		_tabs[slot] = tab
	paint_captions(_captions, _slot)

## A aba com o nome do arquétipo em cima (TAB_CAPTION). Usada também pela
## seção TORRES (TowerAimLoadoutRow) — o rótulo vai pra `captions[slot]`.
static func captioned(slot: String, tab: Control, captions: Dictionary) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 6)
	var caption := UIKit.pixel_label(str(TAB_CAPTION.get(slot, ProgressionCatalog.archetype_label(slot))),
		TAB_CAPTION_FONT, UIKit.TINT_IDLE, HORIZONTAL_ALIGNMENT_CENTER)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(caption)
	column.add_child(tab)
	captions[slot] = caption
	return column

## Rótulo da aba aberta acende na cor de título; os outros ficam em repouso.
static func paint_captions(captions: Dictionary, open_slot: String) -> void:
	for key in captions:
		(captions[key] as Label).add_theme_color_override("font_color",
			UIKit.TINT_SELECTED if str(key) == open_slot else UIKit.TINT_IDLE)

## `refresh_news` false = redesenho depois de um toque, que mantém a foto do
## NOVO (menos o cartão tocado, ver _on_pick) em vez de perguntar de novo.
func _build_grid(refresh_news: bool = true) -> void:
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	if _slot == "":
		return
	if refresh_news:
		_news = LoadoutNews.new_ids_of_slot(hero_id, _slot)
	_refresh_tab_dots()
	var chosen := Progression.selected_variant(hero_id, _slot)
	for entry in Progression.variant_loadout_entries(_slot):
		_grid.add_child(_build_card(_slot, str(entry.get("key", "")), bool(entry.get("unlocked", false)), chosen))

## O pontinho de novidade em cada ABA: a página TROPAS mostra uma variante por
## vez, então sem isto uma torre nova ficaria escondida atrás de uma aba que o
## jogador não abriu.
func _refresh_tab_dots() -> void:
	for key in _tabs:
		NewDot.attach(_tabs[key] as Control,
			not LoadoutNews.new_ids_of_slot(hero_id, str(key)).is_empty())

## Chamada pelo LoadoutModal quando a página fica visível — e por _on_tab,
## que só dispara com a página já na tela. Marca SÓ o arquétipo aberto: o das
## outras abas continua NOVO até o jogador olhar.
func mark_news_seen() -> void:
	if _slot == "":
		return
	LoadoutNews.mark_slot_seen(hero_id, _slot)
	_refresh_tab_dots()

## Aba escolhida por fora ANTES do modal abrir (VER BUILDS, ver BuildsJump):
## o `show_hero` da abertura já desenha a fita e a grade nela.
func focus_slot(slot: String) -> void:
	if ProgressionCatalog.archetype_slots().has(slot):
		_slot = slot
		_expanded_key = ""

func _on_tab(slot: String) -> void:
	if slot == _slot:
		return
	_slot = slot
	_expanded_key = ""
	for key in _tabs:
		(_tabs[key] as RailButton).set_selected(str(key) == _slot)
	paint_captions(_captions, _slot)
	_build_grid()
	mark_news_seen()

func _build_card(slot: String, key: String, unlocked: bool, chosen: String) -> Control:
	var goal: Dictionary = Progression.variant_goal(slot, key)
	var is_chosen := unlocked and key == chosen
	var icon_path := ProgressionCatalog.variant_icon_path(slot, key)
	var data := {
		"title": ProgressionCatalog.variant_label(slot, key) if unlocked else "???",
		# Ao contrário do ultimate (onde o nome já explica o golpe), a descrição da variante…
		# ver docs/notas/ui__hero_select__tower_loadout_row.md#bloco-6
		"body": ProgressionCatalog.variant_desc(slot, key) if unlocked else str(goal.get("text", "")),
		# Sem PNG próprio a variante herda o ícone do arquétipo — mesmo
		# fallback do codex.
		"icon_path": icon_path if icon_path != "" else ProgressionCatalog.archetype_icon_path(slot),
		"unlocked": unlocked,
		"have": int(goal.get("have", 0)),
		"need": int(goal.get("need", 0)),
		"new": unlocked and _news.has(ProgressionCatalog.variant_unlock_id(slot, key)),
		"badge": "EQUIPADA" if is_chosen else "",
		"selected": is_chosen,
		"expanded": key == _expanded_key,
	}
	if unlocked:
		data["on_pressed"] = _on_pick.bind(slot, key)
	return MetaCard.build(data)

func _on_pick(slot: String, key: String) -> void:
	if slot != _slot:
		_expanded_key = ""
	elif EXPANDABLE_VARIANTS.has(key):
		_expanded_key = "" if _expanded_key == key else key
	else:
		_expanded_key = ""
	Progression.set_selected_variant(hero_id, slot, key)
	# Tocou nele: o selo NOVO daquele cartão sai na hora.
	_news = LoadoutNews.drop(_news, ProgressionCatalog.variant_unlock_id(slot, key))
	_build_grid(false)
	if hero_id == MatchConfig.player_hero:
		MatchConfig.player_tower_variants = Progression.selected_variants(hero_id)

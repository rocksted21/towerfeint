extends VBoxContainer
class_name TowerAimLoadoutRow
## tower_aim_loadout_row.gd — a seção TORRES da janela de LOADOUT (ver
## loadout_modal.gd). Escolhe a ORDEM DE MIRA PADRÃO (ver TowerAim) com que
## cada arquétipo de torre NASCE — a mesma faixa PERTO/MAIS VIDA/MENOS VIDA
## do menu de contexto em combate, só que aqui é preferência de CONTA, não
## por herói (TORRES não recebe hero_id, ver
## loadout_modal.gd#open).
## ver docs/notas/ui__hero_select__tower_aim_loadout_row.md#cabecalho

## Mesmo tamanho de aba da seção TROPAS (ver TowerLoadoutRow) — o segundo
## nível de escolha da janela usa sempre a mesma peça.
const TAB_SIZE := Vector2(104.0, 56.0)
const TAB_ICON := 40.0

## Sobrevive à troca de categoria e ao fechar/abrir da janela: quem estava
## vendo o arquétipo DISTÂNCIA volta nele.
var _slot := ""
var _strip: HBoxContainer
var _grid: GridContainer
var _tabs := {}
var _captions := {}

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
	_build_strip()
	_build_grid()

## Chamada pelo LoadoutModal toda vez que a janela abre — a preferência é de
## conta, então pode ter mudado desde a última abertura só por ela existir.
func refresh() -> void:
	if _grid != null:
		_build_grid()

func _build_strip() -> void:
	for child in _strip.get_children():
		_strip.remove_child(child)
		child.queue_free()
	_tabs.clear()
	_captions.clear()
	for entry in ProgressionCatalog.archetype_slots():
		var slot := str(entry)
		var tab := RailButton.build({
			"icon_path": ProgressionCatalog.archetype_icon_path(slot),
			"tint": UIKit.TINT_IDLE,
			"size": TAB_SIZE,
			"icon_box": TAB_ICON,
			"pad_h": 8.0,
			# Ícone pintado do dock, igual à seção TROPAS — não passa pelo
			# shader de neon (feito pra ícone de linha monocromático).
			"tint_icon": false,
			"strong": false,
		})
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.set_selected(slot == _slot)
		tab.pressed.connect(_on_tab.bind(slot))
		# Nome do arquétipo em cima da aba, igual à seção TROPAS.
		_strip.add_child(TowerLoadoutRow.captioned(slot, tab, _captions))
		_tabs[slot] = tab
	TowerLoadoutRow.paint_captions(_captions, _slot)

func _build_grid() -> void:
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	if _slot == "":
		return
	var chosen := Progression.tower_aim_default(_slot)
	for key in TowerAim.ORDER:
		_grid.add_child(_build_card(str(key), chosen))

func _build_card(key: String, chosen: String) -> Control:
	var is_chosen := key == chosen
	var data := {
		"title": TowerAim.label(key),
		"body": TowerAim.card_desc(key),
		"icon_path": TowerAim.icon_path(key),
		"unlocked": true,
		"badge": "PADRÃO" if is_chosen else "",
		"selected": is_chosen,
		"on_pressed": _on_pick.bind(key),
	}
	return MetaCard.build(data)

func _on_tab(slot: String) -> void:
	if slot == _slot:
		return
	_slot = slot
	for key in _tabs:
		(_tabs[key] as RailButton).set_selected(str(key) == _slot)
	TowerLoadoutRow.paint_captions(_captions, _slot)
	_build_grid()

func _on_pick(key: String) -> void:
	Progression.set_tower_aim_default(_slot, key)
	_build_grid()

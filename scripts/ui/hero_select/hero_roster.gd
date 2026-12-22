extends VBoxContainer
class_name HeroRoster
## hero_roster.gd — a FILEIRA de heróis da tela de escolha (2026-09-22): grade
## 3×2 de retratos (hero_tile.gd) em páginas de 6, com o pager (roster_pager.gd)
## embaixo assim que o elenco passa disso. Ela só escolhe; quem mostra é o palco.
## ver docs/notas/ui__hero_select__hero_roster.md#cabecalho

const COLUMNS := 3
const ROWS := 2
const PAGE_SIZE := COLUMNS * ROWS
const GAP := 12

var _order: Array[String] = []
var _tiles := {}
## 6 vagas FIXAS na grade: a última página, mesmo pela metade, ocupa a mesma
## altura — o JOGAR embaixo não pula quando se vira a página.
var _slots: Array[Control] = []
## Banco dos retratos fora da página aberta. Não processa (o idle animado
## de quem não está na tela não gasta quadro) e é liberado junto da fileira.
var _bench: Control
var _pager: RosterPager


func _ready() -> void:
	add_theme_constant_override("separation", GAP)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", GAP)
	grid.add_theme_constant_override("v_separation", GAP)
	add_child(grid)
	for i in PAGE_SIZE:
		var slot := Control.new()
		slot.custom_minimum_size = HeroTile.TILE_SIZE
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.add_child(slot)
		_slots.append(slot)

	_bench = Control.new()
	_bench.visible = false
	_bench.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(_bench)

	_pager = RosterPager.new()
	_pager.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_pager.page_changed.connect(_show_page)
	add_child(_pager)


## Monta um retrato por herói e abre a primeira página. `on_pick(hero_id)`
## é o toque em qualquer retrato, trancado ou não.
func build(hero_ids: Array, on_pick: Callable) -> void:
	for id in hero_ids:
		var hero_id := str(id)
		_order.append(hero_id)
		var tile := HeroTile.build(hero_id, on_pick)
		_tiles[hero_id] = tile
		_bench.add_child(tile)
	_pager.setup(ceili(float(_order.size()) / float(PAGE_SIZE)))
	_show_page(0)


func set_selected(hero_id: String) -> void:
	for id in _tiles:
		HeroTile.set_selected(_tiles[id], str(id) == hero_id)


func set_new(hero_id: String, value: bool) -> void:
	HeroTile.set_new(_tiles.get(hero_id) as Button, value)


## Vira pra página onde o herói está (o escolhido de entrada pode morar na 2ª).
func reveal(hero_id: String) -> void:
	var index := _order.find(hero_id)
	if index >= 0:
		_pager.go_to(index / PAGE_SIZE)


## Cada retrato tem vaga fixa (índice % 6), então trocar de página é só
## devolver os da vaga pro banco e puxar os da página nova.
func _show_page(page: int) -> void:
	for slot in _slots:
		for child in slot.get_children():
			child.reparent(_bench, false)
	for i in PAGE_SIZE:
		var index := page * PAGE_SIZE + i
		if index >= _order.size():
			break
		var tile: Button = _tiles[_order[index]]
		tile.reparent(_slots[i], false)
		tile.position = Vector2.ZERO

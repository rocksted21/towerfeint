extends Node
class_name TouchDragScroll
## touch_drag_scroll.gd — arrastar o dedo rola o ScrollContainer pai
## (2026-09-17, pedido do usuário: "poder scrollar o menu de opções no celular").
## Mesmo gesto do loadout (loadout_modal._input): o ScrollContainer desta versão
## não tem drag_to_scroll e os botões dentro engolem o toque. Escuta em _input,
## antes dos botões; um toque parado continua sendo clique.

var _scroll: ScrollContainer
var _index := -1

static func attach(scroll: ScrollContainer, host: Node) -> TouchDragScroll:
	var node := TouchDragScroll.new()
	node._scroll = scroll
	# O menu de opções roda com a árvore pausada.
	node.process_mode = Node.PROCESS_MODE_ALWAYS
	# Fora do ScrollContainer: ele só aceita um filho.
	host.add_child(node)
	return node

func _input(event: InputEvent) -> void:
	if _scroll == null or not _scroll.is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if _scroll.get_global_rect().has_point(event.position):
				_index = event.index
		elif event.index == _index:
			_index = -1
	elif event is InputEventScreenDrag and event.index == _index:
		var bar := _scroll.get_v_scroll_bar()
		var ceiling: float = maxf(bar.max_value - bar.page, 0.0)
		_scroll.scroll_vertical = int(clampf(_scroll.scroll_vertical - event.relative.y, 0.0, ceiling))

extends RefCounted
class_name EventIcon
## event_icon.gd — monta o ÍCONE do evento sorteado (2026-09-05).
## ver docs/notas/events__event_icon.md#cabecalho

## Estas três cenas têm dependências grandes (o marcador de WAVE, por exemplo,
## contém as três tropas da miniatura). A abertura de turno zero mostra UMA
## delas; preload das três fazia a tela herói-vs-herói trazer todas antes de a
## partida sequer existir.
const LazyArt := preload("res://scripts/data/lazy_art.gd")
const EVENT_MARKER_PATH := "res://scenes/EventMarker.tscn"
const ATTRIBUTE_CELL_PATH := "res://scenes/events/AttributeCell.tscn"
const BLACKOUT_PATH := "res://scenes/events/apagao.tscn"


## Devolve null quando a run não sorteou um evento com cara de célula.
static func build(match_node: Node2D) -> Node2D:
	match str(match_node.turn_zero_event_id):
		"celulas":
			var cell_scene: PackedScene = LazyArt.scene(ATTRIBUTE_CELL_PATH)
			if cell_scene == null:
				return null
			var cell_node := cell_scene.instantiate() as Node2D
			var icon_name := _attribute_icon_name(match_node)
			var icon := cell_node.get_node_or_null(icon_name) as CanvasItem
			if icon != null:
				icon.visible = true
			return cell_node
		"apagao":
			var blackout_scene: PackedScene = LazyArt.scene(BLACKOUT_PATH)
			return blackout_scene.instantiate() as Node2D if blackout_scene != null else null
		"wave", "all":
			var marker_scene: PackedScene = LazyArt.scene(EVENT_MARKER_PATH)
			if marker_scene == null:
				return null
			var marker := marker_scene.instantiate() as Node2D
			var wave := marker.get_node_or_null("IconWave") as CanvasItem
			if wave != null:
				wave.visible = true
			return marker
		_:
			return null


## O ícone central é exclusivo da abertura. Depois que o layer do VS morreu,
## esta PackedScene não deve continuar presa no LazyArt até o evento do mapa
## (se ele vier) ou até o fim da partida.
static func release_preview_art(event_id: String) -> void:
	match event_id:
		"celulas":
			LazyArt.release_scene(ATTRIBUTE_CELL_PATH)
		"apagao":
			LazyArt.release_scene(BLACKOUT_PATH)
		"wave", "all":
			LazyArt.release_scene(EVENT_MARKER_PATH)


## QUAL das três células vem na próxima janela.
## ver docs/notas/events__event_icon.md#attribute-icon-name
static func _attribute_icon_name(match_node: Node2D) -> String:
	var order: Array = match_node.attribute_cell_order
	if order.is_empty():
		return "IconForca"
	var index: int = maxi(int(match_node.attribute_cell_stage) - 1, 0) % order.size()
	match str(order[index]):
		"defesa":
			return "IconDefesa"
		"velocidade":
			return "IconVelocidade"
		_:
			return "IconForca"

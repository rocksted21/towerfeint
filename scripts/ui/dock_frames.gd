extends RefCounted
class_name DockFrames
## dock_frames.gd — quem responde "quais são as MOLDURAS dos docks agora?"
## (2026-09-06, quando a dock quebrou em duas).
## ver docs/notas/ui__dock_frames.md#cabecalho
const DOCKS := ["LeftDock", "RightDock"]
const FRAMES := ["Frame_Top", "Frame_Bottom"]


## Todas as molduras visíveis da HUD, na ordem esquerda-cima, esquerda-baixo,
## direita-cima, direita-baixo. Nunca devolve nulo — HUD sem dock (tela de
## fim de partida, testes) simplesmente devolve lista vazia.
static func all(hud: CanvasLayer) -> Array[Panel]:
	var out: Array[Panel] = []
	if hud == null:
		return out
	for dock_name: String in DOCKS:
		out.append_array(of(hud, dock_name))
	return out


## As molduras de UM dock.
static func of(hud: CanvasLayer, dock_name: String) -> Array[Panel]:
	var out: Array[Panel] = []
	if hud == null:
		return out
	var dock := hud.get_node_or_null(dock_name) as Control
	if dock == null or not dock.visible:
		return out
	for frame_name: String in FRAMES:
		var frame := dock.get_node_or_null(frame_name) as Panel
		if frame != null and frame.visible:
			out.append(frame)
	return out


## O ponto (em coordenada de TELA) está em cima de alguma moldura? É a
## checagem que substituiu o "x < 130 ou x >= 830" de MatchUI — aquela conta
## considerava HUD a coluna inteira, incluindo o vão que agora é tabuleiro.
static func contains_point(hud: CanvasLayer, point: Vector2) -> bool:
	for frame in all(hud):
		if frame.get_global_rect().has_point(point):
			return true
	return false

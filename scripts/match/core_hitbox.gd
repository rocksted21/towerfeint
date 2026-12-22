extends RefCounted
## core_hitbox.gd — ONDE, exatamente, o núcleo pode ser atingido.
## ver docs/notas/match__core_hitbox.md#cabecalho

## Nome do nó que o usuário criou dentro de NucleoP1.tscn / NucleoP2.tscn.
const NODE_NAME := "HitBox"
## Onde CoreGate pendura a arte de cada time.
const ART_PREFIX := "CoreArt_"

## team -> {"shape": CollisionShape2D, "rect": Rect2}.
## ver docs/notas/match__core_hitbox.md#cache
static var _cache: Dictionary = {}


## Retângulo do hitbox em coordenadas de MUNDO. Rect2 de tamanho zero = não
## achou (arte ainda não nasceu, ou alguém renomeou o nó na cena).
static func rect(game: Node2D, team: String) -> Rect2:
	var shape := _shape_for(game, team)
	if shape == null:
		return Rect2()
	var size: Vector2 = _shape_size(shape.shape)
	if size == Vector2.ZERO:
		return Rect2()
	var xform: Transform2D = shape.get_global_transform()
	var scaled: Vector2 = size * xform.get_scale().abs()
	return Rect2(xform.origin - scaled * 0.5, scaled)


## A borda do hitbox que fica DE FRENTE pra quem vem marchando, em coluna de tabuleiro…
## ver docs/notas/match__core_hitbox.md#near-edge-column
static func near_edge_column(game: Node2D, team: String, from_left: bool, fallback: float) -> float:
	var box := rect(game, team)
	if box.size == Vector2.ZERO:
		return fallback
	var edge: float = box.position.x if from_left else box.end.x
	return (edge - game.ORIGIN.x) / game.CELL


## FILEIRA VISUAL do centro do hitbox (a mesma unidade de
## game._troop_visual_row). É pra cá que o afunilamento puxa a tropa.
static func center_row(game: Node2D, team: String, fallback: float) -> float:
	var box := rect(game, team)
	if box.size == Vector2.ZERO:
		return fallback
	return (box.get_center().y - game.ORIGIN.y) / game.CELL


## Limpa o cache — chamado quando uma partida nova começa, senão o nó da
## partida anterior (já liberado) fica guardado aqui.
static func forget() -> void:
	_cache.clear()


static func _shape_for(game: Node2D, team: String) -> CollisionShape2D:
	var cached = _cache.get(team)
	if cached != null and is_instance_valid(cached) and cached.is_inside_tree():
		return cached
	_cache.erase(team)
	var host: Node = game.get("troop_body_layer")
	if host == null:
		return null
	var art := host.get_node_or_null(ART_PREFIX + team)
	if art == null:
		return null
	var area := _find_by_name(art, NODE_NAME)
	if area == null:
		return null
	for child in area.get_children():
		var shape := child as CollisionShape2D
		if shape != null and shape.shape != null:
			_cache[team] = shape
			return shape
	return null


static func _find_by_name(node: Node, target: String) -> Node:
	if node.name == target:
		return node
	for child in node.get_children():
		var found := _find_by_name(child, target)
		if found != null:
			return found
	return null


## Só as duas formas que fazem sentido aqui. Qualquer outra devolve zero, o que
## leva o chamador pro fallback em vez de a um palpite errado.
static func _shape_size(shape: Shape2D) -> Vector2:
	var rectangle := shape as RectangleShape2D
	if rectangle != null:
		return rectangle.size
	var circle := shape as CircleShape2D
	if circle != null:
		return Vector2.ONE * circle.radius * 2.0
	return Vector2.ZERO

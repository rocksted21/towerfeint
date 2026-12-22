extends RefCounted
class_name TargetingSpotlight
## targeting_spotlight.gd — com uma ação de mira armada (VENDER, ENVIAR,
## CAPTURAR...), o véu escuro cobre a tela inteira e as torres que servem de
## alvo SOBEM por cima dele: quem pode ser clicado é a única coisa acesa.
##
## Pedido do usuário (2026-09-18): "coloca as torres z index acima dessa tela
## escura pra ela não escurecer... só isso já dá pra saber que é pra vender".
## ver docs/notas/rendering__targeting_spotlight.md#cabecalho

## O véu é desenhado pela TargetingLayer, que vive em z 9 — a torre acesa
## precisa ficar um degrau acima dele (e abaixo do WorldAlertOverlay, z 10,
## que continua sendo o teto dos avisos).
const LIT_Z := 10

var game: Node2D
## cell -> [z_index, z_as_relative] de antes de acender. É por aqui que tudo
## volta ao normal quando a ação é desarmada.
var _lit: Dictionary = {}


func _init(match_node: Node2D) -> void:
	game = match_node


## Acende exatamente estas células (as que têm corpo de torre) e apaga o resto.
## Chamado por evento/meio segundo pela TargetingLayer, nunca por quadro.
func apply(cells: Array) -> void:
	var wanted := {}
	for cell in cells:
		if game.tower_nodes.has(cell):
			wanted[cell] = true
	for cell in _lit.keys():
		if not wanted.has(cell):
			_restore(cell)
	for cell in wanted:
		if _lit.has(cell):
			continue
		var node: Node2D = game.tower_nodes.get(cell)
		if node == null or not is_instance_valid(node):
			continue
		_lit[cell] = [node.z_index, node.z_as_relative]
		node.z_as_relative = false
		node.z_index = LIT_Z


## Apaga tudo — a ação foi desarmada, selada, ou a partida acabou.
func clear() -> void:
	for cell in _lit.keys():
		_restore(cell)


func _restore(cell: Vector2i) -> void:
	var saved: Array = _lit.get(cell, [])
	_lit.erase(cell)
	var node: Node2D = game.tower_nodes.get(cell)
	if node == null or not is_instance_valid(node) or saved.size() < 2:
		return
	node.z_index = int(saved[0])
	node.z_as_relative = bool(saved[1])

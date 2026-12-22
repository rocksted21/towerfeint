extends RefCounted
class_name AdornoBuildClear
## adorno_build_clear.gd — compatibilidade para o antigo fluxo de obra.
## A ordem agendada NÃO altera mais o adorno: revelar a célula antes da torre
## nascer entregava o próximo movimento ao oponente. A remoção definitiva fica
## em TerrainAdornoSair.clear_under(), chamada quando a torre é criada.
## ver docs/notas/rendering__adorno_build_clear.md#cabecalho
var game: Node2D

## Obras abertas: célula-âncora -> {slot, born_ms, seen}. `seen` marca que a
## obra já apareceu como ordem/projeto de verdade pelo menos uma vez.
var _open: Dictionary = {}

## Folga antes de devolver o adorno de uma obra que nunca chegou a aparecer
## (cliente online, ver a nota).
## ver docs/notas/rendering__adorno_build_clear.md#cabecalho
const GRACE_MS := 2500

func _init(match_node: Node2D) -> void:
	game = match_node

## Ordem de TORRE ou de MENTIR de construção selada em `anchor`. Dois pontos
## de entrada: tower_ghost._confirm_tower_ghost (o clique do jogador azul) e
## beat_cycle.commit_orders (a IA vermelha sela sem clicar, só na virada —
## 2026-09-09, bug relatado: a tumba do lado vermelho nunca saía cedo).
func begin(anchor: Vector2i, slot: String) -> void:
	if game.terrain_adorno_sair == null or _open.has(anchor):
		return
	# Não chamar hide_under aqui. `begin()` acontece na ordem AGENDADA e não
	# pode apagar tiles nem criar uma clareira que denuncie o alvo.
	_open[anchor] = {"slot": slot, "born_ms": Time.get_ticks_msec(), "seen": false}

## Chamado a cada quadro (ver match_effects._redraw_world). Custo zero quando
## não há obra aberta — que é quase a partida inteira.
func tick() -> void:
	if game.terrain_adorno_sair == null:
		return
	_watch_casts()
	if _open.is_empty():
		return
	var now := Time.get_ticks_msec()
	for anchor in _open.keys():
		var entry: Dictionary = _open[anchor]
		if game.towers.has(anchor) or game.tower_footprint_owner.has(anchor):
			# Virou torre: o adorno não volta mais (clear_under já cuidou do
			# resto do footprint quando o corpo nasceu).
			game.terrain_adorno_sair.commit(anchor)
			_open.erase(anchor)
			continue
		if _still_building(anchor):
			entry["seen"] = true
			continue
		if not entry["seen"] and now - int(entry["born_ms"]) < GRACE_MS:
			continue
		game.terrain_adorno_sair.restore(anchor)
		_open.erase(anchor)

## O CAST SUBINDO é o gatilho (2026-09-24, pedido: "o Adornos_sair tem que
## trigar quando estiver subindo o cast de construção; se for feint, no final
## volta"). Só o projeto em curso (herói canalizando) tira o adorno — ordem
## agendada continua sem revelar nada. Torre real ou blefe entram igual; o
## fim sem torre devolve via tick().
func _watch_casts() -> void:
	for team in ["blue", "red"]:
		var project: Dictionary = game.ritual_system._project(team)
		if project.is_empty() or not _is_build_at(project, project.get("target", Vector2i(-1, -1))):
			continue
		var anchor: Vector2i = project.target
		if game.towers.has(anchor) or game.tower_footprint_owner.has(anchor):
			continue
		if _open.has(anchor) and _open[anchor].get("hidden", false):
			continue
		var slot := str(project.get("slot", ""))
		game.terrain_adorno_sair.hide_under(anchor, slot, anchor)
		_open[anchor] = {"slot": slot, "born_ms": Time.get_ticks_msec(), "seen": true, "hidden": true}

## A obra em `anchor` ainda está de pé em algum lugar do estado local?
func _still_building(anchor: Vector2i) -> bool:
	# A obra pode ser do jogador local OU do adversário. Antes isto usava
	# `_local_build_team()`, então uma construção vermelha (IA/host) era marcada
	# como abandonada no cliente azul assim que a folga acabava: o adorno
	# voltava após 1–2 segundos e saía novamente quando a torre nascia.
	#
	# Também incluímos `*_arrived_order`: entre o herói chegar e o projeto ser
	# criado existe um pequeno intervalo em que a ordem já está comprometida,
	# mas ainda não aparece em `*_active` nem em `*_project`.
	for team in ["blue", "red"]:
		var active: Dictionary = game.blue_active if team == "blue" else game.red_active
		var arrived: Dictionary = game.blue_arrived_order if team == "blue" else game.red_arrived_order
		for order in [
			active,
			arrived,
			game.ritual_system._project(team),
			game.ritual_system._paused_project(team),
		]:
			if _is_build_at(order, anchor):
				return true
	# Só existe fila local, mas ela precisa ser verificada separadamente porque
	# o cliente pode ainda não ter promovido a ordem para `blue_active`.
	if _is_build_at(game.queued_order, anchor):
		return true
	return false

## Ordem de construção (real ou blefada) mirando esta célula. O blefe de
## construção é do tipo "feint" COM slot — o mesmo par que tower_ghost usa pra
## prender o fantasma.
func _is_build_at(order: Dictionary, anchor: Vector2i) -> bool:
	if order.is_empty() or order.get("target", Vector2i(-1, -1)) != anchor:
		return false
	var type := str(order.get("type", ""))
	return type == "tower" or (type == "feint" and order.has("slot"))

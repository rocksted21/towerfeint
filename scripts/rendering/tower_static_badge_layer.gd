extends Node2D
## Identidade parada das torres (ícone + nível). Esta camada existe separada
## de TowerBadgeLayer porque a maior parte desses selos não anima.

var match_node: Node2D = null
var _last_signature := ""


func _ready() -> void:
	_last_signature = _state_signature()
	queue_redraw()


func _process(_delta: float) -> void:
	if match_node == null:
		return
	var profiler: MatchLoopProfiler = match_node.match_loop.prof if MatchLoopProfiler.active and match_node.match_loop != null else null
	var process_started_usec: int = profiler.now() if profiler != null else 0
	var signature_started_usec: int = profiler.now() if profiler != null else 0
	var signature := _state_signature()
	if profiler != null:
		profiler.add("layer:tower_badges_signature", signature_started_usec)
	if signature == _last_signature:
		if profiler != null:
			profiler.add("layer:tower_badges_process", process_started_usec)
		return
	_last_signature = signature
	queue_redraw()
	if profiler != null:
		profiler.add("layer:tower_badges_process", process_started_usec)


func _draw() -> void:
	if match_node != null and match_node.renderer != null:
		var profiler: MatchLoopProfiler = match_node.match_loop.prof if MatchLoopProfiler.active and match_node.match_loop != null else null
		var started_usec: int = profiler.now() if profiler != null else 0
		match_node.renderer._draw_static_tower_badges(self)
		if profiler != null:
			profiler.add("layer:tower_badges_draw", started_usec)


func _state_signature() -> String:
	if match_node == null:
		return ""
	var entries: PackedStringArray = []
	for cell in match_node.towers:
		entries.append("%d,%d:%s:%d:%d:%d" % [
			cell.x,
			cell.y,
			str(match_node.towers[cell]),
			match_node.tower_system._tower_level(cell),
			1 if match_node.tower_system._is_tower_disabled(cell) else 0,
			1 if match_node.captured_towers.has(cell) else 0,
		])
		# Torre marchando (TowerMarch) some da camada: sem isto o selo ficava no platô.
		if match_node.tower_march != null and match_node.tower_march.marching(cell):
			entries.append("m%d,%d" % [cell.x, cell.y])
	entries.sort()
	# Os pips do JUNTAR (ver TowerBaseBadges._hold_pips) entram na assinatura ou
	# a camada não redesenha quando a leva é presa/solta — ela só acorda quando
	# esta string muda.
	var hold: String = "-"
	if match_node.wave_hold != null:
		hold = "%d%d" % [match_node.wave_hold.pips("blue"), match_node.wave_hold.pips("red")]
	return "|".join(entries) + "#%s#%s#%s" % [
		_project_signature(match_node.blue_project),
		_project_signature(match_node.red_project),
		hold,
	]


func _project_signature(project: Dictionary) -> String:
	if project.is_empty():
		return "-"
	return "%s:%s" % [str(project.get("target", Vector2i(-1, -1))), str(project.get("slot", ""))]

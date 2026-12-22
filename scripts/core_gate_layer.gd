extends Node2D
## Camada do NÚCLEO dos dois times (ver scripts/rendering/core_gate.gd, que faz
## o trabalho de verdade).
## ver docs/notas/core_gate_layer.md#cabecalho

const CoreGate = preload("res://scripts/rendering/core_gate.gd")
const CoreStatusPip = preload("res://scripts/rendering/core_status_pip.gd")

var match_node: Node2D = null
var _last_signature := ""
var _was_animating := false


func _ready() -> void:
	if match_node == null:
		return
	# A camada Y-ordenada das tropas nasce DEPOIS desta no bootstrap. Criar a arte
	# agora a jogava aqui (z 6, POR CIMA do herói) até o núcleo mudar de estado —
	# "o herói começa abaixo do núcleo, só nas viradas seguintes fica acima"
	# (2026-09-24). Sem a camada ainda, a 1ª sincronização fica pro _process.
	if match_node.get("troop_body_layer") == null:
		_last_signature = ""
		return
	_last_signature = _state_signature()
	CoreGate.sync_nodes(match_node, self)
	queue_redraw()

func _process(_delta: float) -> void:
	if match_node == null:
		return
	var profiler: MatchLoopProfiler = match_node.match_loop.prof if MatchLoopProfiler.active and match_node.match_loop != null else null
	var process_started_usec: int = profiler.now() if profiler != null else 0
	var signature_started_usec: int = profiler.now() if profiler != null else 0
	var signature := _state_signature()
	if profiler != null:
		profiler.add("layer:core_gate_signature", signature_started_usec)
	var changed: bool = signature != _last_signature
	var animating: bool = _needs_animation()
	if changed or animating:
		CoreGate.sync_nodes(match_node, self)
		queue_redraw()
	elif _was_animating:
		# Último redraw limpa o quadro anterior quando a roleta/pulso encerra.
		queue_redraw()
	_last_signature = signature
	_was_animating = animating
	if profiler != null:
		profiler.add("layer:core_gate_process", process_started_usec)

func _draw() -> void:
	if match_node == null:
		return
	var profiler: MatchLoopProfiler = match_node.match_loop.prof if MatchLoopProfiler.active and match_node.match_loop != null else null
	var started_usec: int = profiler.now() if profiler != null else 0
	CoreGate.draw_all(match_node, self)
	if profiler != null:
		profiler.add("layer:core_gate_draw", started_usec)


func _needs_animation() -> bool:
	if CoreGate.pulse_left(match_node, "blue") > 0.0 or CoreGate.pulse_left(match_node, "red") > 0.0:
		return true
	if CoreGate.life_ratio(match_node, "blue") <= float(CoreGate.TUNING.ruin_ratio):
		return true
	if CoreGate.life_ratio(match_node, "red") <= float(CoreGate.TUNING.ruin_ratio):
		return true
	return CoreStatusPip.has_active_reel(match_node) or CoreStatusPip.has_active_charge_flash(match_node)


func _state_signature() -> String:
	var ammo: InterruptCharges = match_node.interrupt_charges as InterruptCharges
	var blue_charges: int = ammo.charges("blue") if ammo != null else 0
	var red_charges: int = ammo.charges("red") if ammo != null else 0
	var blue_cooldown: int = ammo.cooldown_left("blue") if ammo != null else 0
	var red_cooldown: int = ammo.cooldown_left("red") if ammo != null else 0
	return "%d:%d:%d:%d:%d:%d:%d:%d:%d:%d:%s" % [
		match_node.blue_core,
		match_node.red_core,
		match_node.blue_gold,
		match_node.red_gold,
		blue_charges,
		red_charges,
		blue_cooldown,
		red_cooldown,
		match_node.gold_reel_cue.get("blue", 0),
		match_node.gold_reel_cue.get("red", 0),
		str(match_node.queued_order),
	]

extends RefCounted
## (sem class_name de propósito, mesma regra de net_pause_guard.gd/
## net_stream_pacer.gd: quem usa faz preload — arquivo novo com class_name só
## resolve depois que o editor varre, e uma EXPORTAÇÃO feita antes disso sai
## quebrada.)
## world_animation_gate.gd — CONGELA A ANIMAÇÃO DO TABULEIRO SEM CONGELAR O
## ver docs/notas/fx__world_animation_gate.md#cabecalho

var game: Node2D
## Estado atual — a varredura só acontece na borda.
var _frozen := false
## instance_id do nó -> speed_scale que ele tinha antes de congelar.
var _saved: Dictionary = {}


func _init(match_node: Node2D) -> void:
	game = match_node


## Liga/desliga o congelamento do desenho. Idempotente: chamar todo frame com
## o mesmo valor não custa nada.
func set_frozen(wanted: bool) -> void:
	if wanted == _frozen:
		return
	_frozen = wanted
	if wanted:
		_saved.clear()
		_walk(game, true)
	else:
		_walk(game, false)
		_saved.clear()


func _walk(node: Node, freeze: bool) -> void:
	for child in node.get_children():
		# A UI mora em CanvasLayer e NÃO pode congelar: a janela de decisão
		# existe justamente pra o jogador clicar no dock.
		if child is CanvasLayer:
			continue
		if child is AnimatedSprite2D or child is AnimationPlayer or child is GPUParticles2D or child is CPUParticles2D:
			_apply(child, freeze)
		_walk(child, freeze)


func _apply(node: Node, freeze: bool) -> void:
	var id := node.get_instance_id()
	if freeze:
		_saved[id] = node.get("speed_scale")
		node.set("speed_scale", 0.0)
		return
	var previous: Variant = _saved.get(id)
	node.set("speed_scale", float(previous) if typeof(previous) == TYPE_FLOAT or typeof(previous) == TYPE_INT else 1.0)

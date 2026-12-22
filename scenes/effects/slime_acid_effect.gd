extends Node2D

## Visual simples do status corrosivo enquanto ele durar.
var _groups: Array[Node2D] = []

func _ready() -> void:
	_groups = [
		get_node_or_null("Stack1") as Node2D,
		get_node_or_null("Stack2") as Node2D,
		get_node_or_null("Stack3") as Node2D,
	]
	for group_index in _groups.size():
		var group := _groups[group_index]
		if group == null:
			continue
		group.visible = group_index == 0
		for child in group.get_children():
			var particles := child as CPUParticles2D
			if particles != null:
				particles.emitting = group_index == 0

func extinguish() -> void:
	var longest := 0.0
	for group in _groups:
		if group == null:
			continue
		for child in group.get_children():
			var particles := child as CPUParticles2D
			if particles == null:
				continue
			particles.emitting = false
			longest = maxf(longest, particles.lifetime)
	await get_tree().create_timer(longest + 0.05).timeout
	queue_free()

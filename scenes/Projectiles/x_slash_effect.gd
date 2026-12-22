extends Node2D

## X-Slash do Gnoll (orc_berserker) — o golpe reforçado do combo solo dele
## (ver "combo_length" em troop_registry.gd), referência do usuário 2026-08-22
## (corte cruzado de jogo de luta). Também reusado no ultimate do herói Orc.
##
## Mesma mecânica do hit_effect.gd, arquivo separado porque a CENA é outra
## (dois emissores cruzados fazendo o X) e porque é a assinatura da skill.
##
## A DURAÇÃO É DA CENA, NÃO DAQUI. Não existe número de tempo neste arquivo.
## O nó se apaga quando nenhum emissor está mais emitindo — "One Shot"
## desliga o `emitting` sozinho no fim do ciclo. A 1ª tentativa usava o sinal
## `finished`, que não chegava: o nó nunca morria e empilhava.

var _emissores: Array[CPUParticles2D] = []


func _ready() -> void:
	var sem_fim: Array[String] = []
	for child in get_children():
		var particles := child as CPUParticles2D
		if particles == null:
			continue
		_emissores.append(particles)
		if not particles.one_shot:
			sem_fim.append(String(particles.name))
		particles.emitting = true
	if _emissores.is_empty():
		queue_free()
		return
	if not sem_fim.is_empty() and OS.is_debug_build():
		push_warning("[%s] emissor sem 'One Shot' nunca desliga sozinho: %s" % [
			scene_file_path.get_file(), ", ".join(sem_fim)])


func _process(_delta: float) -> void:
	for particles in _emissores:
		if particles.emitting:
			return
	queue_free()

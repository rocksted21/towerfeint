extends Node2D

## hit_effect.gd — script das FAÍSCAS DE TODO HIT (2026-09-18, ver
## troop_hit_vfx.gd). Separado do x_slash_effect.gd porque a faísca da porrada
## do Orc estava pendurada no script do X do Gnoll só porque a cena foi
## duplicada de lá.
##
## A DURAÇÃO É DA CENA, NÃO DAQUI. Não existe número de tempo neste arquivo:
## quem manda no "lifetime" é o nó de partícula, no Inspector.
##
## COMO ELE SABE QUE ACABOU (2026-09-18, 2ª tentativa): observa o próprio
## `emitting` dos emissores. Um CPUParticles2D com "One Shot" desliga o
## `emitting` sozinho quando o ciclo fecha — quando nenhum filho está mais
## emitindo, o nó se apaga. A 1ª tentativa usava o sinal `finished` e ele não
## chegava: o nó nunca morria e cada golpe empilhava outro no mesmo ponto da
## briga, parecendo partícula em loop.
##
## PRECISA DE "One Shot" MARCADO em cada emissor. Emissor contínuo mantém
## `emitting` verdadeiro pra sempre e o nó ficaria pendurado; em build de
## debug isso vira aviso no Output em vez de vazar calado.
##
## NÃO cita nome de nó: varre os CPUParticles2D filhos. Renomear emissor no
## editor não quebra nada.
##
## NUNCA animar modulate/scale do nó que CONTÉM o CPUParticles2D — com
## one_shot + explosiveness 1.0 a partícula dispara tudo no primeiro quadro e
## um fade no pai apaga o burst antes dele existir.
##
## Se autodestrói sozinha; quem instancia não dá queue_free().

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

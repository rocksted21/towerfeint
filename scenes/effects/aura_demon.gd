extends Node2D

## AURA DO DEMÔNIO — cópia guardada do visual antigo da fúria do Orc
## (OrcFuryAura.tscn), salva a pedido do usuário 2026-08-30: o vapor
## vermelho + faíscas + brasas lê como "pegando fogo", o que combina com o
## Infernal/Demônio e NÃO com o Orc. A fúria do Orc vai ganhar um visual
## próprio; este arquivo preserva o efeito de chama pra reuso no Demônio.
##
## API idêntica à do efeito de fúria: mesmo molde do BurningEffect (ver
## burning_effect.gd), NÃO se autodestrói por tempo — set_stack(1..3) troca
## qual dos 3 grupos (Stack1/2/3) está aceso e extinguish() apaga deixando
## o que já está no ar terminar.

var current_stack := 0
var _groups: Array[Node2D] = []

func _ready() -> void:
	_groups = [
		get_node_or_null("Stack1") as Node2D,
		get_node_or_null("Stack2") as Node2D,
		get_node_or_null("Stack3") as Node2D,
	]
	# Mesma precaução do burning_effect.gd: quem decide o que aparece é só o
	# `emitting` de cada partícula em set_stack — um container que ficasse
	# com visible=false salvo na cena (mexida no editor) apagaria o efeito
	# inteiro em silêncio, e esse bug já aconteceu uma vez com o fogo.
	for group in _groups:
		if group != null:
			group.visible = true
	set_stack(1)


## 1..3 — troca qual grupo está aceso. Sai na hora se o stack pedido for o
## que já está no ar, então dá pra chamar todo frame sem reiniciar nada.
func set_stack(stack: int) -> void:
	stack = clampi(stack, 1, 3)
	if stack == current_stack:
		return
	current_stack = stack
	for group_index in _groups.size():
		var group := _groups[group_index]
		if group == null:
			continue
		var active := (group_index + 1) == stack
		for child in group.get_children():
			var particles := child as CPUParticles2D
			if particles != null:
				particles.emitting = active


## Para de emitir mas deixa o que já está no ar terminar — mesmo motivo do
## fogo: sem isto a aura sumia num corte seco no frame em que a fúria
## esfriava, e a leitura de "ele se acalmou" se perdia.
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

extends Node2D

## FÚRIA do exército Orc (ver FURY_STATUS em troop_combat.gd) pendurada no
## corpo da tropa — pedido do usuário 2026-08-30, junto com a mecânica:
## "falta algo mais até no visual deles".
##
## Mesmo molde do BurningEffect do Demônio (ver burning_effect.gd): NÃO se
## autodestrói por tempo, fica ligada enquanto o status durar e só some
## quando quem a pendurou chamar extinguish() (ver _sync_status_effect em
## troop_visuals.gd).
##
## São 3 grupos (Stack1/2/3, filhos deste nó) e só o do stack ATUAL emite.
## Cada grupo usa a onda que sobrou na cena; Stack3 também tem OndaRapida.
## A fúria vai de 1 a FURY_MAX_STACKS (6), comprimida em 3 níveis visuais
## por _visual_stack em troop_visuals.gd.
##
## Por que vermelho-sangue e vapor, e não chama: fogo já é a marca do
## Infernal (ver "infernal_ember_aura" em troop_registry.gd) — se a fúria
## fosse laranja, os dois exércitos ficariam iguais de relance na tela.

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

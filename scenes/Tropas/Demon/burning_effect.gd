extends Node2D

## Alguém PEGANDO FOGO (ver "queimando" em troop_combat.gd) — cena grudada
## no corpo da tropa enquanto o DOT de fogo durar, pedido do usuário
## 2026-08-24 (primeira tropa Infernal, o Demônio melee_base). Diferente dos
## outros efeitos do jogo, este NÃO se autodestrói por tempo: ele fica
## queimando até quem o pendurou chamar extinguish() (ver
## _sync_status_effect em troop_visuals.gd) — é um status, não um estouro.
##
## STACKS (2026-08-27): a cena tem 3 grupos (Stack1/Stack2/Stack3, filhos
## deste nó), cada um com as partículas Chamas que ainda existem. Só o grupo
## do stack ATUAL emite. O script percorre os filhos presentes, então pode
## faltar qualquer camada removida no editor sem quebrar a troca de stack.
## Quem pendura chama set_stack(1|2|3) quando o número de stacks mudar (ver
## _sync_burn_stack em troop_visuals.gd); repetir o mesmo valor não reinicia
## o fogo à toa.

var current_stack := 0
var _groups: Array[Node2D] = []

func _ready() -> void:
	_groups = [
		get_node_or_null("Stack1") as Node2D,
		get_node_or_null("Stack2") as Node2D,
		get_node_or_null("Stack3") as Node2D,
	]
	# Bug 2026-08-27 (achado pelo usuário: "não to vendo essa cena sendo
	# instanciada"): o container "Stack1" tinha ficado com visible=false
	# salvo na cena (mexida no editor) — emitting=true nas partículas não
	# adianta nada se o PAI delas está invisível. Quem decide o que aparece
	# é só o emitting de cada partícula (ver set_stack abaixo); os 3
	# containers ficam sempre visíveis, nunca dependem do que foi salvo.
	for group in _groups:
		if group != null:
			group.visible = true
	set_stack(1)

## 1..3 — troca qual grupo de partícula está aceso. Não reinicia nada se o
## stack pedido for igual ao atual.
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

## Para de EMITIR (nos 3 grupos, não só no ativo — por segurança, caso
## extinguish() seja chamado no meio de uma troca de stack) mas deixa o que
## já está no ar terminar de subir e apagar, e só então se libera. Sem isto
## o fogo sumia num corte seco no frame em que o status expirava.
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

extends RefCounted
class_name CoachGate
## coach_gate.gd — a TRAVA DOS BOTÕES da guia da primeira partida (2026-09-09,
## pedido do usuário: "não deixar fazer outra coisa além de evoluir na segunda
## etapa, na terceira INTERROMPER... essa ação também tem que ser obrigatória").
##
## Mesma ideia (e mesma técnica) da trava da HUD: rodar DEPOIS dos
## laços que reescrevem .disabled/.modulate de todo botão a cada quadro, senão
## a trava some no mesmo frame. Quem decide o que está liberado é o coach
## (allowed_slots / allowed_actions); aqui só se apaga o resto.
## ver docs/notas/ui__first_match__coach_gate.md#cabecalho

## Alfa do botão travado — o mesmo do tutorial antigo, pra ler igual.
const DIM := 0.28


static func apply(coach) -> void:
	if coach == null or not coach.gate_active():
		return
	var game = coach.game
	if game == null:
		return
	# DOCK usa allowed_dock_slots(). Desde 2026-09-23 o MENTIR mora na barra do
	# meio: na etapa MENTIR a dock acende os arquétipos e a VERDADE da barra
	# fica trancada (FirstMatchCoach.bar_truth_locked).
	var slots: PackedStringArray = coach.allowed_dock_slots()
	var actions: PackedStringArray = coach.allowed_actions()
	for slot in game.tower_slot_buttons:
		_lock(game.tower_slot_buttons[slot], slot in slots)
	for action in game.buttons:
		# O MENTIR ESCONDIDO continua escondido: a HUD já zerou o alfa dele
		# (feint_suppressed) e travar aqui o traria de volta a 28%.
		if action == "feint" and coach.feint_suppressed():
			continue
		# Mesmo motivo pro ENVIAR escondido junto com o VENDER (sell_coached_out).
		if action == "send" and game.sell_coached_out():
			continue
		_lock(game.buttons[action], action in actions)
	# O ULTIMATE não é do dock, mas é um botão como outro qualquer pro novato
	# clicar sem querer — ele só se libera quando a guia acabar.
	if game.hero_skill_button != null:
		_lock(game.hero_skill_button, "ultimate" in actions)


static func _lock(button: Button, allowed: bool) -> void:
	if button == null or not is_instance_valid(button):
		return
	button.disabled = button.disabled or not allowed
	if not allowed:
		button.modulate = Color(1, 1, 1, DIM)

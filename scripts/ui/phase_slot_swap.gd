extends RefCounted
class_name PhaseSlotSwap
## phase_slot_swap.gd — o 5º slot da dock esquerda (LeftDock/Slot_HeroSkill)
## tem DOIS donos desde 2026-09-22: VENDER na fase de ritual, ULTIMATE no
## combate. Cada um só existe na fase em que serve, então o retângulo nunca
## fica morto — e nunca mostra os dois. Isto aqui é só o ÁRBITRO: diz de quem é
## o slot agora e segura o clique por um instante depois de cada troca.
## ver docs/notas/ui__phase_slot_swap.md#cabecalho
const TUNING: TurnPhaseTuning = preload("res://tuning/turn_phase_tuning.tres")

var game: Node2D
## true = o slot é do VENDER (fase de ritual). false = é do ULTIMATE (combate).
var _sell_side: bool = true
## Quando a última troca aconteceu, em tempo de PAREDE (Time.get_ticks_msec):
## a guarda tem que correr com o mundo congelado também
## ([[feedback_frozen_block_wall_clock]]).
var _swapped_ms: int = -1


func _init(match_node: Node2D) -> void:
	game = match_node
	# Sem carimbo de troca no nascimento: o primeiro quadro da partida não é
	# uma troca, e o slot já pode ser clicado.
	_sell_side = _sell_phase()


## Chamada UMA vez por quadro, do topo de MatchUIHud._update_ui(), logo depois
## do turn_phase.tick() — quem lê a fase tem que ler a desta virada, não a da
## anterior.
func tick() -> void:
	var now_sell := _sell_phase()
	if now_sell == _sell_side:
		return
	_sell_side = now_sell
	_swapped_ms = Time.get_ticks_msec()


## De quem é o slot agora?
func shows_sell() -> bool:
	return _sell_side


func shows_ultimate() -> bool:
	return not _sell_side


## A TROCA ACABOU DE ACONTECER e o botão novo ainda não aceita clique.
## ver docs/notas/ui__phase_slot_swap.md#guarda
func cooling() -> bool:
	if _swapped_ms < 0 or TUNING.slot_swap_guard_seconds <= 0.0:
		return false
	return Time.get_ticks_msec() - _swapped_ms < int(TUNING.slot_swap_guard_seconds * 1000.0)


## A fase de RITUAL é a mesma janela que libera o dock — `can_act()` já junta
## todas as exceções (turno zero, guia, leilão, atordoado). Usar o mesmo
## predicado do dock é o que garante que o VENDER esteja na tela exatamente
## quando as outras jogadas estão.
func _sell_phase() -> bool:
	if game.turn_phase == null:
		return true
	# SÓ COMBATE (2026-09-27): não há fase de ritual, o slot é do ULTIMATE o tempo todo.
	# Sem isto can_act() era sempre true e o ULTIMATE nunca aparecia.
	if game.turn_phase.combat_only():
		return false
	return game.turn_phase.can_act()

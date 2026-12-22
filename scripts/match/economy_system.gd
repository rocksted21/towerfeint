extends RefCounted
class_name EconomySystem
## economy_system.gd — quem ESCREVE a renda e os custos de ação da partida a
## cada virada, a partir de res://tuning/economy_tuning.tres (ver EconomyTuning,
## que explica por que a economia é em degrau e por que os custos sobem junto).
## ver docs/notas/match__economy_system.md#cabecalho
const DEFAULT_TUNING := preload("res://tuning/economy_tuning.tres")

var game: Node2D
var tuning: EconomyTuning
## Última virada já aplicada. -1 = nunca aplicou, pra a primeira chamada nunca
## ser descartada como repetida.
var _applied_beat := -1
## Quantos Hinos já foram pagos nesta partida. O preço aumenta globalmente
## para o próximo uso e volta ao inicial quando uma nova EconomySystem nasce.
var _anthem_uses := 0

func _init(match_node: Node2D, custom_tuning: EconomyTuning = null) -> void:
	game = match_node
	tuning = custom_tuning if custom_tuning != null else DEFAULT_TUNING

## Põe renda e custos no valor daquela virada. Barato e idempotente — dá pra
## chamar todo quadro (é o que o cliente online faz) sem custo nenhum, porque
## sai fora na hora quando a virada não mudou.
func apply_to_beat(beat: int) -> void:
	if beat == _applied_beat:
		return
	_applied_beat = beat
	var late := tuning.is_late(beat)
	game.TURN_INCOME = tuning.income_late if late else tuning.income_early
	game.INTERRUPT_COST = tuning.interrupt_cost
	game.CAPTURE_COST = tuning.capture_cost
	game.PROFANAR_COST = tuning.profane_cost
	game.WAVE_COST = tuning.wave_cost
	game.ANTHEM_COST = _next_anthem_cost()
	game.FEINT_COST = tuning.feint_cost
	game.TOWER_COST_BY_SLOT = tuning.tower_cost_by_slot()
	game.TOWER_UPGRADE_COST_BY_SLOT = tuning.tower_upgrade_cost_by_slot()
	# Sem degrau early/late: quantas viradas um ritual leva é RITMO, não preço —
	# mudar isso no meio da partida trocaria as regras com o jogador dentro dela.
	game.PROJECT_TICKS = maxi(1, tuning.project_ticks)

func note_anthem_used() -> void:
	_anthem_uses += 1
	game.ANTHEM_COST = _next_anthem_cost()

func _next_anthem_cost() -> int:
	return maxi(0, tuning.anthem_cost) + _anthem_uses * maxi(0, tuning.anthem_cost_increase)

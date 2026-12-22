extends RefCounted
class_name GoldLedger
## gold_ledger.gd — A REGRA DE CAIXA, uma só, valendo pros DOIS lados da mesa
## (2026-09-07).
## ver docs/notas/match__gold_ledger.md#cabecalho

## Ouro no cofre de `team`, agora.
static func gold_of(game: Node2D, team: String) -> int:
	return game.blue_gold if team == "blue" else game.red_gold


## Esta ordem é paga no commit?
## ver docs/notas/match__gold_ledger.md#is-billed-now
static func is_billed_now(game: Node2D, order: Dictionary) -> bool:
	var type: String = str(order.get("type", ""))
	if type == "interrupt":
		return false
	if type.begins_with("feint"):
		return bool(game.MATCH_TUNING.feint_charges_stake)
	return true


## `team` consegue pagar `order` inteira AGORA?
## ver docs/notas/match__gold_ledger.md#can-pay
static func can_pay(game: Node2D, team: String, order: Dictionary) -> bool:
	if order.is_empty() or str(order.get("type", "")) == "interrupt":
		return true
	return gold_of(game, team) >= int(order.get("cost", 0))


## OURO QUE A PÍLULA DA PLACA DEVE ESCONDER pro time `team` (ver…
## ver docs/notas/match__gold_ledger.md#reserved-display
static func reserved_display(game: Node2D, team: String) -> int:
	# Só a ordem SELADA é local; o blefe em pé vale pros dois lados (bug 2026-09-23).
	if team == game._local_build_team() and game.order_sealed \
			and not game.queued_order.is_empty() \
			and str(game.queued_order.get("type", "")) != "interrupt":
		return int(game.queued_order.get("cost", 0))
	var active: Dictionary = game.blue_active if team == "blue" else game.red_active
	if str(active.get("type", "")).begins_with("feint"):
		return int(active.get("cost", 0))
	var project: Dictionary = game.blue_project if team == "blue" else game.red_project
	if str(project.get("type", "")).begins_with("feint"):
		return int(project.get("cost", 0))
	return 0

extends RefCounted
class_name FeintAffordability
## feint_affordability.gd — QUEM PODE BLEFAR O QUÊ (2026-09-07).
## ver docs/notas/towers__feint_affordability.md#cabecalho

## `team` pode blefar isto agora? Duas perguntas: tem caixa pra sustentar a
## mentira, e ainda tem alguém em pé pra morder.
static func can_bluff(game: Node2D, team: String, kind: String, cell: Vector2i, slot: String = "") -> bool:
	if game.feint_off():
		return false
	return foe_can_bite(game, team) and GoldLedger.gold_of(game, team) >= FeintStake.of(game, kind, cell, slot)


## O adversário consegue MORDER um blefe nesta virada?
## ver docs/notas/towers__feint_affordability.md#foe-can-bite
static func foe_can_bite(game: Node2D, team: String) -> bool:
	if opening_rush(game):
		return false
	if game.hero_stun == null:
		return true
	return not game.hero_stun.stunned("red" if team == "blue" else "blue")


## A ABERTURA (Turno Zero, fase "prep"): a primeira torre é resolvida no
## instante em que o alvo é selado (ver TurnZeroSystem._complete_blue_prep_
## tower). Não há ritual pra ninguém olhar nem interromper, então blefar ali
## é jogar uma carga fora.
## ver docs/notas/towers__feint_affordability.md#opening-rush
static func opening_rush(game: Node2D) -> bool:
	return game.turn_zero_system != null and game.turn_zero_system.phase == "prep"


## Por que o MENTIR está apagado? "" = não está. Texto curto, é tooltip.
## ver docs/notas/towers__feint_affordability.md#block-reason
static func block_reason(game: Node2D, team: String, kind: String, cell: Vector2i, slot: String = "") -> String:
	if opening_rush(game):
		return "a 1ª torre sobe na hora — ninguém morde"
	if not foe_can_bite(game, team):
		return "inimigo atordoado — não morde"
	var stake: int = FeintStake.of(game, kind, cell, slot)
	if GoldLedger.gold_of(game, team) < stake:
		return "ouro insuficiente (%d/%d)" % [GoldLedger.gold_of(game, team), stake]
	return ""

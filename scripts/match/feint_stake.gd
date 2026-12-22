extends RefCounted
class_name FeintStake
## feint_stake.gd — QUANTO CUSTA UM BLEFE (2026-09-07).
## ver docs/notas/match__feint_stake.md#cabecalho

## A APOSTA de um blefe: o preço da ação de verdade que ele imita.
## ver docs/notas/match__feint_stake.md#of
static func of(game: Node2D, kind: String, target: Vector2i, slot: String = "") -> int:
	if not game.MATCH_TUNING.feint_costs_real_price:
		return int(game.FEINT_COST)
	match kind:
		"feint":
			# Construção: o preço do arquétipo escolhido no dock. Sem slot
			# (caminho antigo, ou ordem malformada) cai no piso.
			if slot.is_empty():
				return int(game.FEINT_COST)
			return maxi(int(game.tower_system._tower_cost_for_slot(slot)), int(game.FEINT_COST))
		"feint_upgrade":
			# Upgrade: o preço do PRÓXIMO nível daquela torre, igual ao real.
			# ver docs/notas/match__feint_stake.md#bloco-3
			return maxi(int(game.tower_system._tower_upgrade_cost(target)), int(game.FEINT_COST))
		"feint_capture":
			return maxi(int(game.CAPTURE_COST), int(game.FEINT_COST))
		"feint_profane":
			return maxi(int(game.PROFANAR_COST), int(game.FEINT_COST))
		"feint_send":
			return maxi(game.tower_march.send_cost(target), int(game.FEINT_COST))
		"feint_sell":
			# VENDER não tem preço — ela PAGA (ver TowerSell). A aposta da mentira é o piso.
			return int(game.FEINT_COST)
	return int(game.FEINT_COST)


## O PISO da aposta: nenhum blefe vale menos que isto, pra um blefe de ação…
## ver docs/notas/match__feint_stake.md#floor-stake
static func floor_stake(game: Node2D) -> int:
	return int(game.FEINT_COST)

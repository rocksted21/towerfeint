extends RefCounted
class_name TroopFlankBackSlot
## troop_flank_back_slot.gd — A VAGA DO FLANCO (2026-09-17). A elite que rodeia a
## PRÓPRIA briga fica dona da vaga única desse alvo enquanto rodeia e bate —
## 1x1, ninguém entra junto (era 2x1 na primeira versão, ver nota).
## ver docs/notas/troops__troop_flank_back_slot.md#cabecalho

## Chave em QUEM flanqueia. Referência viva: fica fora do retrato (NetMatch._SKIP_KEYS).
const KEY := "flank_back_ref"


static func claim(troop: Dictionary, target: Dictionary) -> void:
	if not target.is_empty():
		troop[KEY] = target


static func release(troop: Dictionary) -> void:
	troop.erase(KEY)


## `troop` tem a vaga de costas contra `enemy` AGORA? Solta sozinha quando o alvo
## morre ou quando a elite, fora da manobra, se afasta do alcance do golpe.
static func holds(game: Node2D, ts, troop: Dictionary, enemy: Dictionary) -> bool:
	if not troop.has(KEY):
		return false
	var ref: Variant = troop[KEY]
	if not (ref is Dictionary) or not is_same(ref, enemy):
		return false
	if ts == null:
		ts = game.get("troop_system")
	if ts == null:
		return true
	if ts._group_count(enemy) <= 0:
		release(troop)
		return false
	if troop.has("flanking"):
		return true
	var reach: float = ts._troop_attack_reach(troop) + float(ts.combat.MELEE_IMPACT_REACH_GRACE)
	if ts._combat_distance(troop, enemy) > reach:
		release(troop)
		return false
	return true


## Tem vaga de costas valendo contra QUALQUER alvo vivo ao alcance?
static func fighting(game: Node2D, ts, troop: Dictionary) -> bool:
	if not troop.has(KEY):
		return false
	var ref: Variant = troop[KEY]
	return ref is Dictionary and holds(game, ts, troop, ref)

extends RefCounted
class_name TroopHitStop
## troop_hit_stop.gd — o HIT STOP de uma tropa (2026-09-11): quem leva a pancada
## congela no lugar por um instante, na pose de dor. NÃO é time stop — o mundo
## inteiro segue correndo, só o alvo atingido para.
## Torres de alcance usam a duração do arquétipo.
## ver docs/notas/troops__troop_hit_stop.md#cabecalho

## Congela `troop` por `seconds` a partir de `clock` (game.animation_clock).
## Pancada em cima de pancada nunca ENCURTA um congelamento que já corre — duas
## torres acertando junto não devolvem o alvo mais cedo que uma.
static func freeze(troop: Dictionary, clock: float, seconds: float) -> void:
	if seconds <= 0.0:
		return
	var until := clock + seconds
	if until <= float(troop.get("hitstop_until", -1.0)):
		return
	troop["hitstop_until"] = until
	# A pose de dor é GARANTIDA, senão o congelamento lê como travamento de jogo
	# em vez de pancada. O resíduo depois do descongelamento é de propósito.
	troop["hurt_started"] = clock


static func frozen(troop: Dictionary, clock: float) -> bool:
	return clock < float(troop.get("hitstop_until", -1.0))

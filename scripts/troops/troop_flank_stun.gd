extends RefCounted
class_name TroopFlankStun
## troop_flank_stun.gd — O AGARRÃO DO FLANCO (2026-09-17, pedido do usuário:
## "vamos fazer com que quando ele engaje, ele faça o flanco mas STUNE o
## inimigo até chegar nele — aí eles começam a luta").
##
## O destino do rodeio é calculado UMA vez, em `_start_flank_maneuver`, e o
## alvo continuava andando: a elite rodeava pra onde o inimigo ESTAVA. Daí vinha
## a curva torta, o FLANK_TIMEOUT estourando e o `passed` medindo contra um alvo
## que já tinha saído. Com o alvo parado, a conta do começo vale até o fim.
##
## Não é time stop: reusa o TroopHitStop da torre de alcance, que congela UMA
## tropa (pose de dor garantida, não anda, não revida) enquanto o mundo corre.
## Números em res://tuning/troop_flank_stun_tuning.tres.
## ver docs/notas/troops__troop_flank_stun.md#cabecalho
const TUNING: TroopFlankStunTuning = preload("res://tuning/troop_flank_stun_tuning.tres")

## Chave em QUEM flanqueia: até quando ELE pediu que o alvo ficasse parado. É o
## recibo que deixa o release soltar só o que este flanco pôs.
const CLAIM_KEY := "flank_stun_until"


## Agarra o alvo no instante em que a manobra começa.
static func grab(game: Node2D, troop: Dictionary, target: Dictionary) -> void:
	if not TUNING.enabled or target.is_empty():
		return
	var clock: float = float(game.animation_clock)
	TroopHitStop.freeze(target, clock, TUNING.stun_seconds)
	troop[CLAIM_KEY] = clock + TUNING.stun_seconds


## Solta o alvo quando a elite chega (ou quando a manobra aborta). Sem isto o
## congelamento correria o teto inteiro mesmo com a luta já começada.
static func release(game: Node2D, troop: Dictionary, target: Dictionary) -> void:
	var claim: float = float(troop.get(CLAIM_KEY, -1.0))
	troop.erase(CLAIM_KEY)
	if not TUNING.release_on_arrival or claim < 0.0 or target.is_empty():
		return
	# SÓ SOLTA O QUE ESTE FLANCO PÔS. Se uma torre de alcance congelou o mesmo
	# alvo por mais tempo no meio do rodeio, o carimbo dela é outro e o
	# congelamento dela continua correndo — o flanco não pode encurtá-lo.
	if not is_equal_approx(float(target.get("hitstop_until", -1.0)), claim):
		return
	target["hitstop_until"] = float(game.animation_clock)

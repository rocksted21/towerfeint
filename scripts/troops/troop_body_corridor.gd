extends RefCounted
class_name TroopBodyCorridor
## troop_body_corridor.gd — O CORREDOR DO CORPO (2026-09-17, pedido do
## usuário: "print 2, o bololo, não dá pra entender nada — eu pedi 1x1
## justamente pra não virar essa montoeira").
##
## O corredor largo (a METADE inteira do campo, em vez do trilho de 48px) é o
## espaço extra que a tropa toma emprestado pra contornar uma briga. Ele nasceu
## como PORTA SÓ DE IDA: bastava um empurrão de 1px da separação, no primeiro
## segundo de vida da leva, pra tropa perder o trilho pra sempre. Em poucos
## segundos a leva inteira andava solta, o sub-trilho que a torre alterna
## deixava de existir e todo mundo se empilhava na mesma altura.
##
## Agora o corredor é um EMPRÉSTIMO COM PRAZO: quem manobra abre, e quando o
## prazo vence o LIMITE encolhe de volta pro trilho (não a tropa — ela é
## reconduzida pela borda, sem teleporte).
## Números em res://tuning/troop_body_corridor_tuning.tres.
## ver docs/notas/troops__troop_body_corridor.md#cabecalho
const TUNING: TroopBodyCorridorTuning = preload("res://tuning/troop_body_corridor_tuning.tres")

## O instante em que o empréstimo vence. Substituiu o antigo `wide_body_unlocked`
## (bool) e viaja na rede pelo mesmo caminho dele — é um instante de
## `animation_clock`, igual a `attack_impact_at`.
const UNTIL_KEY := "wide_body_until"
## O "prazo que nunca vence" de quem desligou o sistema (ver `open`).
const NEVER_SECONDS := 1.0e9


## Abre o corredor (ou renova o prazo de quem já estava manobrando).
static func open(game: Node2D, troop: Dictionary) -> void:
	# Desligado = prazo que nunca vence. Um número grande, e não INF: esta chave
	# viaja no retrato da rede, e INF não sobrevive ao _sanitize/_quantize.
	var seconds: float = TUNING.open_seconds if TUNING.enabled else NEVER_SECONDS
	troop[UNTIL_KEY] = float(game.animation_clock) + seconds


## Tem corredor largo AGORA? Vale enquanto o prazo não venceu e enquanto o
## limite ainda não terminou de encolher (ver `_shrink`).
static func is_open(_game: Node2D, troop: Dictionary) -> bool:
	return troop.has(UNTIL_KEY)


static func close(troop: Dictionary) -> void:
	troop.erase(UNTIL_KEY)


## Os limites válidos pra esta tropa AGORA. Antes do prazo é a metade inteira;
## depois, um intervalo que encolhe a `return_rows_per_second` até virar o
## trilho — e nesse instante o corredor fecha sozinho.
## `narrow` é o trilho (ver TroopBandLock.clamp_to_home), `wide` é a metade.
static func bounds(game: Node2D, troop: Dictionary, wide: Vector2, narrow: Vector2, row_span: float) -> Vector2:
	var shrink := _shrink(game, troop, row_span)
	if shrink < 0.0:
		return wide
	var low: float = minf(narrow.x, wide.x + shrink)
	var high: float = maxf(narrow.y, wide.y - shrink)
	if low >= narrow.x and high <= narrow.y:
		close(troop)
		return narrow
	if high < low:
		return Vector2(narrow.x, narrow.y)
	return Vector2(low, high)


## Quanto o limite já encolheu, na unidade de `wide_offset`. Negativo = o prazo
## ainda não venceu e o corredor está inteiro.
static func _shrink(game: Node2D, troop: Dictionary, row_span: float) -> float:
	var until: float = float(troop.get(UNTIL_KEY, -1.0))
	var overdue: float = float(game.animation_clock) - until
	if overdue <= 0.0:
		return -1.0
	return TUNING.return_rows_per_second * overdue / maxf(row_span, 1.0)

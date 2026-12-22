extends RefCounted
class_name TowerTossFlight
## tower_toss_flight.gd — o voo de OBJETO ARREMESSADO (2026-09-10, queixa do
## usuário sobre o caixão da Torre_Vampire_Alcance: "está sendo disparado
## parecendo um laser... vai numa velocidade constante e quando chega para
## abruptamente"). Nasceu pro caixão, mas serve pra qualquer projétil que é
## um TRAMBOLHO e não um tiro.
## ver docs/notas/towers__tower_toss_flight.md#cabecalho
##
## Duas peças, usadas em sequência:
##   step()        — o VOO: parábola de verdade (não o seno de arco dos outros
##                   estilos) mais um giro devagar. A parábola chega no chão
##                   caindo depressa; o seno chega deitado, que é o que fazia
##                   o caixão parecer deslizar até parar de repente.
##   land_bounce() — a CHEGADA: bate, achata, dá um pulinho menor e assenta
##                   deitado. É o que tira o freio seco do fim do voo.
##
## Quem usa: tower_projectile_flight (host) e net_vfx_replay (cliente) pelo
## estilo "arremesso"; projectile_caixao_vampire chama land_bounce no pouso.

## Altura padrão do arco em função da distância do tiro — alto, é um
## arremesso por cima, não uma flechada.
static func toss_arc_height(span: float) -> float:
	return clampf(span * 0.45, 40.0, 120.0)

## Quanto o objeto roda no ar (radianos, no sentido do arremesso). Mesmo
## tamanho do giro do caixão do ultimate da Velara (COFFIN_SPIN em
## vampire_ultimate.gd): só o bastante pra ler como arremessado, não como pião.
const TOSS_SPIN := 0.5


## Um passo do voo arremessado (t de 0 a 1), no lugar de
## TowerProjectileFlight._move_projectile_aimed_lively pros projéteis de
## estilo "arremesso".
##
## `4t(1-t)` é a parábola normalizada: vale 0 nas pontas, 1 no meio. A
## diferença pro `sin(PI*t)` dos outros estilos está na CHEGADA — a parábola
## desce com a inclinação crescendo até o último quadro, o seno amortece
## sozinho perto do chão.
static func step(t: float, node: Node2D, from_position: Vector2, to_position: Vector2, arc_height: float, spin: float = TOSS_SPIN) -> void:
	if not is_instance_valid(node):
		return
	var here := from_position.lerp(to_position, t)
	here.y -= arc_height * 4.0 * t * (1.0 - t)
	node.position = here
	var direction := signf(to_position.x - from_position.x)
	if direction == 0.0:
		direction = 1.0
	# A rotação NÃO segue a tangente do voo (o que os outros estilos fazem):
	# um caixão apontando pra onde vai é um dardo. Ele tomba, e o pouso
	# (land_bounce) endireita.
	node.rotation = spin * t * direction


## Mesmo arremesso, mas TELEGUIADO (2026-09-24, caixão do Coveiro): o ponto de
## chegada segue a posição atual da tropa (cache a 5 Hz, ver
## TowerProjectileFlight._homing_target_position), então o caixão cai NELA e
## não no grid onde ela estava. Exige _should_home ter rodado no projétil.
static func step_homing(t: float, node: Node2D, from_position: Vector2, fallback_position: Vector2, arc_height: float, spin: float, homing_troop: Dictionary, match_node: Node2D) -> void:
	if not is_instance_valid(node):
		return
	var troop_system: TroopSystem = match_node.troop_system if match_node != null else null
	var aim := TowerProjectileFlight._homing_target_position(node, fallback_position, homing_troop, troop_system, t >= 1.0)
	step(t, node, from_position, aim, arc_height, spin)


## ── O QUIQUE ────────────────────────────────────────────────────────────
## O objeto encostou: achata no baque, sobe de novo (cada pulo mais baixo e
## mais curto que o anterior) e assenta deitado. Devolve o Tween pra quem
## chamou poder esperar (`await`).
const BOUNCE_HOPS := 2
const BOUNCE_HEIGHT := 13.0
## Quanto cada pulo encolhe em relação ao anterior — altura E duração.
const BOUNCE_DECAY := 0.6
const BOUNCE_SQUASH := 0.16
const BOUNCE_SQUASH_SECONDS := 0.05
const BOUNCE_UP_SECONDS := 0.10
const BOUNCE_DOWN_SECONDS := 0.11
const BOUNCE_SETTLE_SECONDS := 0.07

static func land_bounce(node: Node2D, height: float = BOUNCE_HEIGHT, hops: int = BOUNCE_HOPS) -> Tween:
	var ground_y := node.position.y
	var base_scale := node.scale
	var tilt := node.rotation
	var tween := node.create_tween()
	# O baque: achata contra o chão e já endireita metade do tombo do voo.
	tween.tween_property(node, "scale", _squashed(base_scale, BOUNCE_SQUASH), BOUNCE_SQUASH_SECONDS)
	tween.parallel().tween_property(node, "rotation", tilt * 0.4, BOUNCE_SQUASH_SECONDS)
	var hop_height := height
	var hop_scale := 1.0
	var swing := tilt * 0.4
	for _hop in hops:
		# Sobe desacelerando e cai acelerando — é a gravidade que faz o pulo
		# parecer peso, não a altura.
		swing = -swing * BOUNCE_DECAY
		tween.tween_property(node, "position:y", ground_y - hop_height, BOUNCE_UP_SECONDS * hop_scale)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(node, "scale", base_scale, BOUNCE_UP_SECONDS * hop_scale)
		tween.parallel().tween_property(node, "rotation", swing, BOUNCE_UP_SECONDS * hop_scale)
		tween.tween_property(node, "position:y", ground_y, BOUNCE_DOWN_SECONDS * hop_scale)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(node, "scale", _squashed(base_scale, BOUNCE_SQUASH * hop_scale * BOUNCE_DECAY), BOUNCE_SQUASH_SECONDS * hop_scale)
		hop_height *= BOUNCE_DECAY
		hop_scale *= BOUNCE_DECAY
	tween.tween_property(node, "scale", base_scale, BOUNCE_SETTLE_SECONDS)
	tween.parallel().tween_property(node, "rotation", 0.0, BOUNCE_SETTLE_SECONDS)
	return tween


## Quanto tempo o quique acima leva, do baque ao assentar. Quem espera o
## caixão abrir desconta isto do prazo (ver projectile_caixao_vampire). O
## laço TEM que bater com o de land_bounce — os dois andam juntos.
static func land_bounce_seconds(hops: int = BOUNCE_HOPS) -> float:
	var total := BOUNCE_SQUASH_SECONDS + BOUNCE_SETTLE_SECONDS
	var hop_scale := 1.0
	for _hop in hops:
		total += (BOUNCE_UP_SECONDS + BOUNCE_DOWN_SECONDS + BOUNCE_SQUASH_SECONDS) * hop_scale
		hop_scale *= BOUNCE_DECAY
	return total


static func _squashed(base_scale: Vector2, amount: float) -> Vector2:
	return Vector2(base_scale.x * (1.0 + amount), base_scale.y * (1.0 - amount))

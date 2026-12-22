extends RefCounted
class_name TroopRamPush
## troop_ram_push.gd — o EMPURRÃO do ARÍETE e os deslizes de x que usam o mesmo
## trilho (`knockback_*`, lido em TroopMovement). Quem está deslizando não começa
## golpe.
## ver docs/notas/troops__troop_ram_push.md#cabecalho

## Até quando esta tropa NÃO pode ser empurrada de novo. Só do host.
## ver docs/notas/troops__troop_ram_push.md#imunidade
const IMMUNE_KEY := "ram_immune_until"


## Desliza `troop.x` até `target_x` em `seconds`, sem marcha nem golpe no meio.
static func slide(game: Node2D, troop: Dictionary, target_x: float, seconds: float) -> void:
	troop["knockback_started"] = float(game.animation_clock)
	troop["knockback_from_x"] = float(troop.x)
	troop["knockback_target_x"] = target_x
	troop["knockback_duration"] = maxf(seconds, 0.01)


## Está no meio de um deslize? Pelo relógio, não só pela chave: a chave só volta
## pra -1 quando a marcha passa pelo ramo do empurrão.
static func sliding(game: Node2D, troop: Dictionary) -> bool:
	var started := float(troop.get("knockback_started", -1.0))
	if started < 0.0:
		return false
	return float(game.animation_clock) - started < float(troop.get("knockback_duration", 0.3))


## Pode empurrar este alvo agora? Ver IMMUNE_KEY: um empurrão por vez de
## revide, senão o aríete prende o inimigo num vaivém sem nunca deixar ele bater.
static func pushable(game: Node2D, enemy: Dictionary) -> bool:
	return float(game.animation_clock) >= float(enemy.get(IMMUNE_KEY, -1.0))


## Esta tropa ACERTOU um golpe: teve a vez dela, pode levar empurrão de novo.
static func note_attack_landed(troop: Dictionary) -> void:
	if troop.has(IMMUNE_KEY):
		troop.erase(IMMUNE_KEY)


## O golpe do ARÍETE acertou: joga o alvo pra trás.
static func push(game: Node2D, attacker: Dictionary, enemy: Dictionary) -> void:
	var direction := 1.0 if attacker.team == "blue" else -1.0
	var target_x := clampf(float(enemy.x) + direction * float(attacker.get("variant_ram_distance", 0.7)), 0.0, float(game.COLS))
	slide(game, enemy, target_x, float(attacker.get("variant_ram_duration", 0.2)))
	# Teto de tempo da imunidade, pro alvo que não consegue revidar (mais lento,
	# com medo, sem alcance) não ficar imune pra sempre — nesse caso o aríete
	# volta a empurrar, mas a cada `ram_recover`, não a cada golpe.
	enemy[IMMUNE_KEY] = float(game.animation_clock) + maxf(float(attacker.get("variant_ram_recover", 0.6)), 0.0)


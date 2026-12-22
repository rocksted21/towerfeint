extends RefCounted
## bark_thorns.gd — o ESPINHO da CASCA (skill da Natureza, 2026-10-02): quem ataca
## numa tropa encascada leva `bark_reflect` de volta. Só chaves escalares na tropa (viajam no
## retrato). Chamado pelo funil de ataque, inclusive em projéteis e área.
## ver docs/notas/heroes__hero_skill_bark.md#espinho
const KEY_TEAM := "bark_team"
const KEY_UNTIL := "bark_until"
const KEY_REFLECT := "bark_reflect"
const KEY_HP := "bark_hp"
const KEY_MAX := "bark_max"


static func wear(troop: Dictionary, team: String, until: float, reflect: int, shield_hp: int = 0) -> void:
	troop[KEY_TEAM] = team
	troop[KEY_UNTIL] = until
	troop[KEY_REFLECT] = reflect
	troop[KEY_HP] = shield_hp
	troop[KEY_MAX] = shield_hp


static func wearing(troop: Dictionary, now: float) -> bool:
	return troop.has(KEY_TEAM) and now < float(troop.get(KEY_UNTIL, 0.0))


static func strip(troop: Dictionary) -> void:
	troop.erase(KEY_TEAM)
	troop.erase(KEY_UNTIL)
	troop.erase(KEY_REFLECT)
	troop.erase(KEY_HP)
	troop.erase(KEY_MAX)


## Escudo independente do Escudo Real; dano já está em escala interna.
static func absorb(troop: Dictionary, damage: int, now: float) -> int:
	if damage <= 0 or not wearing(troop, now):
		return damage
	var taken := mini(maxi(int(troop.get(KEY_HP, 0)), 0), damage)
	troop[KEY_HP] = int(troop.get(KEY_HP, 0)) - taken
	return damage - taken


## HOST: qualquer ataque direto, mesmo absorvido pelo escudo. Reflexo não é novo ataque.
static func reflect(game: Node2D, combat, attacker: Dictionary, victim: Dictionary) -> void:
	if not wearing(victim, float(game.animation_clock)):
		return
	var amount := float(victim.get(KEY_REFLECT, 0))
	if amount <= 0.0 or combat._group_count(attacker) <= 0:
		return
	combat._damage_group(attacker, amount, false)

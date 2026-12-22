extends RefCounted
## royal_shield.gd — o ESCUDO REAL na tropa (skill do Reino Humano, 2026-10-02): bebe o dano
## antes da vida até esvaziar ou o prazo acabar. Só chaves escalares na tropa (viajam no
## retrato). Chamado por troop_combat_damage._damage_group logo depois da bolha do Orc.
## ver docs/notas/heroes__hero_skill_royal_shield.md#escudo
const KEY_TEAM := "royal_team"
const KEY_UNTIL := "royal_until"
## Vida do escudo e o cheio, já em escala interna (x DAMAGE_SCALE), igual ao `hp` da tropa.
const KEY_HP := "royal_hp"
const KEY_MAX := "royal_max"


static func wear(troop: Dictionary, team: String, until: float, hp: int) -> void:
	troop[KEY_TEAM] = team
	troop[KEY_UNTIL] = until
	troop[KEY_HP] = hp
	troop[KEY_MAX] = hp


static func wearing(troop: Dictionary, now: float) -> bool:
	return troop.has(KEY_TEAM) and now < float(troop.get(KEY_UNTIL, 0.0)) and int(troop.get(KEY_HP, 0)) > 0


## Quanto do escudo ainda resta (0..1), pro desenho.
static func fraction(troop: Dictionary) -> float:
	var full := int(troop.get(KEY_MAX, 0))
	return clampf(float(troop.get(KEY_HP, 0)) / float(full), 0.0, 1.0) if full > 0 else 0.0


static func strip(troop: Dictionary) -> void:
	troop.erase(KEY_TEAM)
	troop.erase(KEY_UNTIL)
	troop.erase(KEY_HP)
	troop.erase(KEY_MAX)


## Prazo vencido: aí sim as chaves saem (o cliente julga pelo mesmo prazo).
static func expired(troop: Dictionary, now: float) -> bool:
	return now >= float(troop.get(KEY_UNTIL, 0.0))


## HOST, funil de dano: devolve o que sobra pra vida. Escudo vazio fica com 0 até o prazo
## (o retrato não leva chave apagada; com 0 o cliente vê a quebra).
static func absorb(troop: Dictionary, damage: int, now: float) -> int:
	if damage <= 0 or not wearing(troop, now):
		return damage
	var hp := int(troop.get(KEY_HP, 0))
	var taken := mini(hp, damage)
	troop[KEY_HP] = hp - taken
	return damage - taken

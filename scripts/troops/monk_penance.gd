extends RefCounted
class_name MonkPenance
## monk_penance.gd — PENITÊNCIA do Monge (Religiosos, 2026-09-22): cada golpe
## que ele TOMA carrega um contador; com "penance_hits" (troop_registry.gd)
## pancadas, o próximo soco sai `strike_mult` vezes mais forte e zera a carga.
## Quem apanha mais devolve mais — é assim que ele vence a briga longa na lane
## inimiga. Só a tropa com "penance_hits" nos stats entra aqui; o resto sai na
## primeira linha de cada função.
## ver docs/notas/troops__monk_penance.md#cabecalho

const TUNING: MonkPenanceTuning = preload("res://tuning/monk_penance_tuning.tres")
const STACK_KEY := "penance_stacks"
## Cópia de "penance_hits" gravada na tropa no primeiro golpe tomado: a tinta
## roda por quadro e lê só a tropa, sem ir buscar os stats.
const NEED_KEY := "penance_need"
## Marcado no começo do golpe com a carga cheia; troop_visuals troca o clipe.
const BIG_KEY := "penance_big_swing"


static func hits_needed(stats: Dictionary) -> int:
	if not TUNING.enabled:
		return 0
	return int(stats.get("penance_hits", 0))


## Levou um golpe que entrou de verdade (chamado do funil de dano).
static func note_hit_taken(troop: Dictionary, stats: Dictionary) -> bool:
	var need := hits_needed(stats)
	if need <= 0:
		return false
	var stacks := mini(int(troop.get(STACK_KEY, 0)) + 1, need)
	troop[STACK_KEY] = stacks
	troop[NEED_KEY] = need
	return stacks >= need


## O golpe COMEÇOU (attack_started): se a carga está cheia, este é o soco
## grande — o clipe attack_big_* toca até o impacto zerar a carga.
static func note_swing_start(troop: Dictionary) -> void:
	# Só o Monge tem a animação especial do soco grande; o Padre usa a mesma
	# carga e o mesmo bônus de dano no disparo, mas mantém sua animação normal.
	if str(troop.get("type", "")) != "monge":
		return
	var need := int(troop.get(NEED_KEY, 0))
	if need > 0 and int(troop.get(STACK_KEY, 0)) >= need:
		troop[BIG_KEY] = true


static func big_swing(troop: Dictionary) -> bool:
	return bool(troop.get(BIG_KEY, false))


## O soco vai sair: devolve o dano (multiplicado se a carga estava cheia) e
## diz se foi o golpe grande, pra quem chama soltar a marca.
static func strike(troop: Dictionary, stats: Dictionary, damage: float) -> Dictionary:
	var need := hits_needed(stats)
	if need <= 0 or int(troop.get(STACK_KEY, 0)) < need:
		troop[BIG_KEY] = false
		return {"damage": damage, "big": false}
	var consecrated := bool(troop.get("religious_consecrated", false))
	var multiplier := float(troop.get("religious_strike_mult", TUNING.strike_mult)) if consecrated else TUNING.strike_mult
	troop[STACK_KEY] = 0
	troop[BIG_KEY] = false
	# O cliente mescla campos: false explícito apaga a marca no próximo retrato.
	troop["religious_consecrated"] = false
	troop["religious_strike_mult"] = 1.0
	return {"damage": damage * multiplier, "big": true, "consecrated": consecrated}


## Consagração chega de verdade antes de armar o próximo ataque. Não acumula.
static func consecrate(troop: Dictionary, stats: Dictionary, multiplier: float) -> void:
	var need := hits_needed(stats)
	if need <= 0 or bool(troop.get("religious_consecrated", false)):
		return
	troop[NEED_KEY] = need
	troop[STACK_KEY] = need
	troop["religious_consecrated"] = true
	troop["religious_strike_mult"] = multiplier
	troop["penance_attack_ready"] = true


## Tinta dourada proporcional à carga (0 = arte pura). Roda por quadro: só
## lê a tropa, e sai na primeira linha pra quem nunca apanhou.
static func tint(troop: Dictionary, draw_color: Color) -> Color:
	var stacks := int(troop.get(STACK_KEY, 0))
	if stacks <= 0:
		return draw_color
	var need := int(troop.get(NEED_KEY, 1))
	return draw_color.lerp(TUNING.tint_color, TUNING.tint_max * float(stacks) / float(need))

extends RefCounted
class_name TowerVariantEffects
## tower_variant_effects.gd — as mecânicas NOVAS que a segunda leva de
## variantes de torre trouxe (2026-09-02, ver TowerStats.TOWER_VARIANTS).
## ver docs/notas/towers__tower_variant_effects.md#cabecalho

## SEMENTE (variante do melee_base): escada de investimento.
## ver docs/notas/towers__tower_variant_effects.md#semente-by-level
const SEMENTE_BY_LEVEL := {
	1: {"hp_scale": 0.6, "attack_mult": 0.6},
	2: {"hp_scale": 1.15, "attack_mult": 1.1},
	3: {"hp_scale": 2.0, "attack_mult": 1.6},
	4: {"hp_scale": 2.4, "attack_mult": 1.8},
}

## Limite do GUME usado quando o modificador derivado não veio na tropa.
const GUME_EXECUTE_RATIO := 0.3

## Escreve a escada da SEMENTE por cima dos mods da variante, com o nível da torre que…
## ver docs/notas/towers__tower_variant_effects.md#apply-level-scaling
static func apply_level_scaling(mods: Dictionary, level: int) -> void:
	if str(mods.get("key", "")) != "semente":
		return
	var step: Dictionary = SEMENTE_BY_LEVEL.get(level, SEMENTE_BY_LEVEL[1])
	mods["hp_scale"] = float(step["hp_scale"])
	mods["attack_mult"] = float(step["attack_mult"])


## SOMBRA (variante da elite): o relógio só começa quando a tropa entra no
## alcance de uma torre inimiga — não no nascimento, durante a marcha.
## ver docs/notas/towers__tower_variant_effects.md#stamp-spawn-effects
static func stamp_spawn_effects(troop: Dictionary, mods: Dictionary, clock: float) -> void:
	var hidden := float(mods.get("untargetable_time", 0.0))
	if hidden > 0.0:
		# Guarda a duração na tropa, mas deixa o início para o primeiro alcance
		# de torre. `clock` fica na assinatura por compatibilidade com o chamador.
		troop["variant_untargetable_seconds"] = hidden
		troop.erase("variant_untargetable_until")

static func tower_can_target(troop: Dictionary, clock: float) -> bool:
	# Herói em skill fica visível, mas não vira alvo automático de torre.
	# Efeitos de área continuam resolvendo os corpos que estiverem no impacto;
	# esta porta só controla seleção de alvo.
	if troop.has("hero_skill"):
		return false
	var hidden := float(troop.get("variant_untargetable_seconds", 0.0))
	if hidden <= 0.0:
		return true
	# Primeira torre que encontra a tropa dentro do próprio alcance dispara a
	# furtividade. Depois que o prazo existe, ele nunca é reiniciado.
	if not troop.has("variant_untargetable_until"):
		troop["variant_untargetable_until"] = clock + hidden
	return not is_hidden_from_towers(troop, clock)

static func is_hidden_from_towers(troop: Dictionary, clock: float) -> bool:
	return float(troop.get("variant_untargetable_until", 0.0)) > clock


## GUME (variante da elite): golpe que ENCERRA.
## ver docs/notas/towers__tower_variant_effects.md#should-execute
static func should_execute(attacker: Dictionary, member_hp: int, member_max_hp: int) -> bool:
	var ratio := float(attacker.get("variant_execute_ratio", 0.0))
	# A variante `gume` também fica gravada no reforço. Usa o limite da própria
	# habilidade se o campo derivado não veio junto; sem isso a elite podia
	# acertar normalmente, mas nunca executar em uma partida online.
	if ratio <= 0.0 and str(attacker.get("variant", "")) == "gume":
		ratio = GUME_EXECUTE_RATIO
	if ratio <= 0.0 or member_hp <= 0 or member_max_hp <= 0:
		return false
	return float(member_hp) <= float(member_max_hp) * ratio


## ENTULHO (variante do melee_base): o corpo NÃO some limpo — fica no chão…
## ver docs/notas/towers__tower_variant_effects.md#drop-debris
static func drop_debris(game: Node2D, troop: Dictionary, seconds: float, radius: float) -> void:
	if seconds <= 0.0:
		return
	game.variant_debris.append({
		"x": float(troop.get("x", 0.0)),
		"lane": float(troop.get("lane", 0.0)),
		"team": str(troop.get("team", "")),
		"radius": maxf(radius, 0.1),
		"until": game.animation_clock + seconds,
	})

## Tem entulho INIMIGO barrando esta tropa agora? Aproveita a passada pra
## jogar fora o que já venceu (não existe tick próprio pro entulho — ele
## expira na primeira vez que alguém tenta andar por cima).
static func debris_blocks(game: Node2D, troop: Dictionary) -> bool:
	if game.variant_debris.is_empty():
		return false
	var clock: float = game.animation_clock
	var blocked := false
	var kept: Array = []
	for debris in game.variant_debris:
		if float(debris.get("until", 0.0)) <= clock:
			continue
		kept.append(debris)
		if str(debris.get("team", "")) == str(troop.get("team", "")):
			continue
		if absf(float(debris.get("lane", 0.0)) - float(troop.get("lane", 0.0))) > 0.5:
			continue
		if absf(float(debris.get("x", 0.0)) - float(troop.get("x", 0.0))) <= float(debris.get("radius", 0.6)):
			blocked = true
	game.variant_debris = kept
	return blocked

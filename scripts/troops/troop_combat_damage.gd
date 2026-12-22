extends RefCounted
class_name TroopCombatDamage

## troop_combat_damage.gd — NÚCLEO DE DANO tirado de troop_combat.gd no split de
## 2026-08-31 (o arquivo tinha passado de 2400 linhas). Aqui mora só a conta
## crua de "quanto HP sai (ou entra) do grupo": a rolagem final contra a vida
## escalada, a defesa percentual (escudo consumível + armadura permanente +
## célula do herói), o desvio de dano pro Chefe Slime, a suga-vida do Vampiro
## ver docs/notas/troops__troop_combat_damage.md#cabecalho
const KillBounty = preload("res://scripts/match/kill_bounty.gd")
const SKILL_TUNING = preload("res://tuning/hero_skill_tuning.tres")
const BarkThorns = preload("res://scripts/troops/bark_thorns.gd")
const RoyalShield = preload("res://scripts/troops/royal_shield.gd")
var game
var ts
var combat


func _init(match_node, troop_system, troop_combat) -> void:
	game = match_node
	ts = troop_system
	combat = troop_combat


## RESOLUCAO DE DANO (2026-08-29).
## ver docs/notas/troops__troop_combat_damage.md#damage-scale
const DAMAGE_SCALE := 10
## Dano aplicado >= esta fração do HP máximo de um membro toca a animação hurt.
## ver docs/notas/troops__troop_combat_damage.md#troop-heavy-hit-ratio
const TROOP_HEAVY_HIT_RATIO := 0.3
## Flash breve, garantido para qualquer dano que realmente reduza HP.
## ver docs/notas/troops__troop_combat_damage.md#damage-flash-duration
const DAMAGE_FLASH_DURATION := 0.30
## Tom do flash; a mistura leve é aplicada em TroopVisuals.
## ver docs/notas/troops__troop_combat_damage.md#damage-flash-color
const DAMAGE_FLASH_COLOR := Color(1.0, 0.28, 0.28)
## Piscada verde de quem foi curado pela pomba do Relicário (2026-09-30).
const HEAL_FLASH_DURATION := 0.35
const HEAL_FLASH_COLOR := Color(0.35, 1.0, 0.45)

## NAO e teto de balanceamento (2026-08-29, pedido do usuario: "eu nao quero teto de…
## ver docs/notas/troops__troop_combat_damage.md#defense-reduction-hard-ceil
const DEFENSE_REDUCTION_HARD_CEIL := 0.95

## Escudo (ícone "shield", ver game._apply_armor_buff) absorve o golpe INTEIRO — o…
## ver docs/notas/troops__troop_combat_damage.md#apply-armor-defense
func _apply_armor_defense(troop: Dictionary, damage: float) -> float:
	if damage <= 0.0:
		return damage
	var buffs: Array = troop.get("buffs", [])
	for index in buffs.size():
		var buff: Dictionary = buffs[index]
		if str(buff.get("icon", "")) != "shield":
			continue
		var stacks := int(buff.get("stacks", 0))
		if stacks <= 0:
			continue
		stacks -= 1
		if stacks <= 0:
			buffs.remove_at(index)
		else:
			buff.stacks = stacks
		troop["buffs"] = buffs
		return 0.0
	# Torre e célula do herói empilham DENTRO de 100% (2026-08-29): "armor"."value" já…
	# ver docs/notas/troops__troop_combat_damage.md#armor-pct
	var armor_pct := float(int(combat._troop_buff_field(troop, "armor", "value", 0))) / 100.0
	var hero_pct := float(combat._hero_buff_value(str(troop.get("team", "")), "defesa")) / 100.0
	# O Tambor usa o mesmo prazo do buff de velocidade, sem empilhar por varredura.
	# ver docs/notas/heroes__hero_skill_march.md#defesa
	var drum_pct := 0.0
	if float(troop.get("drum_until", 0.0)) > float(game.animation_clock):
		drum_pct = float(SKILL_TUNING.drum_defense_pct) / 100.0
	var reduction := 1.0 - (1.0 - armor_pct) * (1.0 - hero_pct) * (1.0 - drum_pct)
	var reduced_damage := damage * (1.0 - clampf(reduction, 0.0, DEFENSE_REDUCTION_HARD_CEIL))
	return reduced_damage


## `allow_share` existe só pra travar a recursão do Chefe Slime (ver "damage_share" em…
## ver docs/notas/troops__troop_combat_damage.md#damage-group
func _damage_group(troop: Dictionary, damage: float, allow_share: bool = true, kind: String = DamageNumbers.KIND_HIT) -> void:
	# Chefe Slime bebe parte do golpe dos vizinhos ANTES da defesa do alvo:
	# o que ele soma pra si não é dano "que passou pela armadura do outro", é
	# o golpe cru sendo redirecionado no ar.
	if damage <= 0.0:
		return
	# QUEM BATEU (ver DamageNumbers.take_source): consumido AQUI, antes do
	# Chefe Slime beber a fatia dele — a recursão dessa fatia lê "tropa".
	var source := DamageNumbers.take_source()
	# SONDA DE DANO (ver scripts/ui/debug/damage_probe.gd): só mede, e só na
	# reta final da partida. Dormindo, devolve o Dictionary const e sai.
	var _probe: Dictionary = DamageProbe.before(troop)
	if allow_share:
		damage -= _share_damage_with_slime_boss(troop, damage, kind)
		# AMARRA da FALANGE (ver troop_phalanx_aura.gd): a especial da lane
		# engole uma fatia do golpe ANTES da defesa da vítima — o que ela come
		# não é dano que passou pela armadura do outro, é golpe redirecionado no
		# ar, mesma ordem do Chefe Slime logo acima.
		damage -= TroopPhalanxAura.absorb(game, ts, self, combat.phalanx_by_lane, troop, damage, kind)
	# Daqui pra baixo a conta corre em FLOAT (ver DAMAGE_SCALE): e o que da
	# resolucao pro percentual da defesa. So volta pra inteiro no fim.
	var dmg := damage
	dmg = _apply_armor_defense(troop, dmg)
	# Corrosão amplifica o dano recebido depois das defesas normais.
	if combat._has_status(troop, combat.ACID_STATUS):
		dmg *= combat.ACID_DAMAGE_MULT
	# Maldição do Infernal (2026-08-22, ver TowerStats.INFERNAL_ALTAR_STATS/…
	# ver docs/notas/troops__troop_combat_damage.md#bloco-9
	if dmg <= 0.0:
		DamageProbe.note_absorbed(troop, damage)
		return
	if combat._has_status(troop, "amaldicoado"):
		dmg *= game.INFERNAL_CURSE_DAMAGE_MULT
	# Converte pra inteiro contra a vida ja multiplicada por DAMAGE_SCALE.
	# ver docs/notas/troops__troop_combat_damage.md#final-damage
	var final_damage := maxi(roundi(dmg * float(DAMAGE_SCALE)), 1)
	# Bolha do Totem do Orc bebe antes da vida (ver orc_bastion_guard.gd).
	if troop.has("guard_hp"):
		final_damage = game.tower_system.orc.guard.absorb(troop, final_damage)
		if final_damage <= 0:
			DamageProbe.note_absorbed(troop, damage)
			return
	# ESCUDO REAL (skill do Reino Humano) bebe em seguida (ver royal_shield.gd).
	if troop.has(RoyalShield.KEY_HP):
		final_damage = RoyalShield.absorb(troop, final_damage, float(game.animation_clock))
		if final_damage <= 0:
			DamageProbe.note_absorbed(troop, damage)
			return
	# CASCA absorve separadamente, sem sobrescrever Escudo Real.
	if troop.has(BarkThorns.KEY_HP):
		final_damage = BarkThorns.absorb(troop, final_damage, float(game.animation_clock))
		if final_damage <= 0:
			DamageProbe.note_absorbed(troop, damage)
			return
	# O que o atacante PEDIU — o laço abaixo consome final_damage.
	var _probe_requested := final_damage
	# NÚMERO SUBINDO DA CABEÇA (ver scripts/troops/damage_numbers.gd). Este é o
	# funil de TODO dano do jogo, então é o único lugar que precisa chamar. O
	# número mostrado é o que REALMENTE entrou: overkill não vira número maior.
	var hp := int(troop.get("hp", 0))
	var applied := mini(final_damage, hp)
	if applied <= 0:
		DamageProbe.note_troop_hit(troop, _probe_requested, _probe, kind)
		return
	troop["damage_flash_until"] = game.animation_clock + DAMAGE_FLASH_DURATION
	if game.damage_numbers != null:
		game.damage_numbers.push_troop(troop, applied, kind, source)
	AudioManager.play_troop_hurt(str(troop.type), str(troop.team))
	hp -= applied
	troop["hp"] = hp
	# Fúria do Orc pela vida que falta (ver _refresh_fury em troop_status.gd).
	combat._refresh_fury(troop)
	# Penitência do Monge (ver monk_penance.gd): golpe que entrou carrega o soco.
	if MonkPenance.note_hit_taken(troop, ts._troop_stats(troop)):
		# A carga cheia libera o próximo ataque sem esperar o ciclo normal.
		troop["penance_attack_ready"] = true
	# Todo dano real pisca; a animação completa só interrompe o clipe atual
	# quando a tropa perde ao menos 30% da vida máxima num golpe.
	var max_hp: int = combat._troop_max_hp(troop)
	if max_hp > 0 and float(applied) / float(max_hp) >= TROOP_HEAVY_HIT_RATIO:
		troop["hurt_started"] = game.animation_clock
	if hp <= 0:
		_on_group_killed(troop)
	DamageProbe.note_troop_hit(troop, _probe_requested, _probe, kind)


## Tudo o que acontece quando a vida de `troop` chega a 0 (decapitação,
## morte na fila, entulho, estouro, divisão, fusão, reanimação). Mora num
## lugar só pra o golpe normal e a EXECUÇÃO do GUME morrerem igual.
func _on_group_killed(troop: Dictionary) -> void:
	# Decapitação do Vampiro (nível 3, ver "decapitate_level" em troop_registry.gd): o…
	# ver docs/notas/troops__troop_combat_damage.md#bloco-11
	if ts.abilities._decapitate_vampire(troop):
		# _decapitate_vampire já reescreveu troop["hp"] com a vida do
		# corpo sem cabeça — sair sem mexer mais.
		return
	AudioManager.play_troop_death(str(troop.type))
	ts._queue_troop_death(troop)
	# OURO DE ABATE: paga quem matou e a moedinha voa (ver kill_bounty.gd).
	KillBounty.on_killed(game, troop)
	# ENTULHO (variante do Bastiao, 2026-09-02): este corpo fica no chao
	# atravancando a lane por poucos segundos (ver TowerVariantEffects.
	# drop_debris).
	TowerVariantEffects.drop_debris(game, troop,
		float(troop.get("variant_debris_seconds", 0.0)),
		float(troop.get("variant_debris_radius", 0.6)))
	# Cabeça-drone morreu: o corpo sem cabeça cai junto (ver
	# _decapitate_vampire / "Isca").
	if str(troop.get("type", "")) == "vampire_head":
		ts.abilities._collapse_decapitated_body(troop)
	# Diabrete explode ao morrer (ver "death_blast_*" em troop_registry.gd).
	# ver docs/notas/troops__troop_combat_damage.md#bloco-12
	ts._explode_dying_troop(troop)
	# Divisão do Slime (ver "split_on_death" em troop_registry.gd): mesma janela do…
	# ver docs/notas/troops__troop_combat_damage.md#bloco-13
	ts._split_dying_troop(troop)
	# Fusão do Slime (ver slime_fusion.gd): a morta vira vida na aliada mais próxima.
	SlimeFusion.fuse_dying(game, ts, troop)
	# Reanimação dos Ossos Amaldiçoados (ver skeleton_reanimate.gd): mesma janela/motivo…
	# ver docs/notas/troops__troop_combat_damage.md#bloco-14
	ts._reanimate_dying_troop(troop)
	# MÁRTIR (skill do Vossan): a ungida levanta uma vez no mesmo lugar (ver martyr_rise.gd).
	ts.abilities.martyr.try_rise(troop)


## EXECUÇÃO do GUME: encerra quem sobrou do golpe com pouca vida. Não passa
## por armadura, escudo, Chefe Slime nem Falange — é o "golpe que ENCERRA",
## não dano a mais (ver TowerVariantEffects.should_execute).
func _execute_group(troop: Dictionary) -> void:
	var hp := int(troop.get("hp", 0))
	if hp <= 0:
		return
	troop["damage_flash_until"] = game.animation_clock + DAMAGE_FLASH_DURATION
	troop["hurt_started"] = game.animation_clock
	if game.damage_numbers != null:
		game.damage_numbers.push_troop(troop, hp, DamageNumbers.KIND_HIT, DamageNumbers.SOURCE_TROPA)
	troop["hp"] = 0
	_on_group_killed(troop)


## Chefe Slime (2026-08-26, ver "damage_share"/"damage_share_radius" em…
## ver docs/notas/troops__troop_combat_damage.md#share-damage-with-slime-boss
func _share_damage_with_slime_boss(victim: Dictionary, damage: float, kind: String = DamageNumbers.KIND_HIT) -> float:
	if combat._group_count(victim) <= 0:
		return 0
	for index in game.troops.size():
		var candidate: Dictionary = game.troops[index]
		if is_same(candidate, victim) or candidate.team != victim.team:
			continue
		if combat._group_count(candidate) <= 0:
			continue
		var share := float(combat._troop_stats(candidate).get("damage_share", 0.0))
		if share <= 0.0:
			continue
		var radius := float(combat._troop_stats(candidate).get("damage_share_radius", 0.0))
		if combat._combat_distance(candidate, victim) > radius or not combat._same_lane(candidate, victim):
			continue
		var absorbed := minf(damage * share, damage)
		if absorbed <= 0.0:
			continue
		_damage_group(candidate, absorbed, false, kind)
		game.troops[index] = candidate
		return absorbed
	return 0.0


## Suga-vida do Vampiro: cura, em cima do dano que o atacante acabou de aplicar (ver…
## ver docs/notas/troops__troop_combat_damage.md#apply-lifesteal
func _apply_lifesteal(attacker: Dictionary, damage_dealt: float) -> void:
	var heal_amount := _lifesteal_heal_amount(attacker, damage_dealt)
	if heal_amount <= 0:
		return
	var healed: Dictionary = attacker
	var target_mode := str(combat._troop_stats(attacker).get("lifesteal_target", ""))
	if target_mode == "ally_ahead":
		var ally: Dictionary = combat._ally_ahead(attacker)
		if not ally.is_empty():
			healed = ally
	elif target_mode == "decapitated_body":
		# "Fome" (ver "vampire_head" em troop_registry.gd): cada acerto da
		# cabeça-drone cura o CORPO sem cabeça ligado a ela (mesmo decap_id) —
		# ela está tentando se reconstituir. Sem corpo vivo, cura a si mesma.
		var body: Dictionary = combat._decap_partner(attacker, "vampire_body")
		if not body.is_empty():
			healed = body
	# Sem isto o roubo de vida não tinha NENHUM feedback visual — pedido do usuário…
	# ver docs/notas/troops__troop_combat_damage.md#bloco-17
	if _heal_group(healed, heal_amount):
		if game.damage_numbers != null:
			game.damage_numbers.push_troop(healed, heal_amount, DamageNumbers.KIND_CURA)
		# Pulso ROXO de suga-vida pras 4 tropas dos Mortos-Vivos (marca da
		# casa, ver troop_registry.gd); o verde genérico fica pro resto do
		# jogo (Slime Chefe etc).
		var effect_scene: PackedScene = game.VAMPIRE_DRAIN_HEAL_EFFECT_SCENE if str(attacker.get("type", "")) in ["zombie", "ghost", "vampire", "beholder_vampire"] else game.LIFESTEAL_HEAL_EFFECT_SCENE
		combat._spawn_lifesteal_heal_effect(ts._troop_world_position(healed), effect_scene)


## Quanto de vida a suga-vida de `attacker` recupera a partir de `damage_dealt`, já na…
## ver docs/notas/troops__troop_combat_damage.md#lifesteal-heal-amount
func _lifesteal_heal_amount(attacker: Dictionary, damage_dealt: float) -> int:
	# "variant_lifesteal" (2026-09-02, ver TOWER_VARIANTS.melee_especial.escolta)…
	# ver docs/notas/troops__troop_combat_damage.md#ratio
	var ratio := float(combat._troop_stats(attacker).get("lifesteal", 0.0)) + float(attacker.get("variant_lifesteal", 0.0))
	if ratio <= 0.0 or damage_dealt <= 0.0:
		return 0
	return maxi(int(round(damage_dealt * ratio * float(DAMAGE_SCALE))), 0)


## Enche `group` em `amount` de vida sem passar do HP máximo. Devolve true
## se curou alguma coisa.
func _heal_group(group: Dictionary, amount: int) -> bool:
	var hp := int(group.get("hp", 0))
	if hp <= 0 or amount <= 0:
		return false
	var applied := mini(amount, combat._troop_max_hp(group) - hp)
	if applied <= 0:
		return false
	group["hp"] = hp + applied
	combat._refresh_fury(group)
	return true

extends RefCounted
class_name TowerVariants
## tower_variants.gd — lógica das variantes A/B de torre (hoje só MURALHA/
## PÓLVORA no melee_base, ver TowerStats.TOWER_VARIANTS e a memória
## project_arcane_feint_tower_variants_2026_08_30). Tirado de tower_system.gd
## e de troop_movement.gd em 2026-08-31 — só reorganização, nenhum
## comportamento mudou.
## ver docs/notas/towers__tower_variants.md#cabecalho
var game: Node2D
var core: TowerSystem

func _init(match_node: Node2D, tower_system: TowerSystem) -> void:
	game = match_node
	core = tower_system

## Rótulo curto "MURALHA"/"PÓLVORA"… da variante que ESTA torre escolheu.
## ver docs/notas/towers__tower_variants.md#tower-variant-key
func _tower_variant_key(cell: Vector2i) -> String:
	var slot := core._tower_slot(cell)
	if not game.TOWER_VARIANTS.has(slot):
		return ""
	var key := str(game.tower_variants.get(cell, ""))
	return key if game.TOWER_VARIANTS[slot].has(key) else ""

func _tower_variant_stats(cell: Vector2i) -> Dictionary:
	var slot := core._tower_slot(cell)
	var key := _tower_variant_key(cell)
	if key == "" or not game.TOWER_VARIANTS.get(slot, {}).has(key):
		return {}
	return game.TOWER_VARIANTS[slot][key]

## Sobreposição de mira da variante (hoje só CERTEIRO -> "threat"). ""
## quando a variante não define nenhuma — aí a torre usa o target_mode do
## arquétipo de sempre (ver TowerSystem._tower_fire_once).
func _tower_variant_target_mode(cell: Vector2i) -> String:
	return str(_tower_variant_stats(cell).get("target_mode", ""))

func _variant_label(slot: String, key: String) -> String:
	if not game.TOWER_VARIANTS.get(slot, {}).has(key):
		return ""
	return str(game.TOWER_VARIANTS[slot][key].get("label", key))


## Aplica a variante A/B da torre (ver TowerStats.TOWER_VARIANTS) no reforço…
## ver docs/notas/towers__tower_variants.md#apply-variant-mods
static func _apply_variant_mods(troop: Dictionary, mods: Dictionary) -> void:
	if mods == null or mods.is_empty():
		return
	var hp_scale := float(mods.get("hp_scale", 1.0))
	if not is_equal_approx(hp_scale, 1.0):
		troop["variant_hp_scale"] = hp_scale
		troop["hp"] = maxi(roundi(float(int(troop.get("hp", 0))) * hp_scale), 1)
	var speed_scale := float(mods.get("move_speed_scale", 1.0))
	if not is_equal_approx(speed_scale, 1.0):
		troop["move_speed_scale"] = float(troop.get("move_speed_scale", 1.0)) * speed_scale
	if str(mods.get("behavior", "")) != "":
		troop["variant_behavior"] = str(mods.get("behavior", ""))
	if str(mods.get("key", "")) != "":
		troop["variant"] = str(mods.get("key", ""))
	# Regras de campo das variantes novas. Flags ficam no grupo, em vez de
	# espalhar comparações pelo nome da torre; isso também mantém compatibilidade
	# com reforços já enfileirados.
	for flag in ["ram", "phalanx", "dobra_briga", "rouba_posto", "cross_lane_support", "ricochet", "eco_guerra", "cover", "gemeos"]:
		if bool(mods.get(flag, false)):
			troop["variant_%s" % flag] = true
	var animation_speed := float(mods.get("animation_speed", 1.0))
	if not is_equal_approx(animation_speed, 1.0):
		troop["variant_animation_speed"] = animation_speed
	if str(mods.get("animation_mode", "")) != "":
		troop["variant_animation_mode"] = str(mods.get("animation_mode", ""))
	for field in ["ram_distance", "ram_duration", "ram_recover", "phalanx_damage_share", "support_damage_mult", "support_cooldown", "support_buff_duration", "support_attack_speed", "ricochet_damage_mult", "echo_damage_mult", "cover_shield_stacks"]:
		if mods.has(field):
			troop["variant_%s" % field] = mods[field]
	# PÓLVORA: reaproveita o sistema de estouro do Diabrete, mas por-INSTÂNCIA
	# (só esta tropa explode, não todo mundo do tipo dela). Ver
	# TroopAbilities._explode_dying_troop, que faz fallback pra troop["death_blast_*"].
	if int(mods.get("death_blast_damage", 0)) > 0:
		troop["death_blast_damage"] = int(mods.get("death_blast_damage", 0))
		troop["death_blast_radius"] = float(mods.get("death_blast_radius", 1.0))
		troop["death_blast_burn"] = float(mods.get("death_blast_burn", 0.0))
		if bool(mods.get("polvora_burst", false)):
			troop["polvora_burst"] = true
	# Eixos das outras 3 torres (GUME/ESCOLTA, CERTEIRO/RAJADA, FORTALEZA/AVANÇO, ver…
	# ver docs/notas/towers__tower_variants.md#attack-mult
	var attack_mult := float(mods.get("attack_mult", 1.0))
	if not is_equal_approx(attack_mult, 1.0):
		troop["variant_attack_mult"] = attack_mult
	var attack_interval_mult := float(mods.get("attack_interval_mult", 1.0))
	if not is_equal_approx(attack_interval_mult, 1.0):
		troop["variant_attack_interval_mult"] = attack_interval_mult
	var range_mult := float(mods.get("range_mult", 1.0))
	if not is_equal_approx(range_mult, 1.0):
		troop["variant_range_mult"] = range_mult
	var core_damage_bonus := int(mods.get("core_damage_bonus", 0))
	if core_damage_bonus != 0:
		troop["variant_core_damage_bonus"] = core_damage_bonus
	# lifesteal: cura o próprio atacante em cima do dano que ele causa (mesma fórmula do…
	# ver docs/notas/towers__tower_variants.md#lifesteal
	var lifesteal := float(mods.get("lifesteal", 0.0))
	if lifesteal > 0.0:
		troop["variant_lifesteal"] = lifesteal
	# 2a leva de variantes (2026-09-02): MORTEIRO/CISAO reaproveitam habilidade…
	# ver docs/notas/towers__tower_variants.md#bloco-6
	if bool(mods.get("splash", false)):
		troop["splash"] = true
	if float(mods.get("goo_duration", 0.0)) > 0.0:
		troop["goo_duration"] = float(mods.get("goo_duration", 0.0))
		troop["goo_radius"] = float(mods.get("goo_radius", 1.0))
	if int(mods.get("split_on_death", 0)) > 0:
		troop["split_on_death"] = int(mods.get("split_on_death", 0))
		troop["split_hp_ratio"] = float(mods.get("split_hp_ratio", 0.5))
	# Mira da variante (hoje só CERTEIRO -> "threat"). A tropa nasce com o
	# target_mode do arquétipo quando a variante não define nenhum.
	# ver docs/notas/towers__tower_variants.md#bloco-7
	if str(mods.get("target_mode", "")) != "":
		troop["variant_target_mode"] = str(mods.get("target_mode", ""))
	# CARRASCO e ENTULHO: mecanica nova, mora em TowerVariantEffects. Aqui so
	# guardamos o parametro na tropa; quem le e o combate (execute_overkill) e
	# a morte (drop_debris).
	var execute_ratio := float(mods.get("execute_ratio", 0.0))
	if execute_ratio > 0.0:
		troop["variant_execute_ratio"] = execute_ratio
	var debris_seconds := float(mods.get("debris_seconds", 0.0))
	if debris_seconds > 0.0:
		troop["variant_debris_seconds"] = debris_seconds
		troop["variant_debris_radius"] = float(mods.get("debris_radius", 0.6))

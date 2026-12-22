extends RefCounted
## effect_scenes.gd — pedaço tirado do arcane_feint_match.gd (2026-08-31,
## refactor pra desinchar o arquivo gigante — bloco 1/4 do plano em
## REFACTOR_NOTES.md). Só DADO puro: as cenas (.tscn) de efeito visual,
## estouro, aura de status e projétil de tropa/skill. Nenhuma lógica.
## arcane_feint_match.gd re-exporta cada uma com o MESMO nome de sempre
## ver docs/notas/data__effect_scenes.md#cabecalho

const LazyArt := preload("res://scripts/data/lazy_art.gd")

## Toda cena de efeito virou CAMINHO em 2026-09-10 — `preload` em `const`
## prendia 33 MB de arte de efeito na memória desde o boot, e a partida usa
## os efeitos de 2 heróis. Carrega na primeira vez que o efeito acontece.
## Os nomes NÃO mudaram: `game.NOME_SCENE` continua funcionando igual em
## todo ponto de chamada, via o `_get` de arcane_feint_match.gd.
## ver docs/notas/data__effect_scenes.md#effect-paths
const EFFECT_PATHS := {
	# "Onda Gama" do Gnoll de Pedra (ver "splash" em troop_registry.gd…
	# ver docs/notas/data__effect_scenes.md#gamma-wave-effect-scene
	"GAMMA_WAVE_EFFECT_SCENE": "res://scenes/Projectiles/GammaWaveEffect.tscn",
	# X-Slash do Gnoll (orc_berserker) — golpe reforçado do combo solo dele
	# (ver "combo_length" em troop_registry.gd, _resolve_pending_melee_impacts
	# em troop_system.gd), pedido do usuário 2026-08-22.
	"X_SLASH_EFFECT_SCENE": "res://scenes/Projectiles/XSlashEffect.tscn",
	# FAÍSCA DE TODO HIT (2026-09-18) — ver troop_hit_vfx.gd e o campo
	# "hit_vfx" em troop_registry.gd. O X pequeno é o golpe NORMAL do Gnoll
	# (o X grande acima continua só no golpe reforçado do combo e no
	# ultimate do Orc); Orc_hit1 é a pancada da base do Orc.
	"X_SLASH_HIT_EFFECT_SCENE": "res://scenes/Projectiles/XSlashEffect_hit.tscn",
	"ORC_BASE_HIT_EFFECT_SCENE": "res://scenes/Projectiles/Orc_hit1.tscn",
	# Faísca de hit dos outros 3 heróis (2026-09-18), mesmo sistema acima —
	# ver troop_hit_vfx.gd.
	"VAMPIRE_BASE_HIT_EFFECT_SCENE": "res://scenes/Projectiles/Vampire_hit1.tscn",
	"VAMPIRE_ELITE_HIT_EFFECT_SCENE": "res://scenes/Projectiles/Vampire_hit_elite.tscn",
	"INFERNAL_BASE_HIT_EFFECT_SCENE": "res://scenes/Projectiles/Infernal_hit1.tscn",
	"INFERNAL_ELITE_HIT_EFFECT_SCENE": "res://scenes/Projectiles/Infernal_hit_elite.tscn",
	"SLIME_BASE_HIT_EFFECT_SCENE": "res://scenes/Projectiles/Slime_hit1.tscn",
	# Religiosos (2026-09-22, cena escolhida pelo usuário).
	"RELIGIOSOS_HIT_EFFECT_SCENE": "res://scenes/Projectiles/Religioso_hit1.tscn",
	# Onda do sino do Campanário (a PORRADA não tem projétil, ver religiosos_tower.gd).
	"RELIGIOSOS_BELL_WAVE_SCENE": "res://scenes/effects/ReligiososBellWave.tscn",
	"SLIME_ELITE_HIT_EFFECT_SCENE": "res://scenes/Projectiles/Slime_hit_elite.tscn",
	# Respingo do Zumbi (ver "melee_impact_vfx" em troop_registry.gd),
	# pedido do usuário 2026-08-22.
	"VOMIT_SPLASH_EFFECT_SCENE": "res://scenes/Tropas/Zombie/VomitSplashEffect.tscn",
	# Mancha da mordida do Fantasma (ver "melee_impact_vfx" em
	# troop_registry.gd), pedido do usuário 2026-08-22.
	"GROUND_BITE_EFFECT_SCENE": "res://scenes/Tropas/Ghost/GroundBiteEffect.tscn",
	# Pulso verde de cura, disparado por QUALQUER tropa com "lifesteal" > 0…
	# ver docs/notas/data__effect_scenes.md#lifesteal-heal-effect-scene
	"LIFESTEAL_HEAL_EFFECT_SCENE": "res://scenes/Tropas/Ghost/LifestealHealEffect.tscn",
	# Mesmo pulso acima, só que vermelho/roxo — pedido do usuário 2026-08-27:
	# o verde genérico não tinha cara de vampiro. Só o Vampiro usa (ver
	# _apply_lifesteal em troop_combat.gd).
	"VAMPIRE_DRAIN_HEAL_EFFECT_SCENE": "res://scenes/Tropas/Vampire/VampireDrainHealEffect.tscn",
	# Fogo da ponta do tridente do Demônio (ver "melee_impact_vfx" em
	# troop_registry.gd) — a cena tem um nó por nível de upgrade, ver
	# demon_fire_effect.gd. Pedido do usuário 2026-08-24.
	"DEMON_FIRE_EFFECT_SCENE": "res://scenes/Tropas/Demon/DemonFireEffect.tscn",
	# Os dois estouros do Diabrete (2026-08-25, ver troop_registry.gd): a
	# fumacinha do pulo pra trás depois de cada tiro e a explosão de quando ele
	# morre. Mesmo script pros dois (ver imp_burst.gd), só o conteúdo muda.
	"IMP_RECOIL_PUFF_SCENE": "res://scenes/Tropas/Imp/ImpRecoilPuff.tscn",
	"IMP_DEATH_BLAST_SCENE": "res://scenes/Tropas/Imp/ImpDeathBlast.tscn",
	# Estouro da tropa PÓLVORA (variante A/B da torre melee base, ver…
	# ver docs/notas/data__effect_scenes.md#polvora-burst-scene
	"POLVORA_BURST_SCENE": "res://scenes/effects/PolvoraBurst.tscn",
	# Estouro pequeno que toca ANTES da explosão grande, no pouso do rojão (ver…
	# ver docs/notas/data__effect_scenes.md#imp-pierce-burst-scene
	"IMP_PIERCE_BURST_SCENE": "res://scenes/Tropas/Imp/ImpPierceBurst.tscn",
	# Ataque voador do Diabrete nível 3, depois que ele pousa (ver "imp_flying" em…
	# ver docs/notas/data__effect_scenes.md#imp-special-projectile-scene
	"IMP_SPECIAL_PROJECTILE_SCENE": "res://scenes/Projectiles/Projectile_infernal_alcance.tscn",
	# Corpo em chamas de quem está com o DOT de fogo (ver "queimando" em
	# troop_combat.gd) — diferente dos outros, esta cena FICA pendurada na
	# tropa até o status acabar (ver _sync_burning_effect em troop_visuals.gd).
	"BURNING_EFFECT_SCENE": "res://scenes/Tropas/Demon/BurningEffect.tscn",
	# Brasa fraca e constante pendurada em TODA tropa Infernal (ver "infernal_ember_aura"…
	# ver docs/notas/data__effect_scenes.md#infernal-ember-aura-scene
	"INFERNAL_EMBER_AURA_SCENE": "res://scenes/Infernal/InfernalEmberAura.tscn",
	# Estouro da bola de fogo do Beholder Infernal (ver "fireball_*" em…
	# ver docs/notas/data__effect_scenes.md#beholder-fireball-burst-scene
	"BEHOLDER_FIREBALL_BURST_SCENE": "res://scenes/Tropas/Beholder/FireballBurst.tscn",
	# Fogo do MOMENTO do golpe corpo a corpo (ver "hit_flame" em troop_registry.gd)…
	# ver docs/notas/data__effect_scenes.md#skeleton-hit-flame-scene
	"SKELETON_HIT_FLAME_SCENE": "res://scenes/Tropas/Esqueleto/SkeletonHitFlame.tscn",
	"DEMON_HIT_FLAME_SCENE": "res://scenes/Tropas/Demon/DemonHitFlame.tscn",
	# Marca da maldição do Infernal (status "amaldicoado", ver…
	# ver docs/notas/data__effect_scenes.md#marca-infernal-scene
	"MARCA_INFERNAL_SCENE": "res://scenes/Infernal/marca_infernal.tscn",
	# Campo de força ao redor de quem está com o escudo consumível (ícone "shield", ver…
	# ver docs/notas/data__effect_scenes.md#shield-aura-scene
	"SHIELD_AURA_SCENE": "res://scenes/Tropas/Shared/ShieldAuraEffect.tscn",
	# Aura de FÚRIA do exército Orc (ver FURY_STATUS em troop_combat.gd) — mesmo padrão…
	# ver docs/notas/data__effect_scenes.md#orc-fury-aura-scene
	"ORC_FURY_AURA_SCENE": "res://scenes/effects/OrcFuryAura.tscn",
	# Os DOIS status do exército Slime na tela (ver GOO_STATUS/ACID_STATUS em…
	# ver docs/notas/data__effect_scenes.md#slime-goo-effect-scene
	"SLIME_GOO_EFFECT_SCENE": "res://scenes/effects/SlimeGooEffect.tscn",
	"SLIME_ACID_EFFECT_SCENE": "res://scenes/effects/SlimeAcidEffect.tscn",
	# Estouros de UM golpe (não status pendurado) do Slime Padrão/Elite por NÍVEL…
	# ver docs/notas/data__effect_scenes.md#slime-spore-burst-scene
	"SLIME_SPORE_BURST_SCENE": "res://scenes/effects/SlimeSporeBurst.tscn",
	"SLIME_FROST_BITE_BURST_SCENE": "res://scenes/effects/SlimeFrostBiteBurst.tscn",
	"SLIME_FIRE_VAPOR_BURST_SCENE": "res://scenes/effects/SlimeFireVaporBurst.tscn",
	# SEM USO desde 2026-09-05: era o estouro do nível 1 da Slime Elite, que deixou de…
	# ver docs/notas/data__effect_scenes.md#slime-bomb-burst-scene
	"SLIME_BOMB_BURST_SCENE": "res://scenes/effects/SlimeBombBurst.tscn",
	"SLIME_FIRE_RING_BURST_SCENE": "res://scenes/effects/SlimeFireRingBurst.tscn",
	"SLIME_CRYSTAL_SPIKE_BURST_SCENE": "res://scenes/effects/SlimeCrystalSpikeBurst.tscn",
	# Projéteis por NÍVEL do Slime à Distância/Chefe (2026-08-30, ver…
	# ver docs/notas/data__effect_scenes.md#slime-ranged-lightning-scene
	"SLIME_RANGED_LIGHTNING_SCENE": "res://scenes/Projectiles/Projectile_Slime_Eletrico.tscn",
	"SLIME_RANGED_BITE_SCENE": "res://scenes/Projectiles/Projectile_Slime_Presas.tscn",
	"SLIME_BOSS_BITE_EARTH_SCENE": "res://scenes/Projectiles/Projectile_Slime_ChefeTerra.tscn",
	"SLIME_BOSS_BITE_AIR_SCENE": "res://scenes/Projectiles/Projectile_Slime_ChefeAr.tscn",
	# Sopro AO CONTRÁRIO na boca do Slime Chefe durante a SUCÇÃO (2026-09-05, ver…
	# ver docs/notas/data__effect_scenes.md#slime-suction-breath-scene
	"SLIME_SUCTION_BREATH_SCENE": "res://scenes/effects/SlimeSuctionBreath.tscn",
	# Rastro de poeira em quem a Caverna do Orc está arrastando pra dentro (troop.outro…
	# ver docs/notas/data__effect_scenes.md#orc-cave-pull-trail-scene
	"ORC_CAVE_PULL_TRAIL_SCENE": "res://scenes/effects/OrcCavePullTrail.tscn",
	# Corrente de pedra + rota tracejada ligando a boca da Caverna ao inimigo agarrado…
	# ver docs/notas/data__effect_scenes.md#orc-cave-tether-scene
	"ORC_CAVE_TETHER_SCENE": "res://scenes/effects/OrcCaveTether.tscn",
	# Tentáculo do Núcleo de Runas (torre "especial" do infernal, ver…
	# ver docs/notas/data__effect_scenes.md#rune-core-drag-effect-scene
	"RUNE_CORE_DRAG_EFFECT_SCENE": "res://scenes/effects/RuneCoreDragEffect.tscn",
	# Pilares de Fogo do Lich (ver "cast_duration" em troop_registry.gd e…
	# ver docs/notas/data__effect_scenes.md#fire-pillar-effect-scene
	"FIRE_PILLAR_EFFECT_SCENE": "res://scenes/Tropas/Lich/FirePillarEffect.tscn",
	# Onda de Fogo em 3 passos do Lich (ver _fire_lich_fire_pillar em troop_system.gd)…
	# ver docs/notas/data__effect_scenes.md#fire-pillar-wave-effect-scene
	"FIRE_PILLAR_WAVE_EFFECT_SCENE": "res://scenes/Tropas/Lich/FirePillarWaveEffect.tscn",
	# Reunindo Chamas — o momento de cast do Lich (ver lich_cast_gather.gd), pedido do…
	# ver docs/notas/data__effect_scenes.md#lich-cast-gather-scene
	"LICH_CAST_GATHER_SCENE": "res://scenes/Tropas/Lich/LichCastGather.tscn",
	# Feixe único do Lich (2ª skill, ver _fire_lich_fire_pillar em troop_abilities.gd)…
	# ver docs/notas/data__effect_scenes.md#lich-fire-beam-scene
	"LICH_FIRE_BEAM_SCENE": "res://scenes/Projectiles/Projectile_Lich_FireBeam.tscn",
	# Estouro de partículas de quando o Míssil Arcano do Lich chega no alvo
	# (ver _launch_lich_missile_arc em troop_system.gd), pedido do
	# usuário 2026-08-22.
	"MISSILE_IMPACT_EFFECT_SCENE": "res://scenes/Projectiles/MissileImpactEffect.tscn",
	# Mini explosão de ossos de quando o esqueleto do Caixão elite do vampiro encosta no…
	# ver docs/notas/data__effect_scenes.md#bone-impact-effect-scene
	"BONE_IMPACT_EFFECT_SCENE": "res://scenes/Projectiles/BoneImpactEffect.tscn",
	# Anel + barra do ritual VIVO (ver scripts/effects/cast_ring.gd) — editável no editor.
	# ver docs/notas/data__effect_scenes.md#cast-ring-scene
	"CAST_RING_SCENE": "res://scenes/effects/CastRing.tscn",
	# Onda de choque que EXPANDE da torre pra fora no instante em que um upgrade termina…
	# ver docs/notas/data__effect_scenes.md#tower-upgrade-shockwave-scene
	"TOWER_UPGRADE_SHOCKWAVE_SCENE": "res://scenes/effects/TowerUpgradeShockwave.tscn",
	# FX_HadoukenCharge.tscn (carga de energia na torre durante o upgrade) tocava em cima…
	# ver docs/notas/data__effect_scenes.md#route-marker-scene
	"ROUTE_MARKER_SCENE": "res://scenes/effects/RouteMarker.tscn",
	# Bolinha de ectoplasma da lápide (ver _vampire_grave_strike/…
	# ver docs/notas/data__effect_scenes.md#vampire-grave-bolt-scene
	"VAMPIRE_GRAVE_BOLT_SCENE": "res://scenes/Projectiles/Projectile_Lapide_Bolt.tscn",
	# Bala do canhão em cima do túmulo (ver VampireTower._vampire_cannon_fire),
	# pedido do usuário 2026-08-27. Único projétil de torre que viaja RETO num
	# rumo fixo em vez de tween-ar até o alvo — pode errar (projectile_canhao.gd).
	"VAMPIRE_CANNON_BALL_SCENE": "res://scenes/Projectiles/Projectile_Canhao.tscn",
	# Anel de energia (mesma cena da Onda de Fogo, ver ExplosaoFogo.tscn — era…
	# ver docs/notas/data__effect_scenes.md#lich-cast-ring-scene
	"LICH_CAST_RING_SCENE": "res://scenes/Projectiles/ExplosaoFogo.tscn",
	# Bloco de gelo (placeholder — ver frozen_block_effect.gd) na tropa
	# empurrada pelo Míssil Arcano enquanto ela fica "presa" (ver
	# _apply_lich_knockback em troop_system.gd). Pedido do usuário 2026-08-22.
	"FROZEN_BLOCK_EFFECT_SCENE": "res://scenes/Projectiles/FrozenBlockEffect.tscn",
	# Livro do Grimório do Lich (ver _fire_lich_book_hit em troop_system.gd),
	# pedido do usuário 2026-08-22.
	"LICH_BOOK_PROJECTILE_SCENE": "res://scenes/Projectiles/Projectile_livro.tscn",
	# Estouro de partículas de quando o pedregulho do Gnoll de Pedra pousa (ver
	# "boulder_throw" em troop_registry.gd/_land_boulder_throw). Pedido do
	# usuário 2026-08-22.
	"BOULDER_IMPACT_EFFECT_SCENE": "res://scenes/Projectiles/BoulderImpactEffect.tscn",
	# Estouro de terra do pedregulho da TORRE Orc de alcance (ver
	# _land_orc_boulder em orc_tower.gd). Pedido do usuário 2026-09-14: um
	# CPUParticles2D simples, no lugar do BOULDER_IMPACT_EFFECT_SCENE acima
	# (que ficou só com a TROPA Gnoll de Pedra).
	"ORC_BOULDER_IMPACT_SCENE": "res://scenes/Projectiles/OrcBoulderImpact.tscn",
}

## As armas que a caixa do Torre_Orc_MeleeEspecial já mostra como decoração (ver a…
## ver docs/notas/data__effect_scenes.md#weapon-buff-effect-scenes
## Virou lista de CAMINHO junto com o resto (2026-09-10). O índice é o que
## viaja pela rede (ver troop_weapon_rack_net.gd), então a ORDEM é fixa.
const WEAPON_BUFF_EFFECT_PATHS := [
	"res://scenes/Projectiles/WeaponBuffEffect1.tscn",
	"res://scenes/Projectiles/WeaponBuffEffect2.tscn",
	"res://scenes/Projectiles/WeaponBuffEffect3.tscn",
]


## A cena do efeito, carregada na primeira vez que ele acontece. Nome que não
## está na tabela devolve null — é assim que o `_get` da partida distingue um
## efeito de qualquer outra propriedade que o motor venha perguntar.
## ver docs/notas/data__effect_scenes.md#scene
static func scene(nome: StringName) -> PackedScene:
	var caminho: String = EFFECT_PATHS.get(String(nome), "")
	if caminho.is_empty():
		return null
	return LazyArt.scene(caminho)


## A cena de arma de índice `i` da caixa do Torre_Orc_MeleeEspecial.
static func weapon_buff_scene(indice: int) -> PackedScene:
	if indice < 0 or indice >= WEAPON_BUFF_EFFECT_PATHS.size():
		return null
	return LazyArt.scene(str(WEAPON_BUFF_EFFECT_PATHS[indice]))

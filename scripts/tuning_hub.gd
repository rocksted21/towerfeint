extends Node
class_name TuningHub
## tuning_hub.gd — O PAINEL ÚNICO. Cada .tres editável do jogo aparece aqui,
## agrupado por assunto: abre TuningHub.tscn, clica no nó, e o Inspector
## mostra os 49 painéis num lugar só (a setinha de cada um abre os campos
## dele inline; Ctrl+S salva o .tres de verdade, não a cena).
##
## Este nó NÃO entra em partida nenhuma — é uma cena de edição. Ninguém lê
## tuning por aqui em runtime: cada sistema continua fazendo o próprio
## preload do .tres que usa. O hub só junta as referências pra achar.
##
## ver docs/notas/tuning_hub.md#cabecalho

## FORA DAQUI de propósito: relight_tuning (religamento pós-apagão) — ver
## docs/notas/tuning_hub.md#luz. A iluminação saiu do jogo em 2026-09-10.

@export_group("1. Regras da partida")
## ver docs/notas/match__economy_tuning.md
@export var economy_tuning: EconomyTuning = preload("res://tuning/economy_tuning.tres")
## ver docs/notas/progression__progression_tuning.md
@export var progression_tuning: ProgressionTuning = preload("res://tuning/progression_tuning.tres")
## ver docs/notas/match__turn_phase_tuning.md
@export var turn_phase_tuning: TurnPhaseTuning = preload("res://tuning/turn_phase_tuning.tres")
## ver docs/notas/ui__turn_phase_dock_tuning.md
@export var turn_phase_dock_tuning: TurnPhaseDockTuning = preload("res://tuning/turn_phase_dock_tuning.tres")
## ver docs/notas/match__turn_zero__turn_zero_tuning.md
@export var turn_zero_tuning: TurnZeroTuning = preload("res://tuning/turn_zero_tuning.tres")
## ver docs/notas/match__turn_zero__turn_zero_pool.md
@export var turn_zero_pool: TurnZeroPool = preload("res://tuning/turn_zero_pool.tres")
## ver docs/notas/match__comeback_lane_tuning.md
@export var comeback_lane_tuning: ComebackLaneTuning = preload("res://tuning/comeback_lane_tuning.tres")
## ver docs/notas/net__net_match_tuning.md
@export var net_match_tuning: NetMatchTuning = preload("res://tuning/net_match_tuning.tres")

@export_group("2. Combate (tropa e torre)")
## ver docs/notas/towers__tower_damage_tuning.md
@export var tower_damage_tuning: TowerDamageTuning = preload("res://tuning/tower_damage_tuning.tres")
## ver docs/notas/troops__troop_level_tuning.md
@export var troop_level_tuning: TroopLevelTuning = preload("res://tuning/troop_level_tuning.tres")
## ver docs/notas/troops__troop_entry_tuning.md
@export var troop_entry_tuning: TroopEntryTuning = preload("res://tuning/troop_entry_tuning.tres")
## ver docs/notas/troops__attack_stagger_tuning.md
@export var attack_stagger_tuning: AttackStaggerTuning = preload("res://tuning/attack_stagger_tuning.tres")
## ver docs/notas/troops__damage_numbers.md
@export var damage_number_tuning: DamageNumberTuning = preload("res://tuning/damage_number_tuning.tres")
## ver docs/notas/match__interrupt_charge_tuning.md
@export var interrupt_charge_tuning: InterruptChargeTuning = preload("res://tuning/interrupt_charge_tuning.tres")
## ver docs/notas/rituals__ai_interrupt_tuning.md
@export var ai_interrupt_tuning: AIInterruptTuning = preload("res://tuning/ai_interrupt_tuning.tres")
## ver docs/notas/rendering__march_wear_tuning.md
@export var march_wear_tuning: MarchWearTuning = preload("res://tuning/march_wear_tuning.tres")

@export_group("3. Herói")
## ver docs/notas/heroes__hero_body_tuning.md
@export var hero_body_tuning: HeroBodyTuning = preload("res://tuning/hero_body_tuning.tres")
## ver docs/notas/heroes__hero_movement_tuning.md
@export var hero_movement_tuning: HeroMovementTuning = preload("res://tuning/hero_movement_tuning.tres")
## ver docs/notas/heroes__hero_nameplate_tuning.md
@export var hero_nameplate_tuning: HeroNameplateTuning = preload("res://tuning/hero_nameplate_tuning.tres")
## ver docs/notas/heroes__hero_anthem_tuning.md
@export var hero_anthem_tuning: HeroAnthemTuning = preload("res://tuning/hero_anthem_tuning.tres")
## ver docs/notas/heroes__hero_ultimate_beat_tuning.md
@export var hero_ultimate_beat_tuning: HeroUltimateBeatTuning = preload("res://tuning/hero_ultimate_beat_tuning.tres")
## ver docs/notas/ui__emote_tuning.md
@export var emote_tuning: EmoteTuning = preload("res://tuning/emote_tuning.tres")

@export_group("4. Evento e leilão")
## ver docs/notas/events__event_stage_tuning.md
@export var event_stage_tuning: EventStageTuning = preload("res://tuning/event_stage_tuning.tres")
## ver docs/notas/events__event_grab_tuning.md
@export var event_grab_tuning: EventGrabTuning = preload("res://tuning/event_grab_tuning.tres")
## ver docs/notas/match__auction_payout_tuning.md
@export var auction_payout_tuning: AuctionPayoutTuning = preload("res://tuning/auction_payout_tuning.tres")
## ver docs/notas/ui__beat_announce_tuning.md
@export var beat_announce_tuning: BeatAnnounceTuning = preload("res://tuning/beat_announce_tuning.tres")
## ver docs/notas/rituals__ritual_column_tuning.md
@export var ritual_column_tuning: RitualColumnTuning = preload("res://tuning/ritual_column_tuning.tres")

@export_group("5. Interface e telas")
## ver docs/notas/ui__action_button_tuning.md
@export var action_button_tuning: ActionButtonTuning = preload("res://tuning/action_button_tuning.tres")
## ver docs/notas/rendering__build_focus_tuning.md
@export var build_focus_tuning: BuildFocusTuning = preload("res://tuning/build_focus_tuning.tres")
## ver docs/notas/rendering__night_glow__night_glow_tuning.md
@export var night_glow_tuning: Resource = preload("res://tuning/night_glow_tuning.tres")
## ver docs/notas/ui__touch_aim_tuning.md
@export var touch_aim_tuning: TouchAimTuning = preload("res://tuning/touch_aim_tuning.tres")
## ver docs/notas/ui__reveal_skip_button_tuning.md
@export var reveal_skip_button_tuning: RevealSkipButtonTuning = preload("res://tuning/reveal_skip_button_tuning.tres")
## ver docs/notas/ui__speed2x_button_fx.md#pedido-na-cara
@export var speed2x_button_tuning: Speed2xButtonTuning = preload("res://tuning/speed2x_button_tuning.tres")
## ver docs/notas/rendering__tower_badge_tuning.md
@export var tower_badge_tuning: TowerBadgeTuning = preload("res://tuning/tower_badge_tuning.tres")
## ver docs/notas/data__tower_archetype_icons.md
@export var tower_archetype_icons: TowerArchetypeIcons = preload("res://tuning/tower_archetype_icons.tres")
## ver docs/notas/rituals__interrupt_scene_tuning.md
@export var interrupt_scene_tuning: InterruptSceneTuning = preload("res://tuning/interrupt_scene_tuning.tres")
## ver docs/notas/rendering__core_gate_tuning.md
@export var core_gate_tuning: CoreGateTuning = preload("res://tuning/core_gate_tuning.tres")
## ver docs/notas/match__core_death_tuning.md
@export var core_death_tuning: CoreDeathTuning = preload("res://tuning/core_death_tuning.tres")

@export_group("6. Habilidades e projéteis")
## ver docs/notas/towers__infernal_cauldron_pool_tuning.md
@export var infernal_cauldron_pool_tuning: InfernalCauldronPoolTuning = preload("res://tuning/infernal_cauldron_pool_tuning.tres")
@export var infernal_dragon_breath_tuning: InfernalDragonBreathTuning = preload("res://tuning/infernal_dragon_breath_tuning.tres")
## ver docs/notas/projectiles__infernal_fireball.md
@export var infernal_fireball_tuning: InfernalFireballTuning = preload("res://tuning/infernal_fireball_tuning.tres")
## ver docs/notas/effects__infernal_hand_charge_tuning.md
@export var infernal_hand_charge_tuning: InfernalHandChargeTuning = preload("res://tuning/infernal_hand_charge_tuning.tres")
## ver docs/notas/troops__orc_hunter_charge_tuning.md
@export var orc_hunter_charge_tuning: OrcHunterChargeTuning = preload("res://tuning/orc_hunter_charge_tuning.tres")
## ver docs/notas/troops__slime_boss_spit_tuning.md
@export var slime_boss_spit_tuning: SlimeBossSpitTuning = preload("res://tuning/slime_boss_spit_tuning.tres")
## ver docs/notas/troops__slime_boss_suction_tuning.md
@export var slime_boss_suction_tuning: SlimeBossSuctionTuning = preload("res://tuning/slime_boss_suction_tuning.tres")
## ver docs/notas/troops__slime_ricochet_tuning.md
@export var slime_ricochet_tuning: SlimeRicochetTuning = preload("res://tuning/slime_ricochet_tuning.tres")
## ver docs/notas/troops__skeleton_reanimate_tuning.md
@export var skeleton_reanimate_tuning: SkeletonReanimateTuning = preload("res://tuning/skeleton_reanimate_tuning.tres")
## ver docs/notas/effects__demon_tail_leash.md
@export var demon_tail_leash: DemonTailLeashTuning = preload("res://tuning/demon_tail_leash.tres")
## ver docs/notas/troops__projectile_spear_tuning.md
@export var projectile_spear_tuning: ProjectileSpearTuning = preload("res://tuning/projectile_spear_tuning.tres")

@export_group("7. Cenário e visual da tropa")
## ver docs/notas/rendering__terrain_arena_tuning.md
@export var terrain_arena_tuning: TerrainArenaTuning = preload("res://tuning/terrain_arena_tuning.tres")
## ver docs/notas/troops__troop_visual_tuning.md
@export var troop_visual_tuning: TroopVisualTuning = preload("res://tuning/troop_visual_tuning.tres")

@export_group("8. Partículas e desempenho")
## ver docs/notas/rendering__particle_effects_tuning.md
@export var particle_effects_tuning: ParticleEffectsTuning = preload("res://tuning/particle_effects_tuning.tres")

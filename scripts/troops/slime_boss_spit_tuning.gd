extends Resource
class_name SlimeBossSpitTuning
## slime_boss_spit_tuning.gd — números da Ninhada do Slime Chefe (ver
## slime_boss_spit.gd), num Resource editável pelo Inspector em vez de const
## no script (regra do projeto: valor de tuning vira .tres — mesmo padrão de
## SkeletonReanimateTuning / SlimeRicochetTuning).
## Instância padrão em res://tuning/slime_boss_spit_tuning.tres.
## ver docs/notas/troops__slime_boss_spit_tuning.md#cabecalho

## Filhotes EXTRAS por rajada, por visual_level (índice 0 = nível 1). O tiro
## normal do Chefe já é um filhote, então isto é o que vem ALÉM dele: nível 1
## arremessa 1 no total, nível 2 arremessa 2, nível 3 arremessa 3.
@export var extra_spawnlings_by_level: PackedInt32Array = PackedInt32Array([0, 1, 2])

## Fração do golpe que cada filhote EXTRA carrega. Metade, e não o golpe
## cheio: senão o nível 3 triplicaria o dano da tropa mais cara do herói de uma
## vez só. O primeiro filhote (o tiro normal) continua no dano cheio de sempre.
@export_range(0.1, 1.0, 0.05) var extra_damage_ratio: float = 0.5

## Segundos entre um arremesso e o próximo dentro da MESMA rajada.
## ver docs/notas/troops__slime_boss_spit_tuning.md#bloco-2
@export_range(0.0, 0.5, 0.01) var spawnling_stagger: float = 0.09

## Até onde os extras procuram um alvo PRÓPRIO, em grids ALÉM do alcance de ataque do…
## ver docs/notas/troops__slime_boss_spit_tuning.md#bloco-3
@export_range(0.0, 3.0, 0.1) var extra_target_reach_bonus: float = 1.0

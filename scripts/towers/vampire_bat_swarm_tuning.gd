extends Resource
class_name VampireBatSwarmTuning
## vampire_bat_swarm_tuning.gd — quantos morcegos o Caixão do Vampiro solta por
## nível (2026-09-18), mesmo padrão dos chicotes da Torre Infernal MeleeBase
## (DemonTailLeashTuning.whips_by_level): o dano continua vindo da tabela, os
## morcegos extras são SABOR visual.
## ver docs/notas/towers__vampire_coffin.md#bat-swarm

## Quantos morcegos saem por rajada, por nível (índice 0 = nível 1).
@export var bats_by_level: PackedInt32Array = PackedInt32Array([1, 2, 3])
## Espaçamento entre morcegos da mesma rajada, em segundos.
@export var bat_stagger: float = 0.12
## Liga: reparte o dano da tabela entre os morcegos (mesmo dano total, só
## mais golpes). Desliga: cada morcego bate o golpe inteiro.
@export var split_damage_between_bats: bool = true


func bats_for_level(level: int) -> int:
	if bats_by_level.is_empty():
		return 1
	return maxi(bats_by_level[clampi(level - 1, 0, bats_by_level.size() - 1)], 1)

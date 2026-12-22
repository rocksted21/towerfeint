extends Resource
class_name VampireBatReturnTuning
## vampire_bat_return_tuning.gd — O MORCEGO VOLTA COM SANGUE (2026-09-21).
## Quanto cada morcego do Caixão traz de volta e como é o voo de retorno.
## Mesmo padrão de VampireBatSwarmTuning: tabela por nível, índice 0 = nível 1.
## ver docs/notas/towers__vampire_coffin.md#morcego-volta

## Vida que UM morcego devolve ao pousar, por nível da torre, na escala do
## NÚMERO que sobe da cabeça (a mesma dos "max_hp" de troop_registry.gd).
## Como o nível também manda mais morcegos (VampireBatSwarmTuning), o total por
## rajada já cresce sozinho: 1 / 2 / 3 com a tabela abaixo em 1.
@export var heal_by_level: PackedInt32Array = PackedInt32Array([1, 1, 1])
## Tempo do voo de volta, em segundos.
@export var travel_time: float = 0.35
## Altura do arco do voo de volta, em pixels (0 = reta).
@export var arc_height: float = 12.0


func heal_for_level(level: int) -> int:
	if heal_by_level.is_empty():
		return 0
	return maxi(heal_by_level[clampi(level - 1, 0, heal_by_level.size() - 1)], 0)

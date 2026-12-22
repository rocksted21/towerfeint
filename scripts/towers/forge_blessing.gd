extends RefCounted
class_name ForgeBlessing
## forge_blessing.gd — carimba a tropa que nasceu com o +1 NÍVEL da Forja (a
## torre do dono mais perto da Forja nível 2+, ver TowerReinforcements).
## O campo "forge_blessed" viaja no retrato; a bigorna na cabeça é
## ForgeBlessingIcon. ver docs/notas/towers__forge_blessing.md
const KEY := "forge_blessed"


## Marca como abençoadas as entradas da fila a partir de `since` (a leva da
## torre bônus, com eco e segunda tropa do alcance).
static func tag_pending(game: Node2D, since: int) -> void:
	for i in range(maxi(since, 0), game.pending_troop_spawns.size()):
		game.pending_troop_spawns[i][KEY] = true


## Passa a marca da entrada da fila pra tropa que acabou de nascer.
static func stamp(troop: Dictionary, spawn: Dictionary) -> void:
	if bool(spawn.get(KEY, false)):
		troop[KEY] = true


static func is_blessed(troop: Dictionary) -> bool:
	return bool(troop.get(KEY, false))

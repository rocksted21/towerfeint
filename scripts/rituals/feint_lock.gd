extends RefCounted
class_name FeintLock
## feint_lock.gd — "OU BLEFA, OU INTERROMPE" (2026-09-22): com um blefe SEU de
## pé ou revelado nesta virada, INTERROMPER está desligado. Regra de um lugar só, consultada de dentro
## de InterruptCharges.can_spend para que dock, IA, rede e resolução
## concordem sozinhos.
## ver docs/notas/rituals__feint_lock.md#cabecalho

## Frase do status quando o clique é recusado. Curta: é celular.
const STATUS := "MENTINDO — ou blefa, ou interrompe."

## O blefe EM PÉ deste time (o ativo ou o da vaga de pausa), ou {} se não há
## nenhum. As duas vagas contam: um blefe pausado continua sendo uma mentira
## que o inimigo ainda enxerga no tabuleiro.
static func standing_feint(game: Node2D, team: String) -> Dictionary:
	if game == null or game.ritual_system == null:
		return {}
	# Sem tipo estático de propósito: InterruptCharges chama isto, e amarrar
	# RitualSystem aqui fecharia um ciclo de class_name entre os três.
	var rs = game.ritual_system
	var active: Dictionary = rs._project(team)
	if _is_feint(active):
		return active
	var paused: Dictionary = rs._paused_project(team)
	if _is_feint(paused):
		return paused
	return {}

## "Este time está proibido de interromper agora?"
static func blocks_interrupt(game: Node2D, team: String) -> bool:
	if not standing_feint(game, team).is_empty():
		return true
	# O blefe mordido/revelado pode já ter sido removido da vaga. A trava segue
	# até a virada acabar para impedir que o blefador interrompa em seguida.
	return game != null and game.bluff_record != null and game.bluff_record.lied_this_beat(team)

## "OU BLEFA, OU ULTIMATE" (2026-09-23): mesma regra, outro verbo — ultimate
## com obra de pé prova que a obra é real. ver docs/notas/rituals__feint_lock.md#ultimate
static func blocks_ultimate(game: Node2D, team: String) -> bool:
	return not standing_feint(game, team).is_empty()

## "OU BLEFA, OU BAÚ" (2026-09-23): ir buscar o baú da ultimate com obra de pé
## prova que a obra é real. ver scripts/events/ult_chest.gd
static func blocks_chest(game: Node2D, team: String) -> bool:
	return not standing_feint(game, team).is_empty()

static func _is_feint(project: Dictionary) -> bool:
	return not project.is_empty() and str(project.get("type", "")).begins_with("feint")

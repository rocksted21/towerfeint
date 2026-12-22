extends RefCounted
class_name FeintHardening
## feint_hardening.gd — A MENTIRA ENDURECE (2026-09-23): blefe mordido não
## desaba mais. O golpe do inimigo bate no andaime e o andaime vira pedra —
## a obra fingida fecha NA HORA, cobrando o preço de verdade.
## ver docs/notas/rituals__feint_hardening.md#cabecalho

## Só endurece a mentira que CRIA alguma coisa. VENDER e ENVIAR fingidos
## virariam prêmio negativo (o blefador perderia a torre), e PROFANAR saiu do
## jogo — esses seguem o caminho antigo: a mentira cai e o mordido é atordoado.
const REAL_TYPE := {
	"feint": "tower",
	"feint_upgrade": "upgrade",
	"feint_capture": "capture",
}

## A ação de verdade por trás deste blefe, ou "" se esta mentira não endurece.
static func real_type(feint_type: String) -> String:
	return str(REAL_TYPE.get(feint_type, ""))

## "Este blefe mordido pode virar obra AGORA?" Tudo o que impediria a ação real
## de acontecer (chave desligada, alvo ocupado, nível 3, caixa curta) devolve
## false, e o chamador cai no caminho antigo.
static func can_harden(game: Node2D, team: String, project: Dictionary) -> bool:
	if game == null or project.is_empty():
		return false
	var ammo = game.interrupt_charges
	if ammo == null or not ammo.tuning.feint_bite_hardens:
		return false
	var kind := real_type(str(project.get("type", "")))
	if kind.is_empty():
		return false
	var target: Vector2i = project.get("target", Vector2i(-1, -1))
	if target.x < 0:
		return false
	match kind:
		"tower":
			var slot := str(project.get("slot", ""))
			if slot.is_empty() or game.towers.has(target):
				return false
			if not game.tower_system._is_tower_footprint_free(target, slot):
				return false
		"upgrade":
			# O blefe de EVOLUIR pode ter sido armado sobre uma torre que ainda
			# estava subindo (ver order_planning, ramo own_build_here): sem
			# torre de pé não há nível pra somar.
			if str(game.towers.get(target, "")) != team:
				return false
			if game.tower_system._tower_level(target) >= 3:
				return false
			if game.tower_march != null and game.tower_march.away(target):
				return false
		"capture":
			if not game.tower_system._is_capturable_tower(target, team):
				return false
	return GoldLedger.gold_of(game, team) >= int(project.get("cost", 0))

## Cobra a obra e devolve o projeto REAL, pronto pra `_complete_project`.
## Chamar só depois de `can_harden`.
static func charge_and_convert(game: Node2D, team: String, project: Dictionary) -> Dictionary:
	var cost: int = int(project.get("cost", 0))
	if cost > 0:
		if team == "blue":
			game.blue_gold -= cost
		else:
			game.red_gold -= cost
		# O rolo de ouro da placa é opt-in (ver [[project_cargas_de_interromper]]):
		# aqui ele TOCA, porque o preço da mentira saindo do bolso é a metade
		# da regra que o jogador precisa ver.
		game.cue_gold_reel(team)
	var real := project.duplicate(true)
	real["type"] = real_type(str(project.get("type", "")))
	real["progress"] = game.PROJECT_TICKS
	real.erase("_frozen_pause")
	real.erase("_peak_ratio")
	return real


## A LEVA DO GOLPE: a obra que endureceu nasce no MEIO do combate e perde a
## leva daquela virada. Ela não despeja na hora — leva solta no fim do combate,
## com o campo quase vazio, é leva morta: nasce sozinha e o inimigo limpa. A
## dívida fica marcada e sai DOBRADA na primeira virada dela, junto com todas
## as outras (pedido dele, 2026-09-23).
## ver docs/notas/rituals__feint_hardening.md#leva-do-golpe
static func queue_bonus_wave(game: Node2D, cell: Vector2i) -> void:
	var ammo = game.interrupt_charges
	if ammo == null or not ammo.tuning.feint_bite_bonus_wave:
		return
	if cell.x < 0:
		return
	ammo.queue_bonus_wave(cell)

## Perguntada UMA vez por célula pelo laço da leva (TowerReinforcements), que
## dobra a lista de níveis igual ao JUNTAR e aos GÊMEOS. Consome a marca.
static func takes_bonus_wave(game: Node2D, cell: Vector2i) -> bool:
	var ammo = game.interrupt_charges
	if ammo == null or not ammo.tuning.feint_bite_bonus_wave:
		return false
	return ammo.take_bonus_wave(cell)

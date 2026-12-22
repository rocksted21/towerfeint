extends RefCounted
class_name RitualProgress
## ritual_progress.gd — pedaço de ritual_system.gd (quebra de 2026-09-08):
## avançar/completar/interromper/abandonar um ritual em canalização. É aqui
## que a barra de progresso realmente enche, feche ou quebre.
const MarkedTowerLock = preload("res://scripts/towers/marked_tower_lock.gd")
var game: Node2D

func _init(match_node: Node2D) -> void:
	game = match_node

## Contagem de torres concluídas NA BATIDA atual: a 1ª toca o som na hora, a 2ª/3ª da…
## ver docs/notas/rituals__ritual_progress.md#tower-complete-beat
var _tower_complete_beat := -1
var _tower_complete_count := 0

## A primeira torre da partida não precisa virar um ritual: antes da primeira
## disputa, ela fecha no instante em que a ordem é confirmada. O herói ainda
## percorre o caminho até a célula adjacente, mas sem barra/cast.
func _complete_initial_tower(team: String, order: Dictionary) -> bool:
	if game.beat > 1 or str(order.get("type", "")) != "tower":
		return false
	# TUTORIAL: ele PRECISA ver o herói canalizando a torre (2026-09-26).
	if MatchConfig.first_match_coached:
		return false
	for cell in game.towers:
		if str(game.towers[cell]) == team:
			return false
	if not GoldLedger.can_pay(game, team, order):
		return false
	var target: Vector2i = order.get("target", Vector2i(-1, -1))
	if target.x < 0:
		return false
	# Preserva a encenação do deslocamento normal: a construção é instantânea,
	# mas o herói ainda caminha até o mesmo ponto de trabalho que usaria num
	# ritual comum. Calculamos antes de registrar a torre para manter a mesma
	# escolha de célula adjacente da ordem original.
	var stand_cell: Vector2i = game.ritual_system._find_free_adjacent_cell(team, order)
	var cost := int(order.get("cost", 0))
	if team == "blue":
		game.blue_gold -= cost
		game.tower_system._clear_tower_ghost()
	else:
		game.red_gold -= cost
	game.cue_gold_reel(team)
	var completed := order.duplicate(true)
	completed["progress"] = game.PROJECT_TICKS
	completed["started_beat"] = game.beat
	_complete_project(team, completed)
	if stand_cell != Vector2i(-1, -1) and game._hero_cell(team) != stand_cell:
		game.ritual_system._set_path(team, game._manhattan_path(game._hero_cell(team), stand_cell))
	return true

func _resolve_interrupt_order(team: String, order: Dictionary) -> void:
	# Interromper é uma resposta pontual; não substitui o ritual que o
	# próprio herói deixou em pausa enquanto foi responder — usa um slot
	# separado (pending_interrupt), nunca _project(team)/_paused_project.
	var pending := {"type": "interrupt", "target": order.target, "cost": int(order.get("cost", game.INTERRUPT_COST))}
	if _try_resolve_interrupt(team, pending):
		return
	# O herói pode chegar ANTES do inimigo sequer ter começado a canalizar ali.
	# ver docs/notas/rituals__ritual_progress.md#available-gold
	var available_gold: int = game.blue_gold if team == "blue" else game.red_gold
	if available_gold >= int(pending.cost):
		game.ritual_system._set_pending_interrupt(team, pending)

## Guarda um INTERROMPER clicado durante o Ultimate. A carga e o ouro só são
## consumidos quando a investida realmente começa/chega, como no fluxo normal.
func _queue_interrupt_after_ultimate(team: String, target: Vector2i) -> bool:
	if target == Vector2i(-1, -1) or game.interrupt_charges == null:
		return false
	if not game.interrupt_charges.can_spend(team):
		return false
	var cost: int = game.interrupt_charges.gold_cost(team)
	var available_gold: int = game.blue_gold if team == "blue" else game.red_gold
	if available_gold < cost:
		return false
	var order := {"type": "interrupt", "target": target, "cost": cost}
	if team == "blue":
		game.blue_interrupt_after_ultimate = order
	else:
		game.red_interrupt_after_ultimate = order
	return true

## Depois do callback do Ultimate, manda o herói de volta para casa. A fila só
## vira investida quando `RitualOrders.advance_hero` confirma a chegada no ponto
## de origem; assim o interromper nunca corta o show nem nasce no meio da arena.
func _resolve_interrupt_after_ultimate(team: String) -> void:
	var order: Dictionary = game.blue_interrupt_after_ultimate if team == "blue" else game.red_interrupt_after_ultimate
	if order.is_empty() or game.game_over or not game.capture_contest.is_empty():
		return
	var active: Dictionary = game.blue_active if team == "blue" else game.red_active
	if not active.is_empty():
		# O Ultimate normalmente termina com a ordem limpa; se uma cena externa
		# ainda ocupar o slot, conserva o pedido para o próximo pulso seguro.
		if team == "blue":
			game.blue_interrupt_after_ultimate = order
		else:
			game.red_interrupt_after_ultimate = order
		return
	var home: Vector2i = game.ritual_system._hero_home(team)
	if game._hero_cell(team) != home:
		# O Ultimate pode ter deixado um ritual na vaga pausada. Não use
		# `_send_idle_hero_home` aqui: ele respeita a retomada automática desse
		# ritual e desviaria o herói antes da interrupção enfileirada.
		game.ritual_system._set_path(team, game._manhattan_path(game._hero_cell(team), home))
		game.status = "%s está voltando para a base antes de interromper." % game._team_name(team)
		return
	# Já estava em casa: cai direto no mesmo começo de investida usado quando
	# a volta terminou normalmente.
	if team == "blue":
		game.blue_interrupt_after_ultimate = {}
	else:
		game.red_interrupt_after_ultimate = {}
	if team == "blue":
		game.blue_active = order.duplicate()
		game.blue_revealed = order.duplicate()
		if not game.ritual_system._begin_order(game.blue_active, team):
			game.blue_active = {}
			game.blue_revealed = {}
	else:
		game.red_active = order.duplicate()
		game.red_revealed = order.duplicate()
		if not game.ritual_system._begin_order(game.red_active, team):
			game.red_active = {}
			game.red_revealed = {}

## Interrupção pendente: o herói pode ter chegado ANTES do ritual inimigo nascer ali.
## ver docs/notas/rituals__ritual_progress.md#flush-pending-interrupts
func _flush_pending_interrupts() -> void:
	var rs: RitualSystem = game.ritual_system
	for team in ["blue", "red"]:
		var pending := rs._pending_interrupt(team)
		if pending.is_empty() or not rs._hero_near(team, pending.target, str(pending.get("slot", "")), 2):
			continue
		if _try_resolve_interrupt(team, pending):
			rs._set_pending_interrupt(team, {})
		else:
			var available_gold: int = game.blue_gold if team == "blue" else game.red_gold
			if available_gold < int(pending.cost):
				rs._set_pending_interrupt(team, {})

## Devolve true quando um leilão foi aberto agora mesmo — o chamador
## (game._start_beat) usa isso só pra saber se precisa mostrar o tutorial do
## leilão na primeira vez.
func _advance_projects() -> bool:
	_flush_pending_interrupts()
	var rs: RitualSystem = game.ritual_system
	var contest_opened := false
	for team in ["blue", "red"]:
		if not game.capture_contest.is_empty():
			break
		var project := rs._project(team)
		if project.is_empty() or project.type == "interrupt" or project.started_beat >= game.beat:
			continue
		# BAÚ DA ULTIMATE: quem foi buscar deixa a obra subindo sozinha (ver UltChest).
		# HERÓI EM CAMPO: a obra sobe sozinha, ele está na lane (ver hero_field.gd).
		if game.hero_field_on() or rs._hero_near(team, project.target, str(project.get("slot", ""))) or (game.ult_chest != null and game.ult_chest.keeps_casting(team)):
			var rival_project: Dictionary = game.red_project if team == "blue" else game.blue_project
			# Disputa (vale pra QUALQUER par de rituais no mesmo alvo, não só
			# captura x captura): só decide quando a barra está a 1 batida de
			# fechar. Antes disso os dois rituais avançam lado a lado.
			if game.ritual_contest._is_capture_contest(project, rival_project) and float(project.progress) + 1.0 >= float(game.PROJECT_TICKS):
				contest_opened = game.ritual_contest._start_capture_contest_if_needed()
				continue
			# OBRA COM TEMPO: quem enche a barra é o CastTimer, em segundos (ver ritual_cast_timer.gd).
			if game.cast_timer != null and game.cast_timer.owns(project):
				continue
			# HINO segura só HeroAnthemTuning.hold_beats turno(s); o resto
			# dos rituais fecha em PROJECT_TICKS.
			var ticks_needed: int = game.hero_anthem_system.hold_beats() if project.type == "hero_anthem" else game.PROJECT_TICKS
			project.progress += 1
			if project.progress >= ticks_needed:
				_complete_project(team, project)
			else:
				rs._set_project(team, project)
				game.status = "%s sustenta %s: %d/%d." % [game._team_name(team), rs._public_project_name(project), int(round(float(project.progress))), ticks_needed]
		elif str(project.get("type", "")).begins_with("feint"):
			# MENTIRA ABANDONADA (2026-09-22): o herói saiu de perto do próprio
			# blefe. Nenhum dos congelamentos abaixo vale pra uma mentira — ela
			# só existe enquanto ele está lá vendendo. Cai agora, revelada.
			_drop_abandoned_feint(team, project, true)
		elif _heading_to_tower_work(team, project):
			# O herói largou este ritual pra CONSTRUIR ou EVOLUIR outra torre
			# — só essas duas ações não punem. Enquanto ele anda pra lá o
			# progresso fica CONGELADO, não decai.
			game.status = "%s deixou o ritual em espera para outra torre." % game._team_name(team)
		elif _heading_to_interrupt(team):
			# Mesmo congelamento acima, agora pro INTERROMPER: a ausência é
			# curta e o herói volta sozinho — punir fazia a própria torre
			# nunca fechar quando o clique acontecia bem no último tick.
			game.status = "%s deixou o ritual em espera para interromper." % game._team_name(team)
		elif _hero_using_ultimate(team):
			# ULTIMATE teleporta o herói pra entrada da lane (ver
			# hero_ultimate_system._activate) — mesmo congelamento acima, senão
			# uma captura quase pronta decai/some e o ouro gasto some junto.
			# ver docs/notas/rituals__ritual_progress.md#ultimate-freeze
			game.status = "%s deixou o ritual em espera para o ULTIMATE." % game._team_name(team)
		else:
			# maxf/float em vez de int() truncando: progress é número solto.
			rs._rewind_project_progress(project, maxf(0.0, float(project.progress) - 1.0))
			rs._set_project(team, project)
			game.status = "%s saiu do ritual: progresso pausado/decaiu." % game._team_name(team)
	# O segundo espaço é só memória do ritual abandonado: perde um estágio por batida até…
	# ver docs/notas/rituals__ritual_progress.md#bloco-4
	for team in ["blue", "red"]:
		var paused := rs._paused_project(team)
		if paused.is_empty():
			continue
		# Blefe na vaga de pausa é blefe abandonado — nem congelado ele fica
		# (ver _drop_abandoned_feint). Vale inclusive pra desistência
		# voluntária, que é o outro jeito de cair aqui (_abandon_project).
		if str(paused.get("type", "")).begins_with("feint"):
			_drop_abandoned_feint(team, paused, false)
			continue
		if paused.get("_frozen_pause", false):
			continue
		rs._rewind_project_progress(paused, maxf(0.0, float(paused.progress) - 1.0))
		rs._set_paused_project(team, paused)
	return contest_opened

## O herói deste time está a caminho de construir/evoluir OUTRA torre? Só
## "tower" e "upgrade" contam — a única situação em que largar o ritual atual
## não custa progresso.
func _heading_to_tower_work(team: String, project: Dictionary) -> bool:
	var order: Dictionary = game.blue_active if team == "blue" else game.red_active
	if order.is_empty():
		return false
	if order.get("type", "") != "tower" and order.get("type", "") != "upgrade":
		return false
	return order.get("target", Vector2i(-1, -1)) != project.target

## O herói deste time está a caminho de um INTERROMPER? Não compara alvo
## contra `project` porque Interromper mira o ritual INIMIGO — nunca pode ser
## o mesmo alvo do ritual próprio sendo congelado aqui.
func _heading_to_interrupt(team: String) -> bool:
	var order: Dictionary = game.blue_active if team == "blue" else game.red_active
	return order.get("type", "") == "interrupt"

## O herói deste time está fazendo o ULTIMATE agora? Ele é teleportado pra
## entrada da lane nessa hora (hero_ultimate_system._activate) — não é uma
## desistência do ritual, é o mundo inteiro pausando pro golpe.
func _hero_using_ultimate(team: String) -> bool:
	var state: Dictionary = game.hero_ultimate_active
	return not state.is_empty() and str(state.get("team", "")) == team

func _complete_project(team: String, project: Dictionary) -> void:
	var rs: RitualSystem = game.ritual_system
	# Uma venda/envio/evolução iniciada ANTES do ataque também precisa esperar
	# a pancada. A trava no begin_order só protege pedidos novos; o CastTimer
	# e a virada chegam aqui com obras já prontas. Preserva a barra cheia e
	# o projeto para concluir depois do impacto, se a torre sobreviver.
	if MarkedTowerLock.blocks(game, project, team):
		project["progress"] = float(game.PROJECT_TICKS)
		rs._set_project(team, project)
		return
	# Torre nova ganha som próprio; a 1ª da batida toca na hora, a 2ª/3ª da
	# MESMA batida tocam 1s depois — dois toques sinalizam "foram duas
	# torres neste turno".
	if project.type == "tower":
		if game.beat != _tower_complete_beat:
			_tower_complete_beat = game.beat
			_tower_complete_count = 0
		_tower_complete_count += 1
		AudioManager.play_tower_complete(_tower_complete_count)
	else:
		AudioManager.play_ui_staggered("Sucesso")
	if project.type == "tower":
		game.towers[project.target] = team
		game.tower_levels[project.target] = 1
		if game.ritual_ai != null:
			game.ritual_ai.note_tower_built(team)
		# Marca a PRIMEIRA torre de cada time pro aviso "EVOLUÍVEL".
		if team == "blue" and game.first_blue_tower_cell == Vector2i(-1, -1):
			game.first_blue_tower_cell = project.target
		elif team == "red" and game.first_red_tower_cell == Vector2i(-1, -1):
			game.first_red_tower_cell = project.target
		# Arquétipo escolhido no seletor; sem "slot" cai no fallback por fileira.
		var built_slot := str(project.get("slot", game.tower_system._tower_slot(project.target)))
		game.tower_archetypes[project.target] = built_slot
		# Variante A/B escolhida no seletor; sem "variant" cai em TOWER_VARIANT_DEFAULT.
		if game.TOWER_VARIANTS.has(built_slot):
			var chosen_variant := str(project.get("variant", ""))
			if game.TOWER_VARIANTS[built_slot].has(chosen_variant):
				game.tower_variants[project.target] = chosen_variant
			else:
				game.tower_variants.erase(project.target)
		# ORDEM DE MIRA escolhida no menu da célula vazia: a torre NASCE com ela
		# (ver scripts/towers/tower_aim.gd). Sem "aim" ela nasce em PERTO.
		TowerAim.set_for(game, project.target, str(project.get("aim", TowerAim.NEAR)))
		game.tower_feeder_row[project.target] = int(project.get("feeder_row", project.target.y))
		game.tower_system._register_tower_footprint(project.target, built_slot)
		game.tower_system._sync_tower_node(project.target)
		game.status = "%s concluiu uma torre arcana." % game._team_name(team)
		AudioManager.play_fala(game._hero_id_for_team(team), "Construcao")
		# METAPROGRESSÃO: variantes de torre destravam por USO do arquétipo
		# (ignora vermelho/tutorial sozinho). Aqui, e não no início do
		# projeto, porque o que conta é torre CONCLUÍDA.
		Progression.record_tower_built(team, built_slot, false)
	elif project.type == "upgrade":
		var previous_level: int = game.tower_system._tower_level(project.target)
		var level := mini(previous_level + 1, 3)
		game.tower_levels[project.target] = level
		if game.tower_health != null:
			game.tower_health.level_up(project.target, previous_level)
		# Manter-ou-virar a variante no upgrade: só grava se veio "variant"
		# no projeto E o arquétipo tem variantes.
		var up_slot := str(game.tower_system._tower_slot(project.target))
		if game.TOWER_VARIANTS.has(up_slot):
			var up_variant := str(project.get("variant", ""))
			if game.TOWER_VARIANTS[up_slot].has(up_variant):
				game.tower_variants[project.target] = up_variant
		game.tower_system._sync_tower_node(project.target)
		_spawn_tower_upgrade_shockwave(project.target, team)
		game.status = "%s evoluiu uma torre para o nível %d." % [game._team_name(team), level]
		AudioManager.play_fala(game._hero_id_for_team(team), "Upgrade")
		# Evoluir também conta pra metaprogressão (ver
		# ProgressionTuning.count_upgrades_as_builds) — senão o arquétipo
		# ESPECIAL, caro e raro, levaria uma eternidade pra destravar algo.
		Progression.record_tower_built(team, up_slot, true)
	elif project.type == "capture":
		game.towers[project.target] = team
		game.captured_towers[project.target] = team
		# A mira é do DONO: quem captura recebe a torre em PERTO e escolhe de novo.
		TowerAim.clear(game, project.target)
		game.tower_system._sync_tower_node(project.target)
		# PROTEÇÃO ANTI-CAPTURA: a torre que trocou de dono não pode ser
		# recapturada de novo por CAPTURE_IMMUNITY_BEATS turnos.
		game.capture_immune_towers[project.target] = game.CAPTURE_IMMUNITY_BEATS
		# O selo de posse (TowerHintChips) já troca de cor sozinha; isto só
		# faz ela ESTOURAR no instante da troca.
		game.capture_flag_flashes[project.target] = game.CAPTURE_FLAG_FLASH_SECONDS
		game.status = "%s concluiu a captura da torre." % game._team_name(team)
		AudioManager.play_fala(game._hero_id_for_team(team), "Captura")
	elif project.type == "profane":
		game.disabled_towers[project.target] = game.PROFANAR_BEATS
		game.disabled_tower_span[project.target] = game.PROFANAR_BEATS
		game.status = "%s profanou a torre inimiga por %d turnos." % [game._team_name(team), game.PROFANAR_BEATS]
	elif project.type == "sell":
		# VENDER FECHOU (2026-09-14, ver TowerSell): o troco entra no cofre e a
		# torre sai do tabuleiro. Nesta ordem — o refund é calculado com a
		# torre ainda de pé, porque o preço depende do nível dela.
		var refund: int = TowerSell.refund_for(game, project.target)
		if team == "blue":
			game.blue_gold += refund
		else:
			game.red_gold += refund
		game.cue_gold_reel(team)
		_spawn_tower_upgrade_shockwave(project.target, team)
		TowerSell.demolish(game, project.target)
		game.status = "%s vendeu uma torre por %d de ouro." % [game._team_name(team), refund]
	elif project.type == "send":
		# ENVIAR FECHOU (2026-09-17, ver TowerMarch): a torre fica DE SAÍDA e
		# marcha junto com a leva desta virada, não sozinha agora.
		# BALANCEAMENTO: a Ultimate fica bloqueada até a torre enviada morrer.
		# Se o envio for interrompido antes daqui, nenhuma trava é criada.
		game.hero_ultimate_tower_locks[project.target] = team
		game.tower_march.mark_leaving(project.target, team)
		if game.match_effects != null:
			game.match_effects.spawn_wave_release_shockwave(game._cell_to_pos(project.target), team)
		game.status = "%s enviou uma torre pra lane." % game._team_name(team)
	elif project.type == "hero_anthem":
		# A encenação já disparou na CHEGADA e a dupla de tocando.tscn some sozinha no…
		# ver docs/notas/rituals__ritual_progress.md#bloco-5
		game.status = "%s encerrou o hino." % game._team_name(team)
	else:
		_reveal_ignored_feint(team, project)
	rs._set_project(team, {})


## A MENTIRA CAIU: ninguém mordeu o blefe. Provocação espelhada (quem não
## mordeu ri), status, atordoamento e o andaime vazio desabando.
## Não limpa vaga nenhuma — quem chama decide de onde o blefe sai.
## ver docs/notas/rituals__ritual_progress.md#skeptic
func _reveal_ignored_feint(team: String, project: Dictionary) -> void:
	var skeptic := "red" if team == "blue" else "blue"
	var taunt: String = game._pick_taunt(game.BLUFF_SURVIVED_TAUNTS, game.last_bluff_survived_taunt)
	game.last_bluff_survived_taunt = taunt
	game.hero_taunts.append({"team": skeptic, "text": taunt, "age": game.HERO_TAUNT_DURATION + game.HERO_TAUNT_DELAY})
	game.status = "%s estava MENTINDO: nenhum prédio surgiu." % game._team_name(team)
	# FICHA DO RIVAL: mentira revelada (ignorada OU abandonada) = +1.
	# ver docs/notas/rituals__ritual_progress.md#ficha-do-rival
	if game.bluff_record != null:
		game.bluff_record.on_lie(team, project.get("target", Vector2i(-1, -1)))
	# O CASTIGO DO BLEFE IGNORADO É O ATORDOAMENTO, espelho exato do atordoamento de quem…
	# ver docs/notas/rituals__ritual_progress.md#bloco-7
	if game.hero_stun != null:
		game.hero_stun.apply_feint_missed(team)
	# Obra de mentira: o andaime vazio desaba (ver ObraAndaime).
	ObraAndaime.collapse_unbitten_feint(game, team, project)


## MENTIRA ABANDONADA É MENTIRA REVELADA (2026-09-22): o herói saiu de perto
## do próprio blefe, então ele cai AGORA, com a mesma revelação e o mesmo
## atordoamento do blefe ignorado.
## ver docs/notas/rituals__ritual_progress.md#mentira-abandonada
func _drop_abandoned_feint(team: String, project: Dictionary, live: bool) -> void:
	var rs: RitualSystem = game.ritual_system
	_reveal_ignored_feint(team, project)
	if live:
		rs._set_project(team, {})
	else:
		rs._set_paused_project(team, {})
	# O anel/barra é um NÓ de cena: sem isto ele fica girando sobre uma obra
	# que não existe mais (mesmo motivo do sync em _try_resolve_interrupt).
	game.ritual_visuals.sync_cast_ring_team(team)

## Onda de choque expandindo da torre pra fora ao concluir um upgrade.
## Puramente visual, se autodestrói sozinha.
func _spawn_tower_upgrade_shockwave(cell: Vector2i, team: String) -> void:
	var effect := game.TOWER_UPGRADE_SHOCKWAVE_SCENE.instantiate() as Node2D
	if effect == null:
		return
	effect.position = game._cell_to_pos(cell)
	effect.z_index = 2
	game.add_child(effect)
	var color: Color = game.BLUE if team == "blue" else game.RED
	if effect.has_method("apply"):
		effect.apply(color)

## Devolve true só quando de fato cancela um ritual inimigo — o chamador
## decide o que fazer com um `false` (desistir por falta de ouro, ou manter
## pending_interrupt vivo pra tentar de novo na próxima batida).
func _try_resolve_interrupt(team: String, project: Dictionary, skip_reach := false) -> bool:
	var rs: RitualSystem = game.ritual_system
	var enemy := "red" if team == "blue" else "blue"
	# A ordem de INTERROMPER normalmente só guarda a célula âncora. Para uma
	# torre larga/alta, porém, o herói pode pousar ao lado de outra célula do
	# footprint e ficar a mais de uma célula da âncora. Use o slot do ritual
	# vítima na checagem final; sem isso a investida visual terminava, mas a
	# resolução falhava e a ordem ficava presa em pending_interrupt.
	var target_slot := str(project.get("slot", ""))
	for victim in [rs._project(enemy), rs._paused_project(enemy)]:
		if not victim.is_empty() and victim.get("target", Vector2i(-1, -1)) == project.target:
			target_slot = str(victim.get("slot", target_slot))
			break
	# O herói precisa estar ao lado da torre/ritual (reach 2: aceita o passo 2
	# do flanco que _find_interrupt_side_cell usa quando o passo 1 está
	# tomado — Forja central com torre nos dois flancos).
	# skip_reach: só a válvula da mordida da aula (AIInterruptWatch).
	if not skip_reach and not rs._hero_near(team, project.target, target_slot, 2):
		return false
	# CARGA ANTES DE OURO: interromper não sai da carteira que constrói torre (ver…
	# ver docs/notas/rituals__ritual_progress.md#ammo
	var ammo: InterruptCharges = game.interrupt_charges
	if ammo != null and not ammo.can_spend(team):
		# A trava pode ser o próprio blefe, não a carga (ver FeintLock): a
		# frase do dilema evita anunciar uma recarga que não é o problema.
		if FeintLock.blocks_interrupt(game, team):
			game.status = FeintLock.STATUS
			return false
		# Não desiste: quem fica sem carga com o herói já plantado ao lado
		# da obra continua montando guarda até a recarga entrar.
		game.status = "%s está sem carga de INTERROMPER (volta em %d virada(s))." % [game._team_name(team), ammo.cooldown_left(team)]
		return false
	var cost: int = ammo.gold_cost(team) if ammo != null else int(project.get("cost", game.INTERRUPT_COST))
	var available_gold: int = game.blue_gold if team == "blue" else game.red_gold
	if available_gold < cost:
		game.status = "%s não conseguiu interromper: ouro insuficiente (%d/%d)." % [game._team_name(team), available_gold, cost]
		return false
	var enemy_project := rs._project(enemy)
	var enemy_paused := rs._paused_project(enemy)
	var active_target: bool = not enemy_project.is_empty() and enemy_project.target == project.target
	var paused_target: bool = not enemy_paused.is_empty() and enemy_paused.target == project.target
	if not active_target and not paused_target:
		# Ainda não desiste: o inimigo pode não ter começado a canalizar ali
		# ainda — o chamador mantém a tentativa viva e roda de novo na
		# próxima batida.
		game.status = "%s aguarda um ritual para interromper em %s." % [game._team_name(team), game._cell_name(project.target)]
		return false
	if team == "blue":
		game.blue_gold -= cost
	else:
		game.red_gold -= cost
	var cancelled_project := enemy_project if active_target else enemy_paused
	# BLEFE MORDIDO: era um feint, e quem cancelou gastou uma resposta de verdade numa…
	# ver docs/notas/rituals__ritual_progress.md#bitten-feint
	var bitten_feint: bool = str(cancelled_project.get("type", "")).begins_with("feint")
	# A MENTIRA ENDURECE (2026-09-23, ver FeintHardening): o golpe FECHA a obra
	# fingida em vez de derrubá-la. Decidido aqui, antes de qualquer castigo,
	# porque é o que escolhe entre os dois finais desta função.
	var hardened: bool = bitten_feint and FeintHardening.can_harden(game, enemy, cancelled_project)
	# FICHA DO RIVAL: daqui pra baixo o golpe sempre resolve o ritual — blefe
	# mordido conta como mentira, endurecido ou não.
	if bitten_feint and game.bluff_record != null:
		game.bluff_record.on_lie(enemy, project.target)
	if ammo != null:
		# spend() DEPOIS do teste de blefe: quem morde paga a carga do
		# cancelamento igual, mordida ou não — a carga é o CUSTO da ação,
		# não a punição do erro. A punição é o atordoamento logo abaixo.
		ammo.spend(team)
		if bitten_feint:
			ammo.on_feint_bitten(enemy, team)
	# ATORDOAMENTO DO MORDIDO: só sobrou pro caminho antigo (mentira que não
	# endureceu). Com a obra fechando no golpe, o prêmio do blefe é a TORRE —
	# ninguém mais fica parado, que era o ponto da mudança.
	if bitten_feint and not hardened and game.hero_stun != null:
		game.hero_stun.apply_feint_bite(team)
	# O TROCO DO RITUAL CANCELADO (ver InterruptChargeTuning.cancel_refund_ratio): sem…
	# ver docs/notas/rituals__ritual_progress.md#bloco-10
	if bitten_feint and not hardened and game.MATCH_TUNING.feint_bite_pays_stake and game.MATCH_TUNING.feint_costs_real_price:
		var stake: int = int(cancelled_project.get("cost", 0))
		if stake > 0:
			# Deixa sonora nos dois times: dinheiro mudando de dono porque
			# alguém leu errado.
			game.cue_gold_reel(enemy)
			game.cue_gold_reel(team)
			# A caução volta pro blefador...
			if enemy == "blue":
				game.blue_gold += stake
			else:
				game.red_gold += stake
			# ...e sai do bolso de quem mordeu, ATÉ FICAR NEGATIVO — parar em
			# zero daria desconto justamente a quem está pobre. A dívida não
			# trava nada sozinha: a renda paga até voltar ao azul.
			var floor_gold: int = -2147483647 if game.MATCH_TUNING.gold_can_go_negative else 0
			if team == "blue":
				game.blue_gold = maxi(game.blue_gold - stake, floor_gold)
			else:
				game.red_gold = maxi(game.red_gold - stake, floor_gold)

	var refunded := 0
	if not bitten_feint and ammo != null and ammo.tuning.cancel_refund_ratio > 0.0:
		var spent: int = int(cancelled_project.get("cost", 0))
		refunded = int(round(float(spent) * ammo.tuning.cancel_refund_ratio))
		if refunded > 0:
			if enemy == "blue":
				game.blue_gold += refunded
			else:
				game.red_gold += refunded

	# ─── A MENTIRA ENDURECEU: a obra FECHA no golpe ───
	# Nada de cacos nem de andaime desabando — este ritual não foi cancelado,
	# ele terminou. A torre subindo na cara de quem bateu é a encenação.
	# ver docs/notas/rituals__feint_hardening.md#cabecalho
	if hardened:
		# A cena do golpe continua pertencendo ao interruptor: guarda a marca do
		# blefe mordido para desenhar os K, revelar a provocação e animar o golpe.
		# O que muda é só o resultado mecânico (a obra fecha em vez de cair).
		game.ritual_freeze.mark_cancelled_ritual(cancelled_project, enemy, active_target, team, game._hero_cell(team))
		if game.hero_stun != null:
			game.hero_stun.apply_feint_hardened(enemy)
		if paused_target:
			rs._set_paused_project(enemy, {})
		var real_project := FeintHardening.charge_and_convert(game, enemy, cancelled_project)
		# _complete_project escreve e limpa a VAGA ATIVA do time, então a obra
		# de verdade entra nela antes de fechar.
		rs._set_project(enemy, real_project)
		_complete_project(enemy, real_project)
		# O andaime fantasma sai de cena pelo mesmo caminho de toda obra que
		# fecha; o anel/barra do blefe morre junto.
		game.ritual_visuals.sync_cast_ring_team(enemy)
		game.ritual_visuals.sync_tower_grow_preview_team(enemy)
		# O upgrade já traz a própria onda de choque (ver _complete_project).
		if str(real_project.get("type", "")) != "upgrade":
			_spawn_tower_upgrade_shockwave(project.target, enemy)
		# ...e fica devendo uma leva: a obra nasceu no meio do combate, então
		# despeja DOBRADO na primeira virada dela (ver FeintHardening).
		FeintHardening.queue_bonus_wave(game, project.target)
		game.ritual_freeze.begin_dramatic_freeze(project.target, true, game._hero_id_for_team(enemy), -1.0, "cancel", game._hero_id_for_team(team))
		game.status = "ERA BLEFE — e o golpe virou obra de verdade."
		return true

	# A barra não some: vira cacos (ver ritual_freeze.mark_cancelled_ritual).
	# Tem que ser antes do ritual ser apagado, senão não há mais progresso
	# pra copiar.
	game.ritual_freeze.mark_cancelled_ritual(cancelled_project, enemy, active_target, team, game._hero_cell(team))
	# CANCELAR É APAGAR: o ritual morre, some da vaga ativa E da vaga de pausa.
	# ver docs/notas/rituals__ritual_progress.md#bloco-11
	if active_target:
		rs._set_project(enemy, {})
	if paused_target:
		rs._set_paused_project(enemy, {})
	# MATA O ANEL/BARRA VIVOS DO INIMIGO NA HORA: o CastRing é um NÓ de cena e quem o…
	# ver docs/notas/rituals__ritual_progress.md#bloco-12
	game.ritual_visuals.sync_cast_ring_team(enemy)
	# ...e o ANDAIME vivo junto: quem desaba agora é o da cena do cancelamento.
	game.ritual_visuals.sync_tower_grow_preview_team(enemy)
	# Sem balão gigante: quem conta o cancelamento é o próprio rótulo do
	# ritual sendo riscado ("CANCELADO", ver renderer._draw_cancel_label).
	# O "enemy" aqui é justamente quem estava blefando — a risada é dele.
	game.ritual_freeze.begin_dramatic_freeze(project.target, bitten_feint, game._hero_id_for_team(enemy), -1.0, "cancel", game._hero_id_for_team(team))
	game.status = "%s interrompeu o ritual inimigo em %s." % [game._team_name(team), game._cell_name(project.target)]
	if bitten_feint and ammo != null and ammo.tuning.feint_bite_hardens:
		# A mentira deveria ter endurecido e não endureceu: caixa curta ou alvo
		# que não aceita mais a obra. Sem isto o blefador não entende por quê.
		game.status += " A mentira não tinha lastro."
	if refunded > 0:
		game.status += " %s recupera %d de ouro." % [game._team_name(enemy), refunded]
	return true

## Desistência voluntária do PRÓPRIO ritual.
## ver docs/notas/rituals__ritual_progress.md#abandon-project
func _abandon_project(team: String, cell: Vector2i) -> void:
	var rs: RitualSystem = game.ritual_system
	var active := rs._project(team)
	var paused := rs._paused_project(team)
	var live: bool = not active.is_empty() and active.target == cell
	var project: Dictionary = active if live else paused
	if project.is_empty():
		return
	# Desistência explícita (mover/interromper) sempre pune: se este ritual
	# tinha ganhado a pausa-congelada de uma ordem de torre anterior, perde
	# essa proteção agora.
	project.erase("_frozen_pause")
	var ratio := maxf(rs._project_progress_ratio(project, live), float(project.get("_peak_ratio", 0.0)))
	var half := float(game.PROJECT_TICKS) * 0.5
	# _rewind_project_progress DEPOIS de ler o pico acima, nunca antes.
	rs._rewind_project_progress(project, half if ratio >= 0.5 else 0.0)
	if live:
		rs._set_project(team, {})
		rs._set_paused_project(team, project)
	game.status = "%s desistiu do ritual em %s (progresso reduzido)." % [game._team_name(team), game._cell_name(cell)]

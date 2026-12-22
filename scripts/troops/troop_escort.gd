extends RefCounted
class_name TroopEscort
## troop_escort.gd — A ESCOLTA (2026-09-14, ideia do usuário: "uma tropa de
## alcance ser a guarda-costas de uma tropa melee — se aquela melee conseguiu
## avançar, ela avança junto pra não deixar ela morrer sozinha lá").
##
## Cada tropa de ALCANCE adota um melee da própria faixa e marcha uma
## distância atrás dele: ele avança, ela vai junto; ele ficou pra trás, ela
## segura. É isso que desentope a linha de tiro — cada atirador tem um dono
## num x diferente, então eles se espalham pela coluna sozinhos.
## ver docs/notas/troops__troop_escort.md#cabecalho
const TUNING: TroopEscortTuning = preload("res://tuning/troop_escort_tuning.tres")

const RANGED_SLOT := "alcance"

## Folga em casas pra decidir quem está "à frente" de quem: dois corpos
## praticamente na mesma coluna não contam um pro outro.
const AHEAD_EPSILON := 0.05

## O que a marcha faz com este atirador neste quadro.
enum Stance {
	FREE,    ## sem escolta: a regra de sempre (para na linha de tiro)
	FOLLOW,  ## o melee está lá na frente: anda, mesmo com inimigo no alcance
	HOLD,    ## passei do ponto de escolta: espera o melee
}


## Só vale pro alcance, no campo único, marchando de verdade.
static func active(game: Node2D, ts, troop: Dictionary) -> bool:
	if not TUNING.enabled or not bool(game.wide_central_lane) or ts == null:
		return false
	if int(troop.get("lane", -1)) != int(game.FIELD_LANE):
		return false
	if str(troop.get("outro", "")) != "" or str(troop.get("intro", "")) != "":
		return false
	if TroopBandDodge.dodging(troop):
		return false
	if TroopRunnerRoute.is_runner(troop):
		return false
	# HERÓI ATIRADOR (ultimate de loja, ver HeroGunner): ele veste o slot de
	# alcance, mas não é um atirador do exército a ser protegido — é o herói
	# no meio da briga. Com a escolta ligada ele fica atrás de tudo e o
	# inimigo nunca o alcança.
	if HeroGunner.is_gunner(troop) and not HeroGunner.uses_escort():
		return false
	return ts._troop_slot_of_type(str(troop.get("type", ""))) == RANGED_SLOT


## A pergunta que a marcha faz. FOLLOW manda andar mesmo com alvo no alcance
## (o melee está sozinho lá na frente); HOLD segura no ponto de escolta.
static func stance(game: Node2D, ts, troop: Dictionary) -> Stance:
	if not active(game, ts, troop):
		return Stance.FREE
	var plan := plan_for(game, ts, troop)
	if plan.is_empty():
		return Stance.FREE
	var forward := 1.0 if str(troop.get("team", "")) == "blue" else -1.0
	var mine_x := float(troop.get("x", 0.0))
	# Quanto ainda falta pra eu chegar no meu ponto, no rumo da marcha.
	var left := (float(plan["spot_x"]) - mine_x) * forward
	if left > TUNING.follow_slack_cols:
		return Stance.FOLLOW
	# NUNCA esperar por um melee que está ATRÁS (2026-09-14, reclamação do
	# usuário: "os de alcance quando não tem tropa base ou elite ficam parados,
	# é pra eles ANDAREM, tão morrendo pra torre inimiga à toa"). Hoje quem
	# garante isso é o `ahead_column` lá embaixo — este teste é o cinto de
	# segurança, porque HOLD é a única coisa aqui capaz de plantar o atirador
	# no meio do campo, e plantado ele é comida de torre.
	var ward: Dictionary = plan["ward"]
	var ward_ahead := (float(ward.get("x", mine_x)) - mine_x) * forward
	if TUNING.hold_when_ahead and left < -TUNING.follow_slack_cols and ward_ahead > 0.0:
		return Stance.HOLD
	return Stance.FREE


## Quem eu guardo e onde eu paro: `{ward, spot_x}`, ou vazio quando não há
## melee NENHUM à minha frente na faixa (aí o atirador marcha pela regra
## antiga, que só o segura quando tem inimigo no alcance).
##
## O par é por ORDEM DE MARCHA dentro da faixa: o atirador mais avançado
## guarda o melee mais avançado DOS QUE ESTÃO NA FRENTE DELE. É uma conta SEM
## ESTADO — ninguém carrega "meu dono" no bolso, então morte, nascimento e a
## troca de `game.troops` inteira pela rede não deixam ponteiro velho pra trás.
static func plan_for(game: Node2D, ts, troop: Dictionary) -> Dictionary:
	if _built_gen != _gen:
		_build_table(game, ts)
	if int(troop.get("_escort_gen", -1)) == _gen:
		return troop.get("_escort_plan", {})
	# Nasceu depois da tabela deste quadro: conta na mão, do jeito antigo.
	return _plan_for_scan(game, ts, troop)


## TABELA POR QUADRO: todos os planos saem de UMA passada ordenada, em vez de
## duas varreduras + sort por pergunta (13-22 ms/quadro com 80 tropas).
## ver docs/notas/troops__troop_escort.md#tabela-por-quadro
static var _gen := 0
static var _built_gen := -1


## Chamado por TroopTargeting.begin_frame(): a lista ou as posições mudaram.
static func begin_frame() -> void:
	_gen += 1


static func _build_table(game: Node2D, ts) -> void:
	_built_gen = _gen
	# Coluna = time + lane + grid (a mesma régua do `same_grid` de ahead_column).
	var columns := {}
	var keys: Array[String] = []
	keys.resize(game.troops.size())
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		var key := "%s:%d:%d" % [str(troop.get("team", "")), int(troop.get("lane", -1)), TroopBandLock.grid_index(game, troop, ts)]
		keys[index] = key
		if ts._group_count(troop) <= 0 or str(troop.get("outro", "")) != "" or str(troop.get("intro", "")) != "":
			continue
		var slot := str(ts._troop_slot_of_type(str(troop.get("type", ""))))
		var kind := 1 if slot == RANGED_SLOT else (0 if slot in TroopPathing.MELEE_SLOTS else -1)
		if kind < 0:
			continue
		if not columns.has(key):
			columns[key] = [[], []]
		var forward := 1.0 if str(troop.get("team", "")) == "blue" else -1.0
		columns[key][kind].append([float(troop.get("x", 0.0)) * forward, troop])
	for key in columns:
		for kind in 2:
			columns[key][kind].sort_custom(func(first, second): return first[0] > second[0])
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		troop["_escort_gen"] = _gen
		troop["_escort_plan"] = {}
		var column: Variant = columns.get(keys[index], null)
		if column == null:
			continue
		var forward := 1.0 if str(troop.get("team", "")) == "blue" else -1.0
		var threshold := float(troop.get("x", 0.0)) * forward + AHEAD_EPSILON
		var rank := _count_ahead(column[1], threshold)
		if rank >= _count_ahead(column[0], threshold):
			continue
		var ward: Dictionary = column[0][rank][1]
		troop["_escort_plan"] = {"ward": ward, "spot_x": float(ward.x) - TUNING.gap_cols * forward}


## Quantos da coluna (ordenada do mais avançado pro mais atrasado) passam do limiar.
static func _count_ahead(sorted_desc: Array, threshold: float) -> int:
	var low := 0
	var high := sorted_desc.size()
	while low < high:
		var middle := (low + high) >> 1
		if float(sorted_desc[middle][0]) > threshold:
			low = middle + 1
		else:
			high = middle
	return low


## A conta original, pergunta por pergunta — referência da tabela acima.
static func _plan_for_scan(game: Node2D, ts, troop: Dictionary) -> Dictionary:
	var wards := ahead_column(game, ts, troop, false)
	if wards.is_empty():
		return {}
	var rank := guard_rank(game, ts, troop)
	# Um anjo por melee. Alcances excedentes não recebem um segundo posto atrás
	# do mesmo aliado: ficam livres para seguir até o núcleo.
	if rank >= wards.size():
		return {}
	var ward: Dictionary = wards[mini(rank, wards.size() - 1)]
	var back := TUNING.gap_cols
	var forward := 1.0 if str(troop.get("team", "")) == "blue" else -1.0
	return {"ward": ward, "spot_x": float(ward.x) - back * forward}


## Verdade quando este é o único alcance que protege `ally` neste quadro.
static func guards(game: Node2D, ts, troop: Dictionary, ally: Dictionary) -> bool:
	# Só um ALCANCE ativo pode estar guardando alguém. Sem este guarda, cada
	# `_slot_taken()` recalculava `ahead_column()` (incluindo sort) para toda
	# tropa melee e para cada aliado candidato, dentro de outras varreduras O(n²).
	# Além de inútil, isso multiplicava o custo do combate conforme as levas se
	# encontravam.
	if not active(game, ts, troop):
		return false
	var plan := plan_for(game, ts, troop)
	return not plan.is_empty() and is_same(plan.get("ward", {}), ally)


## Minha posição na fila de atiradores: quantos aliados de alcance da faixa
## estão À MINHA FRENTE. Mesma régua da coluna de melees — quem já ficou pra
## trás não conta pra nada.
static func guard_rank(game: Node2D, ts, troop: Dictionary) -> int:
	return ahead_column(game, ts, troop, true).size()


## Os aliados da MINHA faixa que estão À FRENTE de mim, do mais avançado pro
## mais atrasado. `want_ranged` escolhe a coluna: os atiradores ou os melees.
##
## O "à frente" é o conserto de 2026-09-14 (usuário: "ele tá pegando a
## informação das tropas por quem ele já passou? faça ele ignorar por quem já
## passou por ele"). Contar quem ficou pra trás bagunçava as duas pontas da
## conta: o posto do atirador subia por causa de gente que ele já ultrapassou,
## e a lista de melees oferecia como dono alguém que estava atrás — o par
## mudava sozinho a cada morte e nascimento, e o atirador ficava indeciso.
static func ahead_column(game: Node2D, ts, troop: Dictionary, want_ranged: bool) -> Array:
	var team := str(troop.get("team", ""))
	var lane := int(troop.get("lane", -1))
	var forward := 1.0 if team == "blue" else -1.0
	var mine_x := float(troop.get("x", 0.0))
	var list: Array = []
	for other in game.troops:
		if is_same(other, troop):
			continue
		if str(other.get("team", "")) != team or ts._group_count(other) <= 0:
			continue
		if int(other.get("lane", -1)) != lane:
			continue
		if str(other.get("outro", "")) != "" or str(other.get("intro", "")) != "":
			continue
		if not TroopBandLock.same_grid(game, troop, other, ts):
			continue
		# Só quem está à frente no rumo da marcha. `AHEAD_EPSILON` evita que
		# dois corpos na mesma coluna fiquem cada um "à frente do outro" e
		# troquem de posto a cada quadro por causa de meio pixel.
		if (float(other.get("x", 0.0)) - mine_x) * forward <= AHEAD_EPSILON:
			continue
		var slot := str(ts._troop_slot_of_type(str(other.get("type", ""))))
		if want_ranged:
			if slot != RANGED_SLOT:
				continue
		elif not (slot in TroopPathing.MELEE_SLOTS):
			continue
		list.append(other)
	# "Avançado" é no rumo da marcha do time: o azul soma x, o vermelho subtrai.
	list.sort_custom(func(first, second): return float(first.x) * forward > float(second.x) * forward)
	return list

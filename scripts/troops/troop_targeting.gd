extends RefCounted
class_name TroopTargeting
## troop_targeting.gd — a MIRA da tropa (quebra de troop_combat.gd,
## 2026-09-09). Quem escolhe EM QUEM bater: o alvo provocado, o inimigo mais
## perto/mais longe dentro do alcance, o parceiro de decapitação, o alvo ainda
## não queimado, o alvo travado do quadro anterior, quem está bloqueando a
## passagem, e as listas de aliados à frente / mais ferido pra habilidade de
## ver docs/notas/troops__troop_targeting.md#cabecalho
const WinRush = preload("res://scripts/troops/troop_win_rush.gd")
var game: Node2D
var ts: TroopSystem
var core: TroopCombat
## A seleção da vaga 1x1 não precisa ser refeita a cada render frame. Alvos
## ainda são validados por frame (vivos, regra de lane/grid e alcance); a vaga
## é revalidada no início de cada golpe. A busca por alvo melhor roda a 10 Hz.
const TARGET_RESCAN_SECONDS := 0.1
const TARGET_EMPTY_RESCAN_SECONDS := 0.3
var _blue_indices: Array[int] = []
var _red_indices: Array[int] = []
var _indices_ready := false
var _indices_size := -1
var _grid_indices: Array[int] = []
## A mesma tropa/inimigo é consultada duas vezes quando a mira tenta taunt e
## depois nearest (e novamente no fallback de burn). A vaga não muda durante o
## passo de combate, então memoizar o par elimina essas repetições sem carregar
## estado para o próximo frame.
var _slot_available_cache: Dictionary = {}

func _init(match_node: Node2D, troop_system: TroopSystem, troop_combat: TroopCombat) -> void:
	game = match_node
	ts = troop_system
	core = troop_combat


## Todas as buscas abaixo só podem acertar o outro time. Montar estas duas
## listas uma vez por quadro elimina metade das visitas nas buscas de alvo,
## sem cachear distância/alcance nem mudar a decisão do combate.
func begin_frame() -> void:
	# Caches por quadro de grid e escolta ficam velhos junto com estes índices.
	TroopBandLock.begin_frame()
	TroopEscort.begin_frame()
	TroopNeighbors.begin_frame()
	_blue_indices.clear()
	_red_indices.clear()
	_slot_available_cache.clear()
	_grid_indices.clear()
	if bool(game.wide_central_lane):
		_grid_indices.resize(game.troops.size())
		for index in game.troops.size():
			_grid_indices[index] = TroopBandLock.grid_index(game, game.troops[index], ts)
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		if str(troop.get("team", "")) == "blue":
			_blue_indices.append(index)
		else:
			_red_indices.append(index)
	_indices_ready = true
	_indices_size = game.troops.size()


## Depois que a marcha troca a lista de sobreviventes, qualquer consulta fora
## do passo de combate deve remontar os índices, para nunca guardar posições
## de um array antigo.
func invalidate() -> void:
	_indices_ready = false
	_indices_size = -1


func _enemy_indices_for(troop: Dictionary) -> Array[int]:
	# A rede troca game.troops inteiro entre um quadro e outro (net_match:
	# `game.troops = new_list`) e nascimento/morte mexem no tamanho no meio do
	# passo: se o tamanho mudou, o índice guardado aponta pro array antigo.
	if not _indices_ready or _indices_size != game.troops.size():
		begin_frame()
	return _red_indices if str(troop.get("team", "")) == "blue" else _blue_indices

## Uma vaga por papel dentro da mesma grid: a linha de frente tem uma vaga
## direta e `alcance` tem uma vaga de apoio. A tropa de tras nao pode iniciar
## um segundo golpe no mesmo alvo enquanto a primeira do seu papel ocupa a
## luta; ela continua marchando e passa reto.
func _combat_slot_available(troop: Dictionary, enemy: Dictionary, troop_index: int = -1, enemy_index: int = -1) -> bool:
	var cache_key: int = -1
	if troop_index >= 0 and enemy_index >= 0:
		cache_key = troop_index * maxi(game.troops.size(), 1) + enemy_index
		if _slot_available_cache.has(cache_key):
			return bool(_slot_available_cache[cache_key])
	if _owns_combat_target_lock(troop, enemy):
		return true
	var capacity := TroopBandDodge.TUNING.engage_slots + (1 if bool(troop.get("variant_dobra_briga", false)) else 0)
	var available: bool = not TroopBandDodge._slot_taken(game, ts, troop, enemy, capacity, _grid_indices, enemy_index)
	if cache_key >= 0:
		_slot_available_cache[cache_key] = available
	return available

func _remember_target_scan(troop: Dictionary, target_index: int) -> int:
	if target_index >= 0:
		troop.erase("_target_no_enemy_until")
		troop["_target_decision_enemy"] = game.troops[target_index]
		troop["_target_decision_index"] = target_index
		troop["_target_decision_ranged_priority"] = _is_ranged_attacker_targeting(troop, game.troops[target_index])
		troop["_target_decision_next_scan_at"] = _next_target_scan_at(troop)
		return target_index
	troop.erase("_target_decision_enemy")
	troop.erase("_target_decision_index")
	troop.erase("_target_decision_ranged_priority")
	troop.erase("_target_decision_next_scan_at")
	# Sem alvo, preserva a janela mais larga já existente: tropas distantes não
	# precisam refazer a busca a cada 100 ms.
	var now: float = float(game.animation_clock)
	troop["_target_no_enemy_until"] = TroopAttackStagger.next_scan_at(now, troop, TARGET_EMPTY_RESCAN_SECONDS, "target_empty")
	return -1


func _next_target_scan_at(troop: Dictionary) -> float:
	var now: float = float(game.animation_clock)
	return TroopAttackStagger.next_scan_at(now, troop, TARGET_RESCAN_SECONDS, "target")


func _cached_target_index(troop: Dictionary) -> int:
	var cached_variant: Variant = troop.get("_target_decision_enemy", {})
	if not cached_variant is Dictionary or cached_variant.is_empty():
		return -1
	var cached_enemy: Dictionary = cached_variant
	var target_index: int = int(troop.get("_target_decision_index", -1))
	if target_index < 0 or target_index >= game.troops.size() or not is_same(game.troops[target_index], cached_enemy):
		target_index = -1
		for candidate_index in game.troops.size():
			if is_same(game.troops[candidate_index], cached_enemy):
				target_index = candidate_index
				break
	if target_index < 0:
		return -1
	# Se a escolha veio de "esse arqueiro está mirando em mim", essa prioridade
	# cai no mesmo instante em que o alvo dele muda; não segure a mira antiga.
	if bool(troop.get("_target_decision_ranged_priority", false)) and not _is_ranged_attacker_targeting(troop, cached_enemy):
		return -1
	if core.numbers._group_count(cached_enemy) <= 0 or not core.reach._direct_troop_combat_allowed(troop, cached_enemy):
		return -1
	var reach: float = core.reach._troop_attack_reach(troop)
	if core.reach._out_of_reach_x(troop, cached_enemy, reach) or core.reach._combat_distance(troop, cached_enemy) > reach:
		return -1
	if bool(core.numbers._troop_stats(troop).get("burn_ignite_only", false)) and core.status._has_status(cached_enemy, core.BURN_STATUS):
		return -1
	troop["_target_decision_index"] = target_index
	return target_index


func _selected_target_slot_available(source_index: int, target_index: int) -> bool:
	if source_index < 0 or source_index >= game.troops.size() or target_index < 0 or target_index >= game.troops.size():
		return false
	return _combat_slot_available(game.troops[source_index], game.troops[target_index], source_index, target_index)


func _forget_target_decision(troop: Dictionary) -> void:
	troop.erase("_target_decision_enemy")
	troop.erase("_target_decision_index")
	troop.erase("_target_decision_ranged_priority")
	troop.erase("_target_decision_next_scan_at")


## Quem ocupa a vaga de alcance fica com ela ate a morte ou ate se afastar de
## verdade. A distancia entre sprites oscila alguns pixels enquanto se alinham;
## usa-la para trocar dono a cada frame faz a fila inteira entrar na mesma luta.
func _uses_persistent_combat_lock(troop: Dictionary) -> bool:
	var slot := core._troop_slot_of_type(str(troop.get("type", "")))
	return slot == "alcance" or (slot == "melee_base" and TroopBandDodge.active(game, troop))


func _owns_combat_target_lock(troop: Dictionary, enemy: Dictionary) -> bool:
	var locked: Variant = troop.get("combat_target_lock", {})
	return locked is Dictionary and not locked.is_empty() and is_same(locked, enemy)


func _combat_target_lock_index(troop: Dictionary) -> int:
	if not _uses_persistent_combat_lock(troop):
		troop.erase("combat_target_lock")
		troop.erase("combat_target_lock_index")
		return -1
	var locked: Variant = troop.get("combat_target_lock", {})
	if not locked is Dictionary or locked.is_empty():
		troop.erase("combat_target_lock")
		troop.erase("combat_target_lock_index")
		return -1
	if core.numbers._group_count(locked) <= 0 or not core.reach._direct_troop_combat_allowed(troop, locked):
		troop.erase("combat_target_lock")
		troop.erase("combat_target_lock_index")
		return -1
	var release_reach: float = core.reach._troop_attack_reach(troop) + core.MELEE_IMPACT_REACH_GRACE
	if core.reach._combat_distance(troop, locked) > release_reach:
		troop.erase("combat_target_lock")
		troop.erase("combat_target_lock_index")
		return -1
	# Índice guardado evita procurar o mesmo dicionário em game.troops todo
	# frame. Se uma morte/entrada deslocar a lista, só então fazemos a busca e
	# atualizamos o índice para os próximos frames.
	var cached_index := int(troop.get("combat_target_lock_index", -1))
	if cached_index >= 0 and cached_index < game.troops.size() and is_same(game.troops[cached_index], locked):
		return cached_index
	for other_index in game.troops.size():
		if is_same(game.troops[other_index], locked):
			troop["combat_target_lock_index"] = other_index
			return other_index
	troop.erase("combat_target_lock")
	troop.erase("combat_target_lock_index")
	return -1


func _claim_combat_target(troop: Dictionary, enemy_index: int) -> int:
	if enemy_index < 0 or enemy_index >= game.troops.size():
		return -1
	if _uses_persistent_combat_lock(troop):
		troop["combat_target_lock"] = game.troops[enemy_index]
		troop["combat_target_lock_index"] = enemy_index
	return enemy_index


## O melee que virou alvo de um ataque à distância pode responder ao arqueiro.
## A informação já existe no lock do próprio atacante: consultar esse campo
## dentro da busca normal evita uma segunda varredura de tropas por quadro.
func _is_ranged_attacker_targeting(troop: Dictionary, enemy: Dictionary) -> bool:
	if not core.reach._is_ranged_troop(enemy):
		return false
	var locked_target: Variant = enemy.get("combat_target_lock", {})
	return locked_target is Dictionary and not locked_target.is_empty() and is_same(locked_target, troop)

## Isca (ver "taunt"/"taunt_radius" em troop_registry.gd — Corpo do Vampiro…
## ver docs/notas/troops__troop_targeting.md#taunt-target-in-reach
func _taunt_target_in_reach(index: int) -> int:
	var troop: Dictionary = game.troops[index]
	var reach := core.reach._troop_attack_reach(troop)
	var taunt_index := -1
	var taunt_distance := INF
	for other_index in _enemy_indices_for(troop):
		var other: Dictionary = game.troops[other_index]
		# PENEIRA BARATA PRIMEIRO (2026-09-17): `_direct_troop_combat_allowed`
		# custa ~2 µs (é ela que mede lane+grid) e rodava pros 40 inimigos antes
		# da comparação de x, que custa ~0,1 µs e derruba quase todos. Os dois
		# filtros são puros e independentes: mesma resposta, mesma ordem.
		if core.numbers._group_count(other) <= 0 or other.team == troop.team or core.reach._out_of_reach_x(troop, other, reach):
			continue
		if not core.reach._direct_troop_combat_allowed(troop, other):
			continue
		var td := core.reach._combat_distance(troop, other)
		if td > reach or not bool(core.numbers._troop_stats(other).get("taunt", false)):
			continue
		if not _combat_slot_available(troop, other, index, other_index):
			continue
		if td < taunt_distance:
			taunt_index = other_index
			taunt_distance = td
	return taunt_index

func _nearest_enemy_in_attack_range(index: int) -> int:
	if index < 0 or index >= game.troops.size():
		return -1
	var troop: Dictionary = game.troops[index]
	var reach := core.reach._troop_attack_reach(troop)
	var taunt_index := _taunt_target_in_reach(index)
	if taunt_index >= 0:
		return taunt_index
	var nearest_index := -1
	var nearest_distance := INF
	for other_index in _enemy_indices_for(troop):
		var other: Dictionary = game.troops[other_index]
		# PENEIRA BARATA PRIMEIRO (2026-09-17): `_direct_troop_combat_allowed`
		# custa ~2 µs (é ela que mede lane+grid) e rodava pros 40 inimigos antes
		# da comparação de x, que custa ~0,1 µs e derruba quase todos. Os dois
		# filtros são puros e independentes: mesma resposta, mesma ordem.
		if core.numbers._group_count(other) <= 0 or other.team == troop.team or core.reach._out_of_reach_x(troop, other, reach):
			continue
		if not core.reach._direct_troop_combat_allowed(troop, other):
			continue
		var distance := core.reach._combat_distance(troop, other)
		if distance > reach or not _combat_slot_available(troop, other, index, other_index):
			continue
		if _is_ranged_attacker_targeting(troop, other):
			return other_index
		if distance < nearest_distance:
			nearest_index = other_index
			nearest_distance = distance
	return nearest_index

## Igual a _nearest_enemy_in_attack_range, mas escolhe o inimigo MAIS LONGE dentro do…
## ver docs/notas/troops__troop_targeting.md#farthest-enemy-in-attack-range
func _farthest_enemy_in_attack_range(index: int) -> int:
	if index < 0 or index >= game.troops.size():
		return -1
	var troop: Dictionary = game.troops[index]
	var reach := core.reach._troop_attack_reach(troop)
	var taunt_index := _taunt_target_in_reach(index)
	if taunt_index >= 0:
		return taunt_index
	var farthest_index := -1
	var farthest_distance := -1.0
	for other_index in _enemy_indices_for(troop):
		var other: Dictionary = game.troops[other_index]
		# PENEIRA BARATA PRIMEIRO (2026-09-17): `_direct_troop_combat_allowed`
		# custa ~2 µs (é ela que mede lane+grid) e rodava pros 40 inimigos antes
		# da comparação de x, que custa ~0,1 µs e derruba quase todos. Os dois
		# filtros são puros e independentes: mesma resposta, mesma ordem.
		if core.numbers._group_count(other) <= 0 or other.team == troop.team or core.reach._out_of_reach_x(troop, other, reach):
			continue
		if not core.reach._direct_troop_combat_allowed(troop, other):
			continue
		var distance := core.reach._combat_distance(troop, other)
		if distance > reach or not _combat_slot_available(troop, other, index, other_index):
			continue
		if _is_ranged_attacker_targeting(troop, other):
			return other_index
		if distance > farthest_distance:
			farthest_index = other_index
			farthest_distance = distance
	return farthest_index

## Acha o "outro lado" da Decapitação do Vampiro: dado a cabeça ou o corpo,
## devolve o parceiro vivo do tipo pedido com o mesmo "decap_id". {} se não
## houver (o outro já caiu). Ver _decapitate_vampire em troop_abilities.gd.
func _decap_partner(troop: Dictionary, partner_type: String) -> Dictionary:
	var id: int = int(troop.get("decap_id", 0))
	if id == 0:
		return {}
	for other in game.troops:
		if str(other.get("type", "")) == partner_type and int(other.get("decap_id", 0)) == id and core.numbers._group_count(other) > 0:
			return other
	return {}

## Igual a _nearest_enemy_in_attack_range, mas pra quem é "ignite_only" (ver…
## ver docs/notas/troops__troop_targeting.md#nearest-unburned-enemy-in-attack-range
func _nearest_unburned_enemy_in_attack_range(index: int) -> int:
	if index < 0 or index >= game.troops.size():
		return -1
	var troop: Dictionary = game.troops[index]
	# Alcance calculado UMA vez (2026-09-07): era refeito a cada volta do laço,
	# dentro do próprio `if`. Mesmo valor, mesma decisão.
	var reach := core.reach._troop_attack_reach(troop)
	var nearest_index := -1
	var nearest_distance := INF
	for other_index in _enemy_indices_for(troop):
		var other: Dictionary = game.troops[other_index]
		# PENEIRA BARATA PRIMEIRO (2026-09-17): `_direct_troop_combat_allowed`
		# custa ~2 µs (é ela que mede lane+grid) e rodava pros 40 inimigos antes
		# da comparação de x, que custa ~0,1 µs e derruba quase todos. Os dois
		# filtros são puros e independentes: mesma resposta, mesma ordem.
		if core.numbers._group_count(other) <= 0 or other.team == troop.team or core.reach._out_of_reach_x(troop, other, reach):
			continue
		if not core.reach._direct_troop_combat_allowed(troop, other):
			continue
		var distance := core.reach._combat_distance(troop, other)
		if distance > reach:
			continue
		if core.status._has_status(other, core.BURN_STATUS):
			continue
		if not _combat_slot_available(troop, other, index, other_index):
			continue
		if _is_ranged_attacker_targeting(troop, other):
			return other_index
		if distance < nearest_distance:
			nearest_index = other_index
			nearest_distance = distance
	if nearest_index >= 0:
		return nearest_index
	return _nearest_enemy_in_attack_range(index)

## Quem este grupo vai golpear AGORA.
## ver docs/notas/troops__troop_targeting.md#attack-target-index
func _attack_target_index(index: int) -> int:
	if index < 0 or index >= game.troops.size():
		return -1
	var troop: Dictionary = game.troops[index]
	# ARRANCADA: correndo não bate (anda OU bate, nunca os dois). ver troop_win_rush.gd
	if WinRush.skips_fights(troop, float(game.animation_clock)):
		return -1
	var locked_index: int = _combat_target_lock_index(troop)
	if locked_index >= 0:
		return locked_index
	# O guarda chega ao posto antes de parar para atirar. Quando não há melee
	# para escoltar, o alcance volta ao comportamento normal e pode atirar.
	if TroopEscort.active(game, ts, troop):
		if TroopEscort.stance(game, ts, troop) == TroopEscort.Stance.FOLLOW:
			return -1
	# CONTORNANDO (ver TroopBandDodge): a vaga de briga é de outro. Tropas
	# corpo a corpo continuam sem mirar enquanto ajustam a altura, mas a tropa
	# de DISTÂNCIA precisa continuar atirando durante o desvio — especialmente
	# o Vigia Cruzado, cujo valor é justamente cobrir a outra faixa. O movimento
	# continua sendo conduzido por TroopBandDodge. Um melee não pode, porém,
	# perder o primeiro golpe do próprio par por causa do desvio anterior ou da
	# janela curta que espaça buscas sem alvo.
	var melee_target_suppressed: bool = not core.reach._is_ranged_troop(troop) \
		and (TroopBandDodge.dodging(troop) or game.animation_clock < float(troop.get("_target_no_enemy_until", -1.0)))
	if melee_target_suppressed:
		var paired_index: int = _paired_target_index_in_attack_range(index, troop)
		if paired_index >= 0:
			return _remember_target_scan(troop, _claim_combat_target(troop, paired_index))
		if TroopBandDodge.dodging(troop):
			return -1
	if game.animation_clock < float(troop.get("_target_decision_next_scan_at", -1.0)):
		var cached_target_index: int = _cached_target_index(troop)
		if cached_target_index >= 0:
			return cached_target_index
		# O alvo saiu do alcance, morreu ou perdeu sua vaga: escolhe outro agora,
		# sem esperar a janela de 100 ms.
		troop.erase("_target_decision_enemy")
		troop.erase("_target_decision_index")
		troop.erase("_target_decision_ranged_priority")
		troop.erase("_target_decision_next_scan_at")
	if game.animation_clock < float(troop.get("_target_no_enemy_until", -1.0)):
		return -1
	if str(troop.get("variant_target_mode", "")) == "threat":
		return _remember_target_scan(troop, _claim_combat_target(troop, _highest_threat_enemy_in_attack_range(index)))
	# Mira "mais LONGE no alcance" em vez do mais perto (ver
	# _farthest_enemy_in_attack_range). Nenhuma variante usa hoje — a ATOLEIRO,
	# que era a dona disso, saiu em 2026-09-18; o caminho fica porque é o
	# encaixe genérico de "target_mode" da variante.
	if str(troop.get("variant_target_mode", "")) == "farthest":
		return _remember_target_scan(troop, _claim_combat_target(troop, _farthest_enemy_in_attack_range(index)))
	if bool(core.numbers._troop_stats(troop).get("burn_ignite_only", false)):
		return _remember_target_scan(troop, _claim_combat_target(troop, _nearest_unburned_enemy_in_attack_range(index)))
	return _remember_target_scan(troop, _claim_combat_target(troop, _nearest_enemy_in_attack_range(index)))


## O desvio pode sobreviver até a próxima atualização de movimento depois que
## o pareamento fecha a luta, e a janela sem alvo não pode adiar o primeiro
## golpe do par. Nessas condições, permite atacar só o próprio par e só dentro
## do alcance real; fora delas, preserva o comportamento normal.
## ver docs/notas/troops__troop_targeting.md#paired-target-during-dodge
func _paired_target_index_in_attack_range(troop_index: int, troop: Dictionary) -> int:
	if not ts.pairing.active():
		return -1
	var mate: Dictionary = ts.pairing.partner(troop)
	if mate.is_empty() or core.numbers._group_count(mate) <= 0:
		return -1
	if bool(core.numbers._troop_stats(troop).get("burn_ignite_only", false)) \
			and core.status._has_status(mate, core.BURN_STATUS):
		return -1
	var reach: float = core.reach._troop_attack_reach(troop)
	if not core.reach._direct_troop_combat_allowed(troop, mate) \
			or core.reach._out_of_reach_x(troop, mate, reach) \
			or core.reach._combat_distance(troop, mate) > reach:
		return -1
	var mate_index := -1
	var cached_enemy: Variant = troop.get("_target_decision_enemy", {})
	if cached_enemy is Dictionary and is_same(cached_enemy, mate):
		mate_index = _cached_target_index(troop)
	if mate_index < 0:
		for enemy_index in _enemy_indices_for(troop):
			if is_same(game.troops[enemy_index], mate):
				mate_index = enemy_index
				break
	if mate_index < 0 or not _combat_slot_available(troop, mate, troop_index, mate_index):
		return -1
	return mate_index


func _highest_threat_enemy_in_attack_range(index: int) -> int:
	if index < 0 or index >= game.troops.size():
		return -1
	var troop: Dictionary = game.troops[index]
	var reach := core.reach._troop_attack_reach(troop)
	var best_index := -1
	var best_score := -INF
	for other_index in _enemy_indices_for(troop):
		var other: Dictionary = game.troops[other_index]
		# Peneira barata de x antes da régua de lane/grid (ver a nota de 17/09 acima).
		if core.numbers._group_count(other) <= 0 or core.reach._out_of_reach_x(troop, other, reach):
			continue
		if not core.reach._direct_troop_combat_allowed(troop, other):
			continue
		if core.reach._combat_distance(troop, other) > reach:
			continue
		if not _combat_slot_available(troop, other, index, other_index):
			continue
		if _is_ranged_attacker_targeting(troop, other):
			return other_index
		var slot := core._troop_slot_of_type(str(other.get("type", "")))
		var slot_priority: float = float({"especial": 4.0, "melee_especial": 3.0, "alcance": 2.0, "melee_base": 1.0}.get(slot, 1.0))
		var forward := 1.0 if other.team == "blue" else -1.0
		var score: float = slot_priority * 1000.0 + float(core.numbers._group_total_hp(other)) + float(other.x) * forward * 2.0
		if score > best_score:
			best_score = score
			best_index = other_index
	return best_index


## Alvo do Vigia Cruzado: só a habilidade atravessa para a faixa oposta do
## campo largo; o ataque normal continua obedecendo ao mesmo-grid.
func _cross_lane_target(troop: Dictionary) -> Dictionary:
	if not bool(game.wide_central_lane) or not bool(troop.get("variant_cross_lane_support", false)):
		return {}
	var own_grid := TroopBandLock.grid_index(game, troop, ts)
	# O disparo de apoio atravessa a separação entre grids, mas não o mapa
	# inteiro: limita a distância horizontal ao alcance normal da tropa.
	var reach := core.reach._troop_attack_reach(troop)
	var best: Dictionary = {}
	var best_score := -INF
	for other in game.troops:
		if other.team == troop.team or core.numbers._group_count(other) <= 0:
			continue
		if int(other.get("lane", -1)) != int(troop.get("lane", -1)):
			continue
		if TroopBandLock.grid_index(game, other, ts) == own_grid:
			continue
		if core.reach._out_of_reach_x(troop, other, reach):
			continue
		var forward := 1.0 if other.team == "blue" else -1.0
		var progress := float(other.x) * forward
		var score := float(core.numbers._group_total_hp(other)) + progress * 2.0
		if score > best_score:
			best_score = score
			best = other
	return best

## Índice em game.troops do alvo TRAVADO no início do golpe desta tropa (ver…
## ver docs/notas/troops__troop_targeting.md#locked-enemy-index
func _locked_enemy_index(troop: Dictionary) -> int:
	var locked: Dictionary = troop.get("attack_locked_enemy", {})
	if locked.is_empty() or core.numbers._group_count(locked) <= 0 or not core.reach._direct_troop_combat_allowed(troop, locked):
		return -1
	# O golpe ja foi reservado quando attack_locked_enemy foi gravado. A vaga
	# nao pode ser tomada por uma tropa que se aproximou alguns pixels depois;
	# caso contrario o proprio golpe perderia o alvo no frame do impacto.
	if core.reach._combat_distance(troop, locked) > core.reach._troop_attack_reach(troop) + core.MELEE_IMPACT_REACH_GRACE:
		return -1
	for other_index in game.troops.size():
		if is_same(game.troops[other_index], locked):
			return other_index
	return -1

## O inimigo específico que está bloqueando esta tropa agora (mesma regra de
## _troop_is_blocked, mas devolve o Dictionary em vez de só bool) — usado pra
## escolher o alvo de uma rota de reposicionamento (ver TroopBandDodge).
func _blocking_enemy(troop: Dictionary) -> Dictionary:
	var range_limit := core.reach._troop_range(troop)
	for other_index in _enemy_indices_for(troop):
		var other: Dictionary = game.troops[other_index]
		if core.numbers._group_count(other) > 0 and other.team != troop.team and core.reach._direct_troop_combat_allowed(troop, other) and not core.reach._out_of_reach_x(troop, other, range_limit) and core.reach._combat_distance(troop, other) <= range_limit:
			return other
	return {}

## O inimigo vivo mais PERTO dentro de `max_distance`, ou {} se não tem ninguém.
## ver docs/notas/troops__troop_targeting.md#nearest-enemy-within
func _nearest_enemy_within(troop: Dictionary, max_distance: float) -> Dictionary:
	var best := {}
	var best_distance := INF
	for other_index in _enemy_indices_for(troop):
		var other: Dictionary = game.troops[other_index]
		# Peneira barata de x antes da régua de lane/grid (ver a nota de 17/09 acima).
		if core.numbers._group_count(other) <= 0 or other.team == troop.team or core.reach._out_of_reach_x(troop, other, max_distance):
			continue
		if not core.reach._direct_troop_combat_allowed(troop, other):
			continue
		var distance := core.reach._combat_distance(troop, other)
		if distance <= max_distance and distance < best_distance:
			best_distance = distance
			best = other
	return best

## Aliado mais próximo na mesma lane que já esteja "à frente" (mais perto do lado…
## ver docs/notas/troops__troop_targeting.md#ally-ahead
func _ally_ahead(troop: Dictionary) -> Dictionary:
	var forward_sign := 1.0 if troop.team == "blue" else -1.0
	var best: Dictionary = {}
	var best_distance := INF
	for other in game.troops:
		if other == troop or core.numbers._group_count(other) <= 0:
			continue
		if other.team != troop.team or not core.reach._same_lane(troop, other):
			continue
		var distance_ahead := (float(other.x) - float(troop.x)) * forward_sign
		if distance_ahead <= 0.0:
			continue
		if distance_ahead < best_distance:
			best_distance = distance_ahead
			best = other
	return best

## Até `limit` aliados à frente de `troop` na mesma lane, do mais perto pro
## mais longe (mesma regra do _ally_ahead, versão em lista). Usado pela
## Cobra do Vampiro nível 3, que cura 3 aliados diferentes na volta.
func _allies_ahead(troop: Dictionary, limit: int = 3) -> Array:
	var forward_sign := 1.0 if troop.team == "blue" else -1.0
	var ranked: Array = []
	for other in game.troops:
		if other == troop or core.numbers._group_count(other) <= 0:
			continue
		if other.team != troop.team or not core.reach._same_lane(troop, other):
			continue
		var distance_ahead := (float(other.x) - float(troop.x)) * forward_sign
		if distance_ahead <= 0.0:
			continue
		ranked.append([distance_ahead, other])
	ranked.sort_custom(func(a, b): return a[0] < b[0])
	var result: Array = []
	for entry in ranked:
		if result.size() >= limit:
			break
		result.append(entry[1])
	return result

## Dentro de `groups`, o que está com mais vida FALTANDO. Usado pra jogar as
## curas que "sobram" da Cobra do Vampiro nível 3 quando há menos de 3
## aliados à frente.
func _most_wounded(groups: Array) -> Dictionary:
	var worst: Dictionary = {}
	var worst_missing := -1
	for group in groups:
		var missing: int = core.numbers._troop_max_hp(group) - int(group.get("hp", 0))
		if missing > worst_missing:
			worst_missing = missing
			worst = group
	return worst

## Até `max_count` índices em game.troops inimigos a `troop` dentro do
## alcance dele, dos mais perto pros mais longe (ver "chuva" do Míssil
## Arcano em troop_abilities.gd).
func _nearest_enemy_indices_in_range(troop: Dictionary, max_count: int) -> Array[int]:
	var candidates: Array = []
	var atk_range := core.reach._troop_range(troop)
	for other_index in _enemy_indices_for(troop):
		var other: Dictionary = game.troops[other_index]
		# Mesmo quando esta busca alimenta uma habilidade de vários disparos,
		# cada disparo continua sendo um ataque direto da tropa: nunca pesca a
		# metade oposta só porque está perto no eixo X.
		# `_combat_distance` nunca é menor que |dx|, então cortar por |dx| aqui
		# descarta exatamente quem o teste de `atk_range` descartaria depois.
		if core.numbers._group_count(other) <= 0 or other.team == troop.team or core.reach._out_of_reach_x(troop, other, atk_range):
			continue
		if not core.reach._direct_troop_combat_allowed(troop, other):
			continue
		var distance := core.reach._combat_distance(troop, other)
		if distance <= atk_range:
			candidates.append([distance, other_index])
	candidates.sort_custom(func(a, b): return a[0] < b[0])
	var result: Array[int] = []
	for i in mini(max_count, candidates.size()):
		result.append(int(candidates[i][1]))
	return result

## Índice do inimigo mais perto de `source` (só precisa de x/lane/team — aceita tanto…
## ver docs/notas/troops__troop_targeting.md#nearest-enemy-index-at
func _nearest_enemy_index_at(source: Dictionary, atk_range: float) -> int:
	var nearest_index := -1
	var nearest_distance := INF
	for other_index in _enemy_indices_for(source):
		var other: Dictionary = game.troops[other_index]
		# Mesma regra da busca acima: |dx| é piso da distância.
		if core.numbers._group_count(other) <= 0 or other.team == source.team or core.reach._out_of_reach_x(source, other, atk_range):
			continue
		if not core.reach._direct_troop_combat_allowed(source, other):
			continue
		var distance := core.reach._combat_distance(source, other)
		if distance <= atk_range and distance < nearest_distance:
			nearest_index = other_index
			nearest_distance = distance
	return nearest_index

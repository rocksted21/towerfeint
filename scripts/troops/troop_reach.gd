extends RefCounted
class_name TroopReach
## troop_reach.gd — o ALCANCE e o ENGAJAMENTO (quebra de troop_combat.gd,
## 2026-09-09). As perguntas de distância que a mira faz antes de escolher
## alvo: a formação quebrou? a tropa está travada? divide faixa de combate com
## o inimigo? está na mesma lane? passou do alcance no eixo x? qual o alcance
## de ataque desta tropa, e ela é de longe ou de linha de frente?
## ver docs/notas/troops__troop_reach.md#cabecalho

## Alcance (em GRIDS) de toda tropa do slot ALCANCE — o antigo alcance da
## variante ATOLEIRO virou a raiz do arquétipo em 2026-09-18. Cada tropa ainda
## traz o "range" dela no troop_registry.gd (a distância de corpo a corpo, o
## bumerangue do Vampiro…); este piso só vale pro slot de distância.
const RANGED_SLOT_RANGE := 4.0

var game: Node2D
var ts: TroopSystem
var core: TroopCombat
const ENGAGEMENT_RESCAN_SECONDS := 0.1

## No campo largo, combate direto exige o mesmo grid/faixa visual para todos
## os arquétipos. Melee pode alinhar mais cedo com um inimigo do PRÓPRIO grid
## (ver MELEE_ATTRACTION_RANGE em troop_pathing.gd), sem antecipar animação,
## alcance de golpe ou dano.
func _init(match_node: Node2D, troop_system: TroopSystem, troop_combat: TroopCombat) -> void:
	game = match_node
	ts = troop_system
	core = troop_combat

## "formation_broken" (estado legado de formação — ver…
## ver docs/notas/troops__troop_reach.md#formation-is-broken
func _formation_is_broken(troop: Dictionary) -> bool:
	return game.animation_clock < float(troop.get("formation_broken_until", -1.0))

## Índice do grid/faixa visual mais próximo da tropa no campo largo.
func _march_grid_index(troop: Dictionary) -> int:
	return TroopBandLock.grid_index(game, troop, ts)

## O filtro central exige mesma lane e, no campo largo, o mesmo grid. O especial
## ainda só mira para a frente: uma unidade atrás do próprio núcleo nunca puxa
## um inimigo de volta pela rota.
## Nao alterar `_same_lane`, porque ele tambem serve para aliados, flancos e
## efeitos que nao devem ser desligados neste experimento.
func _direct_troop_combat_allowed(first: Dictionary, second: Dictionary) -> bool:
	# HERÓI FAZENDO SKILL (tambor/encanto/chamado/fusão, `hero_skill` em hero_skills.gd) não
	# briga — nasce plantado pra conjurar. Sem isto o inimigo que passa na lane larga engatava
	# nele (2026-09-28, relato do usuário: Zarak "ficava se mexendo" e a fala/raio sumiam no
	# meio da conjuração porque o combate de verdade interrompia o cast).
	if first.has("hero_skill") or second.has("hero_skill"):
		return false
	if not _same_lane(first, second):
		return false
	var first_is_special: bool = core._troop_slot_of_type(str(first.get("type", ""))) == "especial"
	var second_is_special: bool = core._troop_slot_of_type(str(second.get("type", ""))) == "especial"
	if first_is_special and not _special_target_is_forward(first, second):
		return false
	if second_is_special and not _special_target_is_forward(second, first):
		return false
	# `ts` EXPLÍCITO (2026-09-14, queda de FPS): sem ele TroopBandLock cai em
	# `game.get("troop_system")` — busca de propriedade por NOME num Node, duas
	# vezes por par. Esta é a função mais chamada do jogo (todo laço de combate
	# começa aqui), então essa busca acontecia n² vezes por quadro.
	return TroopBandLock.same_grid(game, first, second, ts)


## O especial é uma âncora de combate, não uma armadilha que faz o inimigo
## recuar. Um alvo no sentido oposto da marcha fica fora do combate direto.
func _special_target_is_forward(special: Dictionary, enemy: Dictionary) -> bool:
	var forward := 1.0 if str(special.get("team", "")) == "blue" else -1.0
	var ahead := (float(enemy.get("x", 0.0)) - float(special.get("x", 0.0))) * forward
	return ahead >= -0.05

func _troop_is_blocked(troop: Dictionary) -> bool:
	# Alcance UMA vez, fora do laço (2026-09-07): esta função roda pra cada
	# tropa, todo quadro, e varre todas as outras — era o alcance recalculado
	# n vezes por tropa por quadro.
	var range_limit := _troop_range(troop)
	var capacity := TroopBandDodge.TUNING.engage_slots + (1 if bool(troop.get("variant_dobra_briga", false)) else 0)
	for other in TroopNeighbors.near_x(game, TroopNeighbors.enemy_team(troop), int(troop.get("lane", -1)), float(troop.get("x", 0.0)), range_limit):
		# Só congela a marcha se o alvo do mesmo grid já estiver no alcance real
		# de ataque; a atração antecipada não cria um engajamento entre grids.
		if core.numbers._group_count(other) <= 0 or other.team == troop.team or _out_of_reach_x(troop, other, range_limit):
			continue
		if _direct_troop_combat_allowed(troop, other) and _combat_distance(troop, other) <= range_limit and not TroopBandDodge._slot_taken(game, ts, troop, other, capacity):
			return true
	return false

## Existe ALGUMA tropa de alcance inimiga viva pra caçar (ver "haunting" em…
## ver docs/notas/troops__troop_reach.md#enemy-ranged-troop-exists
func _enemy_ranged_troop_exists(troop: Dictionary) -> bool:
	var now: float = float(game.animation_clock)
	if troop.has("_ranged_exists_cache") and now < float(troop.get("_ranged_exists_next_scan_at", -1.0)):
		return bool(troop["_ranged_exists_cache"])
	var found := false
	for other in game.troops:
		if core.numbers._group_count(other) > 0 and other.team != troop.team and _is_ranged_troop(other) and _direct_troop_combat_allowed(troop, other):
			found = true
			break
	troop["_ranged_exists_cache"] = found
	troop["_ranged_exists_next_scan_at"] = TroopAttackStagger.next_scan_at(now, troop, ENGAGEMENT_RESCAN_SECONDS, "ranged_exists")
	return found

## Mesma lógica de _troop_is_blocked, mas só conta tropa de alcance —
## quem tá "haunting" atravessa qualquer bloqueio de tropa comum e só para
## quando chega perto o bastante do alvo de verdade.
func _is_blocked_by_ranged_enemy(troop: Dictionary) -> bool:
	var now: float = float(game.animation_clock)
	if troop.has("_ranged_blocked_cache") and now < float(troop.get("_ranged_blocked_next_scan_at", -1.0)):
		return bool(troop["_ranged_blocked_cache"])
	var range_limit := _troop_range(troop)
	var blocked := false
	for other in TroopNeighbors.near_x(game, TroopNeighbors.enemy_team(troop), int(troop.get("lane", -1)), float(troop.get("x", 0.0)), range_limit):
		if core.numbers._group_count(other) <= 0 or other.team == troop.team or not _is_ranged_troop(other) or _out_of_reach_x(troop, other, range_limit):
			continue
		if _direct_troop_combat_allowed(troop, other) and _combat_distance(troop, other) <= range_limit:
			blocked = true
			break
	troop["_ranged_blocked_cache"] = blocked
	troop["_ranged_blocked_next_scan_at"] = TroopAttackStagger.next_scan_at(now, troop, ENGAGEMENT_RESCAN_SECONDS, "ranged_blocked")
	return blocked

func _shares_combat_band(first: Dictionary, second: Dictionary) -> bool:
	return abs(int(first.lane) - int(second.lane)) <= 1

## Engajamento direto (mirar, bloquear marcha, formar zona de combate) agora exige a…
## ver docs/notas/troops__troop_reach.md#same-lane
func _same_lane(first: Dictionary, second: Dictionary) -> bool:
	return int(first.lane) == int(second.lane)

## Altura REAL da tropa em fileiras.
## ver docs/notas/troops__troop_reach.md#is-engaged
func _is_engaged(troop: Dictionary) -> bool:
	var now: float = float(game.animation_clock)
	if troop.has("_engaged_cache") and now < float(troop.get("_engaged_next_scan_at", -1.0)):
		return bool(troop["_engaged_cache"])
	# Estar dentro do raio nao basta para ser uma tropa ENGAGED: a unidade tambem
	# precisa ser dona da vaga do proprio papel. Antes deste filtro, a tropa de
	# tras ficava marcada como engaged=true mesmo sem ter alvo e o movimento a
	# tratava como parte da briga, criando o engarrafamento visual.
	var reach := _troop_attack_reach(troop)
	var engaged := false
	for other in TroopNeighbors.near_x(game, TroopNeighbors.enemy_team(troop), int(troop.get("lane", -1)), float(troop.get("x", 0.0)), reach):
		if other.team == troop.team or core.numbers._group_count(other) <= 0:
			continue
		if _out_of_reach_x(troop, other, reach):
			continue
		if _direct_troop_combat_allowed(troop, other) and _combat_distance(troop, other) <= reach:
			var capacity := TroopBandDodge.TUNING.engage_slots + (1 if bool(troop.get("variant_dobra_briga", false)) else 0)
			if TroopBandDodge._slot_taken(game, core.ts, troop, other, capacity):
				continue
			engaged = true
			break
	troop["_engaged_cache"] = engaged
	troop["_engaged_next_scan_at"] = TroopAttackStagger.next_scan_at(now, troop, ENGAGEMENT_RESCAN_SECONDS, "engaged")
	return engaged


## Alcance bruto, sem a regra de vaga 1x1. Usado apenas pela contagem da vaga
## para evitar recursao: _is_engaged -> _slot_taken -> aliado engajado.
func _is_engaged_raw(troop: Dictionary) -> bool:
	var reach := _troop_attack_reach(troop)
	for other in TroopNeighbors.near_x(game, TroopNeighbors.enemy_team(troop), int(troop.get("lane", -1)), float(troop.get("x", 0.0)), reach):
		if other.team == troop.team or core.numbers._group_count(other) <= 0:
			continue
		if _out_of_reach_x(troop, other, reach):
			continue
		if _direct_troop_combat_allowed(troop, other) and _combat_distance(troop, other) <= reach:
			return true
	return false

func _troop_row(troop: Dictionary) -> float:
	return float(game._troop_visual_row(troop))

## Distancia de combate agora e EUCLIDIANA de verdade, nos dois eixos (2026-08-29…
## ver docs/notas/troops__troop_reach.md#out-of-reach-x
func _out_of_reach_x(first: Dictionary, second: Dictionary, reach: float) -> bool:
	return absf(float(first.x) - float(second.x)) > reach

func _combat_distance(first: Dictionary, second: Dictionary) -> float:
	var dx := float(first.x) - float(second.x)
	var dy := _troop_row(first) - _troop_row(second)
	return sqrt(dx * dx + dy * dy)

func _is_in_combat_zone(troop: Dictionary) -> bool:
	for other in TroopNeighbors.near_x(game, TroopNeighbors.enemy_team(troop), int(troop.get("lane", -1)), float(troop.get("x", 0.0)), float(game.COMBAT_ZONE_JOIN_RANGE)):
		if other.team != troop.team and core.numbers._group_count(other) > 0 and _direct_troop_combat_allowed(troop, other) and not _out_of_reach_x(troop, other, game.COMBAT_ZONE_JOIN_RANGE) and _combat_distance(troop, other) <= game.COMBAT_ZONE_JOIN_RANGE:
			return true
	return false

func _troop_range(troop: Dictionary) -> float:
	# variant_range_mult: variante CERTEIRO/RAJADA da torre DISTÂNCIA
	# (ver TowerVariants._apply_variant_mods). 1.0 pra toda tropa sem variante.
	var base := float(core.numbers._troop_stats(troop).get("range", game.TROOP_MELEE_RANGE)) * float(troop.get("variant_range_mult", 1.0))
	# RAIZ do slot ALCANCE (2026-09-18): o alcance que era da variante ATOLEIRO
	# virou o alcance de TODA tropa de distância — o eixo da torre de DISTÂNCIA
	# deixou de ser "quem chega mais longe" e passou a ser cadência/pancada/
	# apoio. Um número só pros 6 heróis, igual à gramática das torres (ver
	# docs/notas/troops__troop_reach.md#ranged-slot-range).
	if _is_ranged_troop(troop) and core.numbers._troop_slot_of_type(str(troop.get("type", ""))) == "alcance":
		base = maxf(base, RANGED_SLOT_RANGE * float(troop.get("variant_range_mult", 1.0)))
	# ver docs/notas/troops__troop_reach.md#reach-jitter
	return maxf(base + float(troop.get("reach_jitter", 0.0)), 0.1)

func _troop_attack_reach(troop: Dictionary) -> float:
	var base := _troop_range(troop)
	# A espada acompanha o alcance e o alvo normais da tropa; ela não cria um
	# segundo ataque nem estende a distância do golpe.
	if not _is_ranged_troop(troop):
		return base
	if core.numbers._troop_slot_of_type(str(troop.get("type", ""))) == "especial":
		return base + core.ESPECIAL_REACH_BONUS
	return base

func _is_ranged_troop(troop: Dictionary) -> bool:
	return bool(core.numbers._troop_stats(troop).get("ranged", false))

func _is_frontline_troop(troop: Dictionary) -> bool:
	return bool(core.numbers._troop_stats(troop).get("frontline", false))

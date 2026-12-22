extends RefCounted
class_name InfernalCauldronPools
## infernal_cauldron_pools.gd — as POÇAS DE LAVA que a Fornalha de Ossos deixa
## no chão (infernal, melee_especial, 2026-09-05). Módulo próprio, não mais
## uma seção de infernal_tower.gd, que já passa de 790 linhas.
## ver docs/notas/towers__infernal_cauldron_pools.md#cabecalho

const POOL_SCENE := preload("res://scenes/effects/PocaLavaInfernal.tscn")
const TUNING: InfernalCauldronPoolTuning = preload("res://tuning/infernal_cauldron_pool_tuning.tres")

var game: Node2D
var core: TowerSystem

## Poças vivas no HOST, mais velha primeiro.
## ver docs/notas/towers__infernal_cauldron_pools.md#pools
var _pools: Array[Dictionary] = []

## Semente das poças, pra host e cliente montarem borbulhas idênticas sem
## precisar mandar a lista de sorteios no retrato — só o número.
var _seed: int = 0


func _init(match_node: Node2D, tower_system: TowerSystem) -> void:
	game = match_node
	core = tower_system


## Tem poça viva nesta célula? É o que faz a rajada preferir grid seco (ver
## allow_overlapping_pools no tuning).
func has_pool_at(cell: Vector2i) -> bool:
	for pool in _pools:
		if pool.cell == cell:
			return true
	return false


## Alaga uma célula. `world_position` já vem pronta de quem chamou (o centro da
## célula) pra esta função não ter opinião sobre geometria. `tower_cell` é a
## FORNALHA dona — é por ela que o tique acha o nível e a régua do arquétipo.
func spawn(cell: Vector2i, world_position: Vector2, owner: String, tower_cell: Vector2i = Vector2i(-1, -1)) -> void:
	# Teto de poças: a mais VELHA sai. Só o registro do host morre aqui — o
	# corpo desenhado se apaga sozinho no prazo dele, dos dois lados, e some
	# com fade em vez de sumir no talo.
	while _pools.size() >= maxi(1, TUNING.max_live_pools):
		_pools.pop_front()
	_seed += 1
	_pools.append({
		"cell": cell,
		"owner": owner,
		"tower": tower_cell,
		"until": game.animation_clock + TUNING.pool_duration,
		"next": game.animation_clock + TUNING.pool_dot_interval,
	})
	HeroUltimateFx.spawn_ex(
		game,
		POOL_SCENE,
		world_position,
		{"duration": TUNING.pool_duration, "variant_seed": _seed},
		TUNING.pool_z_index,
	)


## Um passo de TODAS as poças.
## ver docs/notas/towers__infernal_cauldron_pools.md#tick
func tick(_delta: float) -> void:
	if _pools.is_empty():
		return
	var now: float = game.animation_clock
	var alive: Array[Dictionary] = []
	for pool in _pools:
		if float(pool.until) <= now:
			continue
		alive.append(pool)
		if float(pool.next) > now:
			continue
		pool["next"] = now + TUNING.pool_dot_interval
		_damage_troops_over(pool)
	_pools = alive


## Cobra o tique de quem está em cima desta poça.
## ver docs/notas/towers__infernal_cauldron_pools.md#damage-troops-over
func _damage_troops_over(pool: Dictionary) -> void:
	var cell: Vector2i = pool.cell
	var owner: String = str(pool.owner)
	var radius: float = TUNING.pool_radius
	var damage: int = TUNING.pool_dot_damage
	if damage <= 0:
		return
	# A poça inteira entrega UMA pancada da régua, repartida entre os tiques da
	# vida dela (2026-09-11). Antes cobrava `pool_dot_damage` cru: 1 fixo, igual
	# numa Fornalha de nível 1 e numa de nível 3. Desliga em
	# `pool_damage_from_ruler` pra voltar ao chão que não sobe de nível.
	## ver docs/notas/towers__infernal_cauldron_pools.md#damage-troops-over
	var tower_cell: Vector2i = pool.get("tower", Vector2i(-1, -1)) if TUNING.pool_damage_from_ruler else Vector2i(-1, -1)
	var share := 1.0 / float(_pool_tick_count())
	var hit_any := false
	for index in game.troops.size():
		var troop: Dictionary = game.troops[index]
		if str(troop.team) == owner or game.troop_system._group_count(troop) <= 0:
			continue
		# Tropa saindo de cena (entrando na caverna do Orc, etc.) não interage
		# com o chão — mesmo filtro que a mira das torres usa.
		if str(troop.get("outro", "")) != "":
			continue
		# VOA, o chão não alcança: cabeça-drone do Vampiro. Este teste vinha de
		# graça dentro de _apply_burn até o nerf tirar a queimadura daqui.
		if bool(game.troop_system.combat._troop_stats(troop).get("ground_immune", false)):
			continue
		var dx: float = float(troop.get("x", 0.0)) - float(cell.x)
		var dy: float = game._troop_visual_row(troop) - float(cell.y)
		if sqrt(dx * dx + dy * dy) > radius:
			continue
		game.troop_system._damage_group(troop, core._tower_damage(damage, tower_cell, share))
		game.troops[index] = troop
		hit_any = true
	if hit_any:
		core._purge_dead_troops()


## Quantos tiques uma poça dá do nascimento até secar — o divisor que reparte a
## pancada do arquétipo entre eles.
func _pool_tick_count() -> int:
	if TUNING.pool_dot_interval <= 0.0:
		return 1
	return maxi(int(floor(TUNING.pool_duration / TUNING.pool_dot_interval)), 1)


extends Node2D
## projectile_caixao_vampire.gd — caixão da Torre_Vampire_Alcance (níveis
## 1/2/3, ver Projectile_Torre_Vamp1/2/3A/3B.tscn). Redesenhado 2026-08-27 a
## pedido do usuário: o pouso visual vai a um GRID escolhido a partir do alvo
## de maior HP (ver vampire_tower.gd/_vampire_ranged_fire). 2026-09-11: a
## pancada mudou de lugar — ele ESMAGA na queda, com o dano da régua do
## alcance; os tiques seguintes são só lentidão (troop_system.GOO_STATUS).
## Desde 2026-09-16, torre prende os efeitos à tropa selecionada. Cai
## fechado (nó "caixa1" visível), fica parado VAMPIRE_COFFIN_OPEN_DELAY
## segundos, então abre (troca pra "caixa2"). O caixão da TORRE aplica dano e
## lentidão somente à tropa selecionada; o Ultimate mantém o golpe em área
## (VAMPIRE_COFFIN_AOE_RADIUS_CELLS), em qualquer lane. Só então se apaga.
##
## setup_coffin() é chamado pelo vampire_tower.gd logo após instanciar (ANTES
## do voo terminar) pra guardar o contexto do impacto — play_impact() não
## recebe argumento nenhum, é chamado só por nome via Callable (mesmo padrão
## de projectile_altar_demonio.gd, ver core._fire_tower_projectile). Cenas de
## nível 2/3 não têm nó "caixa1" (já nascem "abertas" — só "caixa2"), então a
## fase 1 (1s fechado) é pulada quando o nó não existe.

const VAMPIRE_COFFIN_OPEN_DELAY := 1.0
## 2026-08-27: era 3s de área a cada 0.5s (6 tiques, sempre) — 24+ de dano
## por caixão matava pelotão inteiro sozinho ("muito forte", pedido do
## usuário). O Ultimate usa 1 de dano fixo por tique (ver
## VAMPIRE_COFFIN_DAMAGE_PER_TICK); a torre de alcance dá o dano na queda e
## passa zero nos tiques, que renovam apenas a lentidão. A quantidade de tiques
## da torre vem de vampire_tower.gd/_vampire_coffin_tick_count.
const VAMPIRE_COFFIN_TICK_INTERVAL := 0.5
const VAMPIRE_COFFIN_TICK_COUNT := 3
## Quanto dura o apagar de quem ficou (ver linger_seconds em setup_coffin).
const VAMPIRE_COFFIN_FADE_SECONDS := 0.45
## Área exclusiva dos caixões do Ultimate. O projétil de alcance usa o alvo
## selecionado passado em setup_coffin e não consulta este raio.
const VAMPIRE_COFFIN_AOE_RADIUS_CELLS := 1
## Prazo do "grudado" aplicado a cada tique — maior que o intervalo entre
## tiques pra não deixar a lentidão cair um instante entre um tique e outro
## (_apply_status já usa o MAIOR prazo, então reaplicar não encurta nada).
const VAMPIRE_COFFIN_SLOW_DURATION := VAMPIRE_COFFIN_TICK_INTERVAL * 1.6
const PROJECTILE_VISUAL_DEPTH := preload("res://scripts/rendering/projectile_visual_depth.gd")

var _owner_team: String = ""
var _damage_per_tick: int = 0
var _grid_x: float = 0.0
var _tick_count: int = VAMPIRE_COFFIN_TICK_COUNT
var _linger_seconds: float = 0.0
var _level: int = 1
## A pancada da QUEDA e a torre que a cobra. Ver setup_coffin.
var _impact_damage: int = 0
var _tower_cell: Vector2i = Vector2i(-1, -1)
## Presente só no caixão da torre de alcance; vazio mantém a área do Ultimate.
var _target_troop: Dictionary = {}


## `linger_seconds` (2026-09-07): quanto tempo o caixão FICA no chão depois de
## dar o último tique de dano, antes de se apagar. Zero — o padrão, e o que a
## torre usa — é o comportamento de sempre: bateu, sumiu.
##
## Quem usa é o ultimate da Velara (ver vampire_ultimate.gd): lá os caixões são
## uma BARRICADA, e o usuário viu o defeito na hora ("os primeiros caixões
## estão sumindo conforme os novos são colocados"). Uma parede que se apaga
## enquanto ainda está sendo levantada não é parede. O dano continua sendo o de
## sempre — o que estica é só a presença.
## `impact_damage` + `tower_cell` (2026-09-11): a TORRE bate na QUEDA, com a
## pancada da régua do alcance; os tiques seguintes renovam lentidão somente
## na tropa selecionada. O Ultimate não passa esses argumentos nem alvo e
## segue como barricada que afeta a área em tiques.
## ver docs/notas/towers__vampire_tower.md#vampire-coffin-damage-per-tick
func setup_coffin(owner_team: String, damage_per_tick: int, grid_x: float, tick_count: int = VAMPIRE_COFFIN_TICK_COUNT, level: int = 1, linger_seconds: float = 0.0, impact_damage: int = 0, tower_cell: Vector2i = Vector2i(-1, -1), target_troop: Dictionary = {}) -> void:
	_owner_team = owner_team
	_damage_per_tick = damage_per_tick
	_grid_x = grid_x
	_tick_count = tick_count
	_linger_seconds = linger_seconds
	_level = level
	_impact_damage = impact_damage
	_tower_cell = tower_cell
	_target_troop = target_troop


## O caixão usa a mesma faixa baixa durante o voo e depois de pousar; tropas e
## heróis continuam visíveis quando passam por cima dele.
const VAMPIRE_COFFIN_PLANTED_Z_INDEX := PROJECTILE_VISUAL_DEPTH.PROJECTILE_Z_INDEX

## Gancho de chegada (ver core._fire_tower_projectile): o impacto aplica a
## pancada na queda; a lentidão começa quando o caixão abre em _open_coffin().
func play_impact() -> void:
	PROJECTILE_VISUAL_DEPTH.set_below_actors(self)
	# A PANCADA (2026-09-11): o caixão esmaga na hora em que encosta no chão. O
	# resto da vida dele é só efeito.
	if _impact_damage > 0:
		_deal_area_hit(_impact_damage)
	var caixa1 := get_node_or_null("caixa1")
	var caixa2 := get_node_or_null("caixa2")
	# O QUIQUE (2026-09-10, pedido do usuário: "quando bater na lane não parar
	# abruptamente e dar um pulinho de quicando"). É a mesma chegada pro caixão
	# da torre e pro do ultimate da Velara — os dois passam por aqui. Só o
	# pouso muda: o dano segue começando depois do prazo de sempre.
	var bounce := TowerTossFlight.land_bounce(self)
	if caixa1 == null:
		await bounce.finished
		if not is_instance_valid(self):
			return
		_open_coffin(caixa1, caixa2)
		return
	caixa1.visible = true
	if caixa2 != null:
		caixa2.visible = false
	# O prazo fechado no chão continua sendo VAMPIRE_COFFIN_OPEN_DELAY contado
	# do POUSO — o quique come a primeira fatia dele, não se soma a ele.
	var closed_seconds := maxf(VAMPIRE_COFFIN_OPEN_DELAY - TowerTossFlight.land_bounce_seconds(), 0.0)
	await get_tree().create_timer(closed_seconds).timeout
	if not is_instance_valid(self):
		return
	_open_coffin(caixa1, caixa2)


func _open_coffin(caixa1: Node, caixa2: Node) -> void:
	if caixa1 != null:
		caixa1.visible = false
	if caixa2 != null:
		caixa2.visible = true
	var audio_manager := get_node_or_null("/root/AudioManager")
	if audio_manager != null and audio_manager.has_method("play_vampire_coffin_open"):
		audio_manager.call("play_vampire_coffin_open", _level)
	for _tick in _tick_count:
		_deal_area_hit(_damage_per_tick)
		await get_tree().create_timer(VAMPIRE_COFFIN_TICK_INTERVAL).timeout
		if not is_instance_valid(self):
			return
	# Fica no chão mais um tempo (ver linger_seconds em setup_coffin) e só então
	# se apaga — sumir de uma vez, seis deles, seria um pisca-pisca no fim da
	# cena. O fade é curto: é despedida, não mais um efeito.
	if _linger_seconds > 0.0:
		await get_tree().create_timer(_linger_seconds).timeout
		if not is_instance_valid(self):
			return
		var fade := create_tween()
		fade.tween_property(self, "modulate:a", 0.0, VAMPIRE_COFFIN_FADE_SECONDS)
		await fade.finished
		if not is_instance_valid(self):
			return
	queue_free()


## A torre passa `_target_troop` e restringe dano/lentidão àquela unidade. O
## Ultimate deixa o alvo vazio e conserva o golpe em área: 3 grids seguidos na
## coluna do caixão, em qualquer lane. Com `damage` zero, só aplica lentidão.
func _deal_area_hit(damage: int) -> void:
	var game := get_parent()
	if game == null:
		return
	var troop_system = game.get("troop_system")
	var troops: Array = game.get("troops")
	if troop_system == null or troops == null:
		return
	var tower_system = game.get("tower_system")
	# Só o caixão de TORRE tem célula: o funil resolve nível, régua e painel de
	# porcentagem por ela. O do ultimate (célula -1) bate cru, como sempre bateu.
	var final_damage := float(damage)
	if damage > 0 and _tower_cell.x >= 0 and tower_system != null and tower_system.has_method("_tower_damage"):
		final_damage = tower_system.call("_tower_damage", float(damage), _tower_cell)
	var targets: Array[Dictionary] = []
	if not _target_troop.is_empty():
		for troop_variant in troops:
			var troop: Dictionary = troop_variant
			if is_same(troop, _target_troop):
				targets.append(troop)
				break
	else:
		for troop_variant in troops:
			var troop: Dictionary = troop_variant
			if absf(float(troop.get("x", 0.0)) - _grid_x) <= float(VAMPIRE_COFFIN_AOE_RADIUS_CELLS):
				targets.append(troop)
	for troop in targets:
		if str(troop.get("team", "")) == _owner_team or troop_system.call("_group_count", troop) <= 0:
			continue
		if final_damage > 0.0:
			troop_system.call("_damage_group", troop, final_damage)
		if troop_system.call("_group_count", troop) > 0:
			# O HIT STOP da agulha (só o caixão de TORRE — o do ultimate tem
			# célula -1 e o funil devolve zero). Ver TowerDamage._apply_hit_stop.
			if final_damage > 0.0 and tower_system != null and tower_system.has_method("_apply_hit_stop"):
				tower_system.call("_apply_hit_stop", troop, _tower_cell)
			troop_system.call("_apply_goo", troop, VAMPIRE_COFFIN_SLOW_DURATION)
	if tower_system != null and tower_system.has_method("_purge_dead_troops"):
		tower_system.call("_purge_dead_troops")

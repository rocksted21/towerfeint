extends RefCounted
class_name TroopPathing
## troop_pathing.gd — POR ONDE a tropa anda (quebra de troop_movement.gd,
## 2026-09-09). Tudo que decide a POSIÇÃO alvo antes do passo: até onde
## avançar (a nota de cada x possível), a deriva dentro da lane larga, o funil
## que aperta a marcha perto do núcleo, a separação entre corpos que se
## encostam, o recuo do slot, o desvio lateral quando o caminho fecha e a
## ver docs/notas/troops__troop_pathing.md#cabecalho
var game: Node2D
const Separation = preload("res://scripts/troops/troop_separation.gd")
const TroopCoreApproach = preload("res://scripts/troops/troop_core_approach.gd")
var ts: TroopSystem
var core: TroopMovement

func _init(match_node: Node2D, troop_system: TroopSystem, troop_movement: TroopMovement) -> void:
	game = match_node
	ts = troop_system
	core = troop_movement

## Em que x esta tropa PONTUA — a linha de chegada da rota dela.
## ver docs/notas/troops__troop_pathing.md#score-goal-x
func _score_goal_x(troop: Dictionary, scoring_blue: bool) -> float:
	# A faixa de virada NÃO tem mais linha de chegada própria (2026-09-13, ver
	# TroopRunnerRoute): o portal saiu junto com o segundo núcleo, e quem corre
	# por lá termina a rota no núcleo de verdade, sem passar por aqui.
	# 2026-09-06 (3ª passada): a linha de chegada era COLS-1 + 0.5 pro azul e 0.5 pro…
	# ver docs/notas/troops__troop_pathing.md#target-team
	var target_team: String = "red" if scoring_blue else "blue"
	var fallback: float = float(game.COLS - 1) + 0.5 if scoring_blue else 0.5
	return core.CoreHitbox.near_edge_column(game, target_team, scoring_blue, fallback)

## Quanto da faixa (2 fileiras) a tropa atravessa por segundo.
## ver docs/notas/troops__troop_pathing.md#wide-drift-speed
const WIDE_DRIFT_SPEED := 0.32
## De quanto em quanto tempo ela escolhe uma altura nova.
const WIDE_DRIFT_RETARGET_MIN := 1.4
const WIDE_DRIFT_RETARGET_MAX := 3.6
## Alinhar-se com o inimigo é bem mais rápido que o passeio à toa: o encontro
## precisa acontecer ANTES do primeiro golpe pra ler como duas linhas se
## encarando, não durante a troca de porrada.
const WIDE_CONVERGE_SPEED := 0.8
## A que distância (em grids, no eixo da marcha) a tropa já começa a se alinhar
## com o inimigo. A porrada começa a buscar a linha antes do alcance de golpe;
## alcance/especial conservam a régua curta de alinhamento.
const WIDE_CONVERGE_RANGE := 1.25
## O ÍMÃ DE ALINHAMENTO agora mora no Inspector (2026-09-17): em 1.6 fileiras
## ele cobria a metade INTEIRA do campo e empilhava a leva na altura do mesmo
## inimigo. As consts viram o padrão de quem desliga o .tres.
## ver docs/notas/troops__troop_pathing.md#ima-de-alinhamento
const CONVERGE_TUNING: TroopConvergeTuning = preload("res://tuning/troop_converge_tuning.tres")
## A porrada começa a procurar a linha do inimigo antes do alcance de golpe.
## Isto só guia o alinhamento com inimigos do MESMO grid: mirar, animar e causar
## dano continuam limitados por TROOP_MELEE_RANGE (1.03), e a tropa não atravessa
## a divisão norte/sul para procurar briga.
const MELEE_ATTRACTION_RANGE := 2.0
const MELEE_ATTRACTION_MAX_ROWS := 1.6
## A busca de inimigos para alinhamento nao precisa varrer o exercito a cada
## quadro; offsets guardados seguem validos por este intervalo.
const WIDE_CONVERGE_RESCAN_SECONDS := 0.3
## Quantas fileiras de diferenca ainda contam como "encontro" (ver o uso em…
## ver docs/notas/troops__troop_pathing.md#converge-max-rows
const CONVERGE_MAX_ROWS := 0.7

## Altura do inimigo mais próximo no MESMO grid, ou -1 se não tem ninguém
## perto o bastante pra valer alinhar. A divisão norte/sul nunca se atrai.
func _wide_converge_offset(troop: Dictionary) -> float:
	# PAREAMENTO: corpo a corpo se alinha com o PRÓPRIO par; sem par, não é puxado
	# pra briga dos outros. ver docs/notas/troops__troop_pairing.md#alinhamento
	if ts.pairing.active() and not ts.combat.reach._is_ranged_troop(troop):
		var mate: Dictionary = ts.pairing.partner(troop)
		if mate.is_empty():
			return -1.0
		var theirs: float = clampf(float(mate.get("wide_offset", 0.5)), 0.0, 1.0)
		# Dois corpo a corpo se encontram no MEIO; atirador não vem, então vai até ele.
		if ts.combat.reach._is_ranged_troop(mate):
			return theirs
		return (clampf(float(troop.get("wide_offset", 0.5)), 0.0, 1.0) + theirs) * 0.5
	var nearest_distance := INF
	var nearest_offset := -1.0
	var troop_is_melee := ts._troop_slot_of_type(str(troop.get("type", ""))) in MELEE_SLOTS
	var forward := 1.0 if str(troop.get("team", "")) == "blue" else -1.0
	# As duas réguas do ímã são as mesmas pro laço inteiro: lidas UMA vez, fora
	# dele. ver docs/notas/troops__troop_pathing.md#ima-de-alinhamento
	var max_rows := _attraction_max_rows(troop_is_melee)
	var attraction_range := _attraction_range(troop_is_melee)
	for other in game.troops:
		if other.team == troop.team or ts._group_count(other) <= 0:
			continue
		if int(other.lane) != int(troop.lane):
			continue
		if not TroopBandLock.same_grid(game, troop, other, ts):
			continue
		# Campo unico (ver FIELD_LANE): sem esta trava, uma tropa no topo do campo…
		# ver docs/notas/troops__troop_pathing.md#bloco-8
		if absf(ts._troop_row(other) - ts._troop_row(troop)) > max_rows:
			continue
		# Depois de passar por uma luta, não volta a ser puxada para o corpo que
		# ficou atrás; isso desfazia a ultrapassagem e mantinha os círculos colados.
		var ahead: float = (float(other.x) - float(troop.x)) * forward
		if ahead < 0.0:
			continue
		var distance: float = ahead
		if distance <= attraction_range and distance < nearest_distance:
			nearest_distance = distance
			nearest_offset = clampf(float(other.get("wide_offset", 0.0)), 0.0, 1.0)
	return nearest_offset

## Quantas fileiras de diferença de altura ainda atraem, pela régua do
## Inspector. ver docs/notas/troops__troop_pathing.md#ima-de-alinhamento
func _attraction_max_rows(troop_is_melee: bool) -> float:
	if not CONVERGE_TUNING.enabled:
		return MELEE_ATTRACTION_MAX_ROWS if troop_is_melee else CONVERGE_MAX_ROWS
	return CONVERGE_TUNING.melee_attraction_max_rows if troop_is_melee else CONVERGE_TUNING.converge_max_rows


## De quantas células à frente o alinhamento começa, pela mesma régua.
func _attraction_range(troop_is_melee: bool) -> float:
	if not CONVERGE_TUNING.enabled:
		return MELEE_ATTRACTION_RANGE if troop_is_melee else WIDE_CONVERGE_RANGE
	return CONVERGE_TUNING.melee_attraction_range if troop_is_melee else CONVERGE_TUNING.converge_range


func _cached_wide_converge_offset(troop: Dictionary) -> float:
	var now: float = float(game.animation_clock)
	if now < float(troop.get("_wide_converge_next_scan_at", -1.0)):
		return float(troop.get("_wide_converge_offset_cache", -1.0))
	var offset := _wide_converge_offset(troop)
	troop["_wide_converge_offset_cache"] = offset
	# Distribui as proximas consultas ao longo de 0.3s usando o jitter estavel
	# da tropa, evitando que uma leva inteira varra inimigos no mesmo quadro.
	var interval: float = TroopAttackStagger.scan_interval(WIDE_CONVERGE_RESCAN_SECONDS)
	var phase: float = clampf((float(troop.get("converge_jitter", 0.0)) + 0.06) / 0.12, 0.0, 0.999) * interval
	var next_cycle: int = floori((now - phase) / interval) + 1
	troop["_wide_converge_next_scan_at"] = phase + next_cycle * interval
	return offset

## Lane larga (cena2): em vez de nascer grudada numa das duas fileiras e andar em…
## ver docs/notas/troops__troop_pathing.md#core-funnel-cells
const CORE_FUNNEL_CELLS := 1.6

## Altura (em wide_offset) que esta tropa deve ter AGORA por causa do afunilamento, ou…
## ver docs/notas/troops__troop_pathing.md#core-funnel-offset
func _core_funnel_offset(troop: Dictionary) -> float:
	if not game.wide_central_lane:
		return -1.0
	var scoring_blue: bool = str(troop.team) == "blue"
	var goal: float = _score_goal_x(troop, scoring_blue)
	var dist: float = (goal - float(troop.x)) if scoring_blue else (float(troop.x) - goal)
	if dist < 0.0 or dist > CORE_FUNNEL_CELLS:
		return -1.0
	var pull: float = 1.0 - clampf(dist / CORE_FUNNEL_CELLS, 0.0, 1.0)
	# O CENTRO pra onde afunila também sai do hitbox agora, não do meio da faixa…
	# ver docs/notas/troops__troop_pathing.md#lane
	var lane: int = int(troop.lane)
	var span: float = game._lane_row_span(lane)
	var target_team: String = "red" if scoring_blue else "blue"
	var center_row: float = core.CoreHitbox.center_row(game, target_team, float(lane) + 0.5 * maxf(span, 0.0))
	var target_off: float = 0.5 if span <= 0.0 else clampf((center_row - float(lane)) / span, 0.0, 1.0)
	return lerpf(float(troop.get("wide_offset", 0.5)), target_off, pull * pull)

func _drift_inside_wide_lane(troop: Dictionary, delta: float) -> void:
	if not game.wide_central_lane:
		return
	# A FUSÃO dirige a Lumali até uma faixa-alvo; a deriva comum brigaria com essa rota.
	if str(troop.get("hero_skill", "")) == "fuse":
		return
	# CORREDOR da faixa (ver TroopRunnerRoute): a altura dele é a rota, não a
	# deriva dentro da lane. Sai antes de tudo, inclusive do empurrão do herói.
	if TroopRunnerRoute.is_runner(troop):
		return
	# RETA FINAL (2026-09-16, ver TroopCoreApproach): nas últimas células a
	# altura é a do HitBox do núcleo, não a do trilho — a tropa caminha até ele.
	if not HeroLooter.is_returning(troop) and TroopCoreApproach.approaching(game, ts, troop):
		TroopCoreApproach.steer(game, troop, delta)
		return
	# O CORPO DO HERÓI (2026-09-07, ver scripts/heroes/hero_body.gd) entra ANTES de tudo…
	# ver docs/notas/troops__troop_pathing.md#bloco-12
	if HeroBody.shove(game, ts, troop, delta):
		return
	# Quem BRIGA fica PARADA de verdade (2026-09-18, pedido do usuário: o
	# empurrão de separação ainda balançava o corpo na vertical durante o
	# combate). Quem esbarra nela é que abre espaço sozinho no próprio scan.
	if ts._is_engaged(troop):
		return
	# A rota de desvio já escolheu um lado da briga. Não deixa a atração pelo
	# inimigo puxar a tropa de volta para o centro enquanto ela se reposiciona.
	if TroopBandDodge.dodging(troop):
		_apply_wide_separation(troop, delta)
		return
	# Herói PARADO no caminho (construindo/castando): contorna. Fica aqui, e não
	# lá em cima com o empurrão, porque tropa em luta tem altura congelada de
	# propósito — ela não larga a briga pra dar passagem a quem está só parado.
	if HeroBody.step_around(game, ts, troop, delta):
		return
	var converge := _cached_wide_converge_offset(troop)
	if converge >= 0.0:
		# Folga propria por corpo (ver "converge_jitter" em _make_troop): sem ela
		# todo aliado mirando o MESMO inimigo cola na altura EXATA dele.
		converge = clampf(converge + float(troop.get("converge_jitter", 0.0)), 0.0, 1.0)
		# WIDE_CONVERGE_SPEED esta em fileiras/s, igual as outras velocidades
		# verticais desde o campo unico — dai a divisao pelo span.
		var converge_step: float = WIDE_CONVERGE_SPEED * delta / _row_span(troop)
		var moved := move_toward(float(troop.get("wide_offset", 0.0)), converge, converge_step)
		troop["wide_offset"] = TroopBandLock.clamp_to_home(game, ts, troop, moved)
		_apply_wide_separation(troop, delta)
		return
	_apply_wide_separation(troop, delta)

## Raio do corpo: o valor VIVO mora em tuning/troop_separation_tuning.tres
## (ver TroopSeparation); estas consts só atendem as bancadas antigas.
const TROOP_BODY_RADIUS_PIXELS := 8.0
const TROOP_BODY_DIAMETER_PIXELS := TROOP_BODY_RADIUS_PIXELS * 2.0
const SEPARATION_RESCAN_SECONDS := 0.2
## Marcha usa a vaga 1x1 para decidir se para. Recalcular a varredura completa
## por tropa em todos os quadros não melhora um jogo por turnos; 5 Hz mantém a
## resposta curta e deixa o passo de movimento/animação no ritmo normal.
const BLOCKING_RESCAN_SECONDS := 0.2

## Quantas fileiras vale 1.0 de wide_offset PRA ESTA TROPA.
## ver docs/notas/troops__troop_pathing.md#row-span
func _row_span(troop: Dictionary) -> float:
	return maxf(float(game._lane_row_span(int(troop.get("lane", 0)))), 1.0)

func _apply_wide_separation(troop: Dictionary, delta: float) -> void:
	# Colisão macia 2D entre corpos (2026-09-17, ver TroopSeparation): só repasse.
	Separation.apply(game, ts, self, troop, delta)

## Velocidade do desvio lateral e quanto a tropa ainda avanca enquanto contorna.
## ver docs/notas/troops__troop_pathing.md#slot-standoff
const SLOT_STANDOFF := {
	"melee_especial": 0.6,
	"alcance": 1.0,
	"especial": 2.0,
}

## A formacao so vale PERTO DO PROPRIO SPAWN (2026-08-29, pedido do usuario: "essa…
## ver docs/notas/troops__troop_pathing.md#formation-zone-cols
const FORMATION_ZONE_COLS := 2.0

## Ate onde esta tropa pode avancar. INF = sem limite (melee, quem ja saiu da zona
## de formacao, ou quem nao tem linha de frente pra se esconder atras).
func _standoff_limit(troop: Dictionary) -> float:
	var blue: bool = str(troop.team) == "blue"
	# FORMACAO DE COMBATE DESLIGADA (2026-08-30, pedido do usuario): as tropas agora…
	# ver docs/notas/troops__troop_pathing.md#bloco-23
	return INF if blue else -INF
	# Fora da zona de spawn nao existe formacao (ver FORMATION_ZONE_COLS). O azul
	# nasce em x=0 e avanca somando; o vermelho nasce em game.COLS e avanca
	# subtraindo, entao cada lado mede a distancia da SUA propria borda.
	var from_home: float = float(troop.x) if blue else float(game.COLS) - float(troop.x)
	if from_home > FORMATION_ZONE_COLS:
		return INF if blue else -INF
	# "Sem limite" tem SINAL: o azul avanca aumentando x e o vermelho diminuindo, entao o…
	# ver docs/notas/troops__troop_pathing.md#no-limit
	var no_limit := INF if blue else -INF
	var standoff := float(SLOT_STANDOFF.get(ts._troop_slot_of_type(str(troop.get("type", ""))), 0.0))
	if standoff <= 0.0:
		return no_limit
	# Nunca se segurar num ponto de onde nao da pra atirar: o recuo e limitado pelo…
	# ver docs/notas/troops__troop_pathing.md#bloco-25
	standoff = minf(standoff, ts._troop_attack_reach(troop) - float(game.TROOP_MELEE_RANGE))
	if standoff <= 0.0:
		return no_limit
	var front := -INF if blue else INF
	var found := false
	for other in game.troops:
		if is_same(other, troop) or other.team != troop.team or ts._group_count(other) <= 0:
			continue
		if not TroopBandLock.same_grid(game, troop, other, ts):
			continue
		if not bool(game.TROOP_TYPES.get(str(other.get("type", "")), {}).get("frontline", false)):
			continue
		# Linha de frente com a formacao quebrada (ver TroopCombat._formation_is_broken) nao…
		# ver docs/notas/troops__troop_pathing.md#bloco-26
		if ts._formation_is_broken(other):
			continue
		var other_x := float(other.x)
		front = maxf(front, other_x) if blue else minf(front, other_x)
		found = true
	if not found:
		return no_limit
	return front - standoff if blue else front + standoff

const SIDESTEP_SPEED_ROWS := 1.7

## Contorna o aliado da frente: escolhe o lado OPOSTO ao dele e escorrega pra
## la. Encostando na borda do campo, inverte em vez de espremer — senao a tropa
## ficaria raspando a parede pra sempre atras de quem esta na frente.
func _sidestep_around(troop: Dictionary, blocker: Dictionary, delta: float) -> void:
	var mine: float = float(troop.get("wide_offset", 0.0))
	var theirs: float = clampf(float(blocker.get("wide_offset", 0.0)), 0.0, 1.0)
	var direction := signf(mine - theirs)
	if is_zero_approx(direction):
		# Mesma altura exata (o caso do spawn): quem esta na frente na marcha
		# sobe, quem esta atras desce. A regra e simetrica, entao os dois sempre
		# escolhem lados opostos em vez de perseguirem o mesmo espaco.
		direction = 1.0 if float(troop.x) >= float(blocker.x) else -1.0
	if mine + direction * 0.06 <= 0.0 or mine + direction * 0.06 >= 1.0:
		direction = -direction
	var step: float = SIDESTEP_SPEED_ROWS * delta / _row_span(troop)
	var moved := clampf(mine + direction * step, 0.0, 1.0)
	# A ultrapassagem procura espaço, mas a busca termina na própria grid. O
	# limite é aplicado aqui e no clamp geral porque este caminho roda no fim de
	# _move_troops, depois dos demais ajustes verticais.
	troop["wide_offset"] = TroopBandLock.clamp_to_home(game, ts, troop, moved)

## Quebra a formação do grupo (estado legado): por FORMATION_BROKEN_DURATION segundos ele…
## ver docs/notas/troops__troop_pathing.md#break-formation
func _break_formation(target: Dictionary) -> void:
	if target.is_empty() or ts._group_count(target) <= 0:
		return
	target["formation_broken_until"] = game.animation_clock + TroopCombat.FORMATION_BROKEN_DURATION
	game.status = "%s foi cercado e quebrou a formação!" % game._team_name(str(target.team))

## A tropa só para quando é dona de uma vaga de combate. Um inimigo no alcance
## não é, sozinho, um bloqueio: se outro aliado já ocupa a vaga, esta tropa
## continua andando e procura outra luta ou o núcleo.
func _movement_is_blocked(troop: Dictionary) -> bool:
	var now: float = float(game.animation_clock)
	if troop.has("_movement_blocked_cache") and now < float(troop.get("_movement_blocked_next_scan_at", -1.0)):
		return bool(troop["_movement_blocked_cache"])
	# Um alcance que ainda está seguindo seu melee não estaciona na linha de tiro.
	# Sem melee para escoltar, ele usa a regra normal e para quando pode atacar.
	var follow_stance: bool = TroopEscort.active(game, ts, troop) and TroopEscort.stance(game, ts, troop) == TroopEscort.Stance.FOLLOW
	var blocked: bool = false if follow_stance else _has_open_combat_slot(troop)
	# ENTULHO (variante do Bastiao, 2026-09-02): corpo inimigo no chao segura a marcha…
	# ver docs/notas/troops__troop_pathing.md#bloco-32
	if not follow_stance:
		blocked = blocked or TowerVariantEffects.debris_blocks(game, troop)
	troop["_movement_blocked_cache"] = blocked
	troop["_movement_blocked_next_scan_at"] = TroopAttackStagger.next_scan_at(now, troop, BLOCKING_RESCAN_SECONDS, "movement_blocked")
	return blocked


func _has_open_combat_slot(troop: Dictionary) -> bool:
	var stop_range := ts._troop_attack_reach(troop)
	for other in TroopNeighbors.near_x(game, TroopNeighbors.enemy_team(troop), int(troop.get("lane", -1)), float(troop.get("x", 0.0)), stop_range):
		# Filtra por lane/grid e alcance antes de pagar pela arbitragem da vaga 1x1.
		if ts._group_count(other) <= 0 or other.team == troop.team or ts.combat.reach._out_of_reach_x(troop, other, stop_range):
			continue
		if not ts.combat.reach._direct_troop_combat_allowed(troop, other) or ts._combat_distance(troop, other) > stop_range:
			continue
		if not TroopBandDodge._slot_taken(game, ts, troop, other):
			return true
	return false

## Slots de linha de frente usados por regras visuais que ainda precisam
## identificar porrada e elite. Eles não bloqueiam mais a marcha.
const MELEE_SLOTS := ["melee_base", "melee_especial"]

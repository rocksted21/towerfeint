extends RefCounted
## hero_home_task.gd — +MANA e +OURO (2026-10-01): o herói parado em casa MEDITA (a mana
## enche dobrado) ou MINERA (ouro no fim, mana parada) por alguns segundos. Qualquer outra
## ação tira ele de casa e interrompe — o ouro da mineração só cai no fim. Preload, não class_name.
## ver docs/notas/heroes__base__hero_home_task.md#cabecalho

const TUNING = preload("res://tuning/hero_home_task_tuning.tres")
const PlateMetrics = preload("res://scripts/heroes/hero_plate_metrics.gd")
const Open = preload("res://scripts/heroes/base/hero_home_task_open.gd")
const MEDITATE := "meditate"
const MINE := "mine"

var game: Node2D
## time -> {"kind", "left", "total"} ({} = parado). No cliente vem do retrato.
var _task := {"blue": {}, "red": {}}
## time -> relógio de parede (ms) do último toque recusado por estar PRESO. Só local.
var _refused_ms := {}
## SEM DEFESA (10-03): a janela de verdade por torre = meditação que falta − tempo do golpe.
var open = null


func _init(match_node: Node2D) -> void:
	game = match_node
	open = Open.new(match_node)


static func enabled() -> bool:
	return bool(TUNING.enabled)


func kind(team: String) -> String:
	return str((_task.get(team, {}) as Dictionary).get("kind", ""))


func active(team: String) -> bool:
	return kind(team) != ""


func seconds_left(team: String) -> float:
	return float((_task.get(team, {}) as Dictionary).get("left", 0.0))


## 0 -> 1 do prazo (0 parado).
func progress(team: String) -> float:
	var task: Dictionary = _task.get(team, {})
	var total: float = float(task.get("total", 0.0))
	return 0.0 if total <= 0.0 else clampf(1.0 - float(task.get("left", 0.0)) / total, 0.0, 1.0)


## Dá pra começar `what` agora? Herói em casa sem ordem (a mesma régua da mana), sem
## tarefa rodando; meditar com a mana cheia não. Vale no cliente pelo retrato.
func can_start(team: String, what: String) -> bool:
	if not enabled() or game.game_over or active(team):
		return false
	if game.hero_mana == null or not game.hero_mana.tuning.enabled or not game.hero_mana.resting(team):
		return false
	if game.hero_stun != null and game.hero_stun.locked(team):
		return false
	if what == MEDITATE:
		return not game.hero_mana.full(team) and _gold(team) >= meditate_gold() and has_tower(team)
	if what == MINE:
		return int(TUNING.mine_gold) > 0 and game.hero_mana.has(team, mine_cost())
	return false


## Ouro que o +MANA cobra no toque (0 = sem custo em ouro; ver `meditate_gold_cost`).
static func meditate_gold() -> int:
	return int(TUNING.meditate_gold_cost)


## Meditando PRESO? Nada sai até acabar (ver ActionLocks.meditating). A DEFESA só com a chave.
func locked(team: String, for_defense: bool = false) -> bool:
	if not enabled() or kind(team) != MEDITATE or not bool(TUNING.meditate_locks_hero):
		return false
	return not (for_defense and bool(TUNING.meditate_allows_defense))


## Tem pelo menos 1 torre PRONTA (a mina conta: dá pra bater nela)? Sem chave, sempre.
func has_tower(team: String) -> bool:
	if not bool(TUNING.meditate_needs_tower):
		return true
	for cell in game.towers:
		if str(game.towers[cell]) == team:
			return true
	return false


func _gold(team: String) -> int:
	return PlateMetrics.spendable_gold(game, team)


## Mana que o +OURO cobra no toque (a carta mostra os pips).
static func mine_cost() -> int:
	return int(TUNING.mine_mana_cost)


## Toque na carta: o host começa; o cliente pede (o host confere de novo).
func request(team: String, what: String) -> bool:
	if game.net_match != null and game.net_match.is_client():
		if not can_start(team, what):
			return false
		game.net_match.client_send_home_task(what)
		return true
	return start(team, what)


func start(team: String, what: String) -> bool:
	if not can_start(team, what):
		return false
	var total: float = float(TUNING.meditate_seconds) if what == MEDITATE else float(TUNING.mine_seconds)
	if what == MINE and mine_cost() > 0:
		game.hero_mana.spend(team, mine_cost())
	if what == MEDITATE and meditate_gold() > 0:
		if team == "blue":
			game.blue_gold -= meditate_gold()
		else:
			game.red_gold -= meditate_gold()
	_task[team] = {"kind": what, "left": total, "total": total}
	game.status = "%s %s." % [game._team_name(team), "medita" if what == MEDITATE else "minera"]
	return true


func cancel(team: String) -> void:
	_task[team] = {}


## Mana enchendo: dobrada meditando, parada minerando (ver hero_mana.gd).
func regen_mult(team: String) -> float:
	if not enabled():
		return 1.0
	match kind(team):
		MEDITATE:
			return float(TUNING.meditate_regen_mult)
		MINE:
			return float(TUNING.mine_regen_mult)
	return 1.0


## HOST, todo quadro de simulação (MatchLoop, junto da mana): o prazo só corre com o combate.
func tick(delta: float) -> void:
	if delta <= 0.0 or game.game_over:
		return
	if game.combat_phase == null or not game.combat_phase.running():
		return
	for team in ["blue", "red"]:
		if not active(team):
			continue
		# Saiu de casa / pegou ordem = interrompeu (a mineração perde o ouro).
		if not game.hero_mana.resting(team):
			cancel(team)
			continue
		if kind(team) == MEDITATE and bool(TUNING.meditate_ends_when_full) and game.hero_mana.full(team):
			cancel(team)
			continue
		var left: float = seconds_left(team) - delta
		if left > 0.0:
			_task[team]["left"] = left
			continue
		if kind(team) == MINE:
			_pay(team)
		cancel(team)


## O ouro da mineração. O painel acende "+N" sozinho ao ver o ouro subir (gold_flow_fx.gd).
func _pay(team: String) -> void:
	var gold: int = int(TUNING.mine_gold)
	if team == "blue":
		game.blue_gold += gold
	else:
		game.red_gold += gold
	game.status = "%s minerou +%d de ouro." % [game._team_name(team), gold]


## Carta tocada com o herói PRESO meditando: o rótulo treme (o "Erro" toca na mão).
func refuse_tap(team: String) -> void:
	_refused_ms[team] = Time.get_ticks_msec()


## 1 logo depois do toque recusado, 0 passado `refuse_seconds` (relógio de parede).
func refusal(team: String) -> float:
	if not _refused_ms.has(team):
		return 0.0
	var t: float = float(Time.get_ticks_msec() - int(_refused_ms[team])) / 1000.0
	return clampf(1.0 - t / maxf(float(TUNING.refuse_seconds), 0.05), 0.0, 1.0)


## Pro desenho do herói: {} parado; {"kind", "t" (s desde o começo), "k" (0..1), "shake" (0..1)}.
func pose(team: String) -> Dictionary:
	if not active(team) or game.game_over:
		return {}
	var task: Dictionary = _task[team]
	return {"kind": kind(team), "t": float(task.get("total", 0.0)) - float(task.get("left", 0.0)), "k": progress(team),
		"shake": refusal(team), "left": seconds_left(team), "rival": team != game._local_build_team(),
		"exposed": locked(team, true)}


func net_state() -> Dictionary:
	var out := {}
	for team in ["blue", "red"]:
		var tag: String = "b" if team == "blue" else "r"
		var task: Dictionary = _task[team]
		out["htk_" + tag] = str(task.get("kind", ""))
		out["htl_" + tag] = snappedf(float(task.get("left", 0.0)), 0.05)
		out["htt_" + tag] = snappedf(float(task.get("total", 0.0)), 0.05)
	return out


## Chave ausente (retrato em diferença) mantém o que já estava, igual à mana.
func load_net_state(snap: Dictionary) -> void:
	for team in ["blue", "red"]:
		var tag: String = "b" if team == "blue" else "r"
		var what: String = str(snap.get("htk_" + tag, kind(team)))
		_task[team] = {} if what == "" else {"kind": what,
			"left": float(snap.get("htl_" + tag, seconds_left(team))),
			"total": float(snap.get("htt_" + tag, (_task[team] as Dictionary).get("total", 0.0)))}

extends RefCounted
class_name InterruptCharges
## interrupt_charges.gd — o estoque de CARGAS DE INTERROMPER de cada time, a
## recarga por virada e o prêmio do blefe mordido.
## ver docs/notas/match__interrupt_charges.md#cabecalho
const DEFAULT_TUNING := preload("res://tuning/interrupt_charge_tuning.tres")

var game: Node2D
var tuning: InterruptChargeTuning

## time -> cargas na mão.
var _charges := {"blue": 0, "red": 0}
## time -> viradas que faltam pra próxima carga. 0 = nenhuma a caminho (ou
## porque está no teto, ou porque a recarga acabou de entregar).
var _cooldown := {"blue": 0, "red": 0}
## time (o BLEFADOR) -> virada em que o blefe dele foi mordido. -1 = nunca.
## Quem precisava saber disso lia o ATORDOAMENTO do inimigo; desde que a
## mentira endurece (ver FeintHardening) não há mais atordoamento, e este é o
## registro do acontecimento.
var _feint_bitten_beat := {"blue": -1, "red": -1}
## Células cuja obra ENDURECEU no golpe e que ainda devem uma leva. Elas
## despejam DOBRADO na primeira virada delas (ver FeintHardening): a leva que
## perderam ao nascer no meio do combate sai junto com todas as outras.
var _bonus_wave_cells: Array = []
## Marcas curtas de feedback visual. Relógio de parede para também funcionar
## durante revelações, quando o relógio de animação da partida fica parado.
var _pip_cue_ms := {"blue": -100000, "red": -100000}
var _ready_cue_ms := {"blue": -100000, "red": -100000}
const PIP_CUE_MS := 650.0
const READY_CUE_MS := 1100.0

func _init(match_node: Node2D, custom_tuning: InterruptChargeTuning = null) -> void:
	game = match_node
	tuning = custom_tuning if custom_tuning != null else DEFAULT_TUNING
	var start: int = clampi(tuning.starting_charges, 0, maxi(tuning.max_charges, 0))
	_charges = {"blue": start, "red": start}
	# A recarga já começa com alguns PIPs preenchidos, mas só avança na primeira
	# virada. Isso mantém o feedback visível sem conceder carga pronta no início.
	# ver docs/notas/match__interrupt_charges.md#bloco-2
	var recharge_total: int = maxi(1, tuning.recharge_beats)
	var initial_pips: int = clampi(tuning.starting_recharge_pips, 0, recharge_total - 1)
	var initial_cooldown: int = recharge_total - initial_pips
	_cooldown = {"blue": 0, "red": 0}
	for team in ["blue", "red"]:
		if not at_max(team):
			_cooldown[team] = initial_cooldown
		_rearm(team)

## ─────────────────────────── PERGUNTAS ───────────────────────────

## BARRA DE MANA ligada (2026-09-26): o INTERROMPER custa pips, não carga — todo
## mundo que pergunta por carga passa a ler a mana (ver scripts/match/hero_mana.gd).
func _mana():
	return game.hero_mana if game.hero_mana != null and game.hero_mana.tuning.enabled else null

func _mana_cost() -> int:
	return int(game.hero_mana.tuning.interrupt_cost)

## ROMPER adormecido? `.get` porque o editor aberto com o recurso velho em cache lê null.
## ver docs/notas/match__interrupt_charge_tuning.md#interrupt-enabled
static func dormant() -> bool:
	return DEFAULT_TUNING.get("interrupt_enabled") != true

func charges(team: String) -> int:
	if dormant():
		return 0
	if _mana() != null:
		return 1 if _mana().has(team, _mana_cost()) else 0
	return int(_charges.get(team, 0))

func cooldown_left(team: String) -> int:
	return int(_cooldown.get(team, 0))

func at_max(team: String) -> bool:
	if _mana() != null:
		return charges(team) > 0
	return charges(team) >= tuning.max_charges

## Esta obra endureceu e ainda deve uma leva: marca pra próxima virada.
func queue_bonus_wave(cell: Vector2i) -> void:
	if not _bonus_wave_cells.has(cell):
		_bonus_wave_cells.append(cell)

## "Esta célula despeja dobrado agora?" CONSOME a marca: a dívida é de uma
## leva só.
func take_bonus_wave(cell: Vector2i) -> bool:
	var at := _bonus_wave_cells.find(cell)
	if at < 0:
		return false
	_bonus_wave_cells.remove_at(at)
	return true

## Virada em que o blefe DESTE time foi mordido pela última vez (-1 = nunca).
func feint_bitten_beat(team: String) -> int:
	return int(_feint_bitten_beat.get(team, -1))

## "O blefe deste time foi mordido NESTA virada?"
func feint_bitten_now(team: String) -> bool:
	return feint_bitten_beat(team) == int(game.beat)

## Intensidade temporária do destaque do PIP recebido no início da virada.
func pip_flash(team: String) -> float:
	return _cue_strength(_pip_cue_ms, team, PIP_CUE_MS)

## Intensidade do destaque de uma carga que acabou de ficar pronta.
func ready_flash(team: String) -> float:
	return _cue_strength(_ready_cue_ms, team, READY_CUE_MS)

func _cue_strength(cues: Dictionary, team: String, duration_ms: float) -> float:
	var elapsed := float(Time.get_ticks_msec() - int(cues.get(team, -100000)))
	if elapsed < 0.0 or elapsed >= duration_ms:
		return 0.0
	var progress: float = elapsed / duration_ms
	return (1.0 - progress) * (1.0 - progress)

## "Dá pra cancelar agora?" — a ÚNICA pergunta que os pontos de decisão devem fazer…
## ver docs/notas/match__interrupt_charges.md#can-spend
func can_spend(team: String) -> bool:
	# OU BLEFA, OU INTERROMPE (2026-09-22): um blefe seu de pé desliga o
	# cancelamento, mesmo com carga na mão e mesmo com as cargas desligadas.
	# ver docs/notas/match__interrupt_charges.md#feint-lock
	if dormant() or FeintLock.blocks_interrupt(game, team):
		return false
	if _mana() != null:
		return _mana().has(team, _mana_cost())
	if not tuning.enabled:
		return true
	if charges(team) > 0:
		return true
	return tuning.overcharge_enabled and cooldown_left(team) > 0

## Quanto de OURO este cancelamento custa AGORA.
## ver docs/notas/match__interrupt_charges.md#gold-cost
func gold_cost(team: String) -> int:
	if _mana() != null:
		return 0
	if not tuning.enabled:
		return int(game.INTERRUPT_COST)
	if charges(team) > 0:
		return 0
	if not tuning.overcharge_enabled:
		# Sem carga e sem válvula não existe cancelamento — quem chamar isto aqui está…
		# ver docs/notas/match__interrupt_charges.md#bloco-5
		return int(game.INTERRUPT_COST)
	return maxi(0, cooldown_left(team)) * tuning.overcharge_gold_per_beat

## ─────────────────────────── VERBOS ───────────────────────────

## Gasta a carga do cancelamento que ACABOU de acontecer.
## ver docs/notas/match__interrupt_charges.md#spend
func spend(team: String) -> void:
	if _mana() != null:
		_mana().spend(team, _mana_cost())
		return
	if not tuning.enabled:
		return
	if charges(team) > 0:
		_charges[team] = charges(team) - 1
	# Sem carga aqui é a válvula de ouro (o ouro já foi debitado pelo chamador):
	# ela NÃO consome estoque, mas também não pode adiantar a recarga — quem
	# fura a fila continua esperando o mesmo tanto.
	_rearm(team)

## BLEFE MORDIDO: `feinter` blefou, `interrupter` cancelou o blefe e descobriu tarde…
## ver docs/notas/match__interrupt_charges.md#on-feint-bitten
func on_feint_bitten(feinter: String, interrupter: String) -> void:
	# FORA do teste de `enabled`: o registro é o fato, não a economia.
	_feint_bitten_beat[feinter] = int(game.beat)
	if not tuning.enabled:
		return
	if tuning.feint_bite_reward > 0:
		_grant(feinter, tuning.feint_bite_reward)
	if tuning.feint_bite_penalty > 0:
		_charges[interrupter] = maxi(0, charges(interrupter) - tuning.feint_bite_penalty)
		_rearm(interrupter)

## Anda o relógio da recarga UMA virada.
## ver docs/notas/match__interrupt_charges.md#on-beat-start
func on_beat_start(_beat: int) -> void:
	# Dívida órfã: a torre que devia a leva pode ter sido vendida, enviada ou
	# destruída antes de cobrar. Sem esta varredura a marca sobrevive e uma
	# torre futura na MESMA célula herdaria a leva dobrada.
	for i in range(_bonus_wave_cells.size() - 1, -1, -1):
		if not game.towers.has(_bonus_wave_cells[i]):
			_bonus_wave_cells.remove_at(i)
	# MANA: enche por tempo de combate, não por virada (ver hero_mana.gd).
	if not tuning.enabled or _mana() != null:
		return
	for team in ["blue", "red"]:
		if at_max(team):
			# Relógio parado no teto: sem isto, ficar cheio "acumularia" tempo e
			# a carga seguinte cairia instantânea assim que gastasse uma.
			_cooldown[team] = 0
			continue
		if cooldown_left(team) <= 0:
			_rearm(team)
			continue
		_cooldown[team] = cooldown_left(team) - 1
		_pip_cue_ms[team] = Time.get_ticks_msec()
		if cooldown_left(team) <= 0:
			_grant(team, 1)

## Adianta a recarga `beats` viradas (o AFIAR da base, ver HeroPrepare): um
## pip da régua, não uma carga inteira. Fechou a régua, a carga entra.
func advance_recharge(team: String, beats: int) -> void:
	if _mana() != null:
		_mana().set_pips(team, _mana().value(team) + float(beats))
		return
	if not tuning.enabled or beats <= 0 or at_max(team):
		return
	if cooldown_left(team) <= 0:
		_rearm(team)
	_cooldown[team] = maxi(cooldown_left(team) - beats, 0)
	_pip_cue_ms[team] = Time.get_ticks_msec()
	if cooldown_left(team) <= 0:
		_grant(team, 1)

## ─────────────────────────── INTERNO ───────────────────────────

func _grant(team: String, amount: int) -> void:
	var previous: int = charges(team)
	_charges[team] = mini(previous + amount, tuning.max_charges)
	if int(_charges[team]) > previous:
		_ready_cue_ms[team] = Time.get_ticks_msec()
	_rearm(team)

## AULA (tutorial solo, FirstMatchCoach): acerta o estoque pra a plaquinha
## contar a história do cartão — "cheia" antes do golpe, "zero" depois dele.
func lesson_set(team: String, amount: int) -> void:
	if _mana() != null:
		_mana().set_pips(team, float(amount * _mana_cost()))
		return
	var previous: int = charges(team)
	_charges[team] = clampi(amount, 0, tuning.max_charges)
	if int(_charges[team]) > previous:
		_ready_cue_ms[team] = Time.get_ticks_msec()
	_rearm(team)

## Liga o relógio quando falta carga e ele está parado; desliga no teto.
## ver docs/notas/match__interrupt_charges.md#rearm
func _rearm(team: String) -> void:
	if at_max(team):
		_cooldown[team] = 0
		return
	if cooldown_left(team) <= 0:
		_cooldown[team] = maxi(1, tuning.recharge_beats)

## ─────────────────────────── ONLINE ─────────────────────────── Ver o bloco ONLINE…
## ver docs/notas/match__interrupt_charges.md#net-state

func net_state() -> Dictionary:
	return {
		"ic_blue": charges("blue"), "ic_red": charges("red"),
		"ic_blue_cd": cooldown_left("blue"), "ic_red_cd": cooldown_left("red"),
		"ic_blue_bit": feint_bitten_beat("blue"), "ic_red_bit": feint_bitten_beat("red"),
		# Vector2i não atravessa o pacote: vai plano, [x1, y1, x2, y2, ...].
		"ic_bonus_wave": _bonus_wave_flat(),
	}

func _bonus_wave_flat() -> Array:
	var flat: Array = []
	for cell in _bonus_wave_cells:
		flat.append(int(cell.x))
		flat.append(int(cell.y))
	return flat

func load_net_state(snap: Dictionary) -> void:
	var old_charges := {"blue": charges("blue"), "red": charges("red")}
	var old_cooldown := {"blue": cooldown_left("blue"), "red": cooldown_left("red")}
	_charges["blue"] = int(snap.get("ic_blue", charges("blue")))
	_charges["red"] = int(snap.get("ic_red", charges("red")))
	_cooldown["blue"] = int(snap.get("ic_blue_cd", cooldown_left("blue")))
	_cooldown["red"] = int(snap.get("ic_red_cd", cooldown_left("red")))
	_feint_bitten_beat["blue"] = int(snap.get("ic_blue_bit", feint_bitten_beat("blue")))
	_feint_bitten_beat["red"] = int(snap.get("ic_red_bit", feint_bitten_beat("red")))
	if snap.has("ic_bonus_wave"):
		var flat: Array = snap.get("ic_bonus_wave", [])
		_bonus_wave_cells = []
		for i in range(0, flat.size() - 1, 2):
			_bonus_wave_cells.append(Vector2i(int(flat[i]), int(flat[i + 1])))
	var now := Time.get_ticks_msec()
	for team in ["blue", "red"]:
		if charges(team) > int(old_charges[team]):
			_ready_cue_ms[team] = now
		if cooldown_left(team) < int(old_cooldown[team]):
			_pip_cue_ms[team] = now

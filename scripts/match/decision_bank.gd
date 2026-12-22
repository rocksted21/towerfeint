extends RefCounted
class_name DecisionBank
## decision_bank.gd — o BANCO DE TEMPO da fase de decisão (2026-09-16): 14s
## normais por janela + até 10s guardados por jogador. Decidiu em 3s, guardou
## 11; demorou 15s, gastou 1 do banco. Prazo PESSOAL vencido = a jogada entra
## sozinha. É a punição por enrolar que faltava (ver
## [[project_fase_decisao_vs_combate]] item 8).
## ver docs/notas/match__decision_bank.md#cabecalho

const TUNING: DecisionBankTuning = preload("res://tuning/decision_bank_tuning.tres")

var game: Node2D

## Segundos guardados por time (escala 1x).
var _bank := {"blue": 0.0, "red": 0.0}
## Banco de cada time NO INSTANTE em que a janela atual abriu — é ele que
## define o prazo pessoal desta janela (o banco vivo muda ao entregar).
var _open_bank := {"blue": 0.0, "red": 0.0}
## Virada em que cada time já entregou a jogada (-1 = ainda não nesta).
var _commit_beat := {"blue": -1, "red": -1}
## elapsed() da janela no instante em que cada time entregou — congela o
## relógio DELE (o outro segue correndo com o banco próprio).
var _commit_elapsed := {"blue": 0.0, "red": 0.0}
## Virada da janela aberta (-1 = nenhuma).
var _window_beat := -1


func _init(match_node: Node2D) -> void:
	game = match_node
	_bank = {"blue": TUNING.start_seconds, "red": TUNING.start_seconds}


## O banco está mandando na janela? Fora da partida guiada (a aula tem ritmo
## próprio) e só com a separação de fases ligada.
func enabled() -> bool:
	if not TUNING.enabled or not TurnPhase.TUNING.enabled:
		return false
	return not MatchConfig.simplified_run()


func bank(team: String) -> float:
	return float(_bank.get(team, 0.0))


## Quem precisa ENTREGAR jogada nesta máquina (host/solo): o azul sempre; o
## vermelho só quando é outro celular de verdade.
func _needs_commit(team: String) -> bool:
	if team == "blue":
		return true
	return game.net_match != null and game.net_match.is_host() \
		and not TeachingPuppet.host_may_close_alone(game)


## Duração da JANELA inteira, em segundos de 1x: base + o MAIOR banco entre
## quem precisa entregar. Cada um só enxerga o próprio prazo (ver personal_*).
func window_seconds() -> float:
	var longest := 0.0
	for team in ["blue", "red"]:
		if _needs_commit(team):
			longest = maxf(longest, bank(team))
	return TUNING.base_seconds + longest


## RevealPhase._begin_order_reveal, logo depois de reveal_started_ms.
func on_window_opened() -> void:
	_window_beat = game.beat
	for team in ["blue", "red"]:
		_open_bank[team] = bank(team)


## Prazo pessoal desta janela, em segundos de PAREDE. A janela nunca acelera
## (o 3x saiu em 2026-09-22), então parede e simulação são a mesma coisa aqui.
func personal_total(team: String) -> float:
	return TUNING.base_seconds + float(_open_bank.get(team, 0.0))


func personal_left(team: String) -> float:
	if not game.turn_phase.deciding():
		return 0.0
	return maxf(0.0, personal_total(team) - _used(team))


## Quanto da janela ESTE time consumiu: entregou = o relógio dele parou ali,
## sem volta; ainda decidindo = o tempo vivo da janela.
func _used(team: String) -> float:
	if int(_commit_beat.get(team, -1)) == game.beat:
		return float(_commit_elapsed.get(team, 0.0))
	return game.turn_phase.elapsed()


## Que fração do prazo pessoal é BANCO (a parte que se gasta por último).
func personal_bank_fraction(team: String) -> float:
	var total: float = TUNING.base_seconds + float(_open_bank.get(team, 0.0))
	if total <= 0.0:
		return 0.0
	return clampf(float(_open_bank.get(team, 0.0)) / total, 0.0, 1.0)


## Já passou dos segundos normais — está comendo o banco agora?
func spending(team: String) -> bool:
	if not game.turn_phase.deciding() or _window_beat != game.beat:
		return false
	if int(_commit_beat.get(team, -1)) == game.beat:
		return false
	return game.turn_phase.elapsed() > TUNING.base_seconds


## O que este time teria no banco se entregasse AGORA. É o número da placa
## enquanto ele decide; fora da janela é o banco guardado.
func shown_bank(team: String) -> float:
	if not spending(team):
		return bank(team)
	var used: float = _used(team)
	return clampf(float(_open_bank.get(team, 0.0)) + TUNING.base_seconds - used, 0.0, TUNING.max_seconds)


## A jogada deste time ENTROU (ordem ou PASSEI). Chamar ANTES de fechar a
## janela — a conta usa o elapsed dela. Só host/solo: no cliente o banco chega
## pronto no retrato.
## ver docs/notas/match__decision_bank.md#note-commit
func note_commit(team: String) -> void:
	if not enabled() or not game.turn_phase.deciding():
		return
	if _window_beat != game.beat or int(_commit_beat.get(team, -1)) == game.beat:
		return
	_commit_beat[team] = game.beat
	var used: float = game.turn_phase.elapsed()
	_commit_elapsed[team] = used
	# No cliente o banco chega pronto no retrato; aqui só congela o relógio.
	if game.net_match != null and game.net_match.is_client():
		return
	_bank[team] = clampf(bank(team) + (TUNING.base_seconds - used), 0.0, TUNING.max_seconds)


## A janela fechou por prazo/fora: quem não entregou pagou a janela inteira.
## Chamar ANTES de zerar reveal_until_ms (note_commit exige a janela aberta).
func on_window_closed() -> void:
	if not enabled() or _window_beat != game.beat:
		return
	if game.net_match != null and game.net_match.is_client():
		return
	for team in ["blue", "red"]:
		if _needs_commit(team):
			note_commit(team)


## Rede de segurança de on_window_closed, pra janela que já fechou: o
## elapsed() continua válido (reveal_started_ms não é zerado no fechamento),
## limitado ao prazo pessoal.
func _settle_unpaid() -> void:
	if game.net_match != null and game.net_match.is_client():
		return
	for team in ["blue", "red"]:
		if not _needs_commit(team) or int(_commit_beat.get(team, -1)) == game.beat:
			continue
		_commit_beat[team] = game.beat
		var used: float = minf(game.turn_phase.elapsed(), personal_total(team))
		_commit_elapsed[team] = used
		_bank[team] = clampf(bank(team) + (TUNING.base_seconds - used), 0.0, TUNING.max_seconds)


## PRAZO PESSOAL: quem estourou o próprio tempo entrega sozinho. Chamada todo
## quadro de TurnPhase.tick, host e cliente (cada um cuida do seu lado; o host
## também força o do cliente, que é quem manda).
## ver docs/notas/match__decision_bank.md#enforce
func enforce() -> void:
	if not enabled() or _window_beat != game.beat:
		return
	# A janela sumiu por um caminho que não passou por on_window_closed (thaw
	# direto, janela órfã, bancada zerando reveal_until_ms): cobra quem ficou
	# devendo, com o tempo que a janela chegou a ficar aberta.
	if not game.turn_phase.deciding():
		_settle_unpaid()
		return
	if game.first_match_coach != null and game.first_match_coach.holding_time():
		return
	var elapsed: float = game.turn_phase.elapsed()
	var local: String = game._local_build_team()
	if game.net_match != null and game.net_match.is_client():
		if not game.turn_phase.local_committed_this_beat() and elapsed >= personal_total(local):
			game.turn_phase.commit_now()
		return
	for team in ["blue", "red"]:
		if not _needs_commit(team) or int(_commit_beat.get(team, -1)) == game.beat:
			continue
		if elapsed < personal_total(team):
			continue
		if team == local:
			game.turn_phase.commit_now()
		elif game.net_match != null:
			game.net_match.force_client_pass()


## ─────────────────────────── ONLINE ───────────────────────────
## Mesmo padrão de InterruptCharges.net_state: chaves curtas, cliente aplica cru.
func net_state() -> Dictionary:
	return {
		"db_bl": bank("blue"), "db_rd": bank("red"),
		"db_ob": float(_open_bank["blue"]), "db_or": float(_open_bank["red"]),
		"db_wb": _window_beat,
	}


func load_net_state(snap: Dictionary) -> void:
	if not snap.has("db_bl"):
		return
	_bank["blue"] = float(snap.get("db_bl", bank("blue")))
	_bank["red"] = float(snap.get("db_rd", bank("red")))
	_open_bank["blue"] = float(snap.get("db_ob", _open_bank["blue"]))
	_open_bank["red"] = float(snap.get("db_or", _open_bank["red"]))
	_window_beat = int(snap.get("db_wb", _window_beat))

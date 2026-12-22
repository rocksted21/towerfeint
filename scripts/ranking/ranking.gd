extends Node
## ranking.gd — autoload Ranking. PONTOS de partida online (vitória soma,
## derrota tira) + placar de vitórias/derrotas, guardados no aparelho e
## espelhados no leaderboard do LootLocker. A CONTA vem do autoload Account
## (Account.key()) — o nome digitado é só etiqueta, nunca identidade.
## ver docs/notas/ranking__ranking.md#cabecalho

signal changed
## Chegou a lista do topo. Cada item: {rank, name, level, points, wins, losses, me}.
signal top_received(entries: Array)
## A temporada virou e ficou um prêmio pra anunciar (ver `pending_prize`).
signal season_rolled(prize: Dictionary)

const TUNING: RankingTuning = preload("res://tuning/ranking_tuning.tres")
const SAVE_PATH := "user://ranking.cfg"

var points := 0
var wins := 0
var losses := 0
## Posição no leaderboard; 0 = ainda sem posição (nunca jogou ou sem rede).
var rank := 0
## Resultado da última partida pra tela de fim ("+25 PTS").
var last_delta := 0
## Pontos do rival DESTA partida. -1 = não chegou; aí a partida vale o valor
## seco. ver docs/notas/ranking__ranking.md#forca-do-rival
var rival_points := -1

## Índice da temporada em que este save está. -1 = conta nova, ainda sem
## temporada. ver docs/notas/ranking__season.md#cabecalho
var season := RankedSeason.NONE
## MAIOR pontuação alcançada na temporada de agora — é ela que paga o prêmio,
## não a do fim. ver docs/notas/ranking__season.md#pico
var peak := 0
## Partidas ranqueadas jogadas nesta temporada (quem não jogou não ganha
## prêmio) e quantas delas foram vitória. As derrotas são a diferença.
var season_matches := 0
var season_wins := 0
## Prêmio da temporada que acabou, esperando ser anunciado. Vazio = nada a
## mostrar. {season, tier, tier_name, crystals}
var pending_prize := {}

## A última busca de topo chegou a FALAR com o servidor? Separa "sem rede" de
## "ranking ainda vazio" nas telas. ver docs/notas/ranking__ranking.md#top-online
var top_online := false

## Conta em uso (Account.key()). Vazio = ainda sem conta.
var _account := ""
## Partida ranqueada aberta; se o app morrer no meio, vira derrota no próximo boot.
var _match_open := false
## Tem placar local que o servidor ainda não recebeu.
var _unsent := false
var _busy := false
## Pediram sync enquanto outro rodava: roda de novo no fim.
var _again := false

func _ready() -> void:
	Account.changed.connect(_on_account_changed)
	NetManager.ranked_profile_received.connect(_on_rival_points)
	_use_account(Account.key())

func online_enabled() -> bool:
	return Account.online_enabled()

## Esta partida conta pro ranking? Só a que saiu da FILA ranqueada: sala com
## amigo, aula e partida guiada ficam de fora. ver docs/notas/net__matchmaking.md#ranked
func counts_this_match() -> bool:
	return (
		MatchConfig.mode == MatchConfig.Mode.ONLINE
		and MatchConfig.online_active
		and MatchConfig.ranked
		and not MatchConfig.teaching_match
		and not MatchConfig.first_match_coached
		and not _account.is_empty()
	)

## Chamado quando a partida online monta (net_match.setup).
func begin_match() -> void:
	if not counts_this_match():
		return
	refresh_season()
	_match_open = true
	last_delta = 0
	_save()

## Chamado uma vez na tela de fim (match_ui_game_over).
func record_match_end(local_won: bool, is_draw: bool) -> void:
	if not counts_this_match():
		return
	_match_open = false
	if is_draw:
		last_delta = 0
		_save()
		return
	_apply_result(local_won)

func _on_account_changed() -> void:
	var key := Account.key()
	if key == _account:
		sync()  # mesma conta (mudou só o nome ou a sessão): reaproveita
		return
	_use_account(key)

## Troca de conta: zera o que está na memória e carrega o save daquela conta.
func _use_account(key: String) -> void:
	_account = key
	points = TUNING.start_points
	wins = 0
	losses = 0
	rank = 0
	last_delta = 0
	_match_open = false
	_unsent = false
	season = RankedSeason.NONE
	peak = TUNING.start_points
	season_matches = 0
	season_wins = 0
	pending_prize = {}
	_load()
	if _match_open:
		_match_open = false
		_apply_result(false)
	refresh_season()
	changed.emit()
	sync()

func _on_rival_points(value: int) -> void:
	rival_points = value

## A fila chama ao começar a procurar: o rival da partida passada não vale mais.
func forget_rival() -> void:
	rival_points = -1

## Índice da faixa (0 = a mais baixa). Sem argumento, a faixa de agora.
func tier_index(value: int = -1) -> int:
	var pontos := points if value < 0 else value
	var achou := 0
	for i in range(TUNING.tier_floors.size()):
		if pontos >= int(TUNING.tier_floors[i]):
			achou = i
	return achou

func tier_name() -> String:
	var i := tier_index()
	return str(TUNING.tier_names[i]) if i < TUNING.tier_names.size() else ""

## O PISO da faixa de agora. ver docs/notas/ranking__ranking.md#piso
func tier_floor() -> int:
	var i := tier_index()
	return int(TUNING.tier_floors[i]) if i < TUNING.tier_floors.size() else TUNING.floor_points

## Quanto vale a partida contra ESTE rival.
## ver docs/notas/ranking__ranking.md#forca-do-rival
func _match_delta(won: bool) -> int:
	var ajuste := 0
	if rival_points >= 0 and TUNING.strength_step > 0:
		ajuste = clampi(
			int(float(rival_points - points) / float(TUNING.strength_step)),
			-TUNING.strength_max, TUNING.strength_max)
	if won:
		return maxi(1, TUNING.win_points + ajuste)
	return -maxi(1, TUNING.loss_points - ajuste)

func _apply_result(won: bool) -> void:
	var before := points
	var delta := _match_delta(won)
	if won:
		wins += 1
		points += delta
	else:
		losses += 1
		# O PISO segura aqui: quem chegou em OURO não volta pra FERRO.
		points = maxi(maxi(TUNING.floor_points, tier_floor()), points + delta)
	peak = maxi(peak, points)
	season_matches += 1
	if won:
		season_wins += 1
	last_delta = points - before
	_unsent = true
	_save()
	changed.emit()
	sync()

## ══════════════════════════ TEMPORADA ══════════════════════════
## As datas e as contas moram em RankedSeason; aqui só se aplica o que ela
## diz. ver docs/notas/ranking__season.md#cabecalho

## Roda a virada de temporada se for o caso. É barato e idempotente: pode ser
## chamado toda vez que uma tela abre.
func refresh_season() -> void:
	# Sem a hora do servidor não vira: o relógio do celular não decide nada.
	# ver docs/notas/ranking__season.md#relogio-do-servidor
	if not RankedSeason.enabled() or _account.is_empty() or not ServerClock.known():
		return
	var agora := RankedSeason.index_now()
	# Save de temporada "do futuro" (relógio adiantado antes desta correção):
	# espera o tempo real alcançar em vez de virar pra trás.
	if season != RankedSeason.NONE and agora <= season:
		return
	# Conta nova (ou save antigo, de antes da temporada existir): entra na
	# temporada de agora sem perder ponto nenhum e sem prêmio.
	if season == RankedSeason.NONE:
		season = agora
		peak = maxi(peak, points)
		_save()
		return
	_roll_season(agora)

## A VIRADA. Ficou meses sem abrir o jogo? Cai UMA vez só e ganha UM prêmio —
## somar quedas de temporadas que ele não jogou seria só punir quem voltou.
func _roll_season(agora: int) -> void:
	# Progression nasce DEPOIS do Ranking na lista de autoloads: no boot o
	# `store` dele ainda pode ser nulo. Sem quem receba o prêmio, a virada
	# espera a próxima chamada — qualquer tela abrindo serve.
	if Progression.store == null:
		return
	var premiou := season_matches > 0
	if premiou:
		var tier := tier_index(peak)
		var cristais := RankedSeason.prize_for_tier(tier)
		# O prêmio é PAGO já; o `pending_prize` é só o anúncio, e some quando a
		# tela mostrar. Assim ninguém perde cristal por fechar o jogo antes.
		Progression.grant_crystals(cristais)
		pending_prize = {
			"season": season,
			"tier": tier,
			"tier_name": tier_label(tier),
			"crystals": cristais,
		}
	points = RankedSeason.points_after_reset(points, TUNING.floor_points)
	season = agora
	peak = points
	season_matches = 0
	season_wins = 0
	_unsent = true
	_save()
	# Só anuncia o prêmio DESTA virada: um `pending_prize` antigo que ele
	# ainda não leu continua guardado, mas não volta a piscar.
	if premiou:
		season_rolled.emit(pending_prize)
	changed.emit()
	sync()

## A tela mostrou o prêmio: apaga o aviso (os cristais já foram pagos).
func claim_prize() -> void:
	if pending_prize.is_empty():
		return
	pending_prize = {}
	_save()

## Onde a próxima faixa começa. 0 = já está na última.
func next_tier_points() -> int:
	var i := tier_index() + 1
	return int(TUNING.tier_floors[i]) if i < TUNING.tier_floors.size() else 0

## Quantas faixas existem (a tela da temporada lista o prêmio de cada uma).
func tier_count() -> int:
	return TUNING.tier_names.size()

## Nome da faixa de um índice qualquer (a de agora é `tier_name()`).
func tier_label(index: int) -> String:
	return str(TUNING.tier_names[index]) if index < TUNING.tier_names.size() else ""

## Login + nome + envia o que estiver pendente + busca a posição.
func sync() -> void:
	if not Account.online_enabled() or _account.is_empty():
		return
	if _busy:
		_again = true
		return
	_busy = true
	_again = false
	var account := _account
	if not Account.signed_in():
		var entrou: bool = await Account.ensure_session()
		if account != _account or not entrou:
			_finish_sync()
			return
	# A hora do servidor acabou de chegar: pode ser a vez da virada.
	refresh_season()
	if _unsent:
		var sent: Dictionary = await Account.client().submit(points, _metadata())
		if account == _account and sent["ok"]:
			_unsent = false
			rank = int(sent["data"].get("rank", rank))
			_save()
	else:
		await _pull_member(account)
	_finish_sync()

func _finish_sync() -> void:
	_busy = false
	changed.emit()
	if _again:
		sync()

## Pede o topo. Sem rede, devolve só a própria linha salva no aparelho.
func request_top() -> void:
	top_online = false
	if Account.online_enabled():
		while _busy:
			await get_tree().process_frame
		if not Account.signed_in():
			await sync()
		if Account.signed_in():
			var reply: Dictionary = await Account.client().top(TUNING.top_count)
			if reply["ok"]:
				top_online = true
				top_received.emit(_parse_items(reply["data"].get("items", [])))
				return
	top_received.emit([] if wins + losses == 0 else [_my_entry()])

func _pull_member(account: String) -> void:
	var reply: Dictionary = await Account.client().get_member()
	if account != _account or not reply["ok"]:
		return
	var data: Dictionary = reply["data"]
	# Mesmo nome jogado em outro aparelho: o servidor sabe mais que o save local.
	var remote := _parse_metadata(str(data.get("metadata", "")))
	var remote_old: bool = remote.season >= 0 and remote.season < season
	if int(data.get("rank", 0)) > 0 and not remote_old and remote.wins + remote.losses >= wins + losses:
		points = int(data.get("score", points))
		wins = remote.wins
		losses = remote.losses
	rank = int(data.get("rank", 0))
	_save()

## `items` chega Nil quando o leaderboard ainda não tem ninguém — o LootLocker
## manda null em vez de lista vazia, e aí `.get("items", [])` não salva.
func _parse_items(items) -> Array:
	var out: Array = []
	if not items is Array:
		return out
	var agora := RankedSeason.index_now()
	for item in items:
		if not item is Dictionary:
			continue
		var player: Dictionary = item.get("player", {}) if item.get("player") is Dictionary else {}
		var record := _parse_metadata(str(item.get("metadata", "")))
		var player_name := str(player.get("name", "")).strip_edges()
		var pontos := int(item.get("score", 0))
		# Ainda não abriu o jogo desde a virada: mostra já com a queda.
		# ver docs/notas/ranking__season.md#lista-na-virada
		if record.season >= 0 and record.season < agora:
			pontos = RankedSeason.points_after_reset(pontos, TUNING.floor_points)
		out.append({
			"rank": 0,
			"name": player_name if not player_name.is_empty() else "???",
			"level": record.level,
			"points": pontos,
			"wins": record.wins,
			"losses": record.losses,
			"me": int(player.get("id", -1)) == Account.player_id,
		})
	# A queda pode trocar a ordem: reordena e renumera aqui.
	out.sort_custom(func(a, b): return a.points > b.points)
	for i in range(out.size()):
		out[i].rank = i + 1
		if out[i].me and rank != i + 1:
			rank = i + 1
			changed.emit()
	return out

func _my_entry() -> Dictionary:
	return {"rank": rank, "name": Account.display_name,
		"level": Progression.account_level(), "points": points,
		"wins": wins, "losses": losses, "me": true}

## Vitórias, derrotas, nível de conta e temporada viajam no metadata como
## "V-D-NV-T". Sem temporada ainda (NONE), vai sem o T.
func _metadata() -> String:
	var texto := "%d-%d-%d" % [wins, losses, Progression.account_level()]
	return texto + ("-%d" % season if season >= 0 else "")

## Aceita também os formatos antigos "V-D" e "V-D-NV" (nível 0 e
## temporada -1 = desconhecidos).
func _parse_metadata(text: String) -> Dictionary:
	var out := {"wins": 0, "losses": 0, "level": 0, "season": -1}
	var parts := text.split("-")
	if parts.size() < 2:
		return out
	for part in parts:
		if not part.is_valid_int():
			return out
	out.wins = int(parts[0])
	out.losses = int(parts[1])
	if parts.size() >= 3:
		out.level = int(parts[2])
	if parts.size() >= 4:
		out.season = int(parts[3])
	return out

## Uma seção do save por conta, pra duas contas no mesmo aparelho não se misturarem.
func _section() -> String:
	return "conta_" + _account.uri_encode()

func _load() -> void:
	var config := ConfigFile.new()
	if _account.is_empty() or config.load(SAVE_PATH) != OK:
		return
	var section := _section()
	points = int(config.get_value(section, "points", points))
	wins = int(config.get_value(section, "wins", 0))
	losses = int(config.get_value(section, "losses", 0))
	rank = int(config.get_value(section, "rank", 0))
	_match_open = bool(config.get_value(section, "match_open", false))
	_unsent = bool(config.get_value(section, "unsent", false))
	season = int(config.get_value(section, "season", RankedSeason.NONE))
	peak = int(config.get_value(section, "peak", points))
	season_matches = int(config.get_value(section, "season_matches", 0))
	season_wins = int(config.get_value(section, "season_wins", 0))
	var premio = config.get_value(section, "pending_prize", {})
	pending_prize = premio if premio is Dictionary else {}

func _save() -> void:
	if _account.is_empty():
		return
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	var section := _section()
	config.set_value(section, "points", points)
	config.set_value(section, "wins", wins)
	config.set_value(section, "losses", losses)
	config.set_value(section, "rank", rank)
	config.set_value(section, "match_open", _match_open)
	config.set_value(section, "unsent", _unsent)
	config.set_value(section, "season", season)
	config.set_value(section, "peak", peak)
	config.set_value(section, "season_matches", season_matches)
	config.set_value(section, "season_wins", season_wins)
	config.set_value(section, "pending_prize", pending_prize)
	config.save(SAVE_PATH)

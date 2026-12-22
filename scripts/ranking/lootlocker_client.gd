extends Node
class_name LootLockerClient
## lootlocker_client.gd — as 5 chamadas REST do LootLocker que o ranking usa.
## Não sabe regra de pontos; quem manda é o autoload Ranking (ranking.gd).
## Toda função devolve {"ok": bool, "code": int, "data": Dictionary}.
## ver docs/notas/ranking__ranking.md#lootlocker

var tuning: RankingTuning
var session_token := ""
var player_id := 0
## Id público do jogador — é o que o jogo guarda como CONTA (ver account.gd).
var public_uid := ""

func _init(ranking_tuning: RankingTuning) -> void:
	tuning = ranking_tuning

func enabled() -> bool:
	return not tuning.game_key.strip_edges().is_empty()

func logout() -> void:
	session_token = ""
	player_id = 0
	public_uid = ""

func logged_in() -> bool:
	return not session_token.is_empty()

## Login de convidado. `identifier` é o nome em minúsculas (PlayerProfile.account_key).
func login(identifier: String) -> Dictionary:
	var result := await _call(HTTPClient.METHOD_POST, "/game/v2/session/guest", {
		"game_key": tuning.game_key.strip_edges(),
		"player_identifier": identifier,
		"game_version": tuning.game_version,
	}, false)
	_adopt(result)
	return result

## Login de VERDADE: o id_token vem do Google e quem confere é o LootLocker.
## ver docs/notas/account__account.md#login-google
func login_google(id_token: String) -> Dictionary:
	var result := await _call(HTTPClient.METHOD_POST, "/game/session/google", {
		"game_key": tuning.game_key.strip_edges(),
		"id_token": id_token,
		"game_version": tuning.game_version,
		"platform": _platform(),
		"development_mode": tuning.development_mode,
	}, false)
	_adopt(result)
	return result

## ─────────────────────── CONTA POR E-MAIL (White Label) ───────────────────────
## Três chamadas, nesta ordem: sign_up (uma vez por jogador) -> white_label_login
## (devolve um token do LOGIN, que não é sessão de jogo) -> session_white_label
## (troca esse token pela sessão de verdade). As duas primeiras não usam sessão
## e vão com o cabeçalho domain-key. ver docs/notas/account__doors.md#email

func white_label_enabled() -> bool:
	return enabled() and not tuning.white_label_domain_key.strip_edges().is_empty()

## Cria o usuário. O LootLocker exige senha de 8+ caracteres.
func sign_up_white_label(email: String, password: String) -> Dictionary:
	return await _call(HTTPClient.METHOD_POST, "/white-label-login/sign-up", {
		"email": email,
		"password": password,
	}, false, _white_label_headers())

## Confere e-mail e senha. Devolve `session_token` do LOGIN (não serve pro jogo).
func white_label_login(email: String, password: String, remember: bool = true) -> Dictionary:
	return await _call(HTTPClient.METHOD_POST, "/white-label-login/login", {
		"email": email,
		"password": password,
		"remember": remember,
	}, false, _white_label_headers())

## Troca o token do login pela SESSÃO DE JOGO — daqui sai o player_id/public_uid.
func session_white_label(email: String, login_token: String) -> Dictionary:
	var result := await _call(HTTPClient.METHOD_POST, "/game/v2/session/white-label", {
		"game_key": tuning.game_key.strip_edges(),
		"email": email,
		"token": login_token,
		"game_version": tuning.game_version,
	}, false)
	_adopt(result)
	return result

## Manda o e-mail de "esqueci a senha". Não exige sessão.
func request_password_reset(email: String) -> Dictionary:
	return await _call(HTTPClient.METHOD_POST, "/white-label-login/request-reset-password", {
		"email": email,
	}, false, _white_label_headers())

func _white_label_headers() -> PackedStringArray:
	return PackedStringArray([
		"domain-key: " + tuning.white_label_domain_key.strip_edges(),
		"is-development: " + ("true" if tuning.development_mode else "false"),
	])

func _adopt(result: Dictionary) -> void:
	if not result["ok"]:
		return
	session_token = str(result["data"].get("session_token", ""))
	player_id = int(result["data"].get("player_id", 0))
	public_uid = str(result["data"].get("public_uid", ""))
	result["ok"] = logged_in()

## Qual cliente OAuth assinou o token (o LootLocker cobra isso no corpo).
func _platform() -> String:
	match OS.get_name():
		"Android": return "android"
		"iOS": return "ios"
		"Web": return "web"
		_: return "desktop"

func set_player_name(player_name: String) -> Dictionary:
	return await _call(HTTPClient.METHOD_PATCH, "/game/player/name", {"name": player_name})

func get_player_name() -> Dictionary:
	return await _call(HTTPClient.METHOD_GET, "/game/player/name")

## Player Storage: chave/valor em texto, privado da conta. É onde mora o
## progresso (ver scripts/progression/progression_cloud.gd).
func get_storage() -> Dictionary:
	return await _call(HTTPClient.METHOD_GET, "/game/v1/player/storage")

func set_storage(key: String, value: String) -> Dictionary:
	return await _call(HTTPClient.METHOD_POST, "/game/v1/player/storage", {
		"payload": [{"key": key, "value": value, "order": 1, "is_public": false}],
	})

func get_member() -> Dictionary:
	return await _call(HTTPClient.METHOD_GET, "/game/leaderboards/%s/member/%d" % [_board(), player_id])

func submit(score: int, metadata: String) -> Dictionary:
	return await _call(HTTPClient.METHOD_POST, "/game/leaderboards/%s/submit" % _board(), {
		"member_id": str(player_id),
		"score": score,
		"metadata": metadata,
	})

func top(count: int) -> Dictionary:
	return await _call(HTTPClient.METHOD_GET, "/game/leaderboards/%s/list?count=%d" % [_board(), count])

func _board() -> String:
	return tuning.leaderboard_key.strip_edges().uri_encode()

func _call(method: int, path: String, body: Dictionary = {}, with_session: bool = true, extra_headers: PackedStringArray = PackedStringArray()) -> Dictionary:
	var request := HTTPRequest.new()
	request.timeout = tuning.request_timeout_seconds
	add_child(request)
	var headers := PackedStringArray(["Content-Type: application/json", "LL-Version: 2021-03-01"])
	if with_session:
		headers.append("x-session-token: " + session_token)
	for header in extra_headers:
		headers.append(header)
	var payload := "" if method == HTTPClient.METHOD_GET else JSON.stringify(body)
	var url := tuning.base_url.strip_edges().trim_suffix("/") + path
	if request.request(url, headers, method, payload) != OK:
		request.queue_free()
		return {"ok": false, "code": 0, "data": {}}
	var reply: Array = await request.request_completed
	request.queue_free()
	ServerClock.absorb(reply[2])
	var code := int(reply[1])
	var parsed = JSON.parse_string((reply[3] as PackedByteArray).get_string_from_utf8())
	var data: Dictionary = parsed if parsed is Dictionary else {}
	var ok := int(reply[0]) == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 300
	return {"ok": ok, "code": code, "data": data}

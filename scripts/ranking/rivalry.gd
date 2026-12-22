extends Node
## rivalry.gd — autoload Rivalry. Placar de vitórias contra CADA rival online,
## guardado no aparelho pelo NOME do rival sem diferença de maiúscula
## (PlayerProfile.account_key).
## O HOST manda o placar dele no payload da partida: os dois aparelhos mostram
## o mesmo número no VS e o cliente adota esse número ao fim da partida.
## ver docs/notas/ranking__rivalry.md#cabecalho

const SAVE_PATH := "user://rivalry.cfg"

## O rival da sala atual (chega pelo NetManager ainda no lobby).
## Chave do rival = nome em minúsculas.
var remote_uid := ""
var remote_name := ""
## Placar desta partida por TIME: {"blue": vitórias do azul, "red": do vermelho}.
## Vazio = partida sem placar (solo, aula, rival sem id).
var match_score := {}
## Nome de cada time pro VS: {"blue": "...", "red": "..."}.
var match_names := {}
## Rival desta partida, travado no começo: se ele cair no meio, a vitória
## ainda precisa saber de quem foi.
var _match_uid := ""
var _match_rival_name := ""

func _ready() -> void:
	NetManager.player_name_received.connect(_on_remote_name)
	NetManager.peer_left.connect(func(_id: int): _forget_rival())
	NetManager.disconnected.connect(_forget_rival)

func _on_remote_name(player_name: String) -> void:
	remote_name = player_name
	remote_uid = PlayerProfile.account_key(player_name)

## HOST: bloco que vai no net_payload.
func payload() -> Dictionary:
	if remote_uid.is_empty() or MatchConfig.teaching_match or MatchConfig.first_match_coached:
		apply_payload({})
		return {}
	var record := _record(remote_uid)
	var my_team := "blue" if NetManager.sim_is_host() else "red"
	var other := "red" if my_team == "blue" else "blue"
	var data := {
		my_team: record.x, other: record.y,
		"names": {my_team: PlayerProfile.player_name, other: remote_name},
	}
	apply_payload(data)
	return data

## Começo da partida (host via payload(), cliente via MatchConfig): guarda o
## placar que valerá no VS.
func apply_payload(data) -> void:
	match_score = {}
	match_names = {}
	_match_uid = remote_uid
	_match_rival_name = remote_name
	if _match_uid.is_empty() or not data is Dictionary or not data.has("blue") or not data.has("red"):
		return
	match_score = {"blue": int(data["blue"]), "red": int(data["red"])}
	var names = data.get("names", {})
	if names is Dictionary:
		match_names = {"blue": str(names.get("blue", "")), "red": str(names.get("red", ""))}

## Tem placar pra mostrar/somar NESTA partida (só online, fora da aula).
func has_score() -> bool:
	return not match_score.is_empty() and _counts()

## Chamado uma vez na tela de fim. Soma a partida ao placar que o VS mostrou.
func record_match_end(local_won: bool, is_draw: bool) -> void:
	if not has_score() or _match_uid.is_empty():
		return
	var my_team: String = MatchConfig.online_local_team
	var other := "red" if my_team == "blue" else "blue"
	var mine := int(match_score.get(my_team, 0))
	var theirs := int(match_score.get(other, 0))
	if not is_draw:
		if local_won:
			mine += 1
		else:
			theirs += 1
		match_score[my_team] = mine
		match_score[other] = theirs
	var config := _config()
	config.set_value(_match_uid, "wins", mine)
	config.set_value(_match_uid, "losses", theirs)
	config.set_value(_match_uid, "name", _match_rival_name)
	config.save(SAVE_PATH)

func _counts() -> bool:
	return MatchConfig.online_active and not MatchConfig.teaching_match and not MatchConfig.first_match_coached

func _record(uid: String) -> Vector2i:
	var config := _config()
	return Vector2i(int(config.get_value(uid, "wins", 0)), int(config.get_value(uid, "losses", 0)))

func _config() -> ConfigFile:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	return config

func _forget_rival() -> void:
	remote_uid = ""
	remote_name = ""

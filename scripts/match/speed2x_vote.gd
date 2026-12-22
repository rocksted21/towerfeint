extends RefCounted
class_name Speed2xVote
## speed2x_vote.gd — o botão 2x do topo, ao lado da RightDock (2026-09-18,
## pedido do usuário: "as vezes tem só uma tropa no meio da lane... e tem que
## ficar esperando, isso ta chato"). Contra IA o clique liga sozinho (ver
## MatchUI._toggle_game_speed); ONLINE os dois lados têm que estar com o voto
## aceso ao mesmo tempo pra valer — e desligar é sempre unilateral: um clique
## de qualquer lado apaga na hora, mesmo que o outro continue querendo. Os
## votos persistem entre viradas até que um jogador clique de novo.
## ver docs/notas/match__speed2x_vote.md#cabecalho

var game: Node2D
var _want := {"blue": false, "red": false}
## ONLINE: o 2x que o HOST está aplicando agora (o cliente não sabe se é combate).
## ver docs/notas/match__speed2x_vote.md#cliente-segue-o-host
var _host_live := false

func _init(match_node: Node2D) -> void:
	game = match_node

func host_live() -> bool:
	return _host_live

func want(team: String) -> bool:
	return bool(_want.get(team, false))

func set_want(team: String, value: bool) -> void:
	_want[team] = value

## Os dois lados concordando é o que liga a velocidade de verdade.
func active() -> bool:
	return want("blue") and want("red")

func net_state() -> Dictionary:
	return {
		"speed2x_want_blue": want("blue"),
		"speed2x_want_red": want("red"),
		"speed2x_live": game != null and game.speed_multiplier == game.GAME_SPEED_2X,
	}

func load_net_state(snap: Dictionary) -> void:
	if not snap.has("speed2x_want_blue"):
		return
	_want["blue"] = bool(snap.get("speed2x_want_blue", false))
	_want["red"] = bool(snap.get("speed2x_want_red", false))
	_host_live = bool(snap.get("speed2x_live", false))
	if game != null and not active() and game.speed_multiplier == game.GAME_SPEED_2X:
		game.speed_multiplier = 1.0
		if game.freeze_until_ms == 0:
			Engine.time_scale = 1.0

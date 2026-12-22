extends RefCounted
## watch_moments.gd — os LANCES em que a plateia pode reagir (2026-09-25): a
## cena de cancelamento (ERA FEINT! ou interromper que acertou) e dano grande
## num núcleo. Lido do estado que a partida de quem assiste já tem, a cada
## 0,5 s (spectate_match._check) — nada por quadro.
## ver docs/notas/net__spectate_match.md#lances

const TUNING: NetMatchTuning = preload("res://tuning/net_match_tuning.tres")

var _freeze_started_ms := -1
var _core_prev := {"blue": -1, "red": -1}
## Golpes recentes em cada núcleo: [[hora_ms, dano], ...].
var _hits := {"blue": [], "red": []}
## Virada em que cada núcleo já rendeu um lance (um por núcleo por virada).
var _core_beat := {"blue": -1, "red": -1}

## true = aconteceu um lance desde a última olhada.
func tick(game: Node, now: int) -> bool:
	var moment := false
	if int(game.get("freeze_until_ms")) > 0 and str(game.get("freeze_kind")) == "cancel":
		var started := int(game.get("freeze_started_ms"))
		if started != _freeze_started_ms:
			_freeze_started_ms = started
			moment = true
	var beat := int(game.get("beat"))
	var window_ms := int(TUNING.watch_react_core_window_seconds * 1000.0)
	for team in ["blue", "red"]:
		var hp := int(game.get(team + "_core"))
		var prev := int(_core_prev[team])
		_core_prev[team] = hp
		var hits: Array = _hits[team]
		if prev >= 0 and hp < prev:
			hits.append([now, prev - hp])
		var total := 0
		for hit in hits.duplicate():
			if now - int(hit[0]) > window_ms:
				hits.erase(hit)
			else:
				total += int(hit[1])
		if total >= TUNING.watch_react_core_damage and int(_core_beat[team]) != beat:
			_core_beat[team] = beat
			hits.clear()
			moment = true
	return moment

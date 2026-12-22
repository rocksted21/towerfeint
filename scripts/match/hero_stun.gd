extends RefCounted
class_name HeroStun
## hero_stun.gd — o ATORDOAMENTO por morder blefe (2026-09-07).
## ver docs/notas/match__hero_stun.md#cabecalho
const DEFAULT_TUNING := preload("res://tuning/interrupt_charge_tuning.tres")

var game: Node2D
var tuning: InterruptChargeTuning

## time -> ÚLTIMA virada em que este herói ainda está atordoado.
## ver docs/notas/match__hero_stun.md#until-beat
var _until_beat := {"blue": -1, "red": -1}

## time -> instante (Time.get_ticks_msec) em que este atordoamento começou.
## ver docs/notas/match__hero_stun.md#started-ms
var _started_ms := {"blue": 0, "red": 0}

## time (o ATORDOADO) -> virada em que a mordida aconteceu. Só serve pra dizer
## até quando o BLEFADOR dança (ver celebrating). -1 = nenhuma.
var _bite_beat := {"blue": -1, "red": -1}

## Vitória visual do feint endurecido, sem aplicar stun ao interruptor.
var _hardened_gloat_beat := {"blue": -1, "red": -1}
var _hardened_gloat_started_ms := {"blue": 0, "red": 0}

## O blefador só começa a comemorar depois que o golpe chegou e a cena mostrou
## a revelação. O atordoamento lógico do interruptor continua valendo desde a
## resolução, mas a pose de vitória fica escondida até esse instante.
var _gloat_revealed := {"blue": false, "red": false}

func _init(match_node: Node2D, custom_tuning: InterruptChargeTuning = null) -> void:
	game = match_node
	tuning = custom_tuning if custom_tuning != null else DEFAULT_TUNING

## ─────────────────────────── PERGUNTAS ───────────────────────────

func enabled() -> bool:
	return tuning.enabled and (tuning.feint_bite_stun_enabled or tuning.feint_miss_stun_enabled)

## Viradas de atordoamento que ainda faltam, contando o beat atual.
func beats_left(team: String) -> int:
	var until: int = int(_until_beat.get(team, -1))
	if until < 0:
		return 0
	return maxi(0, until - int(game.beat) + 1)

func stunned(team: String) -> bool:
	return beats_left(team) > 0

## TRAVA DE AÇÃO (dock/ordem/passo). O estado visual e o estado de input usam
## exatamente a mesma fonte: se o herói está atordoado, não pode iniciar nem
## guardar ações. Manter uma exceção por `_bite_beat` deixava o P1 caído na
## tela, mas ainda clicável, e os cliques ficavam guardados para depois.
func locked(team: String) -> bool:
	return stunned(team)


## ─────────── O OUTRO LADO DA CENA: QUEM BLEFOU COMEMORA ─────────── 2026-09-07…
## ver docs/notas/match__hero_stun.md#celebrating
func celebrating(team: String) -> bool:
	var hardened_gloat: bool = tuning.enabled and int(_hardened_gloat_beat.get(team, -1)) == int(game.beat)
	if not enabled() and not hardened_gloat:
		return false
	if hardened_gloat:
		if not _gloat_reveal_is_ready(team):
			return false
		var hardened_active: Dictionary = game.blue_active if team == "blue" else game.red_active
		var hardened_path: Array = game.blue_path if team == "blue" else game.red_path
		return hardened_active.is_empty() and hardened_path.is_empty()
	var enemy: String = "red" if team == "blue" else "blue"
	if not stunned(enemy):
		return false
	if stunned(team):
		return false
	# A DANÇA ACABA COM A VIRADA em que o blefe foi mordido — não com um cronômetro.
	# ver docs/notas/match__hero_stun.md#bloco-5
	if int(game.beat) != int(_bite_beat.get(enemy, -1)):
		return false
	if not _gloat_reveal_is_ready(team):
		return false
	var active: Dictionary = game.blue_active if team == "blue" else game.red_active
	if not active.is_empty():
		return false
	var path: Array = game.blue_path if team == "blue" else game.red_path
	return path.is_empty()


## Segundos desde que ESTE atordoamento começou, em tempo de parede. É o que
## escolhe o quadro da pose (ver pose_frame).
func age_seconds(team: String) -> float:
	var started: int = int(_started_ms.get(team, 0))
	if started <= 0:
		return 0.0
	return float(Time.get_ticks_msec() - started) / 1000.0

## ─────────────────────────── VERBOS ───────────────────────────

## MORDEU O BLEFE. Chamado de RitualSystem._try_resolve_interrupt, no mesmo ponto em…
## ver docs/notas/match__hero_stun.md#apply-feint-bite
func apply_feint_bite(team: String) -> void:
	if not (tuning.enabled and tuning.feint_bite_stun_enabled):
		return
	_clear_pending_action(team)
	# `game.beat + beats`: mordeu no combate da virada de agora, fica preso até
	# o fim da virada SEGUINTE. Com maxi, morder dois blefes não empilha — o
	# alvo mais distante vence, mas nunca soma.
	_until_beat[team] = maxi(int(_until_beat.get(team, -1)), int(game.beat) + tuning.feint_bite_stun_beats)
	_started_ms[team] = Time.get_ticks_msec()
	_bite_beat[team] = int(game.beat)
	_gloat_revealed["red" if team == "blue" else "blue"] = false

## O feint endureceu no golpe: o blefador comemora quando a marca revelar a
## mordida, sem imobilizar o herói que interrompeu.
func apply_feint_hardened(feinter: String) -> void:
	if not tuning.enabled:
		return
	_hardened_gloat_beat[feinter] = int(game.beat)
	_hardened_gloat_started_ms[feinter] = Time.get_ticks_msec()
	_gloat_revealed[feinter] = false

## BLEFOU E NINGUÉM MORDEU (2026-09-07).
## ver docs/notas/match__hero_stun.md#apply-feint-missed
func apply_feint_missed(team: String) -> void:
	if not (tuning.enabled and tuning.feint_miss_stun_enabled):
		return
	_clear_pending_action(team)
	# O Feint ignorado pune no beat em que termina: esse é o turno que o
	# oponente ganha para agir livre. O beat em que o jogador iniciou o Feint já
	# passou; não adicionamos um turno extra depois da resolução.
	var stun_beats: int = maxi(1, int(tuning.feint_bite_stun_beats))
	_until_beat[team] = maxi(int(_until_beat.get(team, -1)), int(game.beat) + stun_beats - 1)
	_started_ms[team] = Time.get_ticks_msec()
	_bite_beat[team] = int(game.beat)
	_gloat_revealed["red" if team == "blue" else "blue"] = false

## A revelação começa no impacto do golpe, seguida do pequeno atraso em que a
## isca vira a leitura "ERA FEINT!"/risada. A pose de vitória só pode aparecer
## depois desse ponto, nunca durante a investida ou a preparação do ataque.
func _gloat_reveal_is_ready(team: String) -> bool:
	if bool(_gloat_revealed.get(team, false)):
		return true
	var required_age: float = game.CANCEL_WINDUP_SECONDS + game.CANCEL_SHATTER_DELAY
	var now := Time.get_ticks_msec()
	var latest_mark_started_ms := -1
	for entry in game.cancel_marks:
		if str(entry.get("team", "")) != team or not bool(entry.get("bluff", false)):
			continue
		latest_mark_started_ms = maxi(latest_mark_started_ms, int(entry.get("started_ms", -1)))
	if latest_mark_started_ms >= 0:
		var age := float(now - latest_mark_started_ms) / 1000.0
		if age >= required_age:
			_gloat_revealed[team] = true
			return true
	return false

func _clear_pending_action(team: String) -> void:
	# Um stun invalida qualquer intenção que tenha sido guardada antes da
	# resolução do blefe. A próxima virada não pode reaplicar esse clique.
	if team == game._local_build_team() and game.turn_phase != null:
		game.turn_phase.clear_buffer()


## ─────────────────────────── ONLINE ───────────────────────────

## Viaja o ALVO, não o que falta: `game.beat` já viaja no retrato, então os
## dois lados derivam o mesmo "faltam quantas" sem depender da ordem em que o
## pacote e a virada chegam.
func net_state() -> Dictionary:
	return {
		"stun_blue": int(_until_beat.get("blue", -1)), "stun_red": int(_until_beat.get("red", -1)),
		"stun_bb_blue": int(_bite_beat.get("blue", -1)), "stun_bb_red": int(_bite_beat.get("red", -1)),
		"stun_hg_blue": int(_hardened_gloat_beat.get("blue", -1)), "stun_hg_red": int(_hardened_gloat_beat.get("red", -1)),
	}

func load_net_state(snap: Dictionary) -> void:
	for team in ["blue", "red"]:
		var was: int = beats_left(team)
		var old_hardened_gloat: int = int(_hardened_gloat_beat.get(team, -1))
		_until_beat[team] = int(snap.get("stun_" + team, int(_until_beat.get(team, -1))))
		_bite_beat[team] = int(snap.get("stun_bb_" + team, int(_bite_beat.get(team, -1))))
		_hardened_gloat_beat[team] = int(snap.get("stun_hg_" + team, old_hardened_gloat))
		if int(_hardened_gloat_beat[team]) != old_hardened_gloat and int(_hardened_gloat_beat[team]) == int(game.beat):
			_hardened_gloat_started_ms[team] = Time.get_ticks_msec()
		var now: int = beats_left(team)
		if now > 0 and team == game._local_build_team() and game.turn_phase != null:
			game.turn_phase.clear_buffer()
		# A ÂNCORA da animação é LOCAL, nunca copiada do host: o relógio de parede das duas…
		# ver docs/notas/match__hero_stun.md#bloco-8
		if now > 0 and was <= 0:
			_started_ms[team] = Time.get_ticks_msec()
			_gloat_revealed["red" if team == "blue" else "blue"] = false


## ─────────────────── A POSE (queda + laço) ─────────────────── O usuário desenhou a…
## ver docs/notas/match__hero_stun.md#pose
func pose(character_type: String, team: String) -> Dictionary:
	var art: Dictionary = game.HERO_AVATAR_ART.get(character_type, {})
	if not art.has("stun"):
		# Sem a arte ainda: o herói fica parado em idle. Feio, mas certo — ver
		# a nota em hero_avatar_art.gd sobre ligar um herói novo.
		return {"animation": "idle", "frame": -1, "loop": true}
	var fps: float = maxf(1.0, float(game.SPRITE_FPS))
	var age: float = age_seconds(team)
	# A QUEDA só toca se o herói tiver um sheet de death DE VERDADE.
	# ver docs/notas/match__hero_stun.md#has-death
	var has_death: bool = art.has("death") and art.get("death") != art.get("attack")
	if has_death:
		var death_frames: int = maxi(int(art.get("frames", {}).get("death", 1)), 1)
		var intro: float = float(death_frames) / fps
		if age < intro:
			return {"animation": "death", "frame": mini(int(age * fps), death_frames - 1), "loop": false}
		age -= intro
	var stun_frames: int = maxi(int(art.get("frames", {}).get("stun", 1)), 1)
	return {"animation": "stun", "frame": _stun_frame(art, stun_frames, int(age * fps)), "loop": true}


## O quadro do laço de stun, respeitando o `stun_loop_from` da arte.
## ver docs/notas/match__hero_stun.md#stun-loop-from
static func _stun_frame(art: Dictionary, stun_frames: int, tick: int) -> int:
	var loop_from: int = clampi(int(art.get("stun_loop_from", 0)), 0, stun_frames - 1)
	if loop_from <= 0:
		return tick % stun_frames
	if tick < loop_from:
		return tick
	return loop_from + (tick - loop_from) % (stun_frames - loop_from)


## A POSE DE QUEM BLEFOU (ver celebrating).
## ver docs/notas/match__hero_stun.md#victory-pose
func victory_pose(character_type: String, team: String) -> Dictionary:
	var art: Dictionary = game.HERO_AVATAR_ART.get(character_type, {})
	var anim: String = "victory" if art.has("victory") else "attack"
	var frames: int = maxi(int(art.get("frames", {}).get(anim, 1)), 1)
	var enemy: String = "red" if team == "blue" else "blue"
	# O relógio é o do ATORDOAMENTO do outro: as duas poses começam no mesmo
	# instante (o golpe que virou blefe) e é isso que as faz parecer uma cena
	# só, e não duas animações soltas rodando lado a lado.
	var age: float = float(Time.get_ticks_msec() - int(_hardened_gloat_started_ms.get(team, 0))) / 1000.0 \
		if int(_hardened_gloat_beat.get(team, -1)) == int(game.beat) \
		else age_seconds(enemy)
	return {"animation": anim, "frame": int(age * maxf(1.0, float(game.SPRITE_FPS))) % frames, "loop": true}

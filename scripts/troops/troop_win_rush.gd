extends RefCounted
## troop_win_rush.gd — a ARRANCADA (2026-10-01, ideia dele: "o jogo mistura TD com
## TFT... no TD normal as tropas só andam"). Quem sai vivo do 1x1 dispara pro
## núcleo: anda mais rápido por alguns segundos e, enquanto corre, não pega briga
## nova. Depois volta a brigar normal. Preload, não class_name.
## ver docs/notas/troops__troop_win_rush.md#cabecalho

const TUNING = preload("res://tuning/troop_win_rush_tuning.tres")

## Viaja no retrato: o cliente desenha o rastro por ela.
const KEY := "win_rush"
## Prazo no relógio do host (fora do retrato, ver net_match._SKIP_KEYS).
const KEY_UNTIL := "win_rush_until"
## Viaja no retrato: só começa a correr neste instante (a onda do BERRO chegando nela).
const KEY_FROM := "win_rush_from"
## Viaja no retrato: corrida do BERRO — o rastro vira fúria vermelha com poeira.
const KEY_FURY := "win_rush_fury"
## O par do 1x1 (mesma chave de TroopPairing.REF_KEY; literal pra não amarrar preload).
const PAIR_KEY := "duel_ref"


## MORTE de qualquer tropa (TroopSpawn._queue_troop_death), antes de o par ser
## desfeito: se ela tinha par vivo e mútuo, o par venceu o 1x1 e dispara.
## Vale qualquer matador — golpe, tiro de torre, queimadura.
static func on_death(game: Node2D, ts, dead: Dictionary) -> void:
	# Opções → GM → ARRANCADA desligada volta a regra antiga (ver MatchDebug.rush_off).
	if not TUNING.enabled or MatchDebug.rush_off():
		return
	var ref: Variant = dead.get(PAIR_KEY, null)
	if not (ref is Dictionary):
		return
	var winner: Dictionary = ref
	if not is_same(winner.get(PAIR_KEY, null), dead):
		return
	if str(winner.get("team", "")) == str(dead.get("team", "")) or ts._group_count(winner) <= 0:
		return
	# Herói do ULT segura 1 inimigo por vez de propósito (ver HeroLaneUnit);
	# o atirador escolta o melee dele e não tem 1x1 de verdade.
	if winner.has("hero_lane_team") or ts.combat.reach._is_ranged_troop(winner):
		return
	winner[KEY] = true
	winner[KEY_UNTIL] = float(game.animation_clock) + TUNING.seconds
	winner.erase(KEY_FROM)
	winner[KEY_FURY] = false


## A ARRANCADA dada de fora (BERRO do Gorlas, ver heroes/hero_ult_entry.gd): mesma marca,
## prazo próprio. Só o host chama.
## `delay`: só dispara depois disso (quando a onda chega); `fury`: rastro de fúria.
static func grant(game: Node2D, troop: Dictionary, seconds: float, delay: float = 0.0, fury: bool = false) -> void:
	var start := float(game.animation_clock) + maxf(delay, 0.0)
	troop[KEY] = true
	troop[KEY_FROM] = start
	troop[KEY_UNTIL] = start + seconds
	troop[KEY_FURY] = fury


## Está correndo agora? Vencido o prazo, apaga a marca — o retrato leva o false
## e o rastro some no cliente também. Só o host chama (o cliente não simula).
static func rushing(troop: Dictionary, now: float) -> bool:
	if not bool(troop.get(KEY, false)):
		return false
	if now < float(troop.get(KEY_FROM, -1.0)):
		return false
	if now < float(troop.get(KEY_UNTIL, -1.0)):
		return true
	troop[KEY] = false
	troop[KEY_FURY] = false
	return false


## Já começou a correr? (lado do DESENHO, host e cliente: só a marca e o início).
static func started(troop: Dictionary, now: float) -> bool:
	return bool(troop.get(KEY, false)) and now >= float(troop.get(KEY_FROM, -1.0))


## Multiplicador da marcha (TroopMovement, ao lado do TAMBOR).
static func speed_mult(troop: Dictionary, now: float) -> float:
	return TUNING.speed_mult if rushing(troop, now) else 1.0


## Enquanto corre: sem par novo, toda vaga é "de outro" e não mira ninguém.
## Lido por TroopPairing._eligible, TroopBandDodge._slot_taken e
## TroopTargeting._attack_target_index.
static func skips_fights(troop: Dictionary, now: float) -> bool:
	return TUNING.no_new_fights and rushing(troop, now)

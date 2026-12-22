extends RefCounted
class_name WarHero
## war_hero.gd — o HERÓI DE GUERRA: a tropa que vence 2 brigas ganha coroa,
## tira +1 do núcleo e, se pontuar, volta coroada na próxima leva da torre que
## a soltou. Um só por time. Tudo aqui roda no host; o cliente só desenha o
## campo "war_hero" da tropa, que viaja no retrato (ver WarHeroCrown).
## ver docs/notas/match__war_hero.md#cabecalho
const DEFAULT_TUNING: WarHeroTuning = preload("res://tuning/war_hero_tuning.tres")

## Campos gravados no Dictionary da tropa. HERO e AT vão pro cliente; WINS e
## SRC são só do host (estão no _SKIP_KEYS de net_match.gd).
const KEY_HERO := "war_hero"
const KEY_AT := "war_hero_at"
const KEY_WINS := "war_wins"
const KEY_SRC := "war_src"

var game: Node2D
var tuning: WarHeroTuning

## time -> coroa esperando voltar: {"cell": Vector2i, "beat": int}. Vazio = nada.
var _pending := {"blue": {}, "red": {}}
## time -> quantas vezes um herói desse time pontuou. A placa "+1 HERÓI DE
## GUERRA" dispara quando o número sobe (e ele viaja no retrato).
var _scores := {"blue": 0, "red": 0}
## time -> abates do herói que pontuou por último (vai pra placa; viaja no retrato).
var _last_kills := {"blue": 0, "red": 0}

func _init(match_node: Node2D, custom_tuning: WarHeroTuning = null) -> void:
	game = match_node
	tuning = custom_tuning if custom_tuning != null else DEFAULT_TUNING


static func is_hero(troop: Dictionary) -> bool:
	return bool(troop.get(KEY_HERO, false))


## O time já tem herói — vivo em campo ou esperando voltar pela torre?
func has_hero(team: String) -> bool:
	_drop_orphan_pending(team)
	if not (_pending.get(team, {}) as Dictionary).is_empty():
		return true
	for troop in game.troops:
		if str(troop.get("team", "")) == team and is_hero(troop) and game.troop_system._group_count(troop) > 0:
			return true
	return false


## Chamado DEPOIS de um golpe/tiro direto. `was_alive` é a vítima antes do golpe:
## só conta a briga que ESTE golpe decidiu.
func note_blow(attacker: Dictionary, victim: Dictionary, was_alive: bool) -> void:
	# XP do herói (10-01): o abate do herói em campo (ULT) sai deste mesmo funil.
	if game.hero_xp != null:
		game.hero_xp.note_blow(attacker, victim, was_alive)
	if not tuning.enabled or not was_alive:
		return
	if game.troop_system._group_count(victim) > 0:
		return
	var team := str(attacker.get("team", ""))
	if team == "" or team == str(victim.get("team", "")):
		return
	# A coroada continua contando: o número vai pra placa como "abates".
	var wins := int(attacker.get(KEY_WINS, 0)) + 1
	attacker[KEY_WINS] = wins
	if is_hero(attacker):
		return
	if wins >= tuning.wins_to_crown and not has_hero(team):
		_crown(attacker)


## Chamado no _score_on_core. Devolve o dano A MAIS e guarda a volta da coroa.
func on_scored(troop: Dictionary) -> int:
	if not is_hero(troop):
		return 0
	var team := str(troop.get("team", ""))
	_scores[team] = int(_scores.get(team, 0)) + 1
	var kills := int(troop.get(KEY_WINS, 0))
	_last_kills[team] = kills
	var src: Variant = troop.get(KEY_SRC, null)
	if tuning.return_on_score and src is Vector2i and _tower_is_ours(src, team):
		# Os abates voltam junto com a coroa: o contador é do herói, não da tropa.
		_pending[team] = {"cell": src, "beat": int(game.beat), "kills": kills}
	return tuning.bonus_core_damage


## Chamado quando a fila de nascimento solta uma tropa. Carimba a torre de
## origem e, se for a vez dela, devolve a coroa.
## ver docs/notas/match__war_hero.md#volta
func on_spawn(troop: Dictionary, spawn: Dictionary) -> void:
	if not spawn.has("source_tower"):
		return
	if not (spawn["source_tower"] is Vector2i):
		return
	var src: Vector2i = spawn["source_tower"]
	troop[KEY_SRC] = src
	var team := str(troop.get("team", ""))
	var pending: Dictionary = _pending.get(team, {})
	if not tuning.enabled or pending.is_empty():
		return
	# Só na leva de uma virada DEPOIS da que pontuou: reforço atrasado da
	# mesma virada não herda a coroa.
	if src != (pending["cell"] as Vector2i) or int(game.beat) <= int(pending.get("beat", 0)):
		return
	_pending[team] = {}
	troop[KEY_WINS] = maxi(int(pending.get("kills", 0)), tuning.wins_to_crown)
	_crown(troop)


func scores(team: String) -> int:
	return int(_scores.get(team, 0))


## Abates do herói que pontuou por último nesse time (o número da placa).
func last_kills(team: String) -> int:
	return int(_last_kills.get(team, 0))


## Retrato pro online (mesmo padrão do WaveHold): o placar e os abates da placa.
func net_state() -> Dictionary:
	return {
		"war_scores_blue": scores("blue"), "war_scores_red": scores("red"),
		"war_kills_blue": last_kills("blue"), "war_kills_red": last_kills("red"),
	}

func load_net_state(snap: Dictionary) -> void:
	if not snap.has("war_scores_blue"):
		return
	_scores["blue"] = int(snap.get("war_scores_blue", 0))
	_scores["red"] = int(snap.get("war_scores_red", 0))
	_last_kills["blue"] = int(snap.get("war_kills_blue", 0))
	_last_kills["red"] = int(snap.get("war_kills_red", 0))


func _crown(troop: Dictionary) -> void:
	troop[KEY_HERO] = true
	troop[KEY_AT] = game.animation_clock


## Torre vendida/capturada/destruída: a coroa que esperava por ela acaba.
func _drop_orphan_pending(team: String) -> void:
	var pending: Dictionary = _pending.get(team, {})
	if pending.is_empty():
		return
	if not _tower_is_ours(pending.get("cell"), team):
		_pending[team] = {}


func _tower_is_ours(cell: Variant, team: String) -> bool:
	return cell is Vector2i and game.towers.has(cell) and str(game.towers[cell]) == team

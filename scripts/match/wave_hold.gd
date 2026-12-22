extends RefCounted
class_name WaveHold
## wave_hold.gd — o JUNTAR: a virada em que as torres NÃO cospem, pra a leva
## sair dobrada na virada seguinte. Estado por time, o multiplicador que
## TowerReinforcements consulta, e o retrato pro online.
## ver docs/notas/match__wave_hold.md#cabecalho
const DEFAULT_TUNING := preload("res://tuning/wave_hold_tuning.tres")

var game: Node2D
var tuning: WaveHoldTuning

## time -> o jogador apertou JUNTAR e esta virada não vai despejar.
var _armed := {"blue": false, "red": false}
## time -> quantas levas estão presas esperando pra sair.
var _held := {"blue": 0, "red": 0}
## time -> por quanto a leva DESTA virada é multiplicada. Resolvido uma vez em
## begin_beat e lido no laço de torres, que roda por CÉLULA e não por time.
var _multiplier := {"blue": 1, "red": 1}

func _init(match_node: Node2D, custom_tuning: WaveHoldTuning = null) -> void:
	game = match_node
	tuning = custom_tuning if custom_tuning != null else DEFAULT_TUNING


## ─────────────────────────── PERGUNTAS ───────────────────────────

## Dá pra apertar o JUNTAR agora? Com uma leva já presa a resposta é NÃO — é o
## teto (tuning.max_held) que impede o acúmulo virar bola de neve, e um botão
## apagado é melhor que um clique que não faz nada (ver feedback do projeto
## sobre clique extra virar bug).
func available(team: String) -> bool:
	if not tuning.enabled:
		return false
	if game.beat < tuning.first_beat:
		return false
	return armed(team) or int(_held.get(team, 0)) < tuning.max_held

func armed(team: String) -> bool:
	return bool(_armed.get(team, false))

func held(team: String) -> int:
	return int(_held.get(team, 0))

## O que o botão diz e o que os pips mostram: 0 = nada guardado.
func pips(team: String) -> int:
	return held(team) + (1 if armed(team) else 0)


## O VERBO DO BOTÃO. Três estados, e o rótulo é o aviso — sem ele o jogador
## clica e não sabe se pegou (o usuário testou a 1ª versão, de rótulo fixo, e
## a leitura dele foi "não funciona").
##   JUNTAR  nada preso; clicar segura a leva desta virada
##   PRESO   já segurou; nada nasce nesta virada (clicar de novo desfaz)
##   SOLTA   a leva presa sai DOBRADA nesta virada; não dá pra guardar mais
## ver docs/notas/match__wave_hold.md#verbo
func verb(team: String) -> String:
	if held(team) > 0:
		return "SOLTA"
	return "PRESO" if armed(team) else "JUNTAR"


## ─────────────────────────── DECISÃO ───────────────────────────

## Liga/desliga o JUNTAR desta virada. Toggle de propósito: é uma decisão que
## não gasta a AÇÃO do turno (quem segura a leva ainda quer construir), então
## o jogador tem que poder voltar atrás enquanto a janela não fecha.
func toggle(team: String) -> bool:
	if not available(team):
		return false
	_armed[team] = not armed(team)
	return true

func set_armed(team: String, value: bool) -> void:
	if value and not available(team):
		return
	_armed[team] = value


## ─────────────────────────── VIRADA ───────────────────────────

## Resolve os dois times ANTES do laço de torres. Três saídas por time:
##   segurou      -> multiplicador 0, mais uma leva presa
##   tem preso    -> multiplicador 1 + as presas (elas saem todas juntas)
##   nem um nem outro -> multiplicador 1, o jogo de sempre
## ver docs/notas/match__wave_hold.md#begin-beat
func begin_beat() -> void:
	for team in ["blue", "red"]:
		_multiplier[team] = _resolve_team(str(team))

func _resolve_team(team: String) -> int:
	if not tuning.enabled:
		_armed[team] = false
		return 1
	if armed(team) and held(team) < tuning.max_held:
		_armed[team] = false
		_held[team] = held(team) + 1
		return 0
	_armed[team] = false
	if held(team) <= 0:
		return 1
	var released: float = 1.0 + float(held(team)) * tuning.release_multiplier
	_held[team] = 0
	return maxi(1, int(round(released)))

## Por quanto a leva desta torre é multiplicada. 0 quer dizer "não nasce nada
## nesta virada" — quem chama tem que pular a torre inteira, não spawnar zero
## corpos e seguir contando.
func multiplier(team: String) -> int:
	return int(_multiplier.get(team, 1))


## ─────────────────────────── IA ───────────────────────────

## time -> última virada em que a IA já pensou no JUNTAR. choose_enemy_order
## roda várias vezes dentro da mesma virada; sem o carimbo a IA reavaliaria a
## cada quadro e o botão dela piscaria.
var _ai_beat := {"blue": -1, "red": -1}

func ai_should_decide(team: String) -> bool:
	if not tuning.enabled or not tuning.ai_enabled:
		return false
	if int(_ai_beat.get(team, -1)) == int(game.beat):
		return false
	_ai_beat[team] = int(game.beat)
	return true


## ─────────────────────────── ONLINE ───────────────────────────
## Anda no retrato porque o cliente precisa DESENHAR o estado dos dois lados
## (os pips da torre dele e os da minha). A decisão em si é do dono do time:
## o clique do cliente chega por ordem (ver NetMatch._on_order_received,
## "hold_wave") e o host é quem escreve aqui.

func net_state() -> Dictionary:
	return {
		"hold_armed_blue": armed("blue"),
		"hold_armed_red": armed("red"),
		"hold_held_blue": held("blue"),
		"hold_held_red": held("red"),
	}

func load_net_state(snap: Dictionary) -> void:
	if not snap.has("hold_held_blue"):
		return
	_armed["blue"] = bool(snap.get("hold_armed_blue", false))
	_armed["red"] = bool(snap.get("hold_armed_red", false))
	_held["blue"] = int(snap.get("hold_held_blue", 0))
	_held["red"] = int(snap.get("hold_held_red", 0))

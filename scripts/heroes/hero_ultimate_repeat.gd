extends RefCounted
## hero_ultimate_repeat.gd — o ULT REPETIDO (2026-09-29). Com o ULT sem limite, a cena
## inteira (card + música + tela parada) só sai no 1º de cada time; do 2º em diante o
## herói grita o nome do golpe num balão com o ícone do ULT e desce andando pra lane.
## ver docs/notas/heroes__hero_ultimate_repeat.md

const STAGE_TUNING: HeroUltimateStageTuning = preload("res://tuning/hero_ultimate_stage_tuning.tres")
const Bubble = preload("res://scripts/ui/skill_callout_bubble.gd")

var game: Node2D
## time -> quantas cenas inteiras já tocaram.
var _full_shows := {"blue": 0, "red": 0}
## time -> balão de pé (um por herói: o novo apaga o velho).
var _bubbles := {}


func _init(match_node: Node2D) -> void:
	game = match_node


## HOST: este ULT sai sem a cena? Só a entrada NORMAL — os de loja guardam estado na cena.
func wants_quiet(team: String) -> bool:
	if not STAGE_TUNING.full_show_first_only or int(_full_shows.get(team, 0)) <= 0:
		return false
	return HeroUltimateMode.for_team(team) == HeroUltimateMode.NORMAL


func note_full_show(team: String) -> void:
	_full_shows[team] = int(_full_shows.get(team, 0)) + 1


## HOST: o ULT curto saiu. Balão aqui e no cliente pelo retrato ("ulcall").
func announce(team: String) -> void:
	pop(team)
	if game.net_match != null:
		game.net_match.record_ultimate_callout(team)


## O balão em cima do herói de `team` (host e cliente).
func pop(team: String) -> void:
	if game.hud == null or team == "" or game.hero_ultimate_system == null:
		return
	if is_instance_valid(_bubbles.get(team)):
		_bubbles[team].queue_free()
	var hus = game.hero_ultimate_system
	var icon_path: String = hus.button_icon(team)
	var icon: Texture2D = load(icon_path) if ResourceLoader.exists(icon_path) else null
	var bubble = Bubble.new()
	bubble.life = float(STAGE_TUNING.repeat_call_seconds)
	bubble.lift = STAGE_TUNING.repeat_call_lift
	bubble.setup(game, team, Lang.t(hus.button_label(team)) + "!", int(STAGE_TUNING.repeat_call_font_size),
		game.BLUE if team == "blue" else game.RED, icon)
	game.hud.add_child(bubble)
	_bubbles[team] = bubble

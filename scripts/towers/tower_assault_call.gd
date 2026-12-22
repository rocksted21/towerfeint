extends RefCounted
## tower_assault_call.gd — o ATAQUE ANUNCIADO (2026-09-29). Pedido dele: "o ataque a
## torre tá muito furtivo... quase SEMPRE eu levo o primeiro hit". Quando o ataque
## sai (o pré-aviso começa), o herói FALA num balão com o ícone do ATAQUE à esquerda,
## nos dois aparelhos. O caminho (setas + cantos na torre) é o assault_trail.gd.
## ver docs/notas/towers__tower_assault_call.md

const TUNING = preload("res://tuning/tower_assault_tuning.tres")
const Bubble = preload("res://scripts/ui/skill_callout_bubble.gd")
const Sabotage = preload("res://scripts/towers/tower_sabotage.gd")

var game: Node2D
## time -> balão de pé (um por herói: o novo apaga o velho).
var _bubbles := {}
var _icon: Texture2D = null
## Ícone da SABOTAGEM (10-03): o mesmo balão, com o raio roxo e a frase dela.
var _sabotage_icon: Texture2D = null


func _init(match_node: Node2D) -> void:
	game = match_node
	var path := str(TUNING.attack_icon)
	if path != "" and ResourceLoader.exists(path):
		_icon = load(path)
	var sab_path := Sabotage.icon_path()
	if sab_path != "" and ResourceLoader.exists(sab_path):
		_sabotage_icon = load(sab_path)


## HOST: o ataque saiu. Balão aqui e no cliente pelo retrato ("atcall").
func announce(team: String, sabotage: bool = false) -> void:
	pop(team, sabotage)
	if game.net_match != null:
		game.net_match.record_assault_callout(team, sabotage)


## O balão em cima do herói de `team` (host e cliente).
func pop(team: String, sabotage: bool = false) -> void:
	if not bool(TUNING.call_enabled) or game.hud == null or team == "":
		return
	if is_instance_valid(_bubbles.get(team)):
		_bubbles[team].queue_free()
	var bubble = Bubble.new()
	bubble.life = float(TUNING.call_seconds)
	bubble.lift = TUNING.call_lift
	var line: String = Sabotage.call_line() if sabotage else line_for(game._hero_id_for_team(team))
	bubble.setup(game, team, line, int(TUNING.call_font_size),
		game.BLUE if team == "blue" else game.RED, _sabotage_icon if sabotage else _icon)
	game.hud.add_child(bubble)
	_bubbles[team] = bubble


static func line_for(hero_id: String) -> String:
	return str(TUNING.call_lines.get(hero_id, TUNING.call_default))

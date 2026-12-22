extends Node
## BANCADA ONLINE DE VERDADE (2026-09-30) — duas instâncias (dois clones APFS, cada um com
## config/name próprio = user:// próprio) entram na FILA RANQUEADA, o relay junta o par e a
## partida roda host + cliente de verdade. Nasceu do relato "o Gorlas vira pra trás 1 quadro
## várias vezes enquanto anda com o tambor, e a volta pra base é bugada" — só dá pra ver no
## cliente, com o retrato chegando pela rede.
##
##     "$G" --path <clone> --windowed --resolution 960x480 --position X,Y res://tools/NetDuo.tscn -- tag=A end=100
##
## Os dois lados jogam de Gorlas. O CLIENTE pede SKILL e ULTIMATE pelo caminho real
## (net_match.client_send_*); o HOST só pula Turno Zero/modais, enche a mana e mantém tropa
## em campo. Cada lado grava por quadro o corpo dos dois heróis em user://netduo_<tag>_<papel>.csv
## e rajadas de fotos (recorte no herói vermelho) em user://netduo_<tag>_*.png.
const Driver = preload("res://tools/NetDuoDriver.gd")


func _ready() -> void:
	MatchConfig.player_hero = "orc"
	MatchConfig.player_ultimate_index = 0
	var driver: Node = Driver.new()
	driver.name = "NetDuoDriver"
	driver.set("args", OS.get_cmdline_user_args())
	get_tree().root.add_child.call_deferred(driver)
	get_tree().change_scene_to_file.call_deferred("res://scenes/ui/Ranked.tscn")

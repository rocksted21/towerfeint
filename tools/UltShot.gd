extends Node
## BANCADA DE ULTIMATE (2026-09-07) — abre cena2, ADIANTA a partida até haver
## tropas no campo, dispara o ultimate de um herói e FOTOGRAFA a cena em tempos
## escolhidos. Nasceu pra olhar a NOITE DE SANGUE de verdade em vez de conferir
## no escuro ("pode rodar pra ver melhor como fica, em vez de fazer às cegas").
##
##     "$GODOT" --path . res://tools/UltShot.tscn
##
## Os PNG saem na pasta de dados do usuário (o caminho absoluto é impresso no
## começo). Trocar de herói é trocar HERO abaixo.
##
## O QUE ELE ENSINOU, pra ninguém redescobrir:
##  • a IA vermelha dispara o ultimate DELA durante o aquecimento — sem
##    `red_hero_ultimate_used = true` você fotografa o Gorlas achando que é o
##    outro (aconteceu);
##  • com um congelamento em pé (fim de Turno Zero, modal de apagão) o
##    `_begin_dramatic_freeze` do ultimate SAI FORA e a cena de entrada inteira
##    é pulada — daí esperar `freeze_until_ms == 0` antes de disparar;
##  • as tropas demoram a chegar no meio do campo: o aquecimento roda em
##    `Engine.time_scale = 8` e só solta o golpe quando há gente em campo.
const HERO := "slime"
const OUT := "user://"
const SHOTS := [0.6, 1.2, 1.8, 2.0, 2.15, 2.3, 3.0, 4.0]
var game: Node2D
var _t := 0.0
var _next := 0
var _started := false
var _warm := 0.0

func _ready() -> void:
	MatchConfig.player_hero = HERO
	MatchConfig.ai_hero = "orc"
	MatchConfig.online_active = false
	game = load("res://scenes/cena2.tscn").instantiate()
	add_child(game)
	print("PNGs em: ", ProjectSettings.globalize_path(OUT))

func _process(delta: float) -> void:
	if not _started:
		_warm += delta
		# Adianta a partida: as tropas demoram a chegar no meio do campo.
		Engine.time_scale = 8.0
		if game.turn_zero_system != null and game.turn_zero_system.holding_time():
			game.turn_zero_system._finish()
		for modal_name in ["blackout_intro_modal", "contest_intro_modal", "attribute_cell_intro_modal"]:
			var modal = game.get(modal_name)
			if modal != null and is_instance_valid(modal) and modal.visible:
				modal.visible = false
		game.reveal_until_ms = 0
		game.freeze_until_ms = 0
		# A IA não pode gastar o ultimate dela antes da hora (foi o que
		# aconteceu na 1ª rodada: eu estava fotografando o Gorlas).
		game.red_hero_ultimate_used = true
		if _warm < 3.0 or game.troops.size() < 4:
			return
		_started = true
		Engine.time_scale = 1.0
		game.hero_ultimate_active = {}
		game.blue_hero_ultimate_used = false
		game.hero_ultimate_system._begin("blue")
		var st: Dictionary = game.hero_ultimate_active
		print("DISPARO: hero=%s entry=%.2f freeze_ms=%d stage_age=%.2f card=%s tropas=%d" % [
			str(st.get("hero", "-")), float(st.get("entry_seconds", -1.0)), game.freeze_until_ms,
			game.hero_ultimate_system.stage.age(), str(game.hero_ultimate_system.stage.get("_card") != null),
			game.troops.size()])
		return
	_t += delta
	if _next < SHOTS.size() and _t >= float(SHOTS[_next]):
		get_viewport().get_texture().get_image().save_png("%s%s_%d.png" % [OUT, HERO, _next])
		var st: Dictionary = game.hero_ultimate_active
		print("shot %d @ %.2fs | %s/%s tick=%s | freeze=%s | card=%s" % [
			_next, _t, str(st.get("hero", "-")), str(st.get("phase", "-")), str(st.get("tick", -1)),
			str(game.freeze_until_ms > 0), str(game.hero_ultimate_system.stage.get("_card") != null)])
		_next += 1
	if _next >= SHOTS.size():
		get_tree().quit()

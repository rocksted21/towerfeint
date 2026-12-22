extends RefCounted
class_name CoreDeathSequence
## core_death_sequence.gd — a MORTE DO NÚCLEO: o intervalo entre o golpe que
## zera a vida e a tela de fim de partida.
## ver docs/notas/match__core_death_sequence.md#cabecalho

const TUNING: CoreDeathTuning = preload("res://tuning/core_death_tuning.tres")

## `blue_won`/`is_draw` são os mesmos argumentos de _show_game_over_screen —
## esta função é um envelope em volta dela, não um caminho paralelo.
static func play(game: Node2D, blue_won: bool, is_draw: bool = false) -> void:
	# NENHUM núcleo zerado = a partida acabou por TEMPO, não por golpe (ver…
	# ver docs/notas/match__core_death_sequence.md#core-died
	var core_died: bool = game.blue_core <= 0 or game.red_core <= 0
	if not TUNING.enabled or is_draw or not core_died:
		game.match_ui._show_game_over_screen(blue_won, is_draw)
		return
	var loser := "blue" if blue_won else "red"
	AudioManager.play_ui(TUNING.death_sound)
	_burst_loop(game, loser)
	# ignore_time_scale = true: o 1x/3x do jogador (game.game_speed mexe em
	# Engine.time_scale, ver MatchUI._toggle_game_speed) não pode encurtar nem
	# esticar a morte — ela dura o mesmo tempo pra todo mundo.
	await game.get_tree().create_timer(TUNING.panel_delay, true, false, true).timeout
	# A partida pode ter sido descarregada no meio da espera (o jogador saiu
	# pro menu, a sala online caiu): sem isto, o await voltaria em cima de um
	# nó liberado.
	if not is_instance_valid(game) or game.match_ui == null:
		return
	game.match_ui._show_game_over_screen(blue_won, is_draw)

## Os estouros, um atrás do outro, crescendo. Roda em paralelo com a espera do
## painel (a chamada em `play` não tem await de propósito).
static func _burst_loop(game: Node2D, loser: String) -> void:
	var at := _core_world_position(game, loser)
	var scale_now: float = TUNING.blast_scale
	for i in TUNING.blast_count:
		if not is_instance_valid(game):
			return
		_spawn_burst(game, at, scale_now)
		# Reaplica o pulso a cada estouro: sozinho ele dura CORE_PULSE_DURATION
		# e apagaria no meio da sequência, deixando a vinheta escura enquanto
		# a explosão ainda está acontecendo.
		if i < TUNING.pulse_hits:
			game._pulse_core(loser)
		scale_now += TUNING.blast_scale_step
		await game.get_tree().create_timer(TUNING.blast_interval, true, false, true).timeout

static func _spawn_burst(game: Node2D, at: Vector2, scale_factor: float) -> void:
	var blast := game.IMP_DEATH_BLAST_SCENE.instantiate() as Node2D
	if blast == null:
		return
	blast.position = at + Vector2(
		randf_range(-TUNING.blast_spread, TUNING.blast_spread),
		randf_range(-TUNING.blast_spread, TUNING.blast_spread))
	blast.scale = Vector2.ONE * scale_factor
	game.add_child(blast)

## Onde o núcleo morto fica no mundo.
## ver docs/notas/match__core_death_sequence.md#core-world-position
static func _core_world_position(game: Node2D, loser: String) -> Vector2:
	var column: float = -1.0 if loser == "blue" else float(game.COLS)
	var row: float = float(game.ROWS - 1) * 0.5
	return game.ORIGIN + Vector2(column * game.CELL, row * game.CELL)

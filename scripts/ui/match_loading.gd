extends Control
## match_loading.gd — a tela entre a escolha de herói e cena2.tscn. Continua
## sendo o único palco onde a música da partida é preparada e os caches de arte
## do menu/partida anterior são soltos (ver docs/notas/ui__match_loading.md).
##
## DUAS ETAPAS (2026-09-12, pedido do usuário):
##   1. JOGO     — os passos de load reais deste aparelho, um por vez, com a
##                 barra andando entre eles (LoadingPanel).
##   2. JOGADOR  — só no online: espera o OUTRO aparelho terminar a etapa 1
##                 antes de soltar a partida (LoadingPeerGate). Ninguém mais
##                 cai num mapa que o adversário ainda está montando — e a
##                 aula, que depende do boneco do veterano, também espera.
##
## Este arquivo é só o maestro: o desenho mora em scripts/ui/loading/
## loading_panel.gd e a espera em scripts/ui/loading/loading_peer_gate.gd.
## ver docs/notas/ui__match_loading.md#cabecalho

const LazyArt := preload("res://scripts/data/lazy_art.gd")
const MatchLoadScript := preload("res://scripts/ui/match_load.gd")
const SceneArtLifecycle := preload("res://scripts/data/scene_art_lifecycle.gd")
const TUNING: LoadingScreenTuning = preload("res://tuning/loading_screen_tuning.tres")

var _panel: LoadingPanel
var _gate := LoadingPeerGate.new()
## O pulso da tela (quadros + relógio de parede) — ver LoadingPump.
var _pump: LoadingPump

func _ready() -> void:
	var entering := MatchLoadScript.entering_match()
	_panel = LoadingPanel.new()
	add_child(_panel)
	_panel.build(entering and MatchConfig.online_active)
	_pump = LoadingPump.new(get_tree(), _panel)
	_gate.begin()
	if entering:
		await _load_match()
	else:
		await _unload_match()


func _load_match() -> void:
	_panel.set_title("CARREGANDO")
	await _run_steps(_entry_steps())
	_gate.mark_local_ready()
	await _wait_for_peer()
	get_tree().change_scene_to_file(MatchLoadScript.destination_scene())


## A cena2 já saiu antes deste _ready. Esperar os quadros de respiro permite ao
## renderer soltar as referências dos nós mortos antes de limpar os caches
## estáticos da partida. Saída não tem etapa 2: não há ninguém pra esperar.
func _unload_match() -> void:
	_panel.set_title("SAINDO")
	await _run_steps(_exit_steps())
	get_tree().change_scene_to_file(MatchLoadScript.destination_scene())


## ─────────────────────────── os passos reais ───────────────────────────
## Cada passo é {"note": palavra curta na barra, "run": o que carregar}. A
## barra anda ENTRE eles: o progresso é o número de passos cumpridos, não uma
## animação inventada.
func _entry_steps() -> Array:
	var steps: Array = [{"note": "CENA", "run": _step_cena_saiu}]
	if MatchLoadScript.releasing_previous_match():
		# Revanche/reinício: a tela anterior era cena2, não HeroSelect. A
		# partida já morreu; liberar agora garante que a nova nasce limpa.
		steps.append({"note": "PARTIDA", "run": _step_soltar_partida_anterior})
	steps.append({"note": "MENU", "run": _step_soltar_menu})
	steps.append({"note": "MUSICA", "run": _step_musica})
	return steps


func _exit_steps() -> Array:
	return [
		{"note": "CENA", "run": _step_partida_saiu},
		{"note": "PARTIDA", "run": _step_soltar_partida},
	]


func _step_cena_saiu() -> void:
	MemProbe.mark("loading: nós da seleção saíram")


func _step_soltar_partida_anterior() -> void:
	SceneArtLifecycle.release_match_art()
	MemProbe.mark("loading: caches da partida anterior soltos")


## Title/HeroSelect usam HeroAvatarArt -> LazyArt para desenhar os quatro
## heróis. Nesta tela aqueles nós já morreram; manter o cache faria a partida
## começar carregando os spritesheets que só serviam ao menu. A arte necessária
## no jogo será pedida de novo, sob demanda, por tropa/torre/herói.
func _step_soltar_menu() -> void:
	SceneArtLifecycle.release_menu_art()
	MemProbe.mark("loading: cache da seleção solto")
	LazyArt.debug_cache_report("menu depois de liberar")


func _step_musica() -> void:
	var hino_azul := HeroAnthems.track_for(MatchConfig.player_hero, MatchConfig.player_anthem_index)
	var hino_vermelho := HeroAnthems.track_for(MatchConfig.ai_hero, 0)
	MusicManager.preparar_partida(hino_azul, hino_vermelho)
	MemProbe.mark("loading: música da partida preparada")


func _step_partida_saiu() -> void:
	MemProbe.mark("saída: nós da partida saíram")


func _step_soltar_partida() -> void:
	# Online: player_hero era o herói do AZUL; o menu precisa do MEU de volta.
	MatchConfig.restore_local_pick()
	SceneArtLifecycle.release_match_art()
	MusicManager.preparar_menu()
	MemProbe.mark("saída: caches da partida soltos")
	LazyArt.debug_cache_report("partida depois de liberar")


## Pelo menos TUNING.step_frames quadros entre cada passo pra tela desenhar
## antes do próximo bloco de load — senão tudo roda no mesmo quadro e o jogador
## vê a tela congelada, com barra e tudo.
func _run_steps(steps: Array) -> void:
	var total: int = maxi(steps.size(), 1)
	var started := Time.get_ticks_msec()
	await _pump.frames(TUNING.step_frames)
	for i in steps.size():
		var step: Dictionary = steps[i]
		_panel.set_job(float(i) / float(total), str(step["note"]))
		await _pump.frames(TUNING.step_frames)
		(step["run"] as Callable).call()
		await _pump.frames(TUNING.step_frames)
	_panel.set_job(1.0, "PRONTO")
	# A barra precisa ALCANÇAR o fim na tela, e a etapa precisa de um tempo
	# mínimo: num aparelho rápido ela apareceria e sumiria no mesmo piscar.
	await _pump.until(func() -> bool:
		return _panel.settled() and (Time.get_ticks_msec() - started) / 1000.0 >= TUNING.min_stage_seconds)


## ────────────────────────── etapa 2: o outro lado ──────────────────────────
func _wait_for_peer() -> void:
	if not _gate.needed():
		return
	_panel.set_title("AGUARDANDO")
	await _pump.until(func() -> bool:
		_panel.set_peer(_gate.ratio(), _gate.note())
		return _gate.open())
	if _gate.timed_out():
		push_warning("[loading] o outro jogador não confirmou o load; soltando assim mesmo")
	_panel.set_title("VAI", false)
	_panel.set_peer(1.0, "PRONTO")
	await _pump.until(func() -> bool: return _panel.settled())
	await _pump.seconds(TUNING.go_hold_seconds)

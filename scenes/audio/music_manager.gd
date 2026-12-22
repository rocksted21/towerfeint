extends Node

## Trilha sonora de fundo, tocada por nome de cena/contexto. Cada contexto é
## um nó filho MusicTrack (ver music_track.gd) — uma PLAYLIST, não uma
## música só: arraste quantos arquivos quiser no Inspector. Pedido do
## usuário 2026-08-24: dentro de um contexto (ex.: "Partida"), a próxima
## música é sempre sorteada, e quando uma termina, sorteia outra da mesma
## lista — sem repetir a que acabou de tocar (ver _pick_random_stream), sem
## silêncio no meio (ver _on_track_finished). Também guarda os volumes de
## Música e Efeitos (Options.tscn), persistidos em user://settings.cfg pra
## sobreviver entre sessões.

const SETTINGS_PATH := "user://settings.cfg"
const FADE_SECONDS := 0.8
const LazyAudio := preload("res://scripts/audio/lazy_audio.gd")

## A partir de quantos segundos de partida a trilha troca de "Partida_Calma"
## pra "Partida_Agressiva" (ver play_match_phase). Editável no Inspector do
## nó MusicManager — pedido do usuário 2026-09-01: começo calmo, e por volta
## dos 6min (360s) a trilha fica mais agressiva, acompanhando a escalada da
## partida.
@export_range(0.0, 1200.0, 1.0, "suffix:s") var aggressive_threshold_seconds: float = 360.0

## O mesmo degrau em VIRADAS, pra partida que acaba por número de viradas
## (2026-09-16, ver CombatPhaseTuning.match_turn_limit): a partir desta virada
## o apagão troca a trilha. 17 de 20 é a mesma altura que 360s de 420s. Só é
## lido quando o fim por virada está ligado; senão vale o relógio acima.
@export_range(0, 60, 1) var aggressive_threshold_beat: int = 17

@onready var _player_a: AudioStreamPlayer = $PlayerA
@onready var _player_b: AudioStreamPlayer = $PlayerB
## PlayerStinger (nó ainda na cena, ver MusicManager.tscn) parou de ser usado
## em 2026-09-02 v4 — o grito do ultimate passou a tomar a trilha de verdade
## pelo PlayerA/PlayerB normal (ver begin_ultimate_stinger), não mais tocar
## por cima num player à parte.

var _active_player: AudioStreamPlayer
var _current_track_name := ""
var _current_track: MusicTrack
## Índice da última música sorteada dentro da playlist do contexto atual —
## usado só pra não sortear a MESMA faixa duas vezes seguidas quando a
## playlist tem mais de uma opção.
var _last_stream_index := -1
var _fade_tween: Tween
## Player que o _fade_tween atual está levando pra -80 dB pra DEPOIS parar (ver
## _crossfade/stop). Se uma NOVA troca de faixa chega antes desse fade terminar,
## o .kill() do tween antigo descartaria o tween_callback(stop) pendente e
## deixaria esse player tocando pra sempre por baixo da faixa nova — era isso o
## "uma música sobrepondo a outra" ao acabar a partida / voltar pro menu. Agora
## _kill_fade() para esse player na unha antes de matar o tween.
var _fade_out_player: AudioStreamPlayer = null
## Callable de "finished" hoje conectado em CADA player (PlayerA/PlayerB) —
## ver bug corrigido 2026-08-28 em _play_random_from_playlist.
var _finished_connections: Dictionary = {}

## "Duck": abaixa a música de fundo durante o congelamento dramático (ver
## ritual_system._begin_dramatic_freeze/_thaw — cobre INTERROMPER, feint
## flagrado e evento de mapa, os três usam a mesma pausa). Guarda o dB de
## ANTES de abaixar (o volume que o slider de Options escolheu) pra voltar
## exatamente ali, nunca pra um valor fixo — assim não atropela a preferência
## do jogador. `_ducked` evita duckar duas vezes seguidas e perder o dB
## original guardado por baixo do próprio duck.
const DUCK_VOLUME_OFFSET_DB := -16.0
const DUCK_FADE_SECONDS := 0.2
var _duck_tween: Tween
var _ducked := false
var _pre_duck_volume_db := 0.0

## Exportação deste projeto é só Web (ver export_presets.cfg, hospedado no
## itch.io) — no navegador (inclusive celular, Chrome Android/Safari iOS) o
## áudio fica MUDO até o usuário tocar/clicar na página pelo menos uma vez
## (política de autoplay do navegador, não é bug do Godot). play() chamado
## direto no _ready() da tela de Título, ANTES de qualquer clique, ficaria
## preso nesse bloqueio. Por isso o pedido só é guardado em `_current_track`
## até o primeiro input de verdade liberar o som (ver _unhandled_input).
var _audio_unlocked := false

## HINO DE HERÓI (2026-09-02, ver scripts/heroes/hero_anthem_system.gd) — cada
## variante é um nó MusicTrack aqui na cena (Hino_Zarak, Hino_Zarak_Variante1,
## Hino_Gorlas...), MESMO PADRÃO de Partida_Calma/Partida_Agressiva: arraste o
## mp3 pelo Inspector, nada de caminho preso em GDScript (ver HeroAnthems, que
## guarda só o NOME do nó, não o arquivo). Cada um tem UMA música só com
## loop=true — o MusicTrack já sabe repetir sozinho, então o hino usa o MESMO
## play(track_name) de qualquer outro contexto, sem player/loop dedicado.
##
## A trilha vira uma POSSE em vez de um contexto normal: uma vez que alguém
## casta o hino, ele TOMA a trilha e fica lá até alguém trocar de novo (pedido
## do usuário: "briga de ego", não um timer). Enquanto `_anthem_locked` for
## true, play() ignora qualquer troca de contexto "Partida_*" (a passagem
## automática Calma->Agressiva incluída, ver enter_aggressive_phase_if_due) —
## só um hino NOVO (play_hero_anthem) ou o fim da partida (play_match_start,
## que zera o cadeado pra a próxima partida nascer sem dono) tiram a trilha
## de lá.
var _anthem_locked := false

## PARTIDA ONLINE (2026-09-03) — quem escolhe a música é sempre o HOST.
##
## Duas coisas quebravam antes, com a mesma raiz: nada nesta classe tinha
## conceito de rede.
##   1. `_pick_random_stream` sorteia LOCALMENTE, em cada máquina. Mesmo
##      contexto, sorteios diferentes: cada jogador ouvia uma música
##      (relatado pelo usuário).
##   2. Pior que isso: tudo que TROCA de contexto é simulação HOST-ONLY —
##      hino de herói (`ritual_system._complete_project`), grito do ultimate
##      (`HeroUltimateSystem`), virada pra fase agressiva
##      (`tower_system._tick_blackout`). O cliente não roda nenhuma dessas,
##      então nunca ouvia hino, nunca ouvia o ultimate, e nunca saía da
##      trilha calma. Não era "música diferente", era metade da trilha
##      sonora não existindo do lado dele.
##
## Correção: o host anuncia CONTEXTO + POSIÇÃO NA PLAYLIST (ver
## NetManager.send_music) toda vez que começa uma música; o cliente adota o
## que chegar, inclusive trocando de contexto — é isso que faz hino/ultimate/
## fase agressiva finalmente chegarem lá. O cliente não sorteia nada por
## conta própria enquanto tiver esperança de receber a escolha do host;
## se nada chegar em NET_MUSIC_FALLBACK_SECONDS (host antigo, pacote perdido,
## partida que não é online), ele sorteia local e segue a vida — o pior caso
## volta a ser o comportamento antigo, nunca silêncio.
const NET_MUSIC_FALLBACK_SECONDS := 1.5
## Contexto que o CLIENTE começou a tocar e ainda está esperando o host dizer
## qual música é. null = não está esperando ninguém.
var _net_awaiting_track: MusicTrack = null

func _ready() -> void:
	_player_a.bus = "Music"
	_player_b.bus = "Music"
	_active_player = _player_a
	_load_settings()
	# DEFERIDO de propósito: MusicManager é carregado ANTES do NetManager na
	# lista de autoloads (ver project.godot), então neste instante o
	# NetManager ainda não existe. Um frame depois, existe.
	_connect_net.call_deferred()

func _connect_net() -> void:
	var net := get_node_or_null("/root/NetManager")
	if net != null and not net.music_received.is_connected(_on_net_music):
		net.music_received.connect(_on_net_music)

## "host" | "client" | "" (fora de partida online). Lido a cada uso em vez de
## guardado: o mesmo autoload atravessa menu, partida solo e partida online.
func _net_music_role() -> String:
	var config := get_node_or_null("/root/MatchConfig")
	var net := get_node_or_null("/root/NetManager")
	if config == null or net == null or not config.online_active:
		return ""
	return "host" if net.is_host else "client"

func _unhandled_input(event: InputEvent) -> void:
	if _audio_unlocked:
		return
	if event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey:
		_audio_unlocked = true
		if _current_track != null:
			_play_random_from_playlist(_current_track)

## Toca o contexto `track_name` (nome do nó filho, ex.: "Menu", "Partida").
## Chamar de novo com o mesmo nome não reinicia a música do zero — só troca
## se for um contexto diferente do que já está tocando.
func play(track_name: String) -> void:
	# Um hino no ar TRAVA a trilha (ver _anthem_locked acima): a passagem
	# automática de fase (Calma -> Agressiva) e qualquer outra troca de
	# contexto "Partida_*" ficam mudas até alguém tomar o microfone de volta.
	if _anthem_locked and track_name.begins_with("Partida_"):
		return
	# Voltar pro menu / seleção de herói (todos chamam play("Menu")) é, por
	# definição, "não estou em partida nenhuma": solta qualquer posse de hino que
	# tenha sobrado de uma vitória ou de um preview de loadout, senão o cadeado
	# ficaria travado pela sessão inteira e engoliria o play("Partida_*") da
	# próxima partida que não passe por play_match_start.
	if track_name == "Menu":
		_anthem_locked = false
	if track_name == _current_track_name:
		return
	var track := get_node_or_null(track_name) as MusicTrack
	if track == null or track.musicas.is_empty():
		# Faixa não configurada: solta o corte do ultimate aqui em vez de deixar
		# ele pendurado pra estragar o fade da PRÓXIMA troca, que não tem nada a
		# ver com isso.
		_ultimate_cut = false
		return
	if _ultimate_active and track_name != _ultimate_track_name:
		_clear_ultimate_end()
		_ultimate_active = false
		_ultimate_track_name = ""
		_pre_ultimate_track_name = ""
	_current_track_name = track_name
	_current_track = track
	_last_stream_index = -1
	# Antes do primeiro toque/clique da sessão, só guarda a intenção (ver
	# _audio_unlocked acima) — _unhandled_input dispara isto assim que puder.
	if _audio_unlocked:
		_play_random_from_playlist(track)

## Toca a playlist calma do contexto "Partida" — chamada uma vez no começo da
## partida (ver arcane_feint_match._ready). A troca pra agressiva NÃO é por
## relógio direto: ver enter_aggressive_phase_if_due, chamada só na virada do
## Apagão Total (o "evento" com congelamento dramático do jogo — ver
## tower_system._tick_blackout), pedido do usuário 2026-09-02: sincronizar a
## troca de trilha com uma pausa de verdade em vez de cortar no meio de uma
## música qualquer.
func play_match_start() -> void:
	# Partida NOVA, ninguém tomou o microfone ainda — zera o cadeado antes de
	# tocar, senão uma partida anterior que terminou "dona" do hino travaria a
	# calma inicial desta aqui (MusicManager é autoload, sobrevive à troca de
	# cena).
	_anthem_locked = false
	play("Partida_Calma")

## MÚSICA SOB DEMANDA (2026-09-10) — chamada pela tela de load
## (scripts/ui/match_loading.gd), ANTES de play_match_start. FIXA os hinos dos
## dois times + os dois gritos de ultimate (pra não carregar no meio do
## clique — ver begin_ultimate_stinger, o golpe não pode esperar um load) e
## solta o resto (menu, calma/agressiva de uma partida anterior). `hino_azul`/
## `hino_vermelho` são o NOME do nó MusicTrack (ex.: "Herois/Zarak/
## Hino_Zarak"), não o caminho do mp3 — quem escolhe a variante é o loadout
## (MatchConfig.player_anthem_index/HeroAnthems), não esta função.
## ver docs/notas/audio__music_manager.md#preparar-partida
func preparar_partida(hino_azul: String, hino_vermelho: String) -> void:
	# O ultimate segue a MESMA regra de HeroUltimateSystem._begin: só o time
	# DESTE aparelho pode ter trocado a faixa de fábrica por um hino (ver
	# HeroAnthems.ultimate_music_track_for) — o time adversário sempre usa o
	# grito de fábrica. Fora de online (role == ""), este aparelho é sempre o
	# azul.
	var local_team := "red" if _net_music_role() == "client" else "blue"
	var ultimate_azul := HeroAnthems.ultimate_track_of(MatchConfig.player_hero)
	var ultimate_vermelho := HeroAnthems.ultimate_track_of(MatchConfig.ai_hero)
	if local_team == "blue":
		ultimate_azul = HeroAnthems.ultimate_music_track_for(MatchConfig.player_hero)
	else:
		ultimate_vermelho = HeroAnthems.ultimate_music_track_for(MatchConfig.ai_hero)
	var fixas: Array[String] = []
	for track_name in [hino_azul, hino_vermelho, ultimate_azul, ultimate_vermelho]:
		var track := get_node_or_null(track_name) as MusicTrack
		if track != null:
			fixas.append_array(track.musicas)
	LazyAudio.fixar(fixas)
	LazyAudio.aparar([])

## Volta a fixar só a faixa do menu e solta tudo que a partida tinha
## carregado (hinos, ultimates, playlist calma/agressiva). Chamar em todo
## caminho que volta pro título/loadout — ver docs/notas/
## ui__match_loading.md#preparar-menu pra lista dos chamadores.
func preparar_menu() -> void:
	var track := get_node_or_null("Menu") as MusicTrack
	LazyAudio.fixar(track.musicas if track != null else [])
	LazyAudio.aparar([])

## HINO DE HERÓI — chamada por HeroAnthemSystem quando um ritual de hino
## COMPLETA (ver ritual_system._complete_project, type "hero_anthem").
## `track_name` é o nó MusicTrack certo (ver HeroAnthems.track_for, algo como
## "Hino_Zarak" ou "Hino_Zarak_Variante1"). Trava a posse ANTES de chamar
## play() — senão o próprio play() acharia que é só mais uma troca de contexto
## normal e a passagem de fase Calma->Agressiva poderia colar por cima antes
## do cadeado existir. Chamar de novo com um hino DIFERENTE — do mesmo herói
## ou não — troca normalmente; é assim que a "briga de ego" funciona: cada
## cast novo rouba a trilha de volta.
func play_hero_anthem(track_name: String) -> void:
	var track := get_node_or_null(track_name) as MusicTrack
	if track == null or track.musicas.is_empty():
		return
	_anthem_locked = true
	play(track_name)

## GRITO DO ULTIMATE (2026-09-02, pedido do usuário: "cadê o ultimate ali nos
## nodes do music manager" — o clipe de cada herói também virou nó aqui, ver
## Herois/<Herói>/Ultimate, MESMO PADRÃO do hino: arraste o mp3 no Inspector,
## nada de caminho em código). `track_name` vem de HeroAnthems.ultimate_track_of
## ("Herois/Zarak/Ultimate"...).
##
## BUG corrigido 2026-09-02 v4 (relato do usuário: "no ult ainda continua a
## música inteira" mesmo depois de v2/v3 — no emote/hino, que usa play()/
## _crossfade normalmente, já tinha ficado certo). v2 tocava num player
## dedicado (_player_stinger) e abaixava o BUS "Music" inteiro — mas o
## _player_stinger também era desse mesmo bus, então a "trilha de fundo"
## nunca de fato PARAVA, só ficava baixa. v3 trocou pra mexer no volume_db do
## PLAYER de fundo direto — melhor, mas ainda deixava o stream RODANDO por
## baixo (só mudo), e qualquer coisa que tocasse nele nesse meio-tempo
## (ducking do congelamento dramático, outro _crossfade) podia trazer o
## volume de volta enquanto o grito ainda tocava.
##
## A correção de verdade: parar de inventar mecanismo próprio e usar o MESMO
## caminho comprovado do hino — stop() (que já sabe fazer fade curto E
## `.stop()` de verdade o player, não só abaixar) seguido de play(track_name)
## (que já sabe fazer crossfade limpo pra dentro). O ultimate "TOMA a trilha"
## exatamente como o hino toma, só que devolve sozinho pro contexto de antes
## quando o CLIPE termina de tocar (ver end_ultimate_stinger abaixo) — o hino
## não devolve (é a "briga de ego"), o ultimate sim, porque é uma interrupção
## de alguns segundos, não uma posse.
## Ligado por begin_ultimate_stinger, consumido pelo _crossfade seguinte: aquela
## troca específica usa os prazos de corte do ultimate em vez do fade normal.
var _ultimate_cut := false
var _pre_ultimate_track_name := ""
var _pre_ultimate_anthem_locked := false
var _ultimate_active := false
## O contexto que o ULT no ar deixou tocando ("" se a faixa dele não existe) —
## é o que diz se um ULT novo entrou EM CIMA dele.
## ver docs/notas/audio__music_manager.md#ult-em-cima-de-ult
var _ultimate_track_name := ""

func begin_ultimate_stinger(track_name: String) -> void:
	var track := get_node_or_null(track_name) as MusicTrack
	if track == null or track.musicas.is_empty():
		return
	# ULT em cima de ULT: a trilha a devolver continua sendo a de ANTES do 1º.
	# ver docs/notas/audio__music_manager.md#ult-em-cima-de-ult
	if not (_ultimate_active and _current_track_name == _ultimate_track_name):
		_pre_ultimate_track_name = _current_track_name
		_pre_ultimate_anthem_locked = _anthem_locked
	_ultimate_active = true
	_ultimate_track_name = track_name
	_clear_ultimate_end()
	# Trava a troca automática de contexto (Calma->Agressiva) enquanto o
	# golpe estiver no ar — mesma regra do hino (_anthem_locked), senão um
	# apagão que caia bem nesse meio-tempo rouba a trilha do ultimate.
	_anthem_locked = true
	stop(ULTIMATE_OUT_SECONDS)
	_ultimate_cut = true
	# O respiro de silêncio hoje é ZERO (ver ULTIMATE_SILENCE_WAIT_SECONDS): a
	# faixa entra no mesmo instante do clique, junto com o cartão. Se alguém
	# devolver o respiro, ele espera em tempo de PAREDE (ignore_time_scale, o 4º
	# argumento) — o 1x/3x do jogador mexe em Engine.time_scale e a abertura
	# inteira é medida em tempo real.
	if ULTIMATE_SILENCE_WAIT_SECONDS > 0.0:
		await get_tree().create_timer(ULTIMATE_SILENCE_WAIT_SECONDS, true, false, true).timeout
	play(track_name)
	# BUG corrigido 2026-09-02 v5 (relato do usuário: "quando o ultimate
	# acaba a música sai, é pra deixar rolar"): antes era HeroUltimateSystem.
	# _finish quem chamava end_ultimate_stinger, na hora em que a ENCENAÇÃO
	# visual terminava — quase sempre ANTES do clipe de música acabar de
	# tocar, cortando o grito no meio. Agora quem decide a volta é o fim
	# NATURAL do próprio áudio: conecta direto no player que acabou de
	# entrar com a música do ultimate, uma vez só (CONNECT_ONE_SHOT).
	# _start_stream arma a volta só quando o áudio de fato entra. No cliente,
	# play() pode esperar a rede/fallback e ainda estar no player anterior.

## Deixa UMA volta pendente, no player do clipe novo: o do ULT anterior parou no
## meio (stop() não emite `finished`) e ainda segurava a dele.
## ver docs/notas/audio__music_manager.md#ult-em-cima-de-ult
func _clear_ultimate_end() -> void:
	for player: AudioStreamPlayer in [_player_a, _player_b]:
		if player.finished.is_connected(end_ultimate_stinger):
			player.finished.disconnect(end_ultimate_stinger)

func _arm_ultimate_end() -> void:
	_clear_ultimate_end()
	if _active_player != null:
		_active_player.finished.connect(end_ultimate_stinger, CONNECT_ONE_SHOT)

## Devolve a trilha de fundo (ou o hino, se um estava tocando antes)
## exatamente como estava, com o crossfade normal de play(). Chamada sozinha
## quando o clipe do ultimate termina de tocar (ver conexão acima) — nunca
## mais por HeroUltimateSystem diretamente.
func end_ultimate_stinger() -> void:
	if not _ultimate_active:
		return
	_clear_ultimate_end()
	_ultimate_active = false
	_ultimate_track_name = ""
	_anthem_locked = _pre_ultimate_anthem_locked
	var restore_name := _pre_ultimate_track_name
	_pre_ultimate_track_name = ""
	if restore_name.is_empty():
		return
	# play() é no-op se o nome já bater com _current_track_name — força a
	# troca de verdade mesmo que por acaso seja o mesmo nome de contexto.
	_current_track_name = ""
	play(restore_name)

## ─── QUEM ESTÁ NO MICROFONE AGORA (2026-09-03) ───
## Pedido do usuário: a PLACA DE NOME em cima da cabeça do herói (ver
## scripts/heroes/hero_nameplate_layer.gd) tem que ACENDER quando a música que
## grita o nome dele está no ar — "assim fica visível que a música fala do
## herói". Em vez de inventar mais um estado (e ter que sincronizar ele na
## rede), a resposta é DEDUZIDA do que já existe aqui: `_current_track_name` é
## sempre o caminho do nó ("Herois/Zarak/Hino_Zarak", "Herois/Gorlas/Ultimate"
## — ver HeroAnthems.track_for/ultimate_track_of), e o nome do meio é o nome
## próprio do herói. De brinde isso vale pros DOIS lados e no online sem
## campo novo: quem ouve o hino é quem vê a placa acesa.
##
## Devolve {} quando não há música de herói tocando, ou
## {"hero": "Zarak", "mode": "anthem"|"ultimate"}.
func spotlight_hero() -> Dictionary:
	if _current_track_name.is_empty():
		return {}
	var parts := _current_track_name.split("/")
	if parts.size() < 3 or parts[0] != "Herois":
		return {}
	var mode := ""
	if _ultimate_active:
		mode = "ultimate"
	elif _anthem_locked:
		mode = "anthem"
	if mode.is_empty():
		return {}
	return {"hero": parts[1], "mode": mode}

## Silêncio entre a trilha de fundo sair e a faixa do ultimate entrar. ERA 1,0s
## até 2026-09-07, quando o usuário fechou o desenho da cena: "essa música já
## está toda trabalhada, perfeita — quando ela entrar é que vai começar a contar
## o tempo; em 2:12 é que entra a primeira batida, antes disso é a intro. Entra
## junto com o card."
##
## Ou seja: o clique do ultimate, o primeiro quadro do cartão e o primeiro
## sample da faixa são o MESMO instante, e a intro da música é literalmente o
## relógio da abertura. Fica como 0 em vez de sumir do arquivo porque
## HeroUltimateSystem._entry_seconds soma este valor ao downbeat pra saber
## quanto a chegada dura — quem quiser o respiro de volta mexe aqui e a cena
## inteira se reajusta sozinha.
const ULTIMATE_SILENCE_WAIT_SECONDS := 0.0
## A troca pro ultimate é um CORTE, não uma passagem: a trilha de fundo tem
## que SUMIR (pedido do usuário: "a música de fundo tem que sair mais rápido,
## diminua o fadeout"), e a faixa do golpe entra praticamente seca — a intro
## dela foi trabalhada nota a nota e um fade de 0,8s comeria o começo. Os 60ms
## de entrada existem só pra não estalar no corte.
const ULTIMATE_OUT_SECONDS := 0.18
const ULTIMATE_IN_SECONDS := 0.06

## Chamada por tower_system._tick_blackout no instante exato em que o Apagão
## Total dispara (game.blackout_flash = 1.0), sempre que houver um. Só troca
## pra "Partida_Agressiva" se a partida já passou de aggressive_threshold_seconds
## (default 6min) — antes disso não faz nada, o apagão seguinte (ciclo de
## ~84s, ver BLACKOUT_CYCLE_TURNS/BEAT_LENGTH) tenta de novo. play() já é
## no-op se "Partida_Agressiva" já estiver tocando, então dá pra chamar em
## todo apagão sem se preocupar em travar o estado localmente aqui.
func enter_aggressive_phase_if_due(elapsed_seconds: float) -> void:
	if elapsed_seconds >= aggressive_threshold_seconds:
		play("Partida_Agressiva")

## Versão por VIRADA do gancho acima (ver aggressive_threshold_beat).
func enter_aggressive_phase_if_due_beat(beat: int) -> void:
	if aggressive_threshold_beat > 0 and beat >= aggressive_threshold_beat:
		play("Partida_Agressiva")

## Gancho da FAIXA DE VIRADA (2026-09-07, pedido do usuário: "as músicas
## agressivas devem entrar junto com a virada de lane adicional"). Aqui NÃO
## tem relógio: a abertura da faixa (ComebackLaneSystem._open, ~4min) já é o
## momento de escalada da partida, então a trilha vira agressiva na hora, sem
## esperar o threshold do apagão. Chamada nos dois lados (host e cliente) de
## dentro de _open() — no host `play()` anuncia a escolha pra rede, no cliente
## ele espera a escolha do host, mesmo caminho de qualquer outra troca de
## contexto. No-op se um hino de herói estiver no ar (ver _anthem_locked) ou se
## a agressiva já estiver tocando.
func enter_aggressive_phase() -> void:
	play("Partida_Agressiva")

## Silencia a música atual (ex.: tela de derrota, se quiser cortar a trilha).
## `seconds` < 0 usa o fade padrão; o ultimate passa o dele (ver
## ULTIMATE_OUT_SECONDS) porque ali a trilha não passa, ela sai do caminho.
func stop(seconds: float = -1.0) -> void:
	_current_track_name = ""
	_current_track = null
	var fading := _active_player
	_kill_fade()
	_fade_out_player = fading
	_fade_tween = create_tween()
	_fade_tween.tween_property(fading, "volume_db", -80.0, seconds if seconds >= 0.0 else FADE_SECONDS)
	_fade_tween.tween_callback(fading.stop)

## Mata o fade em andamento SEM deixar rastro: o player que ele estava baixando
## pra depois parar é parado aqui na hora, senão continuaria tocando mudo (e
## depois audível, se algo mexer no volume_db dele) por baixo da faixa nova.
func _kill_fade() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	if _fade_out_player != null and is_instance_valid(_fade_out_player) and _fade_out_player != _active_player:
		_fade_out_player.stop()
	_fade_out_player = null

## Escolhe QUEM decide a música e toca. Ver o comentário de
## NET_MUSIC_FALLBACK_SECONDS pro caso online.
func _play_random_from_playlist(track: MusicTrack) -> void:
	var role := _net_music_role()
	if role == "client":
		_await_host_choice(track)
		return
	var stream := _pick_random_stream(track)
	if stream == null:
		return
	if role == "host":
		# CAMINHO relativo a este nó, não `track.name`. Os contextos de
		# partida (Partida_Calma, Menu...) são filhos diretos, então nome e
		# caminho coincidem e o sorteio normal funcionava — mas o HINO e o
		# ULTIMATE moram aninhados (`Herois/<Herói>/Hino_Zarak`, ver
		# MusicManager.tscn), e `play()` resolve por get_node_or_null. Mandando
		# só "Hino_Zarak", o cliente procurava um filho direto com esse nome,
		# achava null e DESCARTAVA a mensagem em silêncio: ele ouvia o
		# TimeStop (que é sfx, viaja por outro canal) e a música não trocava —
		# exatamente o relato do usuário 2026-09-03.
		get_node_or_null("/root/NetManager").send_music(str(get_path_to(track)), _last_stream_index)
	_start_stream(track, stream)

## CLIENTE online: não sorteia nada ainda — o host vai dizer qual é (ver
## _on_net_music). Só sorteia local se a resposta não vier a tempo, pra nunca
## ficar em silêncio por causa de um pacote perdido. O timer ignora
## Engine.time_scale de propósito: durante um congelamento dramático o tempo
## do jogo para, mas a espera por uma mensagem de rede não deveria parar
## junto (o host continua mandando — ver o mesmo raciocínio em
## net_match.host_stream).
func _await_host_choice(track: MusicTrack) -> void:
	_net_awaiting_track = track
	var timer := get_tree().create_timer(NET_MUSIC_FALLBACK_SECONDS, true, false, true)
	timer.timeout.connect(func() -> void:
		if _net_awaiting_track != track:
			return
		_net_awaiting_track = null
		var fallback := _pick_random_stream(track)
		if fallback != null:
			_start_stream(track, fallback)
	)

## CLIENTE online: o host disse o que está tocando. Adota inclusive quando é
## um CONTEXTO diferente do atual — é justamente esse caso que traz pro
## cliente o hino de herói, o grito do ultimate e a virada pra fase
## agressiva, que nascem de simulação host-only e nunca chegavam aqui.
func _on_net_music(track_name: String, index: int) -> void:
	if _net_music_role() != "client":
		return
	var track := get_node_or_null(track_name) as MusicTrack
	if track == null or index < 0 or index >= track.musicas.size():
		return
	# A mensagem repetida do MESMO contexto+índice é ignorada — MENOS quando
	# estamos justamente esperando por ela. O caso que obriga essa distinção:
	# playlist de UMA música só (os hinos são assim, loop=true), em que a
	# faixa acaba e o host reanuncia o mesmo índice 0 pra recomeçar; sem esta
	# ressalva o cliente descartaria o reanúncio e ficaria em silêncio até o
	# fallback estourar.
	var was_awaiting := _net_awaiting_track != null
	_net_awaiting_track = null
	if not was_awaiting and track == _current_track and index == _last_stream_index:
		return
	# O cliente também recebe ultimates que nasceram só na simulação do host.
	if track_name.ends_with("/Ultimate"):
		if not _ultimate_active:
			_pre_ultimate_track_name = _current_track_name
			_pre_ultimate_anthem_locked = _anthem_locked
		_ultimate_active = true
		_ultimate_track_name = track_name
		_anthem_locked = true
	elif _ultimate_active and track_name != _ultimate_track_name:
		# A volta anunciada pelo host já tomou a trilha. Não deixar o callback
		# do clipe antigo restaurar outra música mais tarde.
		_clear_ultimate_end()
		_ultimate_active = false
		_ultimate_track_name = ""
		_pre_ultimate_track_name = ""
		_anthem_locked = _pre_ultimate_anthem_locked if track_name.begins_with("Partida_") else track_name.begins_with("Herois/")
	_current_track_name = track_name
	_current_track = track
	_last_stream_index = index
	# Antes do primeiro toque/clique da sessão o áudio do navegador ainda
	# está bloqueado (ver _audio_unlocked) — guarda a intenção, igual play().
	if _audio_unlocked:
		_start_stream(track, track.stream_at(index))

## TETO DE FAIXAS DE PLAYLIST (2026-09-10, ver LazyAudio) — depois de trocar
## de faixa, solta da RAM tudo que não é fixa (hino/ultimate da partida, ver
## preparar_partida) nem está TOCANDO agora. As DUAS entram em `manter`
## (atual + anterior) porque o crossfade (FADE_SECONDS) toca as duas ao
## mesmo tempo — soltar a anterior no meio do fade cortaria o som. O caminho
## vem de `stream.resource_path`: `load()` sempre preenche isso, e é mais
## simples que carregar o índice até aqui.
var _current_stream_path := ""

func _start_stream(track: MusicTrack, stream: AudioStream) -> void:
	# Encerra fades anteriores antes de reutilizar A/B: _kill_fade não pode
	# parar o player depois que ele já recebeu a música nova.
	_kill_fade()
	var next_player := _player_b if _active_player == _player_a else _player_a
	var previous_stream_path := _current_stream_path
	_current_stream_path = stream.resource_path if stream != null else ""
	next_player.stream = stream
	next_player.volume_db = -80.0
	next_player.play()
	# BUG corrigido 2026-08-28: a checagem antiga comparava com
	# `_on_track_finished` SEM o `.bind(track)`, mas a conexão de verdade
	# sempre usa `.bind(track)` — Callables diferentes, a checagem nunca
	# batia. Resultado: quando um player (A/B se revezam) era reaproveitado,
	# ele ficava com a conexão de um contexto ANTIGO (Menu/Vitória/Derrota)
	# ainda pendurada, e a playlist da partida parava de avançar depois de
	# algumas trocas. Agora guardamos o Callable de verdade por player e
	# desconectamos ele antes de plugar o novo.
	var previous: Callable = _finished_connections.get(next_player, Callable())
	if previous.is_valid() and next_player.finished.is_connected(previous):
		next_player.finished.disconnect(previous)
	_finished_connections.erase(next_player)
	# Playlist de 2+ músicas sempre encadeia a próxima sorteada quando uma
	# termina, mesmo que `loop` esteja desligado — loop=false só existe pra
	# controlar o caso de UMA música só (ver music_track.gd).
	var is_ultimate := _ultimate_active and str(get_path_to(track)) == _ultimate_track_name
	if not is_ultimate and (track.loop or track.musicas.size() > 1):
		var callback := _on_track_finished.bind(track)
		next_player.finished.connect(callback)
		_finished_connections[next_player] = callback
	_crossfade(_active_player, next_player, _effective_volume_db(track))
	_active_player = next_player
	if is_ultimate:
		_arm_ultimate_end()
	LazyAudio.aparar([_current_stream_path, previous_stream_path])

## volume_db PRÓPRIO da faixa + o slider do grupo (ver HeroMusicGroup,
## 2026-09-02) quando o MusicTrack mora dentro de um — hoje só os hinos usam
## isso (MusicManager.tscn: Herois/<Herói>/Hino_...). Contextos soltos na
## raiz (Partida_Calma, Menu...) não têm grupo, o offset fica 0 e o
## comportamento é o de sempre.
func _effective_volume_db(track: MusicTrack) -> float:
	var group := track.get_parent() as HeroMusicGroup
	if group == null:
		return track.volume_db
	return track.volume_db + group.volume_offset_db

## Sorteia a próxima faixa da playlist do contexto — sem repetir a última
## tocada quando há mais de uma opção pra escolher.
func _pick_random_stream(track: MusicTrack) -> AudioStream:
	var playlist := track.musicas
	if playlist.is_empty():
		return null
	if playlist.size() == 1:
		_last_stream_index = 0
		return track.stream_at(0)
	var index := randi() % playlist.size()
	while index == _last_stream_index:
		index = randi() % playlist.size()
	_last_stream_index = index
	return track.stream_at(index)

func _on_track_finished(track: MusicTrack) -> void:
	if track != _current_track:
		return
	_play_random_from_playlist(track)

func _crossfade(from_player: AudioStreamPlayer, to_player: AudioStreamPlayer, target_volume_db: float) -> void:
	_kill_fade()
	var fade_in := FADE_SECONDS
	var fade_out := FADE_SECONDS
	var cut := _ultimate_cut
	_ultimate_cut = false
	if cut:
		fade_in = ULTIMATE_IN_SECONDS
		fade_out = ULTIMATE_OUT_SECONDS
	_fade_tween = create_tween()
	# O corte do ultimate anda em tempo de PAREDE: a cena inteira é medida
	# assim, e no 3x um fade preso ao Engine.time_scale sairia três vezes mais
	# curto que o desenhado.
	if cut:
		_fade_tween.set_ignore_time_scale(true)
	_fade_tween.set_parallel(true)
	_fade_tween.tween_property(to_player, "volume_db", target_volume_db, fade_in)
	if from_player.playing:
		# Registrado pra que a PRÓXIMA troca (ver _kill_fade) pare este player na
		# unha se ela chegar antes deste fade terminar — sem isso o callback de
		# stop abaixo era descartado com o tween e a faixa antiga sobrava tocando.
		_fade_out_player = from_player
		_fade_tween.tween_property(from_player, "volume_db", -80.0, fade_out)
		_fade_tween.chain().tween_callback(func() -> void:
			from_player.stop()
			if _fade_out_player == from_player:
				_fade_out_player = null)

## Volume 0..1 (curva do slider) -> dB do bus "Music". Salva em disco na hora,
## pra Options.tscn não precisar de botão "Aplicar" separado.
func set_music_volume(linear: float) -> void:
	_set_bus_volume("Music", linear)
	# Slider mexido no meio de um congelamento: o dB de baixo do duck (o que
	# _thaw vai restaurar) precisa acompanhar a nova escolha, senão o volume
	# pula de volta pro valor antigo quando o congelamento acabar.
	if _ducked:
		var bus_index := AudioServer.get_bus_index("Music")
		if bus_index != -1:
			_pre_duck_volume_db = AudioServer.get_bus_volume_db(bus_index)
			_tween_bus_volume(bus_index, _pre_duck_volume_db + DUCK_VOLUME_OFFSET_DB)
	_save_settings()

func set_sfx_volume(linear: float) -> void:
	_set_bus_volume("SFX", linear)
	_save_settings()

## Bus "Voices" (2026-08-28) — falas de herói, separadas de SFX pra ter
## slider próprio em Options.tscn.
func set_voice_volume(linear: float) -> void:
	_set_bus_volume("Voices", linear)
	_save_settings()

## SOM LIGADO/DESLIGADO (2026-09-07, pedido do usuário: caixinha nas opções).
## Muta o bus "Master", NÃO os buses Music/SFX/Voices — assim o mute não
## atropela nem apaga a posição de nenhum dos três sliders: desmarcou, tudo
## volta exatamente como estava. Persistido no mesmo user://settings.cfg dos
## volumes (ver _save_settings/_load_settings).
func set_sound_enabled(enabled: bool) -> void:
	var bus_index := AudioServer.get_bus_index("Master")
	if bus_index == -1:
		return
	AudioServer.set_bus_mute(bus_index, not enabled)
	_save_settings()

func is_sound_enabled() -> bool:
	var bus_index := AudioServer.get_bus_index("Master")
	if bus_index == -1:
		return true
	return not AudioServer.is_bus_mute(bus_index)

func get_music_volume() -> float:
	return _get_bus_volume("Music")

func get_sfx_volume() -> float:
	return _get_bus_volume("SFX")

func get_voice_volume() -> float:
	return _get_bus_volume("Voices")

## Abaixa a música pro fundo (fica audível, não muda) enquanto o congelamento
## dramático segura o jogo. Chamada de ritual_system._begin_dramatic_freeze.
func duck_music() -> void:
	if _ducked:
		return
	var bus_index := AudioServer.get_bus_index("Music")
	if bus_index == -1:
		return
	_ducked = true
	_pre_duck_volume_db = AudioServer.get_bus_volume_db(bus_index)
	_tween_bus_volume(bus_index, _pre_duck_volume_db + DUCK_VOLUME_OFFSET_DB)

## Devolve a música ao volume de antes do duck. Chamada de
## ritual_system._thaw() — dispara tanto no fim natural do congelamento
## quanto ao sair da partida no meio de um.
func unduck_music() -> void:
	if not _ducked:
		return
	_ducked = false
	var bus_index := AudioServer.get_bus_index("Music")
	if bus_index == -1:
		return
	_tween_bus_volume(bus_index, _pre_duck_volume_db)

func _tween_bus_volume(bus_index: int, target_db: float) -> void:
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.tween_method(_apply_bus_volume.bind(bus_index), AudioServer.get_bus_volume_db(bus_index), target_db, DUCK_FADE_SECONDS)

func _apply_bus_volume(db: float, bus_index: int) -> void:
	AudioServer.set_bus_volume_db(bus_index, db)

func _set_bus_volume(bus_name: String, linear: float) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		return
	var clamped := clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(clamped) if clamped > 0.0 else -80.0)
	AudioServer.set_bus_mute(bus_index, clamped <= 0.0)

func _get_bus_volume(bus_name: String) -> float:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		return 1.0
	if AudioServer.is_bus_mute(bus_index):
		return 0.0
	return clampf(db_to_linear(AudioServer.get_bus_volume_db(bus_index)), 0.0, 1.0)

func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "music_volume", get_music_volume())
	config.set_value("audio", "sfx_volume", get_sfx_volume())
	config.set_value("audio", "voice_volume", get_voice_volume())
	config.set_value("audio", "sound_enabled", is_sound_enabled())
	config.save(SETTINGS_PATH)

func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	_set_bus_volume("Music", config.get_value("audio", "music_volume", 1.0))
	_set_bus_volume("SFX", config.get_value("audio", "sfx_volume", 1.0))
	_set_bus_volume("Voices", config.get_value("audio", "voice_volume", 1.0))
	var master_index := AudioServer.get_bus_index("Master")
	if master_index != -1:
		AudioServer.set_bus_mute(master_index, not bool(config.get_value("audio", "sound_enabled", true)))

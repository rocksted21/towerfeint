extends Node
## Estado global entre as telas de menu (Título → Herói → Jogar/Online). Só
## guarda escolhas; cada tela decide o que fazer com elas.

## A primeira partida guiada é uma camada sobre AI ou ONLINE, controlada por
## first_match_coached/teaching_match; não é um terceiro modo de partida.
enum Mode { AI, ONLINE }

var mode: Mode = Mode.AI

## Ordens sem ouro ficam agendadas apenas para construção e upgrade. As demais
## ações seguem exigindo saldo no momento da confirmação.
const SCHEDULED_ORDERS_ENABLED := false

const ECONOMY_TUNING = preload("res://tuning/economy_tuning.tres")

## Construção e upgrade só esperam o ouro com `schedule_without_gold` ligado (desligado
## desde 2026-10-01: sem ouro a opção apaga). As demais ações sempre exigem saldo.
static func can_schedule_without_gold(order_type: String) -> bool:
	if not bool(ECONOMY_TUNING.schedule_without_gold):
		return false
	return order_type == "tower" or order_type == "upgrade"

## A abertura monta a seleção de heróis enquanto a barra de boot está na tela.
## O título consome a mesma instância no clique de JOGAR, evitando executar
## novamente todos os _ready() e a construção dos cards naquele frame.
var _prewarmed_hero_select: Control = null

func cache_pre_warmed_hero_select(scene: Control) -> void:
	_prewarmed_hero_select = scene

func take_pre_warmed_hero_select() -> Control:
	if not is_instance_valid(_prewarmed_hero_select):
		_prewarmed_hero_select = null
		return null
	var scene := _prewarmed_hero_select
	_prewarmed_hero_select = null
	return scene

## GUIA DA PRIMEIRA PARTIDA (2026-09-09) — ver
## scripts/ui/first_match/first_match_coach.gd. Camada COSMÉTICA, só no cliente
## que ligou: não muda regra, não fala com a rede, o oponente joga uma partida
## normal. Não é um `Mode` porque acopla em CIMA de qualquer modo (AI ou
## ONLINE). Ligada pelo atalho "PRIMEIRA PARTIDA" em Opções > DEBUG; o JOGAR
## normal sempre a zera, depois de consumi-la.
## Chave temporária: mantenha false para deixar a guia dormente sem apagar o código.
const FIRST_MATCH_COACH_ENABLED := false
var first_match_coached := false

## Bônus exclusivo da partida guiada: remove a aula de ação agendada sem
## alterar a economia das partidas normais.
const TUTORIAL_STARTING_GOLD_BONUS := 5

## PARTIDA DE ENSINO (2026-09-09) — a mesma guia, mas ONLINE, com um humano do
## outro lado. Vale nos DOIS aparelhos: no do novato é igual a
## first_match_coached; no do veterano é a única pista de que a partida é uma
## aula (ver scripts/ui/first_match/opponent_coach.gd). Viaja no net_payload.
##
var teaching_match := false

## Time do aprendiz na partida online: "blue" para host/P1, "red" para
## convidado/P2 e "" fora de aula. A autoridade da simulação continua no host;
## isto apenas faz a guia reconhecer corretamente o aprendiz em P2.
var teaching_learner_team := ""

## Sou o VETERANO desta aula? (Partida de ensino, e não sou eu que estou
## aprendendo.) É esta pergunta que acende as placas do outro lado e tranca o
## dock — ver match_bootstrap.
func teaching_as_veteran() -> bool:
	# O veterano é o aparelho cujo time não é o time do aprendiz. Isto também
	# cobre o host veterano: o seu coach local fica invisível, mas o boneco e a
	# narração continuam ativos para controlar o P2.
	return teaching_match and not teaching_learner_team.is_empty() \
		and teaching_learner_team != online_local_team

## Dificuldade da IA. O sistema antigo de três níveis (Normal/Difícil/Muito Difícil)…
## ver docs/notas/ui__MatchConfig.md#difficulty
enum Difficulty { FACIL, DIFICIL }

## Default virou DIFÍCIL em 2026-09-02 (pedido do usuário, junto com esconder a linha…
## ver docs/notas/ui__MatchConfig.md#ai-difficulty
var ai_difficulty: Difficulty = Difficulty.DIFICIL

const DIFFICULTY_DISPLAY_NAMES := {
	Difficulty.FACIL: "Fácil",
	Difficulty.DIFICIL: "Difícil",
}

## Atalho lido pelo motor da partida (ver ritual_system._choose_enemy_order):
## o modo ONLINE não usa IA nenhuma (a ordem vermelha vem do outro jogador).
func ai_is_hard() -> bool:
	# PARTIDA DE ENSINO: o boneco do veterano (teaching_puppet.gd) roda pela
	# MESMA cadeia da IA, e a cadeia FÁCIL nunca teve INTERROMPER — sem cérebro,
	# FirstMatchCoach.force_ai_interrupt não teria em quem mandar e a lição do
	# blefe ficaria sem desfecho. Os outros leitores de ai_is_hard() ou já saem
	# fora no online (ai_interrupt_watch) ou não existem na aula (evento de
	# mapa, leilão — ver simplified_run).
	if teaching_match:
		return true
	return mode == Mode.AI and ai_difficulty == Difficulty.DIFICIL

## Layout do tabuleiro escolhido na tela de herói (ver hero_select.gd, pedido do…
## ver docs/notas/ui__MatchConfig.md#map-lanes
var map_lanes := 1

## Arena lógica da partida. No online ela é escolhida UMA vez pelo host e
## viaja junto com o resto da configuração; o cliente nunca a sorteia.
## "" preserva a escolha local/determinística dos modos offline.
var map_id := ""
var map_seed := 0

const ONLINE_MAP_IDS := ["orc", "slime", "vampire", "infernal"]

const MAP_LANES_DISPLAY_NAMES := {
	1: "1 Lane",
	2: "2 Lanes",
	3: "3 Lanes",
}

## Elenco de heróis disponível na tela de escolha (GAME_DESIGN.md seção 11, Rascunho…
## ver docs/notas/ui__MatchConfig.md#hero-rosters
const HERO_ROSTERS := {
	"orc": {
		"melee_base": "orc_grunt",
		"melee_especial": "orc_berserker",
		"alcance": "orc_hunter",
		"especial": "stone_gnoll",
	},
	# Especial do Vampire: Beholder. Especial do Infernal: Lich.
	"vampire": {
		"melee_base": "zombie",
		"melee_especial": "ghost",
		"alcance": "vampire",
		"especial": "beholder_vampire",
	},
	"natureza": {
		"melee_base": "ent",
		"melee_especial": "lizardman",
		"alcance": "plant",
		"especial": "mushroom",
	},
	# Demônio e Ossos Amaldiçoados trocaram de slot em 2026-08-24 (pedido do usuário): a…
	# ver docs/notas/ui__MatchConfig.md#bloco-6
	"infernal": {
		"melee_base": "skeleton_cursed",
		"melee_especial": "demon",
		"alcance": "imp",
		"especial": "lich",
	},
	"slime": {
		"melee_base": "slime_padrao",
		"melee_especial": "slime_melee_elite",
		"alcance": "slime_ranged",
		"especial": "slime_boss",
	},
	"reino_humano": {
		"melee_base": "swordsman_1_3",
		"melee_especial": "swordsman_4_6",
		"alcance": "rat",
		"especial": "swordsman_7_9",
	},
	# Religiosos (2026-09-22): o exército que apanha pra devolver — Monge com
	# PENITÊNCIA (ver monk_penance.gd), pack tilesets/enemys/Religiosos_4_chars.
	# ver docs/notas/ui__MatchConfig.md#religiosos
	"religiosos": {
		"melee_base": "monge",
		"melee_especial": "cultista",
		"alcance": "padre",
		"especial": "lider_religioso",
	},
}

## Nomes PRÓPRIOS dos campeões (2026-09-02, pedido do usuário) — antes eram nomes de…
## ver docs/notas/ui__MatchConfig.md#hero-display-names
const HERO_DISPLAY_NAMES := {
	"orc": "Gorlas",
	"vampire": "Velara",
	"natureza": "MYKORA",
	"infernal": "Zarak",
	"slime": "Lumali",
	"reino_humano": "ALDRAN",
	"religiosos": "Vossan",
}

## EPÍTETO do herói: a linha pequena que aparece ACIMA do nome no splash de abertura…
## ver docs/notas/ui__MatchConfig.md#hero-epithets
const HERO_EPITHETS := {
	"orc": "Quebrador de Muros",
	"vampire": "Sede Antiga",
	"natureza": "Raiz Profunda",
	"infernal": "Senhor das Brasas",
	"slime": "Maré Ácida",
	"reino_humano": "Linha de Escudos",
	"religiosos": "Voz do Alto",
}

## Frame (0,0) do Idle nível 1 da tropa mais reconhecível do herói (nem sempre…
## ver docs/notas/ui__MatchConfig.md#hero-icons
const HERO_ICONS := {
	"orc": {"path": "res://scenes/herois/Orc/spritesnovos/orc_idle.png", "frame_size": 68},
	"vampire": {"path": "res://scenes/herois/Vampire/sprites/vampire_idle.png", "frame_size": 64},
	"natureza": {"path": "res://scenes/herois/Natureza/sprites/natureza_idle.png", "frame_size": 68},
	"infernal": {"path": "res://scenes/herois/Infernal/sprites/infernal_idle.png", "frame_size": 68},
	"slime": {"path": "res://scenes/herois/slime/sprites/slime_idle.png", "frame_size": 56},
	"reino_humano": {"path": "res://scenes/herois/ReinoHumano/sprites/reino_humano_idle.png", "frame_size": 68},
	"religiosos": {"path": "res://scenes/herois/Religiosos/sprites/religiosos_idle.png", "frame_size": 68},
}

## Balanceamento 2026-08-21: só orc/vampire/infernal estão prontos pra jogar de…
## ver docs/notas/ui__MatchConfig.md#hero-ids
const HERO_IDS := ["orc", "vampire", "infernal", "slime", "religiosos", "natureza", "reino_humano"]

## Quem o PC pode sortear pro time "red" — NÃO é a mesma lista de cima.
## ver docs/notas/ui__MatchConfig.md#ai-hero-ids
const AI_HERO_IDS := ["orc", "vampire", "infernal", "slime", "religiosos"]

## Time "blue" (ver HERO_TROOP_ROSTER em scripts/arcane_feint_match.gd) — quem o…
## ver docs/notas/ui__MatchConfig.md#player-hero
var player_hero := "orc"
## Qual ULTIMATE do herói escolhido vai pra partida (índice em…
## ver docs/notas/ui__MatchConfig.md#player-ultimate-index
var player_ultimate_index := 0

## Qual variante de HINO do herói escolhido vai pra partida (índice em…
## ver docs/notas/ui__MatchConfig.md#player-anthem-index
var player_anthem_index := 0

## A BUILD de torres do jogador PARA O HERÓI ESCOLHIDO: {arquétipo: variante}, ex.
## ver docs/notas/ui__MatchConfig.md#player-tower-variants
var player_tower_variants := {}

## O "red" NÃO tem campo equivalente de propósito: a variante de cada torre já viaja…
## ver docs/notas/ui__MatchConfig.md#bloco-16

## Time "red" — sorteado entre os heróis restantes (ver pick_random_ai_hero)
## assim que o jogador escolhe o dele, pra não repetir o mesmo herói dos dois
## lados por padrão.
var ai_hero := "vampire"

## Índice do golpe de ULTIMATE do time "red" (loadout, ver HeroUltimates.LOADOUT) — só…
## ver docs/notas/ui__MatchConfig.md#ai-ultimate-index
var ai_ultimate_index := 0

## ─────────────────────────── DEBUG (Opções) ──────────────────────────────────
## ver docs/notas/ui__MatchConfig.md#debug-start-beat
const DEBUG_START_BEAT := 60
var debug_start_beat := 0
## Atalho de teste para a guia, acessível em Opções > DEBUG.
var debug_first_match_coached := false

## A chave de obra do GUIA (página DEBUG) não existe no jogo exportado — ver
## OptionsPages.pages e MatchDebug._load. Aqui ela já nasce falsa, então basta
## nunca deixar ninguém ligá-la fora de build de obra.
func set_debug_first_match_coached(value: bool) -> void:
	debug_first_match_coached = FIRST_MATCH_COACH_ENABLED and value and OS.is_debug_build()


## Sorteia um herói pro time "red", excluindo `exclude_id` quando possível.
## ver docs/notas/ui__MatchConfig.md#pick-random-ai-hero
func pick_random_ai_hero(exclude_id: String) -> String:
	# TEMPORARIO 2026-08-28 (pedido do usuario, teste das falas de voz novas — ver…
	# ver docs/notas/ui__MatchConfig.md#bloco-20
	if exclude_id == "vampire":
		return "orc"
	if exclude_id == "orc":
		return "vampire"
	var pool := AI_HERO_IDS.filter(func(id): return id != exclude_id)
	if pool.is_empty():
		pool = AI_HERO_IDS
	return pool[randi() % pool.size()]

## ────────────────────────────── ONLINE ────────────────────────────── Preenchido…
## ver docs/notas/ui__MatchConfig.md#online-local-team
var online_local_team := "blue"

## true só entre "a partida online começou" e "voltei pro menu" — atalho pra
## arcane_feint_match não precisar checar mode == ONLINE toda hora.
var online_active := false

## Esta partida saiu da FILA ranqueada? Só ela mexe em pontos. Sala com amigo
## é sempre false — é o que impede dois combinados de inflar o ranking.
## ver docs/notas/net__matchmaking.md#ranked
var ranked := false

func online_is_host() -> bool:
	return online_local_team == "blue"

## Escolhas do host mandadas pro cliente no início da partida online (o cliente que…
## ver docs/notas/ui__MatchConfig.md#run-full-systems
var run_full_systems := true

## Eventos que o host marcou nos modificadores da sala online. O Turno Zero
## sorteia um entre estes ids; vazio mantém a abertura sem evento.
const ONLINE_EVENT_MODIFIER_IDS := ["celulas", "wave", "apagao"]
var online_event_modifiers: Array[String] = []

## O time que leva o HANDICAP DE OURO (ver ProgressionTuning .veteran_gold_handicap)…
## ver docs/notas/ui__MatchConfig.md#veteran-handicap-team
var veteran_handicap_team := ""

## A pergunta única que evento e variante fazem. Um lugar só de propósito: se
## as duas respostas pudessem divergir, existiria uma partida meio
## simplificada, que é o pior dos dois mundos.
func simplified_run() -> bool:
	# GUIA DA PRIMEIRA PARTIDA (2026-09-09, pedido do usuário: "remova
	# COMPLETAMENTE todos os eventos durante a partida guiada! ela vai aprender
	# jogando o jogo depois, senão é muita informação"). Cai no mesmo
	# interruptor do resto — sem evento no mapa e sem variante de torre.
	# PARTIDA DE ENSINO: vale nos DOIS aparelhos. Do lado do veterano
	# `first_match_coached` é false, e sem esta linha ele entraria numa partida
	# com evento e variante enquanto o novato joga a simplificada — os dois
	# montariam tabuleiros diferentes.
	if first_match_coached or teaching_match:
		return true
	match mode:
		Mode.ONLINE:
			return not run_full_systems
		_:
			return not Progression.events_unlocked()

## A variante equipada num arquétipo, pro time do JOGADOR deste aparelho.
## ver docs/notas/ui__MatchConfig.md#player-variant
func player_variant(slot: String) -> String:
	var key := str(player_tower_variants.get(slot, ""))
	return key if key != "" else Progression.selected_variant(player_hero, slot)

func net_payload() -> Dictionary:
	return {
		"full": run_full_systems,
		"mods": online_event_modifiers.duplicate(),
		"vh": veteran_handicap_team,
		"teach": teaching_match,
		"teach_learner": teaching_learner_team,
		"player_hero": player_hero,
		"ai_hero": ai_hero,
		"map_lanes": map_lanes,
		"map_id": map_id,
		"map_seed": map_seed,
		"rk": ranked,
		"h2h": Rivalry.payload(),
	}


## Chamada somente pelo host imediatamente antes de abrir a partida online.
## O seed fica no payload também: mesmo que a arena passe a ter variações no
## futuro, elas já nascem reproduzíveis nos dois aparelhos.
func choose_online_map() -> void:
	map_seed = randi()
	map_id = str(ONLINE_MAP_IDS[map_seed % ONLINE_MAP_IDS.size()])

## A escolha DESTE aparelho, guardada antes da partida online trocar
## player_hero por "herói do AZUL". ver docs/notas/ui__MatchConfig.md#local-pick
var _local_pick := {}

func remember_local_pick() -> void:
	if _local_pick.is_empty():
		_local_pick = {
			"player_hero": player_hero, "player_ultimate_index": player_ultimate_index,
			"ai_hero": ai_hero, "ai_ultimate_index": ai_ultimate_index,
		}

## Saída da partida (MatchLoading): o menu volta a ler o MEU herói.
func restore_local_pick() -> void:
	if _local_pick.is_empty():
		return
	player_hero = str(_local_pick["player_hero"])
	player_ultimate_index = int(_local_pick["player_ultimate_index"])
	ai_hero = str(_local_pick["ai_hero"])
	ai_ultimate_index = int(_local_pick["ai_ultimate_index"])
	_local_pick = {}

## Aplica no cliente o net_payload() recebido do host. Mantém player_hero /
## ai_hero exatamente como no host: os dois aparelhos precisam montar o MESMO
## tabuleiro (ver arcane_feint_match._build_hero_troop_roster).
func apply_net_payload(data: Dictionary) -> void:
	remember_local_pick()
	player_hero = str(data.get("player_hero", player_hero))
	ai_hero = str(data.get("ai_hero", ai_hero))
	map_lanes = int(data.get("map_lanes", map_lanes))
	map_id = str(data.get("map_id", map_id))
	map_seed = int(data.get("map_seed", map_seed))
	run_full_systems = bool(data.get("full", run_full_systems))
	online_event_modifiers.clear()
	for modifier_id in data.get("mods", []):
		var clean_id := str(modifier_id)
		if ONLINE_EVENT_MODIFIER_IDS.has(clean_id) and not online_event_modifiers.has(clean_id):
			online_event_modifiers.append(clean_id)
	veteran_handicap_team = str(data.get("vh", veteran_handicap_team))
	ranked = bool(data.get("rk", false))
	teaching_match = bool(data.get("teach", false))
	teaching_learner_team = str(data.get("teach_learner", ""))
	Rivalry.apply_payload(data.get("h2h", {}))

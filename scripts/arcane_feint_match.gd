extends Node2D
## Fim de partida ONLINE — ver scripts/net/net_endgame.gd (preload e não
## class_name: ver o comentário igual em MatchUI.gd).
const NetEndgame = preload("res://scripts/net/net_endgame.gd")
const SpectateMatch = preload("res://scripts/net/spectate_match.gd")
## HERÓI EM CAMPO (2026-09-26) — preload, não class_name (ver scripts/match/hero_field.gd).
const HeroField = preload("res://scripts/match/hero_field.gd")
## Arcane Feint: ondas e torres vivem em tempo real. Só as ordens dos
## heróis usam batidas de comando simultâneas (sem pausar o tabuleiro).

## 13 desde 2026-09-24 (eram 11): as zonas de construção recuaram 1 grid pra
## fora e o MEIO ganhou 2 colunas pra Forja respirar. Quem quer saber se uma
## coluna é zona de um time usa blue_zone_max_x/red_zone_min_x, nunca número.
const COLS := 13
## Largura de cada zona de construção, em colunas (azul 0..4, vermelho 8..12).
const ZONE_COLS := 5
## ver arcane_feint_match_notes.md → ROWS
const ROWS := 8
const TOWER_ROWS := [1, 2, 5, 6]
## Rotas centrais — as duas fileiras entre as duas zonas de construção. Existem
## em qualquer mapa e são as únicas que o núcleo alimenta.
const CENTRAL_LANES := [3, 4]
## ver arcane_feint_match_notes.md → TOP_LANE
const TOP_LANE := 0
## Fileira 1 (a colada na nova lane do topo, "grid 2" na contagem 1-based) — só a…
## ver docs/notas/arcane_feint_match.md#top-feeder-row
const TOP_FEEDER_ROW := 1
## A fileira mais baixa (índice 7).
## ver docs/notas/arcane_feint_match.md#footer-lane
const FOOTER_LANE := 7
## ver arcane_feint_match_notes.md → FOOTER_FEEDER_ROW
const FOOTER_FEEDER_ROW := 6
## Os campos abaixo são preenchidos em _apply_map_layout(), no começo do
## _ready(), antes de qualquer sistema nascer. São `var` (e não `const`, como
## eram até 2026-08-24) porque o layout do tabuleiro virou escolha do jogador.
var troop_lanes: Array = CENTRAL_LANES.duplicate()
## Limites (INCLUSIVO embaixo, EXCLUSIVO em cima) da faixa jogável — usados por…
## ver docs/notas/arcane_feint_match.md#min-active-row
var min_active_row := TOP_FEEDER_ROW
var inactive_row := FOOTER_FEEDER_ROW + 1
## Fileiras de construção válidas nesta partida — TOWER_ROWS no tabuleiro
## clássico, WIDE_TOWER_ROWS quando as lanes são largas (ver _apply_map_layout).
var tower_rows: Array = TOWER_ROWS.duplicate()
## Fileira onde as torres de abertura (e a neutra) ficam de fato: 2 no
## tabuleiro clássico, 1 com lanes largas (ver _move_starting_towers_to_zone).
var starting_tower_row := 2
## ver arcane_feint_match_notes.md → neutral_tower_cell
var neutral_tower_cell := Vector2i(6, 2)
var footer_lane_active := false
var top_lane_active := false
## ver arcane_feint_match_notes.md → wide_central_lane
@export var wide_central_lane := false
## Mapa ILHA: as duas zonas de construção viram uma só, no meio do tabuleiro, e
## as duas faixas de marcha vão pras bordas.
## ver docs/notas/match__map_island.md#cabecalho
@export var island_map := false
## Ids lógicos das duas lanes largas: a fileira DE CIMA de cada par.
const WIDE_CENTRAL_LANES := [2, 4]
## ver arcane_feint_match_notes.md → FIELD_LANE
## VAR (era const até 2026-09-21): o mapa ILHA move o campo pro tabuleiro
## inteiro. Ver map_island.gd.
var FIELD_LANE := 2
## De FIELD_LANE (fileira 2) ate a fileira 5: 3 fileiras de amplitude, 4 de
## area. As fileiras 0/1 e 6/7 continuam zona de construcao (WIDE_TOWER_ROWS).
var FIELD_SPAN := 3.0
## Zonas de construção quando as lanes são largas — coladas nas bordas.
const WIDE_TOWER_ROWS := [0, 1, 6, 7]
const CELL := 32.0
## y desceu de 16 pra -16 (2026-08-24, ver o comentário de ROWS acima) —
## compensa exatamente o +1 em todo índice de fileira, então nenhum pixel do
## mapa clássico se move.
## Centro da célula (0,0). Era (16,-16) com 11 colunas; com 13 recuou 1 grid
## pra o tabuleiro continuar centrado na câmera (x 176).
const ORIGIN := Vector2(-16, -16)
## Altura do centro da câmera (ver _ready) — uma por layout de mapa.
const CAMERA_Y_CLASSIC := 89.0
const CAMERA_Y_FOOTER := 105.0
## Mapa com os dois flancos abertos (topo E rodapé) — o tabuleiro fica mais alto dos…
## ver docs/notas/arcane_feint_match.md#camera-y-both-lanes
const CAMERA_Y_BOTH_LANES := 97.0
## ver arcane_feint_match_notes.md → CAMERA_ZOOM_CLASSIC
const CAMERA_ZOOM_CLASSIC := 2.0
const BEAT_LENGTH := 7.0
# BEAT_PULSE_DURATION / BEAT_PULSE_MAX_SCALE / beat_pulse_left saíram em 2026-09-06…
# ver docs/notas/arcane_feint_match.md#world-tag-font-size
const WORLD_TAG_FONT_SIZE := 6
## Tabela ÚNICA da economia da partida (ouro inicial, renda, ritmo, preço de torre E…
## ver docs/notas/arcane_feint_match.md#match-tuning
const MATCH_TUNING: EconomyTuning = preload("res://tuning/economy_tuning.tres")
## ver arcane_feint_match_notes.md → STARTING_GOLD (agora MATCH_TUNING.starting_gold)
const STARTING_GOLD := MATCH_TUNING.starting_gold
## ver arcane_feint_match_notes.md → TURN_INCOME
var TURN_INCOME := 5
## Custo de construção por slot: a especial não pode custar igual à base, senão vira…
## ver docs/notas/arcane_feint_match.md#tower-cost-by-slot
var TOWER_COST_BY_SLOT: Dictionary = MATCH_TUNING.tower_cost_by_slot()
var WAVE_COST: int = MATCH_TUNING.wave_cost
var FEINT_COST: int = MATCH_TUNING.feint_cost
## ver arcane_feint_match_notes.md → ANTHEM_COST
var ANTHEM_COST: int = MATCH_TUNING.anthem_cost
## Interromper apaga um ritual inteiro; precisa custar quase uma torre e não pode ser…
## ver docs/notas/arcane_feint_match.md#interrupt-cost
var INTERRUPT_COST: int = MATCH_TUNING.interrupt_cost
## ver arcane_feint_match_notes.md → INTERRUPT_FREEZE_SECONDS
const INTERRUPT_FREEZE_SECONDS := 3.3
## JANELA INTEIRA do estilhaçamento, contada do impacto (ver
## ritual_system._mark_cancelled_ritual). Os cacos não nascem no começo dela:
## eles esperam CANCEL_SHATTER_DELAY, e caem/apagam no que sobra.
const BAR_SHATTER_SECONDS := 1.25
## O CLARÃO do golpe: a barra inteira vira um risco branco maior que ela pra
## marcar o frame do impacto. É o único efeito que sai JUNTO com o estalo —
## ele não é consequência do golpe, ele é o golpe.
const BAR_SHATTER_FLASH_SECONDS := 0.2
## ver arcane_feint_match_notes.md → CANCEL_SHATTER_DELAY
const CANCEL_SHATTER_DELAY := 0.13
## Quanto a FALA do herói que interrompeu espera depois do estalo (2026-09-05).
## ver docs/notas/arcane_feint_match.md#cancel-voice-delay
const CANCEL_VOICE_DELAY := 0.23
## ver arcane_feint_match_notes.md → CANCEL_WINDUP_SECONDS
const CANCEL_WINDUP_SECONDS := 1.35
## Quando o tremor e o golpe começam DENTRO dessa janela: os primeiros 0.35s da
## pausa são só a câmera lenta (ver CANCEL_SLOWMO_SECONDS) — a barra continua
## desenhada, quietinha, e só depois disso é que ela começa a tremer.
const CANCEL_WINDUP_DELAY := 0.35
const CANCEL_WINDUP_SHAKE := 2.6
## Frames de impacto (HERO_ATTACK_IMPACT_FRAMES) foram pro próprio arquivo
## em 2026-08-21 (ver impact_frames.gd) — mesmo nome de sempre, só
## re-exportado.
const ImpactFrames := preload("res://scripts/data/impact_frames.gd")
const HERO_ATTACK_IMPACT_FRAMES := ImpactFrames.HERO_ATTACK_IMPACT_FRAMES
const HERO_ATTACK_IMPACT_RATIO := ImpactFrames.HERO_ATTACK_IMPACT_RATIO
## Entrada em câmera lenta (ver ritual_system._update_freeze): em vez de o mundo travar de
## uma vez, o tempo desce até zero ao longo destes segundos. É o que dá a
## sensação de "o jogo segurou o fôlego" em vez de "o jogo engasgou".
const CANCEL_SLOWMO_SECONDS := 0.35
## ver arcane_feint_match_notes.md → CANCEL_SILENCE_BEFORE_IMPACT
const CANCEL_SILENCE_BEFORE_IMPACT := 0.2
const BAR_SHARD_COUNT := 6
const BAR_SHARD_GRAVITY := 300.0
## ver arcane_feint_match_notes.md → CANCEL_STRIKE_DELAY
const CANCEL_STRIKE_DELAY := 0.45
## Quanto o risco vermelho leva pra atravessar a palavra da esquerda pra
## direita. Conta a partir de CANCEL_STRIKE_DELAY, não do impacto.
const CANCEL_STRIKE_SECONDS := 0.4
## O "CANCELADO" é a manchete: ele nasce quando o risco termina e é o ÚLTIMO a
## sair, já com o mundo andando de novo. Medido do IMPACTO (engloba
## CANCEL_STRIKE_DELAY + CANCEL_STRIKE_SECONDS + a vida da manchete).
const CANCEL_LABEL_SECONDS := 2.55
const CANCEL_STRIKE_COLOR := Color("ff2d55")
## ver arcane_feint_match_notes.md → Taunts
const Taunts := preload("res://scripts/data/taunts.gd")
const BLUFF_CANCEL_TAUNTS := Taunts.BLUFF_CANCEL_TAUNTS
const BLUFF_SURVIVED_TAUNTS := Taunts.BLUFF_SURVIVED_TAUNTS
const BLUFF_LAUGH_LETTER := "K"
const BLUFF_LAUGH_RISE := 11.0
## Os K nascem mais espalhados e mais BAIXO que os cacos: uma letra ocupa
## bem mais espaço que um caquinho de 6px, e no primeiro teste elas saíam
## empilhadas umas nas outras e ainda subiam pra dentro do "ERA FEINT!".
const BLUFF_LAUGH_SPREAD := 1.8
const BLUFF_LAUGH_BASE_Y := -20.0
## ver arcane_feint_match_notes.md → HERO_TAUNT_DURATION
const HERO_TAUNT_DURATION := 1.7
const HERO_TAUNT_FONT_SIZE := 8
const HERO_TAUNT_RISE := 7.0
const HERO_TAUNT_BOB := 1.6
## ver arcane_feint_match_notes.md → HERO_TAUNT_DELAY
const HERO_TAUNT_DELAY := 0.5
const BLUFF_LAUGH_FONT_SIZE := 12
## A risada entra um tiquinho DEPOIS do estalo: primeiro o jogador entende que…
## ver docs/notas/arcane_feint_match.md#bluff-laugh-sound-delay
const BLUFF_LAUGH_SOUND_DELAY := 0.55
## COIN_TEXTURE fica: quem usa hoje é o menu de contexto da torre (tower_context_menu)…
## ver docs/notas/arcane_feint_match.md#coin-texture
const COIN_TEXTURE := preload("res://ui/icones/moeda.png")
## ver arcane_feint_match_notes.md → HERO_MOVEMENT_TUNING
const HERO_MOVEMENT_TUNING: HeroMovementTuning = preload("res://tuning/hero_movement_tuning.tres")
var HERO_STEP_TIME: float = HERO_MOVEMENT_TUNING.step_seconds
## ver arcane_feint_match_notes.md → HERO_WALK_ANIM_SPEED
var HERO_WALK_ANIM_SPEED: float = HERO_MOVEMENT_TUNING.walk_anim_speed
## Ritmo da partida — ver match_pace_tuning.gd.
const MATCH_PACE: MatchPaceTuning = preload("res://tuning/match_pace_tuning.tres")
var TROOP_SPEED: float = MATCH_PACE.troop_speed # células por segundo
## 0.78 -> 1.03 (2026-09-24): o par do 1x1 brigava a 23px, com os sprites se
## invadindo; agora para a 32px (uma célula). ver docs/notas/troops__troop_pairing.md#par-a-uma-celula
const TROOP_MELEE_RANGE := 1.03
const TROOP_ATTACK_INTERVAL := 0.72
## TROOP_ATTACK_IMPACT_FRAMES foi junto no mesmo módulo (ver
## impact_frames.gd) — mesmo nome de sempre, só re-exportado.
const TROOP_ATTACK_IMPACT_FRAMES := ImpactFrames.TROOP_ATTACK_IMPACT_FRAMES
## Stats de torre por nível (TOWER_LEVEL_STATS/TOWER_SUPPORT_STATS) foram
## pro próprio arquivo em 2026-08-21 (ver tower_stats.gd) — mesmos nomes de
## sempre, só re-exportados.
const TowerStats := preload("res://scripts/data/tower_stats.gd")
const TOWER_LEVEL_STATS := TowerStats.TOWER_LEVEL_STATS
const TOWER_SUPPORT_STATS := TowerStats.TOWER_SUPPORT_STATS
const TOWER_BURST_SHOT_DELAY := 0.10
## Mesmo com muitas torres, só um tiro de torre é resolvido por vez.
const TOWER_GLOBAL_SHOT_INTERVAL := 0.10
const TROOP_JOIN_RANGE := 1.15
## As duas rotas centrais são caminhos distintos, mas uma única faixa de combate.
const COMBAT_ZONE_JOIN_RANGE := 1.35
const ADJACENT_LANE_COMBAT_COST := 0.35
## ver arcane_feint_match_notes.md → TOWER_UPGRADE_COST_BY_SLOT
var TOWER_UPGRADE_COST_BY_SLOT: Dictionary = MATCH_TUNING.tower_upgrade_cost_by_slot()
const CONTEST_BID_PULSE_DURATION := 0.16
## ver arcane_feint_match_notes.md → PROJECT_TICKS
var PROJECT_TICKS := 1
## ver arcane_feint_match_notes.md → CAPTURE_COST
var CAPTURE_COST: int = MATCH_TUNING.capture_cost
## SABOTAR/PROFANAR fica preservado para uma possível retomada, mas está fora
## da partida enquanto simplificamos o conjunto de ações.
const PROFANE_ACTION_ENABLED := false
var PROFANAR_COST: int = MATCH_TUNING.profane_cost
## Bônus de marcha/ataque de quem segura a Forja: REMOVIDO 2026-09-26 (torre complexa demais).
## ver arcane_feint_match_notes.md → NEUTRAL_TOWER_EVOLVE_BEATS
const NEUTRAL_TOWER_EVOLVE_BEATS := [5, 9, 14]
## Teto de nível do Altar/Forja central. As torres dos jogadores continuam
## paradas no 3 (ver TowerSystem._tower_level) — este 4 é exclusivo dele.
const NEUTRAL_TOWER_MAX_LEVEL := 4
## EVENTOS ARCANOS — agenda fixa alternada (ver arcane_blackout_beats).
const ARCANE_EVENT_FIRST_BEAT := 20
const ARCANE_EVENT_INTERVAL := 10
## ver arcane_feint_match_notes.md → APAGAO_SILENCE_BEATS
const APAGAO_SILENCE_BEATS := 2
## ver arcane_feint_match_notes.md → APAGAO_SILENCE_BEATS_COMEBACK
const APAGAO_SILENCE_BEATS_COMEBACK := 2

## Quantos turnos o próximo apagão vai calar as torres. Ver as duas consts
## acima; fica em função (e não numa const só) porque o número muda no meio da
## partida, quando a faixa de virada abre.
func _apagao_silence_beats() -> int:
	if comeback_lane_system != null and comeback_lane_system.active:
		return APAGAO_SILENCE_BEATS_COMEBACK
	return APAGAO_SILENCE_BEATS
## SURTO ARCANO: turnos que a torre mais forte de cada lado + as vizinhas dela
## ficam seladas (profanação cheia — sem tiro e sem reforço).
const SURTO_PROFANE_BEATS := 3
# 2026-08-29: 3 -> 4 (pedido do usuário: "pro profanar ser usado mais").
# ver docs/notas/arcane_feint_match.md#profanar-beats
const PROFANAR_BEATS := 4
## Turnos de proteção anti-captura logo após uma torre neutra/relíquia mudar de dono…
## ver docs/notas/arcane_feint_match.md#capture-immunity-beats
const CAPTURE_IMMUNITY_BEATS := 2
## Cor de time foi pro próprio arquivo em 2026-08-21 (ver visual_theme.gd) —
## mesmos nomes de sempre, só re-exportados.
const VisualTheme := preload("res://scripts/data/visual_theme.gd")
const BLUE := VisualTheme.BLUE
const RED := VisualTheme.RED
const GOLD := VisualTheme.GOLD
const NEUTRAL := VisualTheme.NEUTRAL
## ver arcane_feint_match_notes.md → HeroAvatarArt
const HeroAvatarArt := preload("res://scripts/data/hero_avatar_art.gd")
const SWORDSMAN_ART_TYPES := HeroAvatarArt.SWORDSMAN_ART_TYPES
const HERO_AVATAR_ART := HeroAvatarArt.HERO_AVATAR_ART
## Texturas de avatar de herói foram pro próprio arquivo em 2026-08-21 (ver
## troop_art.gd) — mesmos nomes de sempre, só re-exportados.
const TroopArt := preload("res://scripts/data/troop_art.gd")
const LazyArt := preload("res://scripts/data/lazy_art.gd")
## As 40 texturas de avatar viraram caminho em 2026-09-10 (ver troop_art.gd)
## — quem quer a textura chama hero_sheet(), que carrega na hora.
const SPRITE_FRAME_SIZE := Vector2(64, 64)
const SPRITE_FPS := 12.0
## Caminho de DESENHO na unha (tipos ainda sem cena de corpo propria) -- tem que…
## ver docs/notas/arcane_feint_match.md#troop-draw-size
const TROOP_DRAW_SIZE := Vector2(40, 40)
const TROOP_DEATH_HOLD := 0.75
## Os reforços são materializados um por frame. Nas batidas avançadas isso
## evita criar uma onda inteira no mesmo frame e causar uma travada visível.
const TROOPS_SPAWNED_PER_FRAME := 1
const ARCANE_THEME := preload("res://themes/arcane_feint_theme.tres")
## Ícones de status (BUFF_ICON_TEXTURES) foram pro próprio arquivo em 2026-08-21 (ver…
## ver docs/notas/arcane_feint_match.md#buff-icon-textures
static var BUFF_ICON_TEXTURES := VisualTheme.BUFF_ICON_TEXTURES
## Medidas da fileira de status (ícone + número) atrás da unidade.
## ver docs/notas/arcane_feint_match.md#status-icon-size
const STATUS_ICON_SIZE := 9.0
const STATUS_COUNT_FONT_SIZE := 9
## Distância entre o ícone e o número dentro do bloco, e entre o bloco e a
## coluna de buffs permanentes ao lado.
const STATUS_ICON_TEXT_GAP := 2.0
const STATUS_COLUMN_GAP := 5.0
## Altura de uma fileira de status — igual pras duas colunas (contadores e
## ícones permanentes), senão elas desalinham mais a cada fileira que sobe.
const STATUS_ROW_STEP := 14.0
## Cena de torre por herói/arquétipo + geometria fixa de fileira/lane/rótulo
## foram pro próprio arquivo em 2026-08-21 (ver tower_scenes.gd) — mesmos
## nomes de sempre, só re-exportados.
const TowerScenes := preload("res://scripts/data/tower_scenes.gd")
const EffectScenes := preload("res://scripts/data/effect_scenes.gd")
## As 53 cenas de efeito eram re-exportadas uma a uma aqui como const. Saíram
## em 2026-09-10 (prendiam 33 MB desde o boot) — agora `game.NOME_SCENE` cai
## no _get lá embaixo, que carrega na hora. Os nomes e os pontos de chamada
## continuam EXATAMENTE os mesmos.
## ver docs/notas/data__effect_scenes.md#get
## Multiplicador de dano do golpe de combo (o Nº-ésimo golpe, ver
## "combo_length") — dá peso real ao golpe reforçado, não só o visual do
## X-Slash.
const COMBO_FINISHER_DAMAGE_MULT := 1.75
## 0.55 -> 1.65 (2026-08-30, "diminua a velocidade ~3x"): o tentáculo reboca o
## inimigo pro centro da torre bem mais devagar.
const RUNE_DRAG_DUR := 1.65
const RUNE_HOLD_DUR := 1.0
## Onde fica a ponta do tridente em relação ao centro do Demônio (x é
## sempre "pra frente", o time espelha) — ver _spawn_demon_fire_effect.
const DEMON_TRIDENT_TIP_OFFSET := Vector2(14.0, 2.0)
const NEUTRAL_TOWER_CELL := TowerScenes.NEUTRAL_TOWER_CELL
## TOWER_SCENES (dicionário de PackedScene) saiu em 2026-09-10 — quem quer as
## 4 torres de um herói chama tower_scene_roster(), que carrega só as dele.
const TOWER_ROW_TROOP_SLOT := TowerScenes.TOWER_ROW_TROOP_SLOT
const TOWER_SLOT_LABELS := TowerScenes.TOWER_SLOT_LABELS
## Arquétipo de torre, footprint, e as 3 habilidades especiais (Vampiro x4,
## Orc Caverna) foram pro próprio arquivo em 2026-08-21 (ver tower_stats.gd)
## — mesmos nomes de sempre, só re-exportados.
const TOWER_ARCHETYPE_STATS := TowerStats.TOWER_ARCHETYPE_STATS
const ARCHETYPE_ICONS := TowerStats.ARCHETYPE_ICONS
const ARCHETYPE_DESC := TowerStats.ARCHETYPE_DESC
const ACTION_ICONS := TowerStats.ACTION_ICONS
const TOWER_VARIANTS := TowerStats.TOWER_VARIANTS
const TOWER_VARIANT_DEFAULT := TowerStats.TOWER_VARIANT_DEFAULT
const POLVORA_BLAST_DAMAGE_BY_LEVEL := TowerStats.POLVORA_BLAST_DAMAGE_BY_LEVEL
const TOWER_SHOOTER_PAIRS := TowerStats.TOWER_SHOOTER_PAIRS
const TOWER_STAGGER_PUSHBACK := TowerStats.TOWER_STAGGER_PUSHBACK
const TOWER_STAGGER_DELAY := TowerStats.TOWER_STAGGER_DELAY
const ORC_BRUTE_STATS := TowerStats.ORC_BRUTE_STATS
const TOWER_FOOTPRINTS := TowerStats.TOWER_FOOTPRINTS
const TOWER_RANGE_CELLS := TowerStats.TOWER_RANGE_CELLS
const NEUTRAL_TOWER_RANGE := TowerStats.NEUTRAL_TOWER_RANGE
const TOWER_SINGLE_CELL_AT_LEVEL_1 := TowerStats.TOWER_SINGLE_CELL_AT_LEVEL_1
const VAMPIRE_GRAVE_STATS := TowerStats.VAMPIRE_GRAVE_STATS
const VAMPIRE_GRAVE_TROOP_TYPE := TowerStats.VAMPIRE_GRAVE_TROOP_TYPE
const VAMPIRE_REVIVE_WALK_IN_DURATION := TowerStats.VAMPIRE_REVIVE_WALK_IN_DURATION
const VAMPIRE_MIST_STATS := TowerStats.VAMPIRE_MIST_STATS
const VAMPIRE_RANGED_STATS := TowerStats.VAMPIRE_RANGED_STATS
const INFERNAL_SPECIAL_STATS := TowerStats.INFERNAL_SPECIAL_STATS
const INFERNAL_SPECIAL_SHOT_STAGGER := TowerStats.INFERNAL_SPECIAL_SHOT_STAGGER
const ORC_CAVE_PULL_DURATION := TowerStats.ORC_CAVE_PULL_DURATION
const ORC_CAVE_STATS := TowerStats.ORC_CAVE_STATS
## Respiro entre um puxão e o próximo da Caverna nos níveis 2/3 (ver _orc_cave_fire).
const ORC_CAVE_SECOND_PULL_DELAY := TowerStats.ORC_CAVE_SECOND_PULL_DELAY
const ORC_CAVE_SCAN_INTERVAL := TowerStats.ORC_CAVE_SCAN_INTERVAL
const ORC_CAVE_TAUNTS := TowerStats.ORC_CAVE_TAUNTS
const INFERNAL_CURSE_DAMAGE_MULT := TowerStats.INFERNAL_CURSE_DAMAGE_MULT
const INFERNAL_ALTAR_STATS := TowerStats.INFERNAL_ALTAR_STATS
const INFERNAL_IMP_STATS := TowerStats.INFERNAL_IMP_STATS
const INFERNAL_IMP_COOLDOWN := TowerStats.INFERNAL_IMP_COOLDOWN
## Rajada de borbulhas da Fornalha de Ossos (infernal, melee_especial) —
## ver _infernal_cauldron_fire em infernal_tower.gd.
const INFERNAL_CAULDRON_STATS := TowerStats.INFERNAL_CAULDRON_STATS
const INFERNAL_CAULDRON_PROJECTILE_PATH := TowerStats.INFERNAL_CAULDRON_PROJECTILE_PATH
const INFERNAL_CAULDRON_SHOT_STAGGER := TowerStats.INFERNAL_CAULDRON_SHOT_STAGGER
const INFERNAL_CAULDRON_PRAY_DURATION := TowerStats.INFERNAL_CAULDRON_PRAY_DURATION
const ORC_WEAPON_CHARGE_STATS := TowerStats.ORC_WEAPON_CHARGE_STATS
const ORC_BASTION_STATS := TowerStats.ORC_BASTION_STATS
const SLIME_POOL_STATS := TowerStats.SLIME_POOL_STATS
const SLIME_ACID_STATS := TowerStats.SLIME_ACID_STATS
const SLIME_CATAPULT_STATS := TowerStats.SLIME_CATAPULT_STATS
const SLIME_CORE_STATS := TowerStats.SLIME_CORE_STATS
const SLIME_CORE_TROOP_LEVEL := TowerStats.SLIME_CORE_TROOP_LEVEL
## A lista de armas virou CAMINHO (ver effect_scenes.gd); quem precisa da
## cena pede EffectScenes.weapon_buff_scene(indice).
const WEAPON_BUFF_EFFECT_PATHS := EffectScenes.WEAPON_BUFF_EFFECT_PATHS
const HUD_SCENE := preload("res://scenes/ui/MatchHUD.tscn")
const CORE_MAX_HP := 30
## ver arcane_feint_match_notes.md → CORE_POS_BLUE 2026-09-06: os dois saíram DE CIMA…
## ver docs/notas/arcane_feint_match.md#core-pos-blue
const CORE_POS_BLUE := Vector2(-64, 101)  # 2026-09-24: recuou com as 13 colunas (era -36)  # teste 2026-09-16: era 85
const CORE_POS_RED := Vector2(416, 101)  # espelho do azul em volta do x 176 (era 388)  # teste 2026-09-16: era 85
## ver arcane_feint_match_notes.md → CORE_PULSE_DURATION
const CORE_PULSE_DURATION := 0.35
## ver arcane_feint_match_notes.md → CORE_PULSE_HEAT_MAX
const CORE_PULSE_HEAT_MAX := 5.0
const CORE_PULSE_HEAT_DECAY := 1.2
## Escala do pulso no calor mínimo (1 golpe) e no máximo (CORE_PULSE_HEAT_MAX
## golpes empilhados) — interpolado por heat/HEAT_MAX (ver MatchUI._update_ui).
const CORE_PULSE_SCALE_MIN := 0.14
const CORE_PULSE_SCALE_MAX := 0.55
## Sangria vermelha nas bordas da tela quando o SEU núcleo (time local) leva dano…
## ver docs/notas/arcane_feint_match.md#core-hit-vignette-alpha
const CORE_HIT_VIGNETTE_ALPHA := 0.9
## Largura útil da barra de tempo do leilão (ver ContestPanel/TimerBarFill
## na cena) — pedido do usuário 2026-08-24: mostrar quanto falta pra virada
## revelar os lances, já que "REVELA NA VIRADA" sozinho não dizia QUANDO.
const CONTEST_TIMER_BAR_WIDTH := 356.0
## ver arcane_feint_match_notes.md → HERO_TROOP_ROSTER
var HERO_TROOP_ROSTER: Dictionary = {
	"blue": {
		"melee_base": "orc_grunt",
		"melee_especial": "orc_berserker",
		"alcance": "orc_hunter",
		"especial": "stone_gnoll",
	},
	"red": {
		"melee_base": "zombie",
		"melee_especial": "ghost",
		"alcance": "vampire",
		# Especial do Vampire: Beholder (o Infernal usa Lich).
		"especial": "beholder_vampire",
	},
}
## A configuração da cena permite trocar o efeito no Inspector, sem editar

## Cenas de corpo de tropa (config Beholder + fallback + por-tipo) foram pro
## próprio arquivo em 2026-08-21 (ver troop_art.gd) — mesmos nomes de
## sempre, só re-exportados.
## Os PackedScene viraram caminho em 2026-09-10 (ver troop_art.gd) — quem quer
## o corpo de uma tropa chama troop_body_scene(), que carrega na hora.
## ver arcane_feint_match_notes.md → TROOP_VISUAL_SCALE
const TROOP_VISUAL_SCALE := 0.625
## ver arcane_feint_match_notes.md → RANGED_PROJECTILE_TRAVEL_TIME
const RANGED_PROJECTILE_TRAVEL_TIME := 0.4
const RANGED_GROUP_PROJECTILE_STAGGER := 0.055
## Arremesso duplo do Goblin Lanceiro (ver orc_hunter_behavior.gd, pedido 2026-08-22)…
## ver docs/notas/arcane_feint_match.md#double-throw-stagger
const DOUBLE_THROW_STAGGER := 0.08
const DOUBLE_THROW_OFFSET := Vector2(0.0, -6.0)
## ver arcane_feint_match_notes.md → SHIELD_PROJECTILE_SPEED
const SHIELD_PROJECTILE_SPEED := 156.0 # px/s
const SHIELD_PROJECTILE_MIN_TRAVEL_TIME := 0.2
const SHIELD_PROJECTILE_MAX_TRAVEL_TIME := 0.83
## Voltas completas que o escudo gira durante o voo — pedido do usuário pra "soltar" o…
## ver docs/notas/arcane_feint_match.md#shield-projectile-spin-turns
const SHIELD_PROJECTILE_SPIN_TURNS := 2.4
## Dados de tropa (stats) foram pro próprio arquivo em 2026-08-21 — primeiro passo do…
## ver docs/notas/arcane_feint_match.md#troopregistry
const TroopRegistry := preload("res://scripts/data/troop_registry.gd")
const TROOP_TYPES := TroopRegistry.TROOP_TYPES
## Escada de nível da tropa (ver TROOP_LEVEL_STATS em troop_registry.gd) —
## vida e ataque de cada membro por nível do reforço.
static var TROOP_LEVEL_STATS: Dictionary = TroopRegistry.TROOP_LEVEL_STATS
## Respiro em idle depois do golpe, por slot de torre (ver troop_registry.gd e
## _troop_attack_cycle em troop_system.gd) — mesmos nomes de sempre, só
## re-exportados como TROOP_TYPES logo acima.
const TROOP_ATTACK_RECOVERY := TroopRegistry.TROOP_ATTACK_RECOVERY
const TROOP_ATTACK_RECOVERY_DEFAULT := TroopRegistry.TROOP_ATTACK_RECOVERY_DEFAULT
## ver arcane_feint_match_notes.md → TroopBehaviors
const TroopBehaviors := preload("res://scripts/data/troop_behaviors.gd")

var beat := 0
var beat_left := BEAT_LENGTH
var blue_gold := STARTING_GOLD
var red_gold := STARTING_GOLD
var blue_core := CORE_MAX_HP
var red_core := CORE_MAX_HP
## ver arcane_feint_match_notes.md → blue_hero_ultimate_used
var blue_hero_ultimate_used := false
var red_hero_ultimate_used := false
## Clique online aguardando confirmação do host. Separado de `*_used` para a
## HUD distinguir "pronto" de "enviado" durante a latência da rede.
var blue_hero_ultimate_armed := false
var red_hero_ultimate_armed := false
## Torres enviadas que ainda estão vivas na lane. Enquanto uma dessas torres
## existir, a Ultimate do mesmo time fica indisponível (ver TowerMarch).
var hero_ultimate_tower_locks: Dictionary = {}
## Estado do ultimate em andamento (hero/lane/tick/next_tick_ms/until_ms) — {} quando…
## ver docs/notas/arcane_feint_match.md#hero-ultimate-active
var hero_ultimate_active: Dictionary = {}
## Estado do pulso de dano na vida (ver CORE_PULSE_* acima e _pulse_core).
var blue_core_pulse_left := 0.0
var red_core_pulse_left := 0.0
var blue_core_pulse_heat := 0.0
var red_core_pulse_heat := 0.0
## O golpe que abriu o pulso ATUAL veio pela FAIXA DE VIRADA?
## ver docs/notas/arcane_feint_match.md#blue-core-pulse-via-lane
var blue_core_pulse_via_lane := 0.0
var red_core_pulse_via_lane := 0.0
## ver arcane_feint_match_notes.md → blue_core_hit_amount
var blue_core_hit_amount := 0
var red_core_hit_amount := 0
## ver arcane_feint_match_notes.md → HERO_HOME_BLUE
const HERO_HOME_BLUE := Vector2i(1, 7)
const HERO_HOME_RED := Vector2i(COLS - 2, 7)
var blue_cell := HERO_HOME_BLUE
var red_cell := HERO_HOME_RED
var selected_action := ""
var queued_order: Dictionary = {}
var order_sealed := false

## ver arcane_feint_match_notes.md → _grid_ref
var _grid_ref: CanvasItem = null
var _has_touchscreen := false
var blue_active: Dictionary = {}
var red_active: Dictionary = {}
var blue_arrived_order: Dictionary = {}
var red_arrived_order: Dictionary = {}
var blue_revealed: Dictionary = {}
var red_revealed: Dictionary = {}
var blue_project: Dictionary = {}
var red_project: Dictionary = {}
# Cada herói pode sustentar o ritual atual e guardar um único ritual pausado.
# Iniciar um terceiro descarta o mais antigo pausado, impedindo spam visual.
var blue_paused_project: Dictionary = {}
var red_paused_project: Dictionary = {}
## ver arcane_feint_match_notes.md → blue_pending_interrupt
var blue_pending_interrupt: Dictionary = {}
var red_pending_interrupt: Dictionary = {}
## Interrupção clicada durante o show do Ultimate. Só é promovida a ordem real
## quando o callback de término do Ultimate roda.
var blue_interrupt_after_ultimate: Dictionary = {}
var red_interrupt_after_ultimate: Dictionary = {}
var blue_path: Array[Vector2i] = []
var red_path: Array[Vector2i] = []
var hero_step_clock := 0.0
var tower_attack_clocks: Dictionary = {}
var pending_tower_shots: Array[Dictionary] = []
var tower_pending_shot_counts: Dictionary = {}
## ver arcane_feint_match_notes.md → tower_certeiro_lock
var tower_certeiro_lock: Dictionary = {}
var tower_shot_gap_left := 0.0
## Só a torre à distância do vampiro nível 3 usa isto — qual marcador
## "tiroN" atira na PRÓXIMA rajada (ver _vampire_ranged_fire), alternando
## 0/1 a cada disparo pra intercalar os dois caixões.
var vampire_ranged_shot_toggle: Dictionary = {}
## Caixões vivos da torre de alcance do vampiro, por TORRE (ver…
## ver docs/notas/arcane_feint_match.md#vampire-coffins-by-tower
var vampire_coffins_by_tower: Dictionary = {}
## Alterna 0/1 a cada caixão disparado por torre (ver _vampire_ranged_fire) — grid do…
## ver docs/notas/arcane_feint_match.md#vampire-coffin-landing-toggle
var vampire_coffin_landing_toggle: Dictionary = {}
## Quantos tiros já saíram de cada torre com atiradores lado a lado (ver
## TOWER_SHOOTER_PAIRS/_tower_take_shooter) — o resto da divisão pelo número
## de atiradores diz de quem é a vez agora.
var tower_shooter_turn: Dictionary = {}
var player_wave_number: Dictionary = {"blue": 0, "red": 0}
## ver arcane_feint_match_notes.md → red_opening_stage
var red_opening_stage := 0
## Latch da torre bônus da IA (ver ritual_system._choose_enemy_order) — mantém o
## comportamento antigo de "no máximo uma torre extra por partida".
var red_built_bonus_tower := false
## ver arcane_feint_match_notes.md → red_last_tower_action
var red_last_tower_action := ""
var base_reinforcement_number := 0
## ver arcane_feint_match_notes.md → freeze_until_ms
var freeze_until_ms := 0
var freeze_started_ms := 0
var freeze_focus := Vector2i(-1, -1)
## Velocidade da simulação. Desde 2026-09-22 o ÚNICO jeito de sair de 1.0 é o
## SPEED2X (o atalho de debug 1x/3x foi removido junto com a barra do rodapé).
var speed_multiplier := 1.0
## ver docs/notas/match__speed2x_vote.md#game-speed-online
const GAME_SPEED_2X := 2.0
## Deixas de som do cancelamento, uma por tempo da cena (ver ritual_system._update_freeze).
## Precisam de um contador próprio porque tocam no meio de um mundo congelado:
## não existe batida nem delta pra pendurar isso, só o relógio real.
var freeze_cue := 0
## A cena congelada agora é a de um BLEFE cancelado? Muda o som (entra a
## provocação, ver CancelarZoeira) além do desenho. freeze_bluff_hero guarda o
## herói de QUEM BLEFOU — é a voz dele que ri, não a de quem cancelou.
var freeze_bluff := false
var freeze_bluff_hero := ""
## Herói de QUEM INTERROMPEU (2026-08-28, fala de voz do INTERROMPER — ver…
## ver docs/notas/arcane_feint_match.md#freeze-interrupter-hero
var freeze_interrupter_hero := ""
## ver arcane_feint_match_notes.md → interrupt_dash
var interrupt_dash: Dictionary = {}
## ver arcane_feint_match_notes.md → freeze_kind
var freeze_kind := "cancel"

## ver arcane_feint_match_notes.md → REVEAL_SECONDS
const REVEAL_SECONDS := 3.0
## _reveal_seconds_for_beat() migrou pra scripts/rituals/reveal_phase.gd
## (2026-08-31). REVEAL_SECONDS ficou aqui — o delegate lê por
## game.REVEAL_SECONDS.

## ver arcane_feint_match_notes.md → REVEAL_SECONDS_QUIET
const REVEAL_SECONDS_QUIET := 1.1
## Quanto tempo depois do início da pausa cada herói acende.
## ver docs/notas/arcane_feint_match.md#reveal-stagger
const REVEAL_STAGGER := 0.42
const REVEAL_FIRST_DELAY := 0.12
## Tempo REAL (Time.get_ticks_msec), igual freeze_until_ms: com time_scale = 0
## o delta chega zerado e um contador normal nunca terminaria de contar.
var reveal_started_ms := 0
var reveal_until_ms := 0
## Uma entrada por herói que tem algo a mostrar nesta virada (ver
## _reveal_entry). Só de LEITURA pro desenho — nada aqui muta a partida.
var reveal_entries: Array[Dictionary] = []
## Ações seladas no instante em que o combate vai começar. Na partida com mais
## de uma lane, ficam visíveis durante o congelamento curto de transição.
var combat_intro_entries: Array[Dictionary] = []
## Deixas de som da revelação, uma por entrada (mesma ideia do freeze_cue do
## INTERROMPER: durante a pausa não existe batida nem delta pra pendurar isso,
## só o relógio real).
var reveal_cue := 0
## A virada foi DIVIDIDA em duas: _start_beat escolhe/revela as ordens e para
## aqui; _resolve_beat (o resto de sempre: relíquia, barras, spawn, renda) só
## roda quando a pausa termina. Este é o elo entre as duas metades.
var beat_resolve_pending := false
## ver arcane_feint_match_notes.md → reveal_pending_pause
var reveal_pending_pause := false
## Desligado pelos testes de lógica (tests/arcane_feint_logic_test.gd), que chamam…
## ver docs/notas/arcane_feint_match.md#reveal-enabled
var reveal_enabled := true
## Câmera do mundo (ver _ready) e o par posição/zoom de repouso dela — guardados à…
## ver docs/notas/arcane_feint_match.md#world-camera
var world_camera: Camera2D
var camera_base_position := Vector2.ZERO
var camera_base_zoom := Vector2.ONE
## Camada "preto-e-branco menos a relíquia" (ver _make_event_dim_overlay) —
## null só no primeiro instante do _ready, antes dela nascer.
var event_dim_overlay: ColorRect
## Guardam a última frase sorteada de cada banco (ver _pick_taunt), só pra não
## sortear a mesma duas vezes seguidas — a MESMA piada de novo na hora
## seguinte é o jeito mais rápido de matar a graça dela.
var last_bluff_cancel_taunt := ""
var last_bluff_survived_taunt := ""
## Falas dançando em cima de um herói (ver HERO_TAUNT_DURATION/ _draw_hero_taunts).
## ver docs/notas/arcane_feint_match.md#hero-taunts
var hero_taunts: Array[Dictionary] = []
## ver arcane_feint_match_notes.md → world_taunts
var world_taunts: Array[Dictionary] = []
var last_orc_cave_taunt := ""
## ver arcane_feint_match_notes.md → freeze_seq
var freeze_seq := 0
## ver arcane_feint_match_notes.md → NET_FREEZE_GRACE_MS
const NET_FREEZE_GRACE_MS := 120
var net_freeze_grace_until_ms := 0

## Chamada por QUEM VAI CONGELAR, antes de zerar o tempo. Fora do host online
## é no-op (nem carência, nem envio).
func begin_net_freeze_grace() -> void:
	if net_match == null or not net_match.is_host():
		return
	net_match.flush_now()
	net_freeze_grace_until_ms = Time.get_ticks_msec() + NET_FREEZE_GRACE_MS

## true = ainda segurando; ninguém pode zerar Engine.time_scale agora.
func net_freeze_held() -> bool:
	return Time.get_ticks_msec() < net_freeze_grace_until_ms
var freeze_drone: AudioStreamPlayer = null
## ver arcane_feint_match_notes.md → cancel_marks
var cancel_marks: Array[Dictionary] = []
var status := "Planeje uma ordem. Ela executará no próximo turno."
var game_over := false
## ver arcane_feint_match_notes.md → surrender_team
var surrender_team := ""
## POR QUE a partida acabou sem núcleo derrubado: "quit" (apertou VOLTAR) ou "lost" (a…
## ver docs/notas/arcane_feint_match.md#surrender-reason
var surrender_reason := ""
## ver arcane_feint_match_notes.md → online_paused_by_peer
var online_paused_by_peer := false
## ver arcane_feint_match_notes.md → online_local_menu_open
var online_local_menu_open := false
## Painel de fim de partida (ver _show_game_over_screen) — só existe pra não somar…
## ver docs/notas/arcane_feint_match.md#game-over-screen
var game_over_screen: CanvasLayer
## Fim de partida ONLINE (revanche/troca de personagem/saída) — nasce só
## quando a tela de fim de partida é montada numa partida online, ver
## MatchUI._show_game_over_screen e scripts/net/net_endgame.gd.
var net_endgame: NetEndgame
## Bloco de DESENHO (ver scripts/rendering/match_renderer.gd, refactor de
## lógica 2026-08-21) — nasce em _ready() com `self` (esta partida) de
## referência; `func _draw()` só chama `renderer.draw_everything()`.
var renderer: MatchRenderer
## Bloco de TROPAS/COMBATE (ver scripts/troops/troop_system.gd, refactor de
## lógica 2026-08-21) — nasce em _ready(); código de torre que ainda não
## migrou chama ele via `troop_system.<nome>(...)`.
var troop_system: TroopSystem
var tower_system: TowerSystem
var ritual_system: RitualSystem
## Pedaços de ritual_system.gd (quebra de 2026-09-08, ver o cabeçalho da
## fachada em scripts/rituals/ritual_system.gd) — todos nascem junto com
## ritual_system em match_bootstrap.gd.
var ritual_freeze: RitualFreeze
var ritual_ai: RitualAI
var ritual_orders: RitualOrders
var ritual_progress: RitualProgress
var ritual_contest: RitualContest
var ritual_visuals: RitualVisuals
var ritual_targeting: RitualTargeting
var ritual_labels: RitualLabels
## Ultimate de herói do dock esquerdo (ver scripts/heroes/hero_ultimate_
## system.gd) — nasce em _ready(); substitui o antigo RECUAR.
var hero_ultimate_system: HeroUltimateSystem
## Botão de EMOTE do dock direito (ver scripts/ui/emote_system.gd) — nasce em
## _ready(); puramente cosmético, sem nenhuma referência daqui em diante além
## da instanciação e do tick de cooldown em _process().
var emote_system: EmoteSystem
## HINO de herói (ver scripts/heroes/hero_anthem_system.gd, 2026-09-02) — nasce em…
## ver docs/notas/arcane_feint_match.md#hero-anthem-system
var hero_anthem_system: HeroAnthemSystem
## ver arcane_feint_match_notes.md → order_planning
var order_planning: OrderPlanning
## MIRA DE DUAS ETAPAS DO TOQUE (ver scripts/ui/touch_place_aim.gd, 2026-09-08).
## Só existe de fato no celular: no dedo, encostar vira MIRAR e só o ✓ sela.
## Quem desenha não conversa com ele — pergunta pro _pointer_cell() abaixo.
var touch_place_aim: TouchPlaceAim
## Mira dos verbos em torre de pé (EVOLUIR/ENVIAR/CAPTURAR/VENDER) e a barra do
## meio VERDADE/MENTIRA (2026-09-23, ver scripts/ui/target_verb_aim.gd e
## scripts/ui/verb_bar.gd). Sem tipo: classe nova só entra no cache do editor
## depois da varredura.
var target_verb_aim = null
var verb_bar = null
## O ANEL NO TABULEIRO no lugar das docks (2026-09-24, ver
## scripts/ui/board_ring/board_ring.gd). Sem tipo pelo mesmo motivo.
var board_ring = null
## PREPARAR na base do herói (2026-09-24, ver scripts/heroes/base/hero_prepare.gd)
## e o preparo no fogo de cada time: {"blue": {recipe, beat}, ...}.
var hero_prepare = null
var hero_prepare_state: Dictionary = {}
## Bloco de LAYOUT DO TABULEIRO + SKINS DE TERRENO (ver scripts/match/ map_layout.gd…
## ver docs/notas/arcane_feint_match.md#map-layout
var map_layout: MapLayout
## CHÃO da partida: uma ARENA só nos dois lados + o ADORNO de cada herói na
## metade dele (ver scripts/rendering/terrain_arena.gd, 2026-09-08). Nasce
## dentro de map_layout._apply_hero_terrain_skins.
var terrain_arena: TerrainArena
## A torre nova ESMAGA a tumba/osso que estava embaixo (ver scripts/rendering/
## terrain_adorno_sair.gd). Depende de terrain_arena já ter montado o adorno.
var terrain_adorno_sair: TerrainAdornoSair
## Compatibilidade do antigo fluxo de obra; ordens agendadas mantêm o adorno
## visível. A remoção acontece somente quando a torre é criada — ver
## scripts/rendering/terrain_adorno_sair.gd.
var adorno_build_clear: AdornoBuildClear
## ver arcane_feint_match_notes.md → comeback_lane_system
var comeback_lane_system: ComebackLaneSystem
## Orquestração da partida — extraídos pra scripts/match/ em 2026-09-06 (ver…
## ver docs/notas/arcane_feint_match.md#match-geometry
var match_geometry := MatchGeometry.new(self)
var match_effects := MatchEffects.new(self)
var match_setup := MatchSetup.new(self)
var beat_cycle: BeatCycle
var match_loop: MatchLoop
## Teto de tempo da partida (ver scripts/match/match_time_limit.gd, 2026-09-01): aos…
## ver docs/notas/arcane_feint_match.md#match-time-limit
var match_time_limit: MatchTimeLimit
## ver arcane_feint_match_notes.md → pause_clock
var pause_clock := MatchPauseClock.new()
## Início específico da pausa aberta pelo menu. Separado do relógio agregado,
## que também pode estar pausado por congelamentos automáticos da partida.
var _menu_pause_started_ms := 0
## O EXTRA que o botão de velocidade rende ao relógio da partida (2026-09-13,
## ver MatchSpeedClock): no 3x o cronômetro anda 3x, senão o mundo acelera e o
## relógio não.
var speed_clock := MatchSpeedClock.new()
## Renda e custo das ações por virada (ver scripts/match/economy_system.gd e o .tres…
## ver docs/notas/arcane_feint_match.md#economy
var economy: EconomySystem
## CARGAS DE INTERROMPER (ver scripts/match/interrupt_charges.gd e o .tres de…
## ver docs/notas/arcane_feint_match.md#interrupt-charges
var interrupt_charges: InterruptCharges
## JUNTAR — a virada em que as torres seguram a leva pra soltar dobrada
## (2026-09-14, ver scripts/match/wave_hold.gd e o .tres de WaveHoldTuning).
var wave_hold: WaveHold
## A placa de aviso do JUNTAR (ver scripts/ui/wave_hold_plaque.gd).
var wave_hold_plaque: WaveHoldPlaque
## O VOTO DO 2x (2026-09-18, ver scripts/match/speed2x_vote.gd): ONLINE só
	## acelera quando os dois lados concordam.
var speed2x_vote: Speed2xVote
## HERÓI DE GUERRA — a coroa de quem vence 2 brigas (ver scripts/match/war_hero.gd).
var war_hero: WarHero
## ENVIAR TORRE — a torre base que marcha na lane (ver scripts/towers/tower_march.gd).
var tower_march: TowerMarch
## HERÓI EM CAMPO — o ultimate põe o herói na faixa como tropa nível 4
## (ver scripts/heroes/hero_lane_unit.gd).
var hero_lane_unit: HeroLaneUnit
## A SKILL de cada herói: tambor/encanto/portal (ver scripts/heroes/hero_skills.gd).
var hero_skills = null
## Descida do herói em todo combate + quem está fora por morte (ver hero_field.gd).
var hero_field = null
## SÓ COMBATE: a ordem selada, a IA e o cliente jogam no meio da luta (ver live_orders.gd).
var live_orders = null
## OBRA COM TEMPO: a barra de cast enche em segundos e fecha o ritual (ver ritual_cast_timer.gd).
var cast_timer = null
## BARRA DE MANA do herói: INTERROMPER e skills gastam pips (ver hero_mana.gd).
var hero_mana = null
## +MANA/+OURO: o herói medita ou minera em casa (ver heroes/base/hero_home_task.gd).
var hero_home_task = null
## MINA DE OURO: torre que paga ouro toda virada (ver towers/gold_mine.gd).
var gold_mine = null
## XP E NÍVEL DO HERÓI: virada + ATAQUE que acerta + abate no ULT (ver hero_xp.gd).
var hero_xp = null
## "+XP" voando até a barra e o LEVEL UP no herói (ver scripts/heroes/base/hero_xp_fx.gd).
var hero_xp_fx = null
## HERÓI ATACA TORRE: vida/escudo da torre e o ataque (ver tower_health.gd / tower_assault.gd).
var tower_health = null
var tower_assault = null
var tower_health_layer: Node2D = null
## Modal "TORRE ENVIADA" + destaque no congelamento de saída (ver
## scripts/towers/tower_send_banner.gd).
var tower_send_banner: TowerSendBanner
## O FLUXO NOVO DA VIRADA (2026-09-16): COMBATE SEM RELÓGIO (até a última
## tropa, fim na virada 20) e o BANCO DE TEMPO da janela. Ver
## docs/notas/match__combat_phase.md e match__decision_bank.md.

var combat_phase: CombatPhase
var decision_bank: DecisionBank
## ATORDOAMENTO POR MORDER BLEFE (ver scripts/match/hero_stun.gd, 2026-09-07): quem…
## ver docs/notas/arcane_feint_match.md#hero-stun
var hero_stun: HeroStun
## FICHA DO RIVAL — placar VERDADE x MENTIRA por time (ver scripts/match/bluff_record.gd).
var bluff_record: BluffRecord
## DEIXA SONORA do caça-níquel do ouro, por time (ver scripts/heroes/gold_reel.gd).
## ver docs/notas/arcane_feint_match.md#gold-reel-cue
var gold_reel_cue := {"blue": 0, "red": 0}

## Marca que a PRÓXIMA mudança de ouro deste time é do blefe, e merece som.
func cue_gold_reel(team: String) -> void:
	gold_reel_cue[team] = int(gold_reel_cue.get(team, 0)) + 1
## Bloco da FASE DE REVELAÇÃO (ver scripts/rituals/reveal_phase.gd, refactor de lógica…
## ver docs/notas/arcane_feint_match.md#reveal-phase
var reveal_phase: RevealPhase
## FASE DE DECISÃO vs. FASE DE COMBATE (ver scripts/match/turn_phase.gd, 2026-09-06)…
## ver docs/notas/arcane_feint_match.md#turn-phase
var turn_phase: TurnPhase
## VOLTA PRO CANTINHO NA FASE DE DECISÃO (ver scripts/heroes/hero_homecoming.gd…
## ver docs/notas/arcane_feint_match.md#hero-homecoming
var hero_homecoming: HeroHomecoming
## PULSO DE REDE DENTRO DA JANELA PARADA (ver scripts/net/net_freeze_pulse.gd):
## quem responde "o Engine.time_scale pode destravar por um quadro agora, pra
## Fusion do host respirar?". Nasce em MatchBootstrap.
var net_freeze_pulse: NetFreezePulse
## CONGELAMENTO DO DESENHO (ver scripts/fx/world_animation_gate.gd): quem para…
## ver docs/notas/arcane_feint_match.md#worldanimationgate
const WorldAnimationGate = preload("res://scripts/fx/world_animation_gate.gd")
var world_animation_gate: WorldAnimationGate
## ver arcane_feint_match_notes.md → skip_next_decision_window
var skip_next_decision_window := false
## ver arcane_feint_match_notes.md → buffered_action
var buffered_action: Dictionary = {}
## ver arcane_feint_match_notes.md → ai_brain
var ai_brain: AIBrain = null
## ver arcane_feint_match_notes.md → ai_interrupt_watch
var ai_interrupt_watch: AIInterruptWatch = null
## Bloco de UI (ver scripts/ui/MatchUI.gd, refactor de lógica 2026-08-26) —
## nasce em _ready(), antes de _make_event_dim_overlay()/_make_ui().
var match_ui: MatchUI
## Cronômetro + contador de virada, no topo do dock direito (2026-09-05, pedido do…
## ver docs/notas/arcane_feint_match.md#clock-dock
var clock_dock: MatchClockDock = null
## Moldura de FASE por cima dos dois docks (2026-09-06, ver…
## ver docs/notas/arcane_feint_match.md#turn-phase-dock
var turn_phase_dock: TurnPhaseDock = null
## RELÓGIO ÚNICO do religamento em cascata (2026-09-06, ver…
## ver docs/notas/arcane_feint_match.md#relight-wave
var relight_wave: RelightWave = null
## Camada que desenha a zona de construção acendendo no chão (ver
## scripts/rendering/build_zone_relight_layer.gd). Nasce em match_bootstrap,
## junto das outras camadas de z_index.
var build_zone_relight_layer: Node2D = null
## Escurece a lane de combate e as tropas na fase de decisão, pra sobrar aceso
## só onde se constrói (ver scripts/rendering/build_focus.gd).
var build_focus: Node = null
var beat_flight: MatchBeatFlight = null
## Cola de rede (ver scripts/net/net_match.gd) — só age quando
## MatchConfig.online_active. Fora do online, net_match.active() == false e todo
## gancho abaixo é no-op.
var net_match: NetMatch = null
## ver arcane_feint_match_notes.md → turn_zero_system
var turn_zero_system = null

## ver arcane_feint_match_notes.md → turn_zero_event_id
var turn_zero_event_id := "all"

var map_event_system: MapEventSystem
## BAÚ DA ULTIMATE na célula de evento (ver scripts/events/ult_chest.gd).
var ult_chest: UltChest
## ver arcane_feint_match_notes.md → map_event
var map_event: Dictionary = {}
## COMEMORAÇÃO DE CONQUISTA DE EVENTO (2026-09-05, ver scripts/events/ event_grab.gd).
## ver docs/notas/arcane_feint_match.md#event-grab
var event_grab: Dictionary = {}
## Nó de EventGrabCelebration.tscn (a arte que surge acima da cabeça) enquanto
## a comemoração roda. Criado/seguido/liberado por EventGrab.sync_visuals nos
## DOIS lados do online. null fora da comemoração.
var event_grab_node = null
## EMOTE DO HINO (ver scripts/heroes/hero_anthem_system.gd): {} = ninguém dançando…
## ver docs/notas/arcane_feint_match.md#anthem-dance-band
var anthem_dance_band: Dictionary = {}
## Nó instanciado de res://scenes/NPCs/tocando.tscn (violonista + dançarino)
## enquanto o hino toca. Criado/seguido/liberado por HeroAnthemSystem.sync_band
## nos DOIS lados. null fora do hino.
var anthem_dance_band_node = null
## Em que batida a próxima relíquia acende. Sorteado em MapEventSystem.setup()
## e zerado quando ela nasce — é o único "susto" do sistema: o conteúdo do
## prêmio é aberto, mas o momento da aparição nunca é.
var map_event_next_beat := 0
## ver arcane_feint_match_notes.md → attribute_cell_next_beat
var attribute_cell_next_beat := 0
var attribute_cell_stage := 0
## ver arcane_feint_match_notes.md → attribute_cell_order
var attribute_cell_order: Array = []
## ver arcane_feint_match_notes.md → hero_buff
var hero_buff: Dictionary = {}
var buttons: Dictionary = {}
var hud: CanvasLayer
var tower_menu: Panel
## ver arcane_feint_match_notes.md → variant_debris
var variant_debris: Array = []
## Botão do ULTIMATE de herói (ver hero_ultimate_system.gd). 5º slot do
## dock esquerdo — LeftDock/Slot_HeroSkill na cena MatchHUD.tscn (ver
## MatchUI._make_ui/_update_hero_skill_button).
var hero_skill_button: Button = null
## Botão JUNTAR — 3º slot do dock direito (RightDock/Action_Hold). Fora de
## `buttons` de propósito: não é uma ação selecionável, é um toggle (ver
## MatchUIDock._on_wave_hold_pressed e scripts/match/wave_hold.gd).
var wave_hold_button: Button = null
## Botão 2x do topo, ao lado da RightDock (ver scripts/match/speed2x_vote.gd).
var speed_button: Button = null
## O pulso/lampejo do botão 2x (ver scripts/ui/speed2x_button_fx.gd).
var speed2x_fx: Speed2xButtonFx = null
## A MOEDA de VENDER (ver scripts/ui/sell_mode_button.gd) — o botão real de
## vender saiu do menu da torre em 2026-09-18 e, desde 2026-09-22, divide o
## slot do ULTIMATE na dock esquerda.
var sell_mode_button: SellModeButton = null
## O ÁRBITRO do 5º slot da dock esquerda: VENDER no ritual, ULTIMATE no
## combate, e um instante morto a cada troca (ver scripts/ui/phase_slot_swap.gd).
var phase_slot_swap: PhaseSlotSwap = null
## Os 4 botões de arquétipo no dock direito (ver TOWER_SLOT_LABELS).
var tower_slot_buttons: Dictionary = {}
## cell -> arquétipo escolhido pelo jogador/IA ao construir ali.
## ver docs/notas/arcane_feint_match.md#tower-archetypes
var tower_archetypes: Dictionary = {
	Vector2i(6, 2): "melee_base",
}
## Variante A/B escolhida por torre (ver TowerStats.TOWER_VARIANTS), keyed por…
## ver docs/notas/arcane_feint_match.md#tower-variants
var tower_variants: Dictionary = {}
## ORDEM DE MIRA por torre (célula-âncora -> "tank"/"weak"; PERTO não aparece).
## Escolhida ao plantar/evoluir, nunca no combate. ver scripts/towers/tower_aim.gd
var tower_aims: Dictionary = {}
## Alvo TRAVADO de cada torre em "MAIS VIDA TOTAL" (célula -> {ref, total, at}).
## Só combate, só o lado que simula: não vai pro snapshot. ver TowerAim._pin_biggest
var tower_aim_locks: Dictionary = {}
## Arquétipo escolhido no seletor, aguardando o clique na célula. Vazio
## enquanto o seletor está aberto ou nenhuma ação de torre está ativa.
var pending_tower_slot := ""
## Variante escolhida junto com pending_tower_slot (ex.: "escudo"/"corrida").
## "" = arquétipo sem variantes ou ainda não escolhida (cai no default).
var pending_tower_variant := ""
## Ordem de mira escolhida junto com pending_tower_slot — a torre nasce com
## ela (ver TowerAim). "" = PERTO, o padrão.
var pending_tower_aim := ""
var tower_menu_target := Vector2i(-1, -1)
var floating_alerts: Array[Dictionary] = []
var world_alert_overlay: Node2D = null
var hero_layer: Node2D = null
var fallen_troop_layer: Node2D = null
## Rastro da marcha: a lane fica pisada onde se andou e manchada onde se
## morreu (ver scripts/rendering/march_wear_layer.gd, 2026-09-08).
var march_wear_layer: Node2D = null
## ver arcane_feint_match_notes.md → troop_body_layer
var troop_body_layer: Node2D = null
## Camada do PORTÃO DE NÚCLEO dos dois times (ver scripts/core_gate_layer.gd
## e scripts/rendering/core_gate.gd).
var core_gate_layer: Node2D = null
var tower_badge_layer: Node2D = null
var tower_static_badge_layer: Node2D = null
## Tracejado da torre em ritual, na altura do CHÃO (ver
## scripts/rendering/ritual_dash_layer.gd).
var ritual_dash_layer: Node2D = null
var tower_flag_layer: Node2D = null
var troop_hp_bar_layer: Node2D = null
## DANO SUBINDO DA CABEÇA (ver scripts/troops/damage_numbers.gd + a camada
## scripts/rendering/damage_number_layer.gd). O estado (lista de números vivos)
## mora no módulo; a camada só desenha.
var damage_numbers: DamageNumbers = null
var damage_number_layer: Node2D = null
## "Modo de mira" (ver scripts/rendering/targeting_layer.gd): véu + retículos
## nas células-alvo quando uma ação do dock direito está armada.
var targeting_layer: Node2D = null
## Só existe quando MatchConfig.first_match_coached (botão "PRIMEIRA VEZ" da
## tela de herói) — a guia COSMÉTICA da primeira partida, ver
## scripts/ui/first_match/first_match_coach.gd. null = partida idêntica à de
## sempre; nada da guia toca regra ou rede.

var first_match_coach: FirstMatchCoach = null
## O LADO DE LÁ da mesma guia: só existe no aparelho do VETERANO numa partida
## de ensino online (MatchConfig.teaching_as_veteran). Enquanto for null, o
## veterano joga uma partida idêntica à de sempre. Ver
## scripts/ui/first_match/opponent_coach.gd.
var opponent_coach: OpponentCoach = null
var capture_contest: Dictionary = {}
var blue_contest_bid := 0
var red_contest_bid := 0
var contest_bid_pulse_left := 0.0
## CENA DE PAGAMENTO DO LEILÃO (2026-09-08, ver scripts/match/auction_payout_…
## ver docs/notas/arcane_feint_match.md#auction-payout
var auction_payout: Dictionary = {}
## Centro do NÚMERO de ouro de cada herói no mundo, carimbado a cada frame por
## HeroStatusStrip.draw. É de onde/pra onde as moedas do leilão voam — os dois
## lados desenham a faixa, então o ponto está sempre atual sem passar pela rede.
var hero_gold_anchor: Dictionary = {}
## A caixa da PLAQUINHA (ouro + régua de cargas) de cada herói, no mundo —
## carimbada junto do ponto acima. É o que o holofote do tutorial recorta.
var hero_plate_rect: Dictionary = {}
## Explicação da disputa (ver ContestIntroModal em MatchHUD.tscn) só aparece
## uma vez por partida, na primeira disputa que surgir — depois disso o
## jogador já sabe a regra e a disputa segue no fluxo normal (sem pausa).
var contest_intro_modal: Panel = null
var contest_intro_shown := false
## Explicação da célula de atributo (ver AttributeCellIntroModal em
## MatchHUD.tscn, GAME_DESIGN.md §9.2.1, 2026-08-28) — mesmo padrão do par
## acima, só aparece uma vez, na primeira célula da partida.
var attribute_cell_intro_modal: Panel = null
## Aviso do evento FAIXA DE VIRADA (ver scripts/ui/comeback_lane_modal.gd).
## Diferente dos dois acima, este painel NÃO está em MatchHUD.tscn — nasce em
## código no _make_ui, copiando a aparência do ContestIntroModal.
var comeback_lane_intro_modal: Panel = null
var attribute_cell_intro_shown := false
## ver arcane_feint_match_notes.md → blackout_intro_modal
var blackout_intro_modal: Panel = null
var blackout_intro_shown := false
## Janela de passagem forcada da virada: confirmacao dupla no online e OK
## unico contra a IA.
var force_turn_modal: Panel = null
## ver arcane_feint_match_notes.md → dual_confirm_kind
var dual_confirm_kind := ""
var dual_confirm_blue_ok := false
var dual_confirm_red_ok := false
var dual_confirm_deadline_ms := 0
## Prazo TOTAL do aviso aberto agora, em segundos (o que foi passado pra…
## ver docs/notas/arcane_feint_match.md#dual-confirm-total-seconds
var dual_confirm_total_seconds := DUAL_CONFIRM_SECONDS
const DUAL_CONFIRM_SECONDS := 7.0
## CHEGADA DE EVENTO (2026-09-07, ver scripts/events/event_stage.gd): a janela
## ÚNICA dos três eventos de mapa, com os 20s de leitura e o holofote P&B.
## Nasce em código no MatchUI._make_ui, como o aviso da faixa de virada.
var event_intro_modal: Panel = null
var event_stage: EventStage
## ver arcane_feint_match_notes.md → towers
var towers: Dictionary = {
	Vector2i(6, 2): "neutral",
}
## Uma torre gera exatamente uma unidade por batida. Evoluir troca a qualidade,
## não a quantidade: evita que a vantagem cresça em cascata.
var tower_levels: Dictionary = {
	Vector2i(6, 2): 1,
}
var tower_nodes: Dictionary = {}
## ver arcane_feint_match_notes.md → first_blue_tower_cell
var first_blue_tower_cell := Vector2i(-1, -1)
var first_red_tower_cell := Vector2i(-1, -1)
## ver arcane_feint_match_notes.md → has_shown_schedule_hint
var has_shown_schedule_hint := false
## ver arcane_feint_match_notes.md → tower_feeder_row
var tower_feeder_row: Dictionary = {}
## Rascunho de uma linha só, lido logo depois de tower_system._find_ai_tower_anchor…
## ver docs/notas/arcane_feint_match.md#ai-tower-feeder-row
var ai_tower_feeder_row := -1
## ver arcane_feint_match_notes.md → tower_footprint_owner
var tower_footprint_owner: Dictionary = {}
## Sprite fantasma que segue o mouse durante a colocação de uma torre nova
## (ver _start_tower_build/_update_tower_ghost/_clear_tower_ghost).
var tower_ghost_node: Node2D = null
var tower_ghost_slot := ""
## true entre o clique que sela a ordem de torre e a próxima virada: o fantasma para…
## ver docs/notas/arcane_feint_match.md#tower-ghost-confirmed
var tower_ghost_confirmed := false
## ver arcane_feint_match_notes.md → capture_flag_flashes
var capture_flag_flashes: Dictionary = {}
const CAPTURE_FLAG_FLASH_SECONDS := 0.9

## Instância viva do anel de ritual por time (ver CAST_RING_SCENE e
## RitualSystem._sync_cast_rings). null quando o time não sustenta ritual.
var cast_ring_blue: Node2D = null
var cast_ring_red: Node2D = null
## Instância viva do CastRing usado pra marcar a célula do evento de mapa (ver…
## ver docs/notas/arcane_feint_match.md#event-cell-ring-node
var event_cell_ring_node: Node2D = null
## ver arcane_feint_match_notes.md → tower_grow_preview_blue
var tower_grow_preview_blue: Node2D = null
var tower_grow_preview_red: Node2D = null
var tower_grow_slot_blue := ""
var tower_grow_slot_red := ""
## Instância viva do marcador de fim de rota por herói (ver ROUTE_MARKER_SCENE
## e RitualSystem._sync_route_markers). null quando o herói não tem ordem com
## destino no mapa.
var route_marker_blue: Node2D = null
var route_marker_red: Node2D = null
# A posse define para quem a torre atira. A origem separada evita perder a
# história de uma torre neutra depois de conquistada: ela é aliada, mas ainda
# carrega o estandarte de "conquistada".
var captured_towers: Dictionary = {}
# cell -> batidas restantes. Uma torre profanada continua no mapa, porém não
# dispara NEM gera reforço enquanto o selo estiver ativo (PROFANAR + Surto
# Arcano; ver tower_system._is_tower_disabled).
var disabled_towers: Dictionary = {}
## ver arcane_feint_match_notes.md → disabled_tower_span
var disabled_tower_span: Dictionary = {}
## ver arcane_feint_match_notes.md → capture_immune_towers
var capture_immune_towers: Dictionary = {}
## ver arcane_feint_match_notes.md → arcane_blackout_beats
var arcane_blackout_beats := 0
## ver arcane_feint_match_notes.md → arcane_blackout_total_beats
var arcane_blackout_total_beats := 0
var arcane_surto_pending: Array = []
## ver arcane_feint_match_notes.md → BLACKOUT_SCENE
## Só a run cujo evento sorteado é APAGÃO usa esta arte Mage. Não puxar o
## tileset dela na entrada de todas as partidas.
const BLACKOUT_SCENE_PATH := "res://scenes/events/apagao.tscn"
const BLACKOUT_COUNTER_NODE := "contagem"
## ver arcane_feint_match_notes.md → BLACKOUT_FIRST_BEAT 2026-09-07: eram 20 e 12…
## ver docs/notas/arcane_feint_match.md#blackout-first-beat
const BLACKOUT_FIRST_BEAT := 6
const BLACKOUT_CYCLE_TURNS := 6
## ver arcane_feint_match_notes.md → BLACKOUT_WARNING_TURNS
const BLACKOUT_WARNING_TURNS := 1
## Quanto o mundo congela quando o apagão cai. Mais longo que o congelamento da
## relíquia (1.5s): é o evento que mexe com o tabuleiro INTEIRO, então ganha o
## palco por mais tempo.
const BLACKOUT_FREEZE_SECONDS := 2.2
## Valor provisório: o de verdade é atribuído no _ready, quando o layout do
## mapa já decidiu tower_rows e MapEventSystem.event_cell() pode responder.
var blackout_cell := Vector2i(int(COLS / 2.0), 3)
var blackout_node: Node2D = null
var blackout_turns_left := BLACKOUT_FIRST_BEAT
var blackout_flash := 0.0
## ver arcane_feint_match_notes.md → blackout_deploy_pending
var blackout_deploy_pending := false
## GERADOR — a interação do apagão (2026-09-03, ver scripts/events/…
## ver docs/notas/arcane_feint_match.md#blackout-immune-team
var blackout_immune_team := ""
var blackout_shield: BlackoutShield

## O apagão apaga as torres DESTE time?
## ver docs/notas/arcane_feint_match.md#blackout-hits
func blackout_hits(team: String) -> bool:
	return arcane_blackout_beats > 0 and blackout_immune_team != team

## Passo do lance no leilão — o jogador só mexe o dele de 5 em 5 (ver
## MatchUI bid_controls: Bid_Plus5/Plus10/Minus5/Minus10). Não há passo de 1.
const CONTEST_BID_STEP := 5

## Encaixa um lance da IA na MESMA grade de 5 que o jogador usa.
## ver docs/notas/arcane_feint_match.md#snap-ai-bid
func snap_ai_bid(raw: int, gold: int) -> int:
	var stepped: int = int(round(float(raw) / float(CONTEST_BID_STEP))) * CONTEST_BID_STEP
	return clampi(stepped, 0, maxi(gold, 0))
## ver arcane_feint_match_notes.md → event_stage_beat
var event_stage_beat := -1
## ver arcane_feint_match_notes.md → neutral_tower_next_evolve_beat
var neutral_tower_next_evolve_beat := 0
## ver arcane_feint_match_notes.md → tower_support_round_robin
var tower_support_round_robin: Dictionary = {}
var troops: Array[Dictionary] = []
var pending_troop_spawns: Array[Dictionary] = []
var fallen_troops: Array[Dictionary] = []
var animation_clock := 0.0
## ver arcane_feint_match_notes.md → match_started_ms
var match_started_ms := 0
var match_ended_ms := 0

func _apply_debug_start_beat() -> void:
	match_setup._apply_debug_start_beat()


func _match_elapsed_seconds() -> float:
	if match_started_ms == 0:
		return 0.0
	var now: int = match_ended_ms if match_ended_ms > 0 else Time.get_ticks_msec()
	var raw_ms: int = now - match_started_ms
	# Tira o tempo que a partida passou congelada num menu (ver pause_clock). O
	# clampi protege o caso raro de uma pausa aberta ANTES do relógio começar
	# (menu no meio do Turno Zero): sem ele, paused > raw daria tempo negativo.
	var paused_ms: int = clampi(pause_clock.total_paused_ms(), 0, raw_ms)
	# ...e SOMA o que a velocidade rendeu (ver MatchSpeedClock). No 1x é zero.
	return float(raw_ms - paused_ms + speed_clock.bonus_ms()) / 1000.0
var hero_animation: Dictionary = {
	"blue": {"facing": "down", "walk_started": -1.0, "walk_until": 0.0, "mode": "idle", "mode_started": 0.0},
	"red": {"facing": "down", "walk_started": -1.0, "walk_until": 0.0, "mode": "idle", "mode_started": 0.0},
}
var beholder_projectile_scene: PackedScene
## Cache por tipo de tropa (ver _troop_projectile_scene) — tropa sem comportamento…
## ver docs/notas/arcane_feint_match.md#troop-projectile-scenes
var troop_projectile_scenes: Dictionary = {}
## Instância de TroopBehavior por tipo (ver troop_behaviors.gd) — o
## preload guarda o SCRIPT (a classe), a instância de verdade só nasce na
## primeira vez que a tropa daquele tipo precisa dela.
var troop_behavior_instances: Dictionary = {}

func _redraw_world() -> void:
	match_effects._redraw_world()

func _update_grid_reference() -> void:
	match_setup._update_grid_reference()

## Repasses de arte carregada sob demanda (2026-09-10, caça ao reload do build
## web no celular). Antes eram const com preload e prendiam a arte dos 6
## heróis desde o boot; agora só entra na memória o que a partida usa.
## ver docs/notas/data__lazy_art.md#repasses
## `game.GAMMA_WAVE_EFFECT_SCENE` e as outras 52: o motor não acha a
## propriedade, cai aqui, e a cena é carregada na primeira vez que o efeito
## acontece. Nome que não está na tabela devolve null e o motor segue a busca
## normal — por isso EffectScenes.scene() precisa devolver null pra
## desconhecido, e não um placeholder.
## ver docs/notas/data__effect_scenes.md#get
func _get(property: StringName) -> Variant:
	return EffectScenes.scene(property)

func hero_sheet(alias: String, animation: String) -> Texture2D:
	# Tabela do herói primeiro, depois o avatar genérico do alias — mesma
	# precedência que _character_texture fazia com o `match` na mão.
	if HERO_AVATAR_ART.has(alias):
		return HeroAvatarArt.sheet(alias, animation)
	return TroopArt.sheet(alias, animation)

func troop_body_scene(troop_type: String) -> PackedScene:
	return TroopArt.body_scene(troop_type, troop_system._troop_render_alias(troop_type))

func infernal_cauldron_projectile_scene() -> PackedScene:
	return TowerStats.infernal_cauldron_projectile_scene()

func blackout_scene() -> PackedScene:
	return LazyArt.scene(BLACKOUT_SCENE_PATH)

func beholder_config_scene() -> PackedScene:
	return TroopArt.beholder_config_scene()

func tower_scene_roster(hero_id: String) -> Dictionary:
	return TowerScenes.roster(hero_id)

func tower_scene_for(hero_id: String, slot: String) -> PackedScene:
	return TowerScenes.scene_for(hero_id, slot)

func fallback_blue_tower_scene() -> PackedScene:
	return TowerScenes.fallback_blue_scene()

func fallback_red_tower_scene() -> PackedScene:
	return TowerScenes.fallback_red_scene()

func neutral_tower_scene() -> PackedScene:
	return TowerScenes.neutral_scene()

func shield_impact_effect_scene() -> PackedScene:
	return TowerScenes.shield_impact_scene()

func _ready() -> void:
	MatchBootstrap.new(self).run()

## _make_event_dim_overlay/_update_event_dim_and_zoom (véu P&B da RELÍQUIA)
## migraram pra scripts/ui/MatchUI.gd em 2026-08-26 (ver REFACTOR_NOTES.md) —
## chamados via match_ui.<nome>.

func _apply_veteran_handicap() -> void:
	match_setup._apply_veteran_handicap()

func _build_hero_troop_roster() -> void:
	match_setup._build_hero_troop_roster()

func _pick_taunt(bank: Array, last: String) -> String:
	return match_setup._pick_taunt(bank, last)

func _hero_id_for_team(team: String) -> String:
	return match_setup._hero_id_for_team(team)

func _hero_button_icon(slot: String, arq: String, fallback: String) -> String:
	return match_setup._hero_button_icon(slot, arq, fallback)

## _make_ui/_show_contest_intro/_on_contest_intro_ok_pressed/_toggle_game_…
## ver docs/notas/arcane_feint_match.md#select-action

func _select_action(action: String) -> void:
	order_planning._select_action(action)

func _input(event: InputEvent) -> void:
	if order_planning != null and not SpectateMatch.watching():
		order_planning._input(event)

## PLATEIA não joga: toque nenhum chega no tabuleiro (ver spectate_match.gd).
func _unhandled_input(event: InputEvent) -> void:
	if not SpectateMatch.watching():
		order_planning._unhandled_input(event)

func _plan_at(cell: Vector2i) -> void:
	order_planning._plan_at(cell)

## HUD de diagnóstico: FPS + total de nós na cena + nº de AudioStreamPlayers vivos no…
## ver docs/notas/arcane_feint_match.md#debug-hud
var _debug_hud: Label = null

func _toggle_debug_hud() -> void:
	match_setup._toggle_debug_hud()

## Chamado por options_screen.gd (via get_tree().current_scene, duck-typed com…
## ver docs/notas/arcane_feint_match.md#set-online-local-menu-open
func set_online_local_menu_open(open: bool) -> void:
	online_local_menu_open = open

## ver arcane_feint_match_notes.md → set_match_paused
func set_match_paused(paused: bool) -> void:
	pause_clock.set_paused(paused)
	if paused:
		if _menu_pause_started_ms == 0:
			_menu_pause_started_ms = Time.get_ticks_msec()
		return
	if _menu_pause_started_ms == 0:
		return
	var paused_ms: int = Time.get_ticks_msec() - _menu_pause_started_ms
	_menu_pause_started_ms = 0
	if paused_ms <= 0:
		return
	# O contador visível do Turno Zero é outro relógio absoluto, independente
	# da fase de decisão. Preserva também o tempo restante da preparação inicial.
	if turn_zero_system != null:
		turn_zero_system.shift_wall_clock_timestamps(paused_ms)
	# As fases do jogador usam prazos absolutos de relógio de parede. Ao voltar
	# do menu, desloca início e fim da janela pelo tempo pausado para preservar
	# o tempo que ainda restava na revelação/banco de decisão.
	if reveal_until_ms > 0:
		reveal_started_ms += paused_ms
		reveal_until_ms += paused_ms
	# A revelação também mantém o congelamento visual do mundo até seu prazo.
	if freeze_until_ms > 0:
		freeze_started_ms += paused_ms
		freeze_until_ms += paused_ms

## O botao aparece no menu de opcoes apenas enquanto o combate desta virada
## esta realmente rodando. A mesma guarda e repetida em request_force_turn e
## no host, porque o menu pode ter sido aberto antes de a fase mudar.
func can_request_force_turn() -> bool:
	if game_over or combat_phase == null or turn_phase == null:
		return false
	if turn_phase.deciding() or beat_resolve_pending or not dual_confirm_kind.is_empty():
		return false
	if comeback_lane_system != null and comeback_lane_system.holding_time():
		return false
	if event_stage != null and event_stage.holding_time():
		return false
	return combat_phase.can_force_end()

## Chamado pelo menu de opcoes. No cliente o pedido vai ao host; apenas o
## host/solo abre a confirmacao e pode encerrar a simulacao.
func request_force_turn() -> void:
	if not can_request_force_turn():
		return
	if net_match != null and net_match.is_client():
		net_match.client_send_force_turn_request()
		status = "Pedido para forcar a virada enviado ao outro jogador."
		return
	match_ui._show_force_turn_prompt()

func _update_debug_hud() -> void:
	match_setup._update_debug_hud()

func _process(delta: float) -> void:
	if match_loop != null:
		match_loop.process(delta)

func _exit_tree() -> void:
	ritual_system._thaw()
	# A limpeza de arte acontece na tela de loading de SAÍDA (MatchLoad.sair),
	# depois que estes nós morrerem. Assim ela mede a fronteira e não tenta
	# liberar uma textura ainda pendurada numa torre/tropa deste frame final.
	# AudioManager é autoload (sobrevive à troca de cena) — se a partida acabar com um…
	# ver docs/notas/arcane_feint_match.md#bloco-69
	AudioManager.stop_cast_loop("blue")
	AudioManager.stop_cast_loop("red")
	# Idem pro corte de agudos do APAGÃO (bus Master, também global): sair da
	# partida no meio de um apagão deixaria o menu inteiro abafado.
	AudioManager.set_blackout_filter(false)
	# Idem: o hook de som online (ver net_match.setup / AudioManager.net_sfx_sink)
	# aponta pra este NetMatch; sem limpar, a próxima cena chamaria um Callable
	# apontando pra objeto morto a cada som.
	AudioManager.net_sfx_sink = Callable()
	# Desliga esta partida dos sinais do NetManager — ver NetMatch.teardown()
	# pro porquê (sem isso, um NetMatch fantasma sobrevive à troca de cena
	# preso nos sinais do autoload, e a REVANCHE empilharia um por partida).
	if net_match != null:
		net_match.teardown()
	if net_endgame != null:
		net_endgame.teardown()
	# Sair da partida com o popup do leilão aberto não pode deixar
	# Engine.time_scale (é global do motor) travado em 0 pro menu/próxima cena.
	if contest_intro_modal != null and contest_intro_modal.visible:
		Engine.time_scale = speed_multiplier
	if attribute_cell_intro_modal != null and attribute_cell_intro_modal.visible:
		Engine.time_scale = speed_multiplier
	if blackout_intro_modal != null and blackout_intro_modal.visible:
		Engine.time_scale = speed_multiplier
	if force_turn_modal != null and force_turn_modal.visible:
		Engine.time_scale = speed_multiplier
	# FAIXA DE VIRADA: o evento segura o tempo em DUAS etapas (o aviso e depois
	# a revelação com o modal já fechado, ver ComebackLaneSystem), então não
	# basta olhar o painel — a fase é quem sabe.
	if comeback_lane_system != null and comeback_lane_system.holding_time():
		Engine.time_scale = speed_multiplier
	## ver arcane_feint_match_notes.md → nota-132-por-que-sair-da-partida-n-o-der

## ver arcane_feint_match_notes.md → _consume_blue_queued_order
func _consume_blue_queued_order() -> Dictionary:
	return beat_cycle.consume_blue_queued_order()

func _start_beat() -> void:
	beat_cycle.start_beat()

## ver arcane_feint_match_notes.md → _commit_orders
func _commit_orders() -> void:
	beat_cycle.commit_orders()


## ver arcane_feint_match_notes.md → _conclude_beat
func _conclude_beat() -> void:
	beat_cycle.conclude_beat()
## ver arcane_feint_match_notes.md → AI_INCOME_BONUS
const AI_INCOME_BONUS := 2

func _deposit_turn_income() -> void:
	match_setup._deposit_turn_income()

## ver arcane_feint_match_notes.md → REVEAL_VERBS
const REVEAL_VERBS := {
	"tower": "CONSTRUIR TORRE",
	"feint": "CONSTRUIR TORRE",
	"upgrade": "EVOLUIR TORRE",
	"feint_upgrade": "EVOLUIR TORRE",
	"capture": "CAPTURAR TORRE",
	"feint_capture": "CAPTURAR TORRE",
	"profane": "SABOTAR TORRE",
	"feint_profane": "SABOTAR TORRE",
	"sell": "VENDER TORRE",
	"feint_sell": "VENDER TORRE",
	"send": "ENVIAR TORRE",
	"feint_send": "ENVIAR TORRE",
	"interrupt": "INTERROMPER",
	"resume": "RETOMAR RITUAL",
	"wave": "ENVIAR WAVE",
	"move": "AVANÇAR",
	"hero_ultimate": "ULTIMATO",
	# A base: o rival lê que o herói ficou em casa, nunca O QUÊ ele preparou.
	"prepare": "PREPARAR",
}

func reveal_active() -> bool:
	return reveal_until_ms > 0

func combat_intro_active() -> bool:
	return freeze_until_ms > 0 and freeze_kind == "combat_intro"

## _begin_order_reveal / _reveal_entry / _update_reveal_cues /…
## ver docs/notas/arcane_feint_match.md#end-reveal-early

func _end_reveal_early() -> void:
	reveal_phase._end_reveal_early()

func reveal_focus_world() -> Vector2:
	return reveal_phase.reveal_focus_world()

func _spawn_base_reinforcements() -> void:
	match_setup._spawn_base_reinforcements()

func _update_animation_state(_delta: float) -> void:
	match_effects._update_animation_state(_delta)

func _update_hero_animation_modes() -> void:
	match_effects._update_hero_animation_modes()

func _spawn_missile_impact_effect(world_position: Vector2) -> void:
	match_effects._spawn_missile_impact_effect(world_position)

func _spawn_bone_impact_effect(world_position: Vector2) -> void:
	match_effects._spawn_bone_impact_effect(world_position)

## ver arcane_feint_match_notes.md → WEAPON_EFFECT_NODE_NAME
const WEAPON_EFFECT_NODE_NAME := "WeaponEffect"

func _hero_cell(team: String) -> Vector2i:
	return match_geometry._hero_cell(team)

func _is_lane_row(row: int) -> bool:
	return match_geometry._is_lane_row(row)


func _nearest_lane(row: int) -> int:
	return match_geometry._nearest_lane(row)

func _manhattan_path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	return match_geometry._manhattan_path(from, to)

func _world_to_cell(point: Vector2) -> Vector2i:
	return match_geometry._world_to_cell(point)

func _pointer_cell() -> Vector2i:
	return match_geometry._pointer_cell()

func _ensure_blackout_node() -> Node2D:
	return match_effects._ensure_blackout_node()


func _cell_to_pos(cell: Vector2i) -> Vector2:
	return match_geometry._cell_to_pos(cell)

func _valid_cell(cell: Vector2i) -> bool:
	return match_geometry._valid_cell(cell)

func _resolve_cell(cell: Vector2i) -> Vector2i:
	return match_geometry._resolve_cell(cell)

func _team_name(team: String) -> String:
	return match_geometry._team_name(team)


func _local_build_team() -> String:
	return match_geometry._local_build_team()

## ZONA DE CONSTRUÇÃO por coluna (2026-09-24, tabuleiro de 13): a única régua de
## "esta coluna é do azul/do vermelho". Nada de `x <= 4` / `x >= 6` solto.
func blue_zone_max_x() -> int:
	return ZONE_COLS - 1

func red_zone_min_x() -> int:
	return COLS - ZONE_COLS

## `x` está na zona de construção de `team`?
func in_build_zone_x(x: int, team: String) -> bool:
	if team == "blue":
		return x >= 0 and x <= blue_zone_max_x()
	return x >= red_zone_min_x() and x < COLS

## A guia da primeira partida está escondendo o MENTIR pra este jogador? (só no
## modo novato, e só até o jogo ensinar INTERROMPER — ver
## FirstMatchCoach.feint_suppressed). Chamado por todo lugar que oferece blefe:
## o botão do dock e as fileiras do menu de contexto.
func feint_coached_out() -> bool:
	return feint_off() or (first_match_coach != null and first_match_coach.feint_suppressed())

## MENTIR fora do jogo? Chave própria (interrupt_charge_tuning.feint_enabled) ou herói em campo.
func feint_off() -> bool:
	return hero_field_on() or not InterruptCharges.DEFAULT_TUNING.feint_enabled

## HERÓI EM CAMPO ligado? Com ele INTERROMPER e MENTIR dormem (ver hero_field.gd).
func hero_field_on() -> bool:
	return HeroField.enabled()

## VENDER reaparece quando a guia libera a partida.
func sell_coached_out() -> bool:
	return first_match_coach != null and first_match_coach.sell_coached_out()

## A guia está PROIBINDO este arquétipo de torre agora? (turno zero do novato:
## só as duas baratas; etapas obrigatórias: nenhuma). Vale pro dock E pro menu
## de contexto — o menu era a porta dos fundos por onde dava pra erguer a
## DISTÂNCIA na preparação (relato do usuário 2026-09-09).
func coach_slot_locked(slot: String) -> bool:
	if teaching_board_locked():
		return true
	return first_match_coach != null and first_match_coach.slot_locked(slot)

## A guia está PROIBINDO abrir o menu de contexto nesta célula? (ver
## FirstMatchCoach.menu_blocked — célula vazia no meio da aula, ou torre fora da
## etapa EVOLUIR.)
func coach_menu_blocked(cell: Vector2i) -> bool:
	if cell == neutral_tower_cell:
		return false
	if teaching_board_locked():
		return true
	return first_match_coach != null and first_match_coach.menu_blocked(cell)

## O TABULEIRO está trancado pra ESTE aparelho? Só no lado de quem ENSINA, e só
## enquanto a aula corre — ver opponent_coach.board_locked. O aparelho do NOVATO
## nunca passa por aqui: ele tem que jogar (a guia dele limita o que está aceso,
## não o tabuleiro).
func teaching_board_locked() -> bool:
	return opponent_coach != null and MatchConfig.teaching_match and opponent_coach.board_locked()

## PASSAR e o atalho de espaço ficam fora do alcance enquanto qualquer guia
## ainda estiver ensinando. Assim o jogador não pula uma etapa sem querer; no
## frame em que a guia termina, ambos voltam automaticamente.
func tutorial_input_locked() -> bool:
	if first_match_coach != null and MatchConfig.first_match_coached:
		return first_match_coach.tutorial_input_locked()
	if opponent_coach != null and MatchConfig.teaching_match:
		return opponent_coach.tutorial_input_locked()
	return false

func _pulse_core(team: String, amount: int = 0, via_lane: bool = false) -> void:
	match_effects._pulse_core(team, amount, via_lane)

## ver arcane_feint_match_notes.md → nota-165-ultimate-de-her-i-ver-hero-ulti

## Nome da rota como aparece no status e no rótulo da ordem. Os flancos têm
## nome próprio de propósito: NÃO são "mais uma central", e o jogador precisa
## ler na hora que a wave inimiga é revelada por onde ela vem.
const LANE_NAMES := {
	3: "superior",
	4: "inferior",
	FOOTER_LANE: "do rodapé",
	TOP_LANE: "do topo",
}

func _lane_name(lane: int) -> String:
	return match_geometry._lane_name(lane)


func _troop_visual_row(troop: Dictionary) -> float:
	return match_geometry._troop_visual_row(troop)


func _lane_row_span(lane: int) -> float:
	return match_geometry._lane_row_span(lane)


func _starting_tower_cell(column: int) -> Vector2i:
	return match_geometry._starting_tower_cell(column)


func _cell_name(cell: Vector2i) -> String:
	return match_geometry._cell_name(cell)

## _update_ui/_team_action_text/_planning_text/
## _short_team_state/_mouse_is_over_ui migraram pra scripts/ui/MatchUI.gd em
## 2026-08-26 (ver REFACTOR_NOTES.md) — chamados via match_ui.<nome>.

func _draw() -> void:
	var t: int = match_loop.prof.now() if match_loop != null else 0
	renderer.draw_everything()
	if match_loop != null:
		match_loop.prof.add("draw:tabuleiro", t)


func _is_valid_target_for_selected_action(cell: Vector2i) -> bool:
	return match_geometry._is_valid_target_for_selected_action(cell)

func _valid_action_target_cells() -> Array[Vector2i]:
	return match_geometry._valid_action_target_cells()


func _facing_from_vector(movement: Vector2) -> String:
	return match_geometry._facing_from_vector(movement)

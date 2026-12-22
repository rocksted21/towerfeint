extends Resource
class_name ProgressionTuning
## progression_tuning.gd — TODOS os números da metaprogressão num Resource
## editável no Inspector (tuning/progression_tuning.tres). Nenhuma meta de
## desbloqueio é `const` em código de propósito: apertar/afrouxar a curva é
## ajuste de gosto, e ajuste de gosto se faz no Inspector, não pedindo aqui
## (mesmo molde de comeback_lane_tuning.gd e troop_visual_tuning.gd).
## ver docs/notas/progression__progression_tuning.md#cabecalho

## ───────────────────────── VARIANTES DE TORRE ───────────────────────── Quantas…
## ver docs/notas/progression__progression_tuning.md#bloco-2
@export_range(0, 8) var free_variants_per_archetype := 2

## Quantas construções DAQUELE arquétipo cada variante travada custa, na
## ordem em que elas aparecem depois das liberadas. Índice 0 = a 3ª variante,
## índice 1 = a 4ª, e assim por diante. Faltando entrada, repete a última.
@export var variant_unlock_builds: PackedInt32Array = PackedInt32Array([12, 30])

## Evoluir uma torre conta como construção pro contador acima.
## ver docs/notas/progression__progression_tuning.md#count-upgrades-as-builds
@export var count_upgrades_as_builds := true

## ─────────────────────────────── ULTIMATES ───────────────────────────────
## Vitórias COM AQUELE HERÓI que cada ultimate extra custa. Índice 0 = o 2º
## ultimate do herói, índice 1 = o 3º, etc. O 1º é sempre livre.
@export var ultimate_unlock_wins: PackedInt32Array = PackedInt32Array([5, 15])

## Mostrar um slot travado de "próximo ultimate" no seletor mesmo quando o herói ainda…
## ver docs/notas/progression__progression_tuning.md#show-upcoming-ultimate-slot
@export var show_upcoming_ultimate_slot := true

## ───────────────────────────────── HINOS ───────────────────────────────── Vitórias…
## ver docs/notas/progression__progression_tuning.md#anthem-unlock-wins
@export var anthem_unlock_wins: PackedInt32Array = PackedInt32Array([3, 8, 15, 25])

## ──────────────────────── CRISTAIS POR PARTIDA ────────────────────────
## A moeda da janela SKINS (2026-09-19). É o loop do ALPHA: o testador joga
## e compra. Quando a loja for por dinheiro real, zera os dois aqui.
## ver docs/notas/progression__progression_tuning.md#crystals-per-win
@export_range(0, 2000) var crystals_per_win := 100
@export_range(0, 2000) var crystals_per_loss := 50

## ──────────────────────── NÍVEL DE CONTA (XP) ────────────────────────
@export_range(0, 500) var xp_per_match := 40
@export_range(0, 500) var xp_win_bonus := 60
@export_range(0, 500) var xp_draw_bonus := 20

## Custo em XP de CADA nível, a partir do nível 1.
## ver docs/notas/progression__progression_tuning.md#xp-per-level
@export var xp_per_level: PackedInt32Array = PackedInt32Array([
	100, 140, 190, 250, 320, 400, 490, 590, 700,
])
@export_range(50, 5000) var xp_per_level_after_table := 800

## ───────────────────────────── PROVOCAÇÕES ───────────────────────────── Nível de…
## ver docs/notas/progression__progression_tuning.md#emote-unlock-levels
@export var emote_unlock_levels := {
	"boa_sorte": 1,
	"manda_ver": 1,
	"toma_essa": 1,
	"arrasou": 1,
	"bem_jogado": 2,
	"quase": 3,
	"so_isso": 4,
	"blefe": 5,
	"eu_vi": 6,
	"chora": 7,
	"ta_na_mao": 8,
	"paga_pra_ver": 9,
	"boa_partida": 10,
}

## Quantos emotes cabem no leque da partida.
## ver docs/notas/progression__progression_tuning.md#bloco-8
@export_range(2, 8) var emote_slots := 4

## ─────────────────────── EVENTO DA RUN (TURNO ZERO) ─────────────────────── O…
## ver docs/notas/progression__progression_tuning.md#bloco-9
@export_range(0, 50) var event_unlock_wins := 1
@export_range(0, 99) var event_unlock_level := 10

## HANDICAP DO VETERANO.
## ver docs/notas/progression__progression_tuning.md#bloco-10
@export_range(0, 60) var veteran_gold_handicap := 15

## ───────────────────────────── O QUE CONTA ─────────────────────────────
## A primeira partida guiada conta como partida de verdade; Online também.
@export var count_online_matches := true

## Metas em texto pro codex/flyout, montadas aqui pra ninguém repetir a
## frase em três telas diferentes.
func variant_goal_text(archetype_label: String, need: int) -> String:
	return "Construa ou evolua %s %dx" % [archetype_label, need]

func ultimate_goal_text(hero_label: String, need: int) -> String:
	return "Vença %d partidas com %s" % [need, hero_label]

func anthem_goal_text(hero_label: String, need: int) -> String:
	return "Vença %d partidas com %s" % [need, hero_label]

func emote_goal_text(level: int) -> String:
	return "Alcance o nível %d" % level

## A meta do EVENTO. Cita a porta principal (vitórias) e a de emergência
## (nível) na mesma linha, porque as duas valem ao mesmo tempo — ver
## event_unlock_wins.
func event_goal_text() -> String:
	if event_unlock_wins <= 0 and event_unlock_level <= 1:
		return ""
	if event_unlock_wins <= 0:
		return "Alcance o nível %d" % event_unlock_level
	if event_unlock_level <= 1:
		return "Vença %d partida(s)" % event_unlock_wins
	return "Vença %d partida(s) ou alcance o nível %d" % [event_unlock_wins, event_unlock_level]

## Custo do nível `level` (1 -> 2 é level 1). Fora da tabela cai no valor fixo.
func xp_cost_of_level(level: int) -> int:
	var i := level - 1
	if i < 0:
		return xp_per_level_after_table
	if i < xp_per_level.size():
		return maxi(1, xp_per_level[i])
	return maxi(1, xp_per_level_after_table)

## Construções exigidas pela n-ésima variante travada (n = 0 é a primeira
## travada, ou seja a 3ª do arquétipo com o padrão de 2 livres).
func builds_for_locked_variant(locked_index: int) -> int:
	if variant_unlock_builds.is_empty():
		return 1
	var i := clampi(locked_index, 0, variant_unlock_builds.size() - 1)
	return maxi(1, variant_unlock_builds[i])

## Vitórias exigidas pelo n-ésimo ultimate extra (n = 0 é o 2º ultimate).
func wins_for_extra_ultimate(extra_index: int) -> int:
	if ultimate_unlock_wins.is_empty():
		return 1
	var i := clampi(extra_index, 0, ultimate_unlock_wins.size() - 1)
	return maxi(1, ultimate_unlock_wins[i])

## Vitórias exigidas pela n-ésima variante travada de hino (n = 0 é a 2ª
## variante, a 1ª/"padrão" é sempre livre).
func wins_for_extra_anthem(extra_index: int) -> int:
	if anthem_unlock_wins.is_empty():
		return 1
	var i := clampi(extra_index, 0, anthem_unlock_wins.size() - 1)
	return maxi(1, anthem_unlock_wins[i])

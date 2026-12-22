extends RefCounted
class_name HeroUltimates
## hero_ultimates.gd — registro herói -> golpes disponíveis (nome do botão +
## faixa na tela, script que executa o efeito e cor da assinatura). Mesmo
## espírito de scripts/data/troop_behaviors.gd: "tropa especial ganha um
## script próprio", aqui é "herói ganha um golpe próprio", ver
## scripts/heroes/ultimates/*.gd. Nenhuma lógica de golpe aqui, só a tabela —
## ver docs/notas/data__hero_ultimates.md#cabecalho
const LOADOUT := {
	"orc": [
		{
			"id": "giro_de_guerra", "name": "GIRO DE GUERRA",
			"script": preload("res://scripts/heroes/ultimates/orc_ultimate.gd"),
			"desc": "Ele gira no meio da lane e limpa quem chegou perto.",
		},
	],
	"infernal": [
		{
			"id": "chuva_de_fogo", "name": "CHUVA DE FOGO",
			"script": preload("res://scripts/heroes/ultimates/infernal_ultimate.gd"),
			"desc": "Meteoros caem em fila pela lane, queimando o caminho.",
		},
	],
	"vampire": [
		{
			"id": "noite_de_sangue", "name": "NOITE DE SANGUE",
			"script": preload("res://scripts/heroes/ultimates/vampire_ultimate.gd"),
			"desc": "Drena a lane inteira e devolve a vida pro núcleo.",
		},
	],
	"slime": [
		{
			"id": "erupcao_acida", "name": "ERUPÇÃO ÁCIDA",
			"script": preload("res://scripts/heroes/ultimates/slime_ultimate.gd"),
			"desc": "Arremessa bombas de ácido que deixam poça no chão.",
		},
	],
	# Religiosos (2026-09-22): o golpe é o MESMO dos outros — o herói desce na
	# faixa e vira tropa (HeroLaneUnitTuning.legacy_strikes_enabled = false).
	# A entrada existe pro NOME/cor da faixa e pro codex; o "script" só entrega
	# as constantes de entrada (ENTRY_DROP/HERO_SCALE) que o motor ainda lê, e
	# por isso reusa a receita do Orc em vez de um arquivo novo vazio.
	"religiosos": [
		{
			"id": "julgamento", "name": "JULGAMENTO",
			"script": preload("res://scripts/heroes/ultimates/orc_ultimate.gd"),
			"desc": "Ele desce na faixa e encara a marcha de perto.",
		},
	],
}

## Herói sem receita própria (os do Rascunho A que não entram na seleção hoje,
## ver MatchConfig.HERO_IDS) ainda assim aperta o botão — sem isto o clique
## simplesmente não faria nada, que é pior que fazer o golpe genérico.
const FALLBACK_SCRIPT := preload("res://scripts/heroes/ultimates/orc_ultimate.gd")
const FALLBACK_NAME := "ULTIMATO"

## Cor da faixa com o nome do golpe (ver HeroUltimateStage._build_overlay) — a cor do…
## ver docs/notas/data__hero_ultimates.md#colors
const COLORS := {
	"orc": Color("f2b23c"),
	"infernal": Color("ff6a2b"),
	"vampire": Color("d4344f"),
	"slime": Color("8ede4a"),
	# Azul-claro da mitra: o dourado do Vossan brigaria com o do Orc.
	"religiosos": Color("7fb2ff"),
}
const FALLBACK_COLOR := Color("ffd36b")

static func color_for(hero_id: String) -> Color:
	return COLORS.get(hero_id, FALLBACK_COLOR)

## ────────────────────────────── CONSULTA ──────────────────────────────
## Todos os golpes de um herói, na ordem de desbloqueio. Lista vazia = herói
## sem receita própria (cai no FALLBACK_SCRIPT na hora de disparar).
static func entries(hero_id: String) -> Array:
	return LOADOUT.get(hero_id, [])

## A entrada de índice `index`, ou {} se ela não existe. Índice fora da lista
## acontece de verdade: um save aponta pro 2º ultimate e o arquivo dele ainda
## não foi escrito.
static func entry(hero_id: String, index: int) -> Dictionary:
	var list: Array = entries(hero_id)
	if index < 0 or index >= list.size():
		return {}
	return list[index]

static func name_for(hero_id: String, index: int) -> String:
	return str(entry(hero_id, index).get("name", FALLBACK_NAME))

static func desc_for(hero_id: String, index: int) -> String:
	return str(entry(hero_id, index).get("desc", ""))

## O script da receita. Sempre devolve algo executável: entrada inexistente
## cai no 1º golpe do herói e, na falta dele, no FALLBACK_SCRIPT.
static func script_for(hero_id: String, index: int) -> GDScript:
	var chosen: Dictionary = entry(hero_id, index)
	if chosen.has("script"):
		return chosen["script"]
	var first: Dictionary = entry(hero_id, 0)
	if first.has("script"):
		return first["script"]
	return FALLBACK_SCRIPT

## Cor da faixa deste golpe: a própria, se ela declarar uma; senão a
## assinatura do herói.
static func band_color(hero_id: String, index: int) -> Color:
	var chosen: Dictionary = entry(hero_id, index)
	if chosen.has("color"):
		return chosen["color"]
	return color_for(hero_id)

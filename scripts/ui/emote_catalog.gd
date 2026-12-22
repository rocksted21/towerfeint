extends RefCounted
class_name EmoteCatalog
## emote_catalog.gd — a LISTA de provocações do jogo, e só a lista. Saiu de
## dentro de emote_system.gd em 2026-09-02, quando os emotes viraram
## desbloqueáveis: agora três lugares precisam ler o catálogo (o leque da
## partida, o codex e o autoload Progression) e nenhum deles tem por que
## carregar o motor de leque/popup junto.
## ver docs/notas/ui__emote_catalog.md#cabecalho
const VisualTheme := preload("res://scripts/data/visual_theme.gd")

const EMOTES := [
	{"id": "boa_sorte", "text": "BOA SORTE!", "color": "neutral"},
	{"id": "manda_ver", "text": "MANDA VER!", "color": "gold"},
	{"id": "toma_essa", "text": "TOMA ESSA!", "color": "blue"},
	{"id": "arrasou", "text": "ARRASOU!", "color": "red"},
	# 2026-09-02: leva desbloqueável por NÍVEL DE CONTA (ver
	# ProgressionTuning.emote_unlock_levels, que é quem diz em qual nível cada
	# uma destas sai — aqui não tem número de propósito).
	{"id": "bem_jogado", "text": "BEM JOGADO!", "color": "neutral"},
	{"id": "quase", "text": "QUASE!", "color": "gold"},
	{"id": "so_isso", "text": "SÓ ISSO...", "color": "red"},
	# BLEFE! e EU VI! existem por causa do FEINT: são as duas leituras do
	# mind game central do jogo, ditas na cara do outro.
	{"id": "blefe", "text": "BLEFE!", "color": "blue"},
	{"id": "eu_vi", "text": "EU VI!", "color": "blue"},
	{"id": "chora", "text": "CHORA!", "color": "red"},
	{"id": "ta_na_mao", "text": "TÁ NA MÃO!", "color": "gold"},
	{"id": "paga_pra_ver", "text": "PAGA PRA VER!", "color": "gold"},
	{"id": "boa_partida", "text": "BOA PARTIDA!", "color": "neutral"},
]

## Os 4 que o jogador leva pra partida antes de mexer em qualquer coisa — exatamente o…
## ver docs/notas/ui__emote_catalog.md#default-equipped
const DEFAULT_EQUIPPED := ["boa_sorte", "manda_ver", "toma_essa", "arrasou"]

static func default_equipped() -> PackedStringArray:
	return PackedStringArray(DEFAULT_EQUIPPED)

static func ids() -> PackedStringArray:
	var out := PackedStringArray()
	for emote in EMOTES:
		out.append(str(emote.id))
	return out

## A entrada inteira de um id, ou {} se o id não existe (save antigo, id
## renomeado). Quem chama sempre trata o vazio — nunca dá crash por causa de
## um progression.cfg de outra versão.
static func by_id(emote_id: String) -> Dictionary:
	for emote in EMOTES:
		if str(emote.id) == emote_id:
			return emote
	return {}

static func text_of(emote_id: String) -> String:
	return str(by_id(emote_id).get("text", ""))

## Resolve a chave de cor contra a paleta do jogo.
## ver docs/notas/ui__emote_catalog.md#color-for
static func color_for(color_key: String) -> Color:
	match color_key:
		"blue": return VisualTheme.BLUE
		"red": return VisualTheme.RED
		"gold": return VisualTheme.GOLD
		_: return VisualTheme.NEUTRAL

static func color_of(emote_id: String) -> Color:
	return color_for(str(by_id(emote_id).get("color", "neutral")))

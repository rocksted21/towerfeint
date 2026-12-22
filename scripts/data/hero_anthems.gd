extends RefCounted
class_name HeroAnthems
## hero_anthems.gd — registro herói -> HINO (a música de provocação, pedido do
## usuário 2026-09-02: "fiz as músicas dos 4 heróis, com o nome deles gravado
## em vocal, quero que o time RIVAL ouça o nome do herói tocando"). Mesmo
## espírito de hero_ultimates.gd: só a TABELA mora aqui — texto e o NOME DO NÓ
## MusicTrack (não o arquivo — ver scenes/audio/MusicManager.tscn, nós
## ver docs/notas/data__hero_anthems.md#cabecalho

const LOADOUT := {
	"infernal": {
		"list": [
			{"id": "hino", "name": "HINO DE ZARAK", "track": "Hino_Zarak"},
			{"id": "variante_1", "name": "ZARAK · VARIANTE 1", "track": "Hino_Zarak_Variante1"},
			{"id": "variante_2", "name": "ZARAK · VARIANTE 2", "track": "Hino_Zarak_Variante2"},
		],
	},
	"orc": {
		"list": [
			{"id": "hino", "name": "HINO DE GORLAS", "track": "Hino_Gorlas"},
			{"id": "variante_1", "name": "GORLAS · VARIANTE 1", "track": "Hino_Gorlas_Variante1"},
			{"id": "variante_2", "name": "GORLAS · VARIANTE 2", "track": "Hino_Gorlas_Variante2"},
			{"id": "variante_3", "name": "GORLAS · VARIANTE 3", "track": "Hino_Gorlas_Variante3"},
		],
	},
	"slime": {
		"list": [
			{"id": "hino", "name": "HINO DE LUMALI", "track": "Hino_Lumali"},
			{"id": "variante_1", "name": "LUMALI · VARIANTE 1", "track": "Hino_Lumali_Variante1"},
			{"id": "variante_2", "name": "LUMALI · VARIANTE 2", "track": "Hino_Lumali_Variante2"},
			{"id": "variante_3", "name": "LUMALI · VARIANTE 3", "track": "Hino_Lumali_Variante3"},
			{"id": "variante_4", "name": "LUMALI · VARIANTE 4", "track": "Hino_Lumali_Variante4"},
		],
	},
	"vampire": {
		"list": [
			{"id": "hino", "name": "HINO DE VELARA", "track": "Hino_Velara"},
			{"id": "variante_1", "name": "VELARA · VARIANTE 1", "track": "Hino_Velara_Variante1"},
			{"id": "variante_2", "name": "VELARA · VARIANTE 2", "track": "Hino_Velara_Variante2"},
			{"id": "variante_3", "name": "VELARA · VARIANTE 3", "track": "Hino_Velara_Variante3"},
			{"id": "variante_4", "name": "VELARA · VARIANTE 4", "track": "Hino_Velara_Variante4"},
		],
	},
	"religiosos": {
		"list": [
			{"id": "hino", "name": "HINO DE VOSSAN", "track": "Hino_Vossan"},
			{"id": "variante_1", "name": "VOSSAN · VARIANTE 1", "track": "Hino_Vossan_Variante1"},
		],
	},
}

## ────────────────────────────── CONSULTA ──────────────────────────────
static func entries(hero_id: String) -> Array:
	return LOADOUT.get(hero_id, {}).get("list", [])

static func entry(hero_id: String, index: int) -> Dictionary:
	var list: Array = entries(hero_id)
	if index < 0 or index >= list.size():
		return {}
	return list[index]

static func name_for(hero_id: String, index: int) -> String:
	return str(entry(hero_id, index).get("name", "???"))

## O nome CURTO, pro cartão dentro da página daquele herói (2026-09-10): o
## nome dele já está gigante no cabeçalho da janela, então "GORLAS · VARIANTE
## 1" vira "VARIANTE 1" e "HINO DE GORLAS" vira "HINO". A tabela continua com
## o nome inteiro porque o codex e o aviso "DESBLOQUEADO" mostram a coisa
## fora do contexto do herói, e lá o nome dele faz falta.
static func short_name_for(hero_id: String, index: int) -> String:
	var full := name_for(hero_id, index)
	var hero := hero_name_of(hero_id)
	if full.contains(" · "):
		return full.get_slice(" · ", 1).strip_edges()
	return full.replace("DE %s" % hero, "").replace(hero, "").strip_edges()

## Caminho completo do nó MusicTrack em MusicManager.tscn (ex.…
## ver docs/notas/data__hero_anthems.md#track-for
static func track_for(hero_id: String, index: int) -> String:
	var chosen: Dictionary = entry(hero_id, index)
	var leaf := str(chosen.track) if chosen.has("track") else str(entry(hero_id, 0).get("track", ""))
	if leaf.is_empty():
		return ""
	return "Herois/%s/%s" % [_group_name_of(hero_id), leaf]

## O grupo é nomeado com capitalização normal ("Zarak"), enquanto
## hero_name_of devolve TUDO MAIÚSCULO (pro card/popup) — mesma fonte
## (MatchConfig.HERO_DISPLAY_NAMES), só sem o .to_upper() extra.
static func _group_name_of(hero_id: String) -> String:
	return str(MatchConfig.HERO_DISPLAY_NAMES.get(hero_id, hero_id))

## O nome PRÓPRIO do herói (Zarak, Gorlas...).
## ver docs/notas/data__hero_anthems.md#hero-name-of
static func hero_name_of(hero_id: String) -> String:
	return str(MatchConfig.HERO_DISPLAY_NAMES.get(hero_id, hero_id.to_upper())).to_upper()

## Caminho do nó "Ultimate" do herói (ex.: "Herois/Zarak/Ultimate") — mesmo
## esquema de track_for, sem índice porque só existe UM grito por herói.
static func ultimate_track_of(hero_id: String) -> String:
	return "Herois/%s/Ultimate" % _group_name_of(hero_id)

## ─── QUAL MÚSICA TOCA NO ULTIMATE (2026-09-10) ───
## O usuário gravou os hinos com a MESMA intro da faixa do ultimate ("tem
## aqueles 2 segundinhos iniciais igual ao ultimate track"), então qualquer
## hino pode entrar no lugar dela sem desalinhar a chegada do golpe — e a
## escolha é um TIQUE na página HINO do BUILDS (ver AnthemLoadoutRow).
##
## Vale só pro golpe do time DESTE aparelho — quem faz esse filtro é o
## chamador (HeroUltimateSystem._begin, contra game._local_build_team()): a
## escolha mora no save local e não viaja pela rede, então o ultimate do
## adversário tem que continuar com a faixa de fábrica.
static func ultimate_music_track_for(hero_id: String) -> String:
	var index := int(Progression.ultimate_music_index(hero_id))
	return ultimate_track_of(hero_id) if index < 0 else track_for(hero_id, index)

## O nome do cartão da faixa de fábrica na página HINO — ela entra na lista
## como mais um cartão (só com o tique, sem "EQUIPADO") pra dar o caminho de
## volta depois que o jogador troca a música do golpe.
const ULTIMATE_MUSIC_NAME := "MÚSICA DO ULT"

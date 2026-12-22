extends RefCounted
class_name CoreSkinCatalog
## Catálogo das skins de NÚCLEO (janela SKINS > NÚCLEO). As 4 cenas de
## scenes/nucleos/skins/ já existiam desde 2026-09-17 sem jeito de equipar;
## a janela SKINS é quem vende e equipa, e CoreGate lê a escolha do jogador
## local ao desenhar o núcleo dele (ver core_gate._skinned_scene).
##
## "padrao" = a cena por herói do CoreGateTuning (scene_<herói>); as outras
## apontam a cena fechada da skin. Mesma estrutura das cenas padrão
## (HitBox + Sombra + Arte com "idle").
## ver docs/notas/data__core_skin_catalog.md#cabecalho

const KIND := "nucleo"
const DEFAULT_ID := "padrao"
const DEFAULT_COLOR := Color("c9a8ff")

const HERO_SKINS := {
	"orc": [
		{"id": "padrao", "label": "TAMBOR", "price": 0, "color": DEFAULT_COLOR, "scene": ""},
		{"id": "bau", "label": "BAÚ", "price": 350, "color": Color("d89b62"), "scene": "res://scenes/nucleos/skins/NucleoOrcBau.tscn"},
	],
	"vampire": [
		{"id": "padrao", "label": "CÁLICE", "price": 0, "color": DEFAULT_COLOR, "scene": ""},
		{"id": "ampulheta", "label": "AMPULHETA", "price": 350, "color": Color("e0b16a"), "scene": "res://scenes/nucleos/skins/NucleoVampiroAmpulheta.tscn"},
	],
	"infernal": [
		{"id": "padrao", "label": "OVO", "price": 0, "color": DEFAULT_COLOR, "scene": ""},
		{"id": "contrato", "label": "CONTRATO", "price": 350, "color": Color("ff765b"), "scene": "res://scenes/nucleos/skins/NucleoInfernalContrato.tscn"},
	],
	"slime": [
		{"id": "padrao", "label": "NINHO", "price": 0, "color": DEFAULT_COLOR, "scene": ""},
		{"id": "gota", "label": "GOTA", "price": 350, "color": Color("7ee4b5"), "scene": "res://scenes/nucleos/skins/NucleoSlimeGota.tscn"},
	],
	# Religiosos (2026-09-22): SACRÁRIO, o relicário dourado de velas. Sem skin
	# paga ainda — a lista com um item só já aparece certa na janela.
	"religiosos": [
		{"id": "padrao", "label": "SACRÁRIO", "price": 0, "color": DEFAULT_COLOR, "scene": ""},
	],
}

static func entries(hero_id: String) -> Array:
	return HERO_SKINS.get(hero_id, [])

static func data(hero_id: String, skin_id: String) -> Dictionary:
	for entry in entries(hero_id):
		if str(entry.get("id", "")) == skin_id:
			return entry
	return {}

static func price(hero_id: String, skin_id: String) -> int:
	return int(data(hero_id, skin_id).get("price", 0))

## Cena da skin, ou "" quando é a padrão (quem resolve a padrão é o
## CoreGateTuning.scene_for, como sempre).
static func scene_path(hero_id: String, skin_id: String) -> String:
	return str(data(hero_id, skin_id).get("scene", ""))

## A cena que o jogador LOCAL equipou pra este herói (ou "" = padrão).
static func equipped_scene_path(hero_id: String) -> String:
	return scene_path(hero_id, Progression.selected_cosmetic(KIND, hero_id))

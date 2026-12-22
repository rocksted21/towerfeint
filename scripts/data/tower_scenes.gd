extends RefCounted
## tower_scenes.gd — sexto pedaço tirado do arcane_feint_match.gd
## (2026-08-21, continuação do refactor pra desinchar o arquivo gigante).
## Só DADO puro aqui — qual cena de torre cada herói/arquétipo usa, e a
## geometria fixa de fileira/lane/rótulo — nenhuma lógica mora aqui, isso
## continua todo em arcane_feint_match.gd (_tower_scene_roster_for_team,
## ver docs/notas/data__tower_scenes.md#cabecalho

const LazyArt := preload("res://scripts/data/lazy_art.gd")

## Estas quatro cenas eram os últimos `preload()` visuais deste arquivo. Como
## TowerScenes é carregado junto da cena da partida, elas traziam dependências
## antes de existir torre, prévia ou impacto. Guardar só o caminho preserva o
## fallback, mas deixa a arte entrar no instante em que é usada.
const BLUE_TOWER_SCENE_PATH := "res://scenes/torres/Torre1.tscn"
const RED_TOWER_SCENE_PATH := "res://scenes/torres/Torre2.tscn"
## Torre neutra pré-colocada (ver _sync_tower_node): o Altar do Demônio.
const NEUTRAL_TOWER_SCENE_PATH := "res://scenes/torres/torre_neutra_forja.tscn"
## Explosão de partículas de quando o escudo do Bastião pousa.
const SHIELD_IMPACT_EFFECT_SCENE_PATH := "res://scenes/Projectiles/ShieldImpactEffect.tscn"
## Célula da única torre pré-colocada que nasce sem dono (ver `towers` e
## `_choose_enemy_order`, que ainda usa o Vector2i(5, 2) solto em vez desta
## constante — não refatorado pra não mexer em código que já funcionava).
const NEUTRAL_TOWER_CELL := Vector2i(6, 2)  # centro do tabuleiro de 13 (era 5 com 11)
## As 4 torres de cada herói — uma por fileira (ver TOWER_ROW_TROOP_SLOT).
## Virou CAMINHO (e não mais preload) em 2026-09-10: com preload as 24
## torres dos 6 heróis ficavam presas na memória desde o boot (79 MB), e
## uma partida usa 8. Quem quer o conjunto pede `roster(hero_id)`.
## ver docs/notas/data__tower_scenes.md#tower-scenes
const TOWER_SCENE_PATHS := {
	"orc": {
		"melee_base": "res://scenes/torres/Torre_Orc_MeleeBase.tscn",
		"melee_especial": "res://scenes/torres/Torre_Orc_MeleeEspecial.tscn",
		"alcance": "res://scenes/torres/Torre_Orc_Alcance.tscn",
		"especial": "res://scenes/torres/Torre_Orc_Especial.tscn",
	},
	# A identidade da especial é explícita no nome da cena: o Vampire gera
	# Beholder e o Infernal gera Lich (ver MatchConfig.HERO_ROSTERS).
	"vampire": {
		"melee_base": "res://scenes/torres/Torre_Vampire_MeleeBase.tscn",
		"melee_especial": "res://scenes/torres/Torre_Vampire_MeleeEspecial.tscn",
		"alcance": "res://scenes/torres/Torre_Vampire_Alcance.tscn",
		"especial": "res://scenes/torres/Torre_Vampire_Especial.tscn",
	},
	"natureza": {
		"melee_base": "res://scenes/torres/Torre_Natureza_MeleeBase.tscn",
		"melee_especial": "res://scenes/torres/Torre_Natureza_MeleeEspecial.tscn",
		"alcance": "res://scenes/torres/Torre_Natureza_Alcance.tscn",
		"especial": "res://scenes/torres/Torre_Natureza_Especial.tscn",
	},
	"infernal": {
		"melee_base": "res://scenes/torres/Torre_Infernal_MeleeBase.tscn",
		"melee_especial": "res://scenes/torres/Torre_Infernal_MeleeEspecial.tscn",
		"alcance": "res://scenes/torres/Torre_Infernal_Alcance.tscn",
		"especial": "res://scenes/torres/Torre_Infernal_Especial.tscn",
	},
	"slime": {
		"melee_base": "res://scenes/torres/Torre_Slime_MeleeBase.tscn",
		"melee_especial": "res://scenes/torres/Torre_Slime_MeleeEspecial.tscn",
		"alcance": "res://scenes/torres/Torre_Slime_Alcance.tscn",
		"especial": "res://scenes/torres/Torre_Slime_Especial.tscn",
	},
	"reino_humano": {
		"melee_base": "res://scenes/torres/Torre_ReinoHumano_MeleeBase.tscn",
		"melee_especial": "res://scenes/torres/Torre_ReinoHumano_MeleeEspecial.tscn",
		"alcance": "res://scenes/torres/Torre_ReinoHumano_Alcance.tscn",
		"especial": "res://scenes/torres/Torre_ReinoHumano_Especial.tscn",
	},
	# Religiosos (2026-09-22): torres EMPRESTADAS do Reino Humano até as dele
	# existirem — só a arte, as tropas que saem são as do roster.
	"religiosos": {
		"melee_base": "res://scenes/torres/Torre_Religiosos_MeleeBase.tscn",
		"melee_especial": "res://scenes/torres/Torre_Religiosos_MeleeEspecial.tscn",
		"alcance": "res://scenes/torres/Torre_Religiosos_Alcance.tscn",
		"especial": "res://scenes/torres/Torre_Religiosos_Especial.tscn",
	},
}


## Fileira do tabuleiro -> qual dos 4 arquétipos aquela torre é. As fileiras
## em si já existiam (TOWER_ROWS); isso só fixa o que cada uma produz.
const TOWER_ROW_TROOP_SLOT := {
	1: "melee_base",
	2: "melee_especial",
	5: "alcance",
	6: "especial",
}
## Rótulo exibido no seletor de construção e no status da ordem — o jogador
## agora escolhe livremente qual dos 4 arquétipos construir (ver
## tower_archetypes), a fileira deixou de decidir isso sozinha.
const TOWER_SLOT_LABELS := {
	"melee_base": "RAPIDA",
	"melee_especial": "AREA",
	"alcance": "DISTANCIA",
	"mina": "MINA",
	"especial": "ESPECIAL",
}


## A ESPECIAL DO VAMPIRO tem duas peças (2026-09-21): a Banheira de Sangue e o
## Olho do Beholder, que ela substituiu. Quem escolhe é a chave `enabled` do
## mesmo .tres que a regra lê — sem isto dava pra ligar a regra da banheira e
## continuar vendo o olho na tela.
## ver docs/notas/towers__vampire_blood_tub.md#cena
const BLOOD_TUB_TUNING: VampireBloodTubTuning = preload("res://tuning/vampire_blood_tub_tuning.tres")
const VAMPIRE_BLOOD_TUB_SCENE_PATH := "res://scenes/torres/Torre_Vampire_Banheira.tscn"

## MINA DE OURO (10-02): a mesma cena pra todo herói (arte provisória do pacote de tesouro).
const MINE_SCENE_PATH := "res://scenes/torres/Torre_Mina.tscn"

static func _path_for(hero_id: String, slot: String, paths: Dictionary) -> String:
	if slot == "mina":
		return MINE_SCENE_PATH
	if hero_id == "vampire" and slot == "especial" and BLOOD_TUB_TUNING.enabled:
		return VAMPIRE_BLOOD_TUB_SCENE_PATH
	return str(paths.get(slot, ""))


## As 4 cenas de torre de UM herói, carregadas na hora. Herói sem conjunto
## próprio cai no Orc (silhueta, não crasha nem some) — mesmo fallback que
## `_tower_scene_roster_for_team` já fazia com o dicionário cru.
## ver docs/notas/data__tower_scenes.md#roster
static func roster(hero_id: String) -> Dictionary:
	var paths: Dictionary = TOWER_SCENE_PATHS.get(hero_id, TOWER_SCENE_PATHS["orc"])
	var out := {}
	for slot in paths:
		out[slot] = LazyArt.scene(_path_for(hero_id, str(slot), paths))
	return out

## Resolve only the archetype that is about to be previewed/created.  Keeping
## this separate from roster() avoids loading the other three tower scenes
## when the first tower is built.
static func scene_for(hero_id: String, slot: String) -> PackedScene:
	var paths: Dictionary = TOWER_SCENE_PATHS.get(hero_id, TOWER_SCENE_PATHS["orc"])
	var path := _path_for(hero_id, slot, paths)
	if path.is_empty():
		return null
	return LazyArt.scene(path)


static func fallback_blue_scene() -> PackedScene:
	return LazyArt.scene(BLUE_TOWER_SCENE_PATH)


static func fallback_red_scene() -> PackedScene:
	return LazyArt.scene(RED_TOWER_SCENE_PATH)


static func neutral_scene() -> PackedScene:
	return LazyArt.scene(NEUTRAL_TOWER_SCENE_PATH)


static func shield_impact_scene() -> PackedScene:
	return LazyArt.scene(SHIELD_IMPACT_EFFECT_SCENE_PATH)

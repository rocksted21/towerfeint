extends RefCounted
class_name HeroSkinCatalog
## Catálogo das skins de HERÓI (janela SKINS > HERÓI). Hoje só a padrão de
## cada um — a arte vem do PixelLab (ver project_herois_pixellab) e entra
## aqui como mais um item da lista.
##
## Uma skin = um `art` no MESMO formato de HeroAvatarArt.HERO_AVATAR_ART
## (caminhos idle/walk/attack/death/victory/stun + frame_size + frames), pra
## HeroSpritePreview desenhar a skin com o mesmo código que desenha o herói.
## "padrao" tem `art` vazio = usa a tabela do herói.
##
## Exemplo de item novo:
##   {"id": "gorlas_gelo", "label": "GELO", "price": 900, "color": Color("9be4ff"),
##    "art": {"idle": "res://scenes/herois/Orc/skins/gelo/orc_idle.png", ...,
##            "frame_size": 68, "frames": {"idle": 8, "walk": 8, ...}}}
##
## A partida lê a equipada por HeroAvatarArt._skins (apply_equipped).
## ver docs/notas/data__hero_skin_catalog.md#cabecalho

const HeroAvatarArt := preload("res://scripts/data/hero_avatar_art.gd")
const KIND := "heroi"
const DEFAULT_ID := "padrao"
const DEFAULT_COLOR := Color("c9a8ff")

const HERO_SKINS := {
	"orc": [
		{"id": "padrao", "label": "PADRÃO", "price": 0, "color": DEFAULT_COLOR, "art": {}},
		{"id": "chefe_de_guerra", "label": "CHEFE", "price": 900, "color": Color("e8e0cd"),
		 "art": {"idle": "res://scenes/herois/Orc/skins/chefe_de_guerra/orc_idle.png",
			"walk": "res://scenes/herois/Orc/skins/chefe_de_guerra/orc_walk.png",
			"attack": "res://scenes/herois/Orc/skins/chefe_de_guerra/orc_attack.png",
			"death": "res://scenes/herois/Orc/skins/chefe_de_guerra/orc_death.png",
			"victory": "res://scenes/herois/Orc/skins/chefe_de_guerra/orc_victory.png",
			"stun": "res://scenes/herois/Orc/skins/chefe_de_guerra/orc_stun.png",
			"frame_size": 68, "stun_loop_from": 4,
			"frames": {"idle": 8, "walk": 8, "attack": 9, "death": 9, "victory": 8, "stun": 8}}},
		{"id": "ferreiro", "label": "FERREIRO", "price": 900, "color": Color("3aa7a0"),
		 "art": {"idle": "res://scenes/herois/Orc/skins/ferreiro/orc_idle.png",
			"walk": "res://scenes/herois/Orc/skins/ferreiro/orc_walk.png",
			"attack": "res://scenes/herois/Orc/skins/ferreiro/orc_attack.png",
			"death": "res://scenes/herois/Orc/skins/ferreiro/orc_death.png",
			"victory": "res://scenes/herois/Orc/skins/ferreiro/orc_victory.png",
			"stun": "res://scenes/herois/Orc/skins/ferreiro/orc_stun.png",
			"frame_size": 68, "stun_loop_from": 4,
			"frames": {"idle": 8, "walk": 8, "attack": 9, "death": 9, "victory": 9, "stun": 9}}},
		{"id": "pantano", "label": "PÂNTANO", "price": 900, "color": Color("7fd43a"),
		 "art": {"idle": "res://scenes/herois/Orc/skins/pantano/orc_idle.png",
			"walk": "res://scenes/herois/Orc/skins/pantano/orc_walk.png",
			"attack": "res://scenes/herois/Orc/skins/pantano/orc_attack.png",
			"death": "res://scenes/herois/Orc/skins/pantano/orc_death.png",
			"victory": "res://scenes/herois/Orc/skins/pantano/orc_victory.png",
			"stun": "res://scenes/herois/Orc/skins/pantano/orc_stun.png",
			"frame_size": 68, "stun_loop_from": 4,
			"frames": {"idle": 8, "walk": 8, "attack": 9, "death": 9, "victory": 9, "stun": 9}}},
	],
	"vampire": [
		{"id": "padrao", "label": "PADRÃO", "price": 0, "color": DEFAULT_COLOR, "art": {}},
		{"id": "condessa", "label": "CONDESSA", "price": 900, "color": Color("f3e6c0"),
		 "art": {"idle": "res://scenes/herois/Vampire/skins/condessa/vampire_idle.png",
			"walk": "res://scenes/herois/Vampire/skins/condessa/vampire_walk.png",
			"attack": "res://scenes/herois/Vampire/skins/condessa/vampire_attack.png",
			"death": "res://scenes/herois/Vampire/skins/condessa/vampire_death.png",
			"victory": "res://scenes/herois/Vampire/skins/condessa/vampire_victory.png",
			"stun": "res://scenes/herois/Vampire/skins/condessa/vampire_stun.png",
			"frame_size": 64, "stun_loop_from": 4,
			"frames": {"idle": 8, "walk": 11, "attack": 9, "death": 9, "victory": 8, "stun": 8}}},
		{"id": "morcego", "label": "MORCEGO", "price": 900, "color": Color("8a5fb0"),
		 "art": {"idle": "res://scenes/herois/Vampire/skins/morcego/vampire_idle.png",
			"walk": "res://scenes/herois/Vampire/skins/morcego/vampire_walk.png",
			"attack": "res://scenes/herois/Vampire/skins/morcego/vampire_attack.png",
			"death": "res://scenes/herois/Vampire/skins/morcego/vampire_death.png",
			"victory": "res://scenes/herois/Vampire/skins/morcego/vampire_victory.png",
			"stun": "res://scenes/herois/Vampire/skins/morcego/vampire_stun.png",
			"frame_size": 64, "stun_loop_from": 4,
			"frames": {"idle": 8, "walk": 11, "attack": 9, "death": 9, "victory": 9, "stun": 9}}},
		{"id": "cacadora", "label": "CAÇADORA", "price": 900, "color": Color("d2a24c"),
		 "art": {"idle": "res://scenes/herois/Vampire/skins/cacadora/vampire_idle.png",
			"walk": "res://scenes/herois/Vampire/skins/cacadora/vampire_walk.png",
			"attack": "res://scenes/herois/Vampire/skins/cacadora/vampire_attack.png",
			"death": "res://scenes/herois/Vampire/skins/cacadora/vampire_death.png",
			"victory": "res://scenes/herois/Vampire/skins/cacadora/vampire_victory.png",
			"stun": "res://scenes/herois/Vampire/skins/cacadora/vampire_stun.png",
			"frame_size": 64, "stun_loop_from": 4,
			"frames": {"idle": 8, "walk": 11, "attack": 9, "death": 9, "victory": 9, "stun": 9}}},
	],
	"infernal": [
		{"id": "padrao", "label": "PADRÃO", "price": 0, "color": DEFAULT_COLOR, "art": {}},
		{"id": "gelo_negro", "label": "GELO", "price": 900, "color": Color("9be4ff"),
		 "art": {"idle": "res://scenes/herois/Infernal/skins/gelo_negro/infernal_idle.png",
			"walk": "res://scenes/herois/Infernal/skins/gelo_negro/infernal_walk.png",
			"attack": "res://scenes/herois/Infernal/skins/gelo_negro/infernal_attack.png",
			"death": "res://scenes/herois/Infernal/skins/gelo_negro/infernal_death.png",
			"victory": "res://scenes/herois/Infernal/skins/gelo_negro/infernal_victory.png",
			"stun": "res://scenes/herois/Infernal/skins/gelo_negro/infernal_stun.png",
			"frame_size": 68, "frames": {"idle": 8, "walk": 8, "attack": 9, "death": 9, "victory": 8, "stun": 9}}},
		{"id": "cinzas", "label": "CINZAS", "price": 900, "color": Color("e07a3c"),
		 "art": {"idle": "res://scenes/herois/Infernal/skins/cinzas/infernal_idle.png",
			"walk": "res://scenes/herois/Infernal/skins/cinzas/infernal_walk.png",
			"attack": "res://scenes/herois/Infernal/skins/cinzas/infernal_attack.png",
			"death": "res://scenes/herois/Infernal/skins/cinzas/infernal_death.png",
			"victory": "res://scenes/herois/Infernal/skins/cinzas/infernal_victory.png",
			"stun": "res://scenes/herois/Infernal/skins/cinzas/infernal_stun.png",
			"frame_size": 68, "frames": {"idle": 8, "walk": 8, "attack": 9, "death": 9, "victory": 8, "stun": 9}}},
		{"id": "obsidiana", "label": "OBSIDIANA", "price": 900, "color": Color("f2c14b"),
		 "art": {"idle": "res://scenes/herois/Infernal/skins/obsidiana/infernal_idle.png",
			"walk": "res://scenes/herois/Infernal/skins/obsidiana/infernal_walk.png",
			"attack": "res://scenes/herois/Infernal/skins/obsidiana/infernal_attack.png",
			"death": "res://scenes/herois/Infernal/skins/obsidiana/infernal_death.png",
			"victory": "res://scenes/herois/Infernal/skins/obsidiana/infernal_victory.png",
			"stun": "res://scenes/herois/Infernal/skins/obsidiana/infernal_stun.png",
			"frame_size": 68, "frames": {"idle": 8, "walk": 8, "attack": 9, "death": 9, "victory": 8, "stun": 9}}},
	],
	"slime": [
		{"id": "padrao", "label": "PADRÃO", "price": 0, "color": DEFAULT_COLOR, "art": {}},
		{"id": "mel", "label": "MEL", "price": 900, "color": Color("f2a83b"),
		 "art": {"idle": "res://scenes/herois/slime/skins/mel/slime_idle.png",
			"walk": "res://scenes/herois/slime/skins/mel/slime_walk.png",
			"attack": "res://scenes/herois/slime/skins/mel/slime_attack.png",
			"death": "res://scenes/herois/slime/skins/mel/slime_attack.png",
			"victory": "res://scenes/herois/slime/skins/mel/slime_victory.png",
			"stun": "res://scenes/herois/slime/skins/mel/slime_stun.png",
			"frame_size": 56, "stun_loop_from": 2,
			"frames": {"idle": 8, "walk": 8, "attack": 9, "death": 9, "victory": 9, "stun": 7}}},
		{"id": "lava", "label": "LAVA", "price": 900, "color": Color("ff7a1a"),
		 "art": {"idle": "res://scenes/herois/slime/skins/lava/slime_idle.png",
			"walk": "res://scenes/herois/slime/skins/lava/slime_walk.png",
			"attack": "res://scenes/herois/slime/skins/lava/slime_attack.png",
			"death": "res://scenes/herois/slime/skins/lava/slime_attack.png",
			"victory": "res://scenes/herois/slime/skins/lava/slime_victory.png",
			"stun": "res://scenes/herois/slime/skins/lava/slime_stun.png",
			"frame_size": 56, "stun_loop_from": 2,
			"frames": {"idle": 8, "walk": 8, "attack": 9, "death": 9, "victory": 9, "stun": 8}}},
		{"id": "cristal", "label": "CRISTAL", "price": 900, "color": Color("6ec7ff"),
		 "art": {"idle": "res://scenes/herois/slime/skins/cristal/slime_idle.png",
			"walk": "res://scenes/herois/slime/skins/cristal/slime_walk.png",
			"attack": "res://scenes/herois/slime/skins/cristal/slime_attack.png",
			"death": "res://scenes/herois/slime/skins/cristal/slime_attack.png",
			"victory": "res://scenes/herois/slime/skins/cristal/slime_victory.png",
			"stun": "res://scenes/herois/slime/skins/cristal/slime_stun.png",
			"frame_size": 56, "stun_loop_from": 2,
			"frames": {"idle": 8, "walk": 8, "attack": 9, "death": 9, "victory": 9, "stun": 8}}},
	],
	# Vossan (2026-10-04): ELIORA, a freira do sino (PixelLab 298cf54f, personagem próprio).
	"religiosos": [
		{"id": "padrao", "label": "PADRÃO", "price": 0, "color": DEFAULT_COLOR, "art": {}},
		{"id": "eliora", "label": "ELIORA", "price": 900, "color": Color("6f8fd8"),
		 "art": {"idle": "res://scenes/herois/Religiosos/skins/eliora/religiosos_idle.png",
			"walk": "res://scenes/herois/Religiosos/skins/eliora/religiosos_walk.png",
			"attack": "res://scenes/herois/Religiosos/skins/eliora/religiosos_attack.png",
			"death": "res://scenes/herois/Religiosos/skins/eliora/religiosos_death.png",
			"victory": "res://scenes/herois/Religiosos/skins/eliora/religiosos_victory.png",
			"frame_size": 68,
			"frames": {"idle": 8, "walk": 8, "attack": 9, "death": 9, "victory": 9}}},
	],
	# ALDRAN (2026-10-04): VELHO REI de manto vermelho (PixelLab aeb1e5e1).
	"reino_humano": [
		{"id": "padrao", "label": "PADRÃO", "price": 0, "color": DEFAULT_COLOR, "art": {}},
		{"id": "velho_rei", "label": "VELHO REI", "price": 900, "color": Color("b8323a"),
		 "art": {"idle": "res://scenes/herois/ReinoHumano/skins/velho_rei/reino_humano_idle.png",
			"walk": "res://scenes/herois/ReinoHumano/skins/velho_rei/reino_humano_walk.png",
			"attack": "res://scenes/herois/ReinoHumano/skins/velho_rei/reino_humano_attack.png",
			"death": "res://scenes/herois/ReinoHumano/skins/velho_rei/reino_humano_death.png",
			"victory": "res://scenes/herois/ReinoHumano/skins/velho_rei/reino_humano_victory.png",
			"frame_size": 68,
			"frames": {"idle": 8, "walk": 8, "attack": 9, "death": 9, "victory": 9}}},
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

## A tabela de arte da skin (vazia = a do herói, em HeroAvatarArt).
static func art(hero_id: String, skin_id: String) -> Dictionary:
	return data(hero_id, skin_id).get("art", {})

## Liga a skin EQUIPADA de cada herói em HeroAvatarArt (card, janela e
## partida leem de lá). Chamado ao abrir a tela de herói, ao fechar a janela
## SKINS e no nascimento da partida.
static func apply_equipped() -> void:
	for hero_id in HERO_SKINS:
		HeroAvatarArt.set_skin(str(hero_id), art(str(hero_id), Progression.selected_cosmetic(KIND, str(hero_id))))

## Partida: a skin do herói deste aparelho e, no online, a que o rival equipou
## (NetManager.remote_skin_for). Espelho: vale a minha. A tela de herói religa todas.
static func apply_for_match(local_hero: String) -> void:
	for hero_id in HERO_SKINS:
		var id := str(hero_id)
		var skin_id := ""
		if id == local_hero:
			skin_id = Progression.selected_cosmetic(KIND, id)
		elif MatchConfig.online_active:
			skin_id = NetManager.remote_skin_for(id)
		HeroAvatarArt.set_skin(id, art(id, skin_id))

extends RefCounted
## troop_art.gd — segundo pedaço tirado do arcane_feint_match.gd
## (2026-08-21, continuação do refactor pra desinchar o arquivo gigante).
## Só DADO puro aqui — texturas do avatar de herói e cenas de corpo de
## tropa — nenhuma lógica de desenho/combate. arcane_feint_match.gd
## referencia isto com o MESMO nome de sempre (ex.:
## ver docs/notas/data__troop_art.md#cabecalho

const LazyArt := preload("res://scripts/data/lazy_art.gd")

## Spritesheet do avatar (o boneco que anda no tabuleiro) por alias de render.
## Virou CAMINHO em 2026-09-10 pelo mesmo motivo das cenas de tropa: preload
## em const prendia a arte dos 9 aliases desde o boot. Quem quer a textura
## pede `sheet()`, que carrega na hora via LazyArt.
## ver docs/notas/data__troop_art.md#hero-sheet-paths
const HERO_SHEET_PATHS := {
	"orc": {"idle": "res://tilesets/enemys/orc-game-character-pixel-art/PNG/Orc1/With_shadow/orc1_idle_with_shadow.png", "walk": "res://tilesets/enemys/orc-game-character-pixel-art/PNG/Orc1/With_shadow/orc1_walk_with_shadow.png", "attack": "res://tilesets/enemys/orc-game-character-pixel-art/PNG/Orc1/With_shadow/orc1_attack_with_shadow.png", "death": "res://tilesets/enemys/orc-game-character-pixel-art/PNG/Orc1/With_shadow/orc1_death_with_shadow.png"},
	"vampire": {"idle": "res://tilesets/enemys/vampire-4-direction-pixel-character-sprite-pack/PNG/Vampires1/Idle/Vampires1_Idle_full.png", "walk": "res://tilesets/enemys/vampire-4-direction-pixel-character-sprite-pack/PNG/Vampires1/Walk/Vampires1_Walk_full.png", "attack": "res://tilesets/enemys/vampire-4-direction-pixel-character-sprite-pack/PNG/Vampires1/Attack/Vampires1_Attack_full.png", "death": "res://tilesets/enemys/vampire-4-direction-pixel-character-sprite-pack/PNG/Vampires1/Death/Vampires1_Death_full.png"},
	"skeleton": {"idle": "res://tilesets/enemys/skeletons-character-sprite-pack/PNG/Skeleton1/Idle/Skeleton1_Idle_full.png", "walk": "res://tilesets/enemys/skeletons-character-sprite-pack/PNG/Skeleton1/Walk/Skeleton1_Walk_full.png", "attack": "res://tilesets/enemys/skeletons-character-sprite-pack/PNG/Skeleton1/Attack/Skeleton1_Attack_full.png", "death": "res://tilesets/enemys/skeletons-character-sprite-pack/PNG/Skeleton1/Death/Skeleton1_Death_full.png"},
	"beholder": {"idle": "res://tilesets/enemys/beholder-monsters-top-down-pixel-art-sprites/PNG/Beholder1/Idle/Beholder1_Idle_full.png", "walk": "res://tilesets/enemys/beholder-monsters-top-down-pixel-art-sprites/PNG/Beholder1/Walk/Beholder1_Walk_full.png", "attack": "res://tilesets/enemys/beholder-monsters-top-down-pixel-art-sprites/PNG/Beholder1/Attack/Beholder1_Attack_full.png", "death": "res://tilesets/enemys/beholder-monsters-top-down-pixel-art-sprites/PNG/Beholder1/Death/Beholder1_Death_full.png"},
	"swordsman": {"idle": "res://tilesets/chars/swordsman-1-3-level-pixel-top-down-sprite-character/PNG/Swordsman_lvl1/With_shadow/Swordsman_lvl1_Idle_with_shadow.png", "walk": "res://tilesets/chars/swordsman-1-3-level-pixel-top-down-sprite-character/PNG/Swordsman_lvl1/With_shadow/Swordsman_lvl1_Walk_with_shadow.png", "attack": "res://tilesets/chars/swordsman-1-3-level-pixel-top-down-sprite-character/PNG/Swordsman_lvl1/With_shadow/Swordsman_lvl1_attack_with_shadow.png", "death": "res://tilesets/chars/swordsman-1-3-level-pixel-top-down-sprite-character/PNG/Swordsman_lvl1/With_shadow/Swordsman_lvl1_Death_with_shadow.png"},
	"natureza": {"idle": "res://tilesets/enemys/ent-character-sprites/PNG/Ent1/Idle/Ent1_Idle_full.png", "walk": "res://tilesets/enemys/ent-character-sprites/PNG/Ent1/Walk/Ent1_Walk_full.png", "attack": "res://tilesets/enemys/ent-character-sprites/PNG/Ent1/Attack/Ent1_Attack_full.png", "death": "res://tilesets/enemys/ent-character-sprites/PNG/Ent1/Death/Ent1_Death_full.png"},
	"infernal": {"idle": "res://tilesets/enemys/demons-4-direction-pixel-character-sprite-pack/PNG/Demon1/Idle/Demon1_Idle.png", "walk": "res://tilesets/enemys/demons-4-direction-pixel-character-sprite-pack/PNG/Demon1/Walk/Demon1_Walk.png", "attack": "res://tilesets/enemys/demons-4-direction-pixel-character-sprite-pack/PNG/Demon1/Attack/Demon1_Attack.png", "death": "res://tilesets/enemys/demons-4-direction-pixel-character-sprite-pack/PNG/Demon1/Death/Demon1_Death.png"},
	"slime": {"idle": "res://tilesets/enemys/slime-padrao/PNG/Slime1/Idle/Slime1_Idle_full.png", "walk": "res://tilesets/enemys/slime-padrao/PNG/Slime1/Walk/Slime1_Walk_full.png", "attack": "res://tilesets/enemys/slime-padrao/PNG/Slime1/Attack/Slime1_Attack_full.png", "death": "res://tilesets/enemys/slime-padrao/PNG/Slime1/Death/Slime1_Death_full.png"},
	"reino_humano": {"idle": "res://scenes/herois/ReinoHumano/sprites/reino_humano_idle.png", "walk": "res://scenes/herois/ReinoHumano/sprites/reino_humano_walk.png", "attack": "res://scenes/herois/ReinoHumano/sprites/reino_humano_attack.png", "death": "res://scenes/herois/ReinoHumano/sprites/reino_humano_death.png"},
	"religiosos": {"idle": "res://scenes/herois/Religiosos/sprites/religiosos_idle.png", "walk": "res://scenes/herois/Religiosos/sprites/religiosos_walk.png", "attack": "res://scenes/herois/Religiosos/sprites/religiosos_attack.png", "death": "res://scenes/herois/Religiosos/sprites/religiosos_death.png"},
}

## Tipo (render_as, ver _troop_render_alias em arcane_feint_match.gd) -> CAMINHO
## da cena. Virou caminho (e não mais preload) em 2026-09-10: com preload as 26
## tropas de TODOS os heróis ficavam presas na memória desde o boot — 226 MB de
## textura que o navegador do celular não tem. Agora carrega na hora que a
## tropa entra em cena, via LazyArt, e some no fim da partida.
## ver docs/notas/data__troop_art.md#troop-type-body-scenes
const BEHOLDER_CONFIG_SCENE_PATH := "res://scenes/herois/Beholder/Beholder.tscn"
const ESQUELETO_SCENE_PATH := "res://scenes/Tropas/Esqueleto/Esqueleto.tscn"
const ESPADACHIM_SCENE_PATH := "res://scenes/Tropas/Espadachim/Espadachim1.tscn"
## Corpo genérico de fallback — só entra se o tipo não tiver cena própria em
## TROOP_TYPE_BODY_PATHS (hoje, todo tipo tem; isso fica como rede de
## segurança pra um tipo novo que apareça em TROOP_TYPES sem cena ainda).
const TROOP_BODY_PATHS := {
	"skeleton": ESQUELETO_SCENE_PATH,
	"swordsman": ESPADACHIM_SCENE_PATH,
	"beholder": BEHOLDER_CONFIG_SCENE_PATH,
	"arcane_beholder": BEHOLDER_CONFIG_SCENE_PATH,
}
## Uma cena por tropa, cada uma com 3 níveis de arte dentro (animações
## de nível 1/2/3 no mesmo AnimatedSprite2D).
const TROOP_TYPE_BODY_PATHS := {
	"orc_grunt": "res://scenes/Tropas/OrcGrunt/OrcGrunt.tscn",
	"orc_berserker": "res://scenes/Tropas/OrcBerserker/OrcBerserker.tscn",
	"orc_hunter": "res://scenes/Tropas/OrcHunter/OrcHunter.tscn",
	"stone_gnoll": "res://scenes/Tropas/StoneGnoll/StoneGnoll.tscn",
	"zombie": "res://scenes/Tropas/Zombie/Zombie.tscn",
	"ghost": "res://scenes/Tropas/Ghost/Ghost.tscn",
	"vampire": "res://scenes/Tropas/Vampire/Vampire.tscn",
	# Decapitação do Vampiro (2026-08-31): a cabeça-drone e o corpo sem cabeça
	# são a MESMA cena, só forçadas em head_*_lvl3 / body_*_lvl3 (ver
	# _update_troop_visual_node em troop_visuals.gd).
	"vampire_head": "res://scenes/Tropas/Vampire/Vampire.tscn",
	"vampire_body": "res://scenes/Tropas/Vampire/Vampire.tscn",
	"lich": "res://scenes/Tropas/Lich/Lich.tscn",
	"beholder_vampire": "res://scenes/Tropas/Beholder/Beholder.tscn",
	# --- Natureza / Pântano ---
	"ent": "res://scenes/Tropas/Ent/Ent.tscn",
	"lizardman": "res://scenes/Tropas/Lizardman/Lizardman.tscn",
	"plant": "res://scenes/Tropas/Plant/Plant.tscn",
	"mushroom": "res://scenes/Tropas/Mushroom/Mushroom.tscn",
	# --- Infernal / Amaldiçoado ---
	"demon": "res://scenes/Tropas/Demon/Demon.tscn",
	"skeleton_cursed": "res://scenes/Tropas/OssosAmaldicoados/OssosAmaldicoados.tscn",
	"imp": "res://scenes/Tropas/Imp/Imp.tscn",
	# --- Slime ---
	"slime_padrao": "res://scenes/Tropas/SlimePadrao/SlimePadrao.tscn",
	"slime_cria": "res://scenes/Tropas/SlimeCria/SlimeCria.tscn",
	"slime_melee_elite": "res://scenes/Tropas/SlimeMeleeElite/SlimeMeleeElite.tscn",
	"slime_ranged": "res://scenes/Tropas/SlimeRanged/SlimeRanged.tscn",
	"slime_boss": "res://scenes/Tropas/SlimeBoss/SlimeBoss.tscn",
	# --- Reino Humano ---
	"swordsman_1_3": "res://scenes/Tropas/Swordsman1a3/Swordsman1a3.tscn",
	"swordsman_4_6": "res://scenes/Tropas/Swordsman4a6/Swordsman4a6.tscn",
	"rat": "res://scenes/Tropas/Rat/Rat.tscn",
	"swordsman_7_9": "res://scenes/Tropas/Swordsman7a9/Swordsman7a9.tscn",
	# --- Religiosos (geradas por tools/monta_tropas_religiosos.py) ---
	"monge": "res://scenes/Tropas/Monge/Monge.tscn",
	"cultista": "res://scenes/Tropas/Cultista/Cultista.tscn",
	"padre": "res://scenes/Tropas/Padre/Padre.tscn",
	"lider_religioso": "res://scenes/Tropas/LiderReligioso/LiderReligioso.tscn",
}


## Cena do corpo da tropa, carregada na primeira vez que esse tipo aparece.
## `alias` é o _troop_render_alias do tipo (rede de segurança pra tipo novo).
## ver docs/notas/data__troop_art.md#body-scene
static func body_scene(troop_type: String, alias: String = "") -> PackedScene:
	var path: String = TROOP_TYPE_BODY_PATHS.get(troop_type, TROOP_BODY_PATHS.get(alias, ""))
	return LazyArt.scene(path)


## O Beholder de configuração (ver troop_beholder.gd) — mesma cena das tropas
## beholder, então normalmente já está carregada quando isto é chamado.
static func beholder_config_scene() -> PackedScene:
	return LazyArt.scene(BEHOLDER_CONFIG_SCENE_PATH)


## Textura do avatar pra esse alias/animação. Alias desconhecido cai no
## esqueleto — era o `_:` do match antigo em render_primitives.gd.
## ver docs/notas/data__troop_art.md#sheet
static func sheet(alias: String, animation: String) -> Texture2D:
	var conjunto: Dictionary = HERO_SHEET_PATHS.get(alias, HERO_SHEET_PATHS["skeleton"])
	return LazyArt.texture(str(conjunto.get(animation, conjunto["idle"])))

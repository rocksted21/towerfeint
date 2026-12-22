extends RefCounted
## hero_avatar_art.gd — oitavo pedaço tirado do arcane_feint_match.gd
## (2026-08-21, continuação do refactor pra desinchar o arquivo gigante).
## Só DADO puro aqui — quais heróis usam a arte espelhada do Espadachim, e
## a tabela de avatar (textura + contagem de frame) dos 4 heróis novos do
## Rascunho A. Nenhuma lógica de desenho mora aqui, isso continua todo em
## ver docs/notas/data__hero_avatar_art.md#cabecalho

const LazyArt := preload("res://scripts/data/lazy_art.gd")

## A arte lateral do Espadachim (usada no fallback "swordsman" e nas 3 tropas do Reino…
## ver docs/notas/data__hero_avatar_art.md#swordsman-art-types
const SWORDSMAN_ART_TYPES := ["swordsman", "swordsman_1_3", "swordsman_4_6", "swordsman_7_9"]

## POSE DE VITÓRIA (2026-09-04): "victory" é uma animação de UMA direção só (sul)…
## As chaves de animação guardam CAMINHO, não Texture2D (2026-09-10): preload
## em const prendia os 6 heróis desde o boot. `frame_size`/`frames` seguem
## iguais; quem quer a textura chama `sheet()`.
## ver docs/notas/data__hero_avatar_art.md#hero-avatar-art
const HERO_AVATAR_ART := {
	# Guardiã-Cogumelo (2026-09-30): PixelLab 5da78385, v3 48px, SEM contorno e na paleta-mestra.
	# ver docs/notas/data__hero_avatar_art.md#natureza
	"natureza": {"idle": "res://scenes/herois/Natureza/sprites/natureza_idle.png", "walk": "res://scenes/herois/Natureza/sprites/natureza_walk.png", "attack": "res://scenes/herois/Natureza/sprites/natureza_attack.png", "death": "res://scenes/herois/Natureza/sprites/natureza_death.png", "victory": "res://scenes/herois/Natureza/sprites/natureza_victory.png", "frame_size": 68, "frames": {"idle": 8, "walk": 8, "attack": 9, "death": 7, "victory": 9}},
	# Zarak — herói infernal, arte própria (PixelLab, 8 direções).
	# ver docs/notas/data__hero_avatar_art.md#bloco-4
	"infernal": {"idle": "res://scenes/herois/Infernal/sprites/infernal_idle.png", "walk": "res://scenes/herois/Infernal/sprites/infernal_walk.png", "attack": "res://scenes/herois/Infernal/sprites/infernal_attack.png", "build": "res://scenes/herois/Infernal/sprites/infernal_build.png", "build_intro": 5, "charge_frames": {"down": [3, 5], "up": [2, 4], "side": [4, 6]}, "death": "res://scenes/herois/Infernal/sprites/infernal_death.png", "victory": "res://scenes/herois/Infernal/sprites/infernal_victory.png", "stun": "res://scenes/herois/Infernal/sprites/infernal_stun.png", "guard": "res://scenes/herois/Infernal/sprites/infernal_guard.png", "guard_contact": 4, "charge_intro": "res://scenes/herois/Infernal/sprites/infernal_corrente_intro.png", "charge_hold": "res://scenes/herois/Infernal/sprites/infernal_corrente_hold.png", "charge_release": "res://scenes/herois/Infernal/sprites/infernal_corrente_release.png", "charge_release_contact": 4, "charge_projectile": "res://scenes/herois/Infernal/sprites/infernal_corrente_proj.png", "charge_projectile_angle": -0.6, "frame_size": 68, "frames": {"idle": 8, "walk": 8, "attack": 9, "build": 13, "death": 9, "stun": 9, "victory": 8, "guard": 7, "charge_intro": 9, "charge_hold": 9, "charge_release": 7}},
	# Slime — arte própria (PixelLab, 8 direções), gerada de GIF por…
	# ver docs/notas/data__hero_avatar_art.md#bloco-5
	"slime": {"idle": "res://scenes/herois/slime/sprites/slime_idle.png", "walk": "res://scenes/herois/slime/sprites/slime_walk.png", "attack": "res://scenes/herois/slime/sprites/slime_attack.png", "build": "res://scenes/herois/slime/sprites/slime_build.png", "build_intro": 5, "death": "res://scenes/herois/slime/sprites/slime_attack.png", "victory": "res://scenes/herois/slime/sprites/slime_victory.png", "guard": "res://scenes/herois/slime/sprites/slime_guard.png", "guard_contact": 4, "charge_intro": "res://scenes/herois/slime/sprites/slime_bolhao_intro.png", "charge_hold": "res://scenes/herois/slime/sprites/slime_bolhao_hold.png", "charge_release": "res://scenes/herois/slime/sprites/slime_bolhao_release.png", "charge_release_contact": 4, "charge_projectile": "res://scenes/herois/slime/sprites/slime_bolhao_proj.png", "frame_size": 56, "frames": {"idle": 8, "walk": 8, "attack": 9, "build": 13, "death": 9, "victory": 9, "guard": 7, "charge_intro": 9, "charge_hold": 9, "charge_release": 7}},
	# ALDRAN (2026-10-05): PixelLab 3f529a2c ("ALDRAN D2 espada no ombro"); antes 82dcd1fe. v3 48 +
	# animações v3, célula 68, ordem padrão de linha (sul/norte/lado). Antes era o
	# Espadachim nv1 do pack (provisório).
	"reino_humano": {"idle": "res://scenes/herois/ReinoHumano/sprites/reino_humano_idle.png", "walk": "res://scenes/herois/ReinoHumano/sprites/reino_humano_walk.png", "attack": "res://scenes/herois/ReinoHumano/sprites/reino_humano_attack.png", "death": "res://scenes/herois/ReinoHumano/sprites/reino_humano_death.png", "victory": "res://scenes/herois/ReinoHumano/sprites/reino_humano_victory.png", "frame_size": 68, "frames": {"idle": 8, "walk": 8, "attack": 9, "death": 9, "victory": 9}},
	# Vossan — refeito no padrão do Gorlas (2026-10-04): PixelLab e3a8d459
	# ("VOSSAN B imponente"), v3 48 + animações v3, célula 68.
	# ver docs/notas/data__hero_avatar_art.md#religiosos-frame-size
	"religiosos": {"idle": "res://scenes/herois/Religiosos/sprites/religiosos_idle.png", "walk": "res://scenes/herois/Religiosos/sprites/religiosos_walk.png", "attack": "res://scenes/herois/Religiosos/sprites/religiosos_attack.png", "death": "res://scenes/herois/Religiosos/sprites/religiosos_death.png", "victory": "res://scenes/herois/Religiosos/sprites/religiosos_victory.png", "frame_size": 68, "frames": {"idle": 8, "walk": 8, "attack": 9, "death": 9, "victory": 9}},
	# Gorlas — herói orc, arte própria (PixelLab, 8 direções).
	# ver docs/notas/data__hero_avatar_art.md#bloco-6
	"orc": {"idle": "res://scenes/herois/Orc/spritesnovos/orc_idle.png", "walk": "res://scenes/herois/Orc/spritesnovos/orc_walk.png", "attack": "res://scenes/herois/Orc/spritesnovos/orc_attack.png", "build": "res://scenes/herois/Orc/spritesnovos/orc_build.png", "build_intro": 5, "death": "res://scenes/herois/Orc/spritesnovos/orc_death.png", "victory": "res://scenes/herois/Orc/spritesnovos/orc_victory.png", "stun": "res://scenes/herois/Orc/spritesnovos/orc_stun.png", "guard": "res://scenes/herois/Orc/spritesnovos/orc_guard.png", "guard_contact": 5, "charge_intro": "res://scenes/herois/Orc/spritesnovos/orc_terremoto_intro.png", "charge_hold": "res://scenes/herois/Orc/spritesnovos/orc_terremoto_hold.png", "charge_release": "res://scenes/herois/Orc/spritesnovos/orc_terremoto_release.png", "charge_release_contact": 4, "charge_projectile": "res://scenes/herois/Orc/spritesnovos/orc_terremoto_proj.png", "frame_size": 68, "frames": {"idle": 8, "walk": 8, "attack": 9, "build": 13, "death": 9, "stun": 9, "victory": 9, "guard": 7, "charge_intro": 9, "charge_hold": 9, "charge_release": 7}},
	# Velara — heroína vampira, arte própria (PixelLab, 8 direções).
	# ver docs/notas/data__hero_avatar_art.md#bloco-7
	"vampire": {"idle": "res://scenes/herois/Vampire/sprites/vampire_idle.png", "walk": "res://scenes/herois/Vampire/sprites/vampire_walk.png", "attack": "res://scenes/herois/Vampire/sprites/vampire_attack.png", "build": "res://scenes/herois/Vampire/sprites/vampire_build.png", "build_intro": 5, "charge_frames": {"down": [3, 5], "up": [3, 5], "side": [0, 3]}, "charge_intro": "res://scenes/herois/Vampire/sprites/vampire_revoada_intro.png", "charge_hold": "res://scenes/herois/Vampire/sprites/vampire_revoada_hold.png", "charge_release": "res://scenes/herois/Vampire/sprites/vampire_revoada_release.png", "charge_release_contact": 4, "charge_projectile": "res://scenes/herois/Vampire/sprites/vampire_revoada_proj.png", "death": "res://scenes/herois/Vampire/sprites/vampire_attack.png", "victory": "res://scenes/herois/Vampire/sprites/vampire_victory.png", "stun": "res://scenes/herois/Vampire/sprites/vampire_stun.png", "guard": "res://scenes/herois/Vampire/sprites/vampire_guard.png", "guard_contact": 4, "frame_size": 64, "frames": {"idle": 8, "walk": 11, "attack": 9, "build": 13, "death": 9, "stun": 9, "victory": 9, "charge_intro": 9, "charge_hold": 9, "charge_release": 7, "guard": 7}},
}


## Textura do herói pra essa animação, carregada na hora. Herói sem tabela ou
## sem essa animação cai no idle dele; sem tabela nenhuma devolve null.
## ver docs/notas/data__hero_avatar_art.md#sheet
static func sheet(hero_id: String, animation: String) -> Texture2D:
	var art: Dictionary = _skins.get(hero_id, HERO_AVATAR_ART.get(hero_id, {}))
	if art.is_empty():
		return null
	return LazyArt.texture(str(art.get(animation, art.get("idle", ""))))

## A arte ativa (skin ou padrão) tem essa animação? A OBRA pede "build" e cai no
## "attack" sem ela (skin antiga não tem). ver docs/notas/data__hero_avatar_art.md#build
static func has_anim(hero_id: String, animation: String) -> bool:
	return _skins.get(hero_id, HERO_AVATAR_ART.get(hero_id, {})).has(animation)

## ATAQUE CARREGADO: [quadro de segurar, quadro do contato] da FOLHA ativa nessa direção
## ("charge_frames" na tabela). [] = sem ajuste (skin, ou conta automática).
## ver docs/notas/towers__assault_charge.md#quadros-por-folha
static func charge_frames(hero_id: String, facing: String) -> Array:
	var table: Dictionary = _skins.get(hero_id, HERO_AVATAR_ART.get(hero_id, {})).get("charge_frames", {})
	var pair: Variant = table.get(facing, [])
	return pair if pair is Array and pair.size() >= 2 else []

## ATAQUE DE TORRE COM FOLHAS PRÓPRIAS (09-29, Revoada da Velara): "charge_intro" (erguer, 1x),
## "charge_hold" (segurar, laço; o quadro 0 é a referência e fica fora do laço) e
## "charge_release" (soltar, 1x; congela no "charge_release_contact"). {} = usa a folha "attack".
## ver docs/notas/towers__assault_charge.md#folhas-proprias
static func charge_sheets(hero_id: String) -> Dictionary:
	var art: Dictionary = _skins.get(hero_id, HERO_AVATAR_ART.get(hero_id, {}))
	for key in ["charge_intro", "charge_hold", "charge_release"]:
		if not art.has(key):
			return {}
	var frames: Dictionary = HERO_AVATAR_ART.get(hero_id, {}).get("frames", {})
	return {"intro_n": int(frames.get("charge_intro", 1)), "hold_n": int(frames.get("charge_hold", 2)),
		"release_n": int(frames.get("charge_release", 1)), "contact": int(art.get("charge_release_contact", 0))}

## PROJÉTIL do ataque à torre em pixel art ("charge_projectile", folha horizontal de quadros
## quadrados). null = onda desenhada por código.
static func charge_projectile(hero_id: String) -> Texture2D:
	var art: Dictionary = _skins.get(hero_id, HERO_AVATAR_ART.get(hero_id, {}))
	if not art.has("charge_projectile"):
		art = HERO_AVATAR_ART.get(hero_id, {})
	return LazyArt.texture(str(art.get("charge_projectile", ""))) if art.has("charge_projectile") else null


## Escala própria do projétil (a bolha enche o quadro); null = `projectile_scale` do tuning.
static func charge_projectile_scale(hero_id: String) -> Variant:
	return HERO_AVATAR_ART.get(hero_id, {}).get("charge_projectile_scale", null)

## Ângulo (rad) pra onde a ponta do projétil aponta NA ARTE; null = não gira (enxame, bolha).
static func charge_projectile_angle(hero_id: String) -> Variant:
	return HERO_AVATAR_ART.get(hero_id, {}).get("charge_projectile_angle", null)

## DEFESA EM PESSOA com folha própria ("guard", 09-29): [quadros, quadro da rebatida]. [] = sem
## folha (fica no idle). ver docs/notas/towers__tower_guard.md#animacao-de-defesa
static func guard_frames(hero_id: String) -> Array:
	var art: Dictionary = _skins.get(hero_id, HERO_AVATAR_ART.get(hero_id, {}))
	if not art.has("guard"):
		return []
	var n: int = int(HERO_AVATAR_ART.get(hero_id, {}).get("frames", {}).get("guard", 1))
	return [n, clampi(int(art.get("guard_contact", n / 2)), 0, n - 1)]

## SKIN EQUIPADA (2026-09-20): hero_id -> tabela de arte da skin (mesmo formato
## de HERO_AVATAR_ART, ver HeroSkinCatalog). Quem preenche é
## HeroSkinCatalog.apply_equipped(); sheet() lê daqui primeiro, então card,
## janela e partida mostram a skin sem mudar nenhum desenho. Só troca as
## FOLHAS — frame_size/frames continuam os do herói (a skin re-anima com a
## mesma contagem, ver docs/notas/arte__skins_heroi.md). Num espelho (os dois
## de Orc) o rival aparece com a skin também — cosmético local, aceito.
static var _skins: Dictionary = {}

static func set_skin(hero_id: String, art: Dictionary) -> void:
	if art.is_empty():
		_skins.erase(hero_id)
	else:
		_skins[hero_id] = art

## A arte SEM skin, pra vitrine mostrar a padrão mesmo com outra equipada.
static func base_art(hero_id: String) -> Dictionary:
	return HERO_AVATAR_ART.get(hero_id, {})

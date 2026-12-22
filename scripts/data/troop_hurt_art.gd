extends RefCounted
class_name TroopHurtArt

## troop_hurt_art.gd — garante os clipes hurt_<direção>_lvl<nível> a partir dos
## spritesheets de Hurt. As cenas das tropas agora já os registram no SpriteFrames;
## este helper completa cenas antigas e serve como fallback pra conteúdo novo.
##
## Os sheets usam o mesmo layout dos demais, mas há tropas pequenas (64x64) e
## gigantes (128x128). O tamanho é lido do SpriteFrames da própria cena para
## não cortar o Orc/Gnoll de Pedra pela metade. O recurso é preenchido uma vez.

const FRAME_SPEED := 15.0

const HURT_SHEETS := {
	"skeleton": [
		"res://tilesets/enemys/skeletons-character-sprite-pack/PNG/Skeleton1/Hurt/Skeleton1_Hurt_full.png",
		"res://tilesets/enemys/skeletons-character-sprite-pack/PNG/Skeleton2/Hurt/Skeleton2_Hurt_full.png",
		"res://tilesets/enemys/skeletons-character-sprite-pack/PNG/Skeleton3/Hurt/Skeleton3_Hurt_full.png",
	],
	"skeleton_cursed": [
		"res://tilesets/enemys/skeletons-character-sprite-pack/PNG/Skeleton1/Hurt/Skeleton1_Hurt_full.png",
		"res://tilesets/enemys/skeletons-character-sprite-pack/PNG/Skeleton2/Hurt/Skeleton2_Hurt_full.png",
		"res://tilesets/enemys/skeletons-character-sprite-pack/PNG/Skeleton3/Hurt/Skeleton3_Hurt_full.png",
	],
	"beholder": [
		"res://tilesets/enemys/beholder-monsters-top-down-pixel-art-sprites/PNG/Beholder1/Hurt/Beholder1_Hurt_full.png",
		"res://tilesets/enemys/beholder-monsters-top-down-pixel-art-sprites/PNG/Beholder2/Hurt/Beholder2_Hurt_full.png",
		"res://tilesets/enemys/beholder-monsters-top-down-pixel-art-sprites/PNG/Beholder3/Hurt/Beholder3_Hurt_full.png",
	],
	"arcane_beholder": [
		"res://tilesets/enemys/beholder-monsters-top-down-pixel-art-sprites/PNG/Beholder1/Hurt/Beholder1_Hurt_full.png",
		"res://tilesets/enemys/beholder-monsters-top-down-pixel-art-sprites/PNG/Beholder2/Hurt/Beholder2_Hurt_full.png",
		"res://tilesets/enemys/beholder-monsters-top-down-pixel-art-sprites/PNG/Beholder3/Hurt/Beholder3_Hurt_full.png",
	],
	"beholder_vampire": [
		"res://tilesets/enemys/beholder-monsters-top-down-pixel-art-sprites/PNG/Beholder1/Hurt/Beholder1_Hurt_full.png",
		"res://tilesets/enemys/beholder-monsters-top-down-pixel-art-sprites/PNG/Beholder2/Hurt/Beholder2_Hurt_full.png",
		"res://tilesets/enemys/beholder-monsters-top-down-pixel-art-sprites/PNG/Beholder3/Hurt/Beholder3_Hurt_full.png",
	],
	"orc_grunt": [
		"res://tilesets/enemys/orc-game-character-pixel-art/PNG/Orc1/With_shadow/orc1_hurt_with_shadow.png",
		"res://tilesets/enemys/orc-game-character-pixel-art/PNG/Orc2/With_shadow/orc2_hurt_with_shadow.png",
		"res://tilesets/enemys/orc-game-character-pixel-art/PNG/Orc3/With_shadow/orc3_hurt_with_shadow.png",
	],
	"orc_hunter": [
		"res://tilesets/enemys/goblin-pixel-art-character-sprite-pack/PNG/Goblin1/Hurt/Hurt0_full.png",
		"res://tilesets/enemys/goblin-pixel-art-character-sprite-pack/PNG/Goblin2/Hurt/Hurt_full.png",
		"res://tilesets/enemys/goblin-pixel-art-character-sprite-pack/PNG/Goblin3/Hurt/Hurt_full.png",
	],
	"orc_berserker": [
		"res://tilesets/enemys/gnolls-character-pack/PNG/Gnoll1/Hurt/Gnoll1_Hurt_full.png",
		"res://tilesets/enemys/gnolls-character-pack/PNG/Gnoll2/Hurt/Gnoll2_Hurt_full.png",
		"res://tilesets/enemys/gnolls-character-pack/PNG/Gnoll3/Hurt/Gnoll3_Hurt_full.png",
	],
	"stone_gnoll": [
		"res://tilesets/enemys/golem-pixel-art-top-down-sprite-pack/PNG/Golem1/Hurt/Golem1_Hurt_full.png",
		"res://tilesets/enemys/golem-pixel-art-top-down-sprite-pack/PNG/Golem2/Hurt/Golem2_Hurt_full.png",
		"res://tilesets/enemys/golem-pixel-art-top-down-sprite-pack/PNG/Golem3/Hurt/Golem3_Hurt_full.png",
	],
	"zombie": [
		"res://tilesets/enemys/zombie-4-direction-pixel-character-sprite-pack/PNG/Zombie1/Hurt/Zombie1_Hurt_full.png",
		"res://tilesets/enemys/zombie-4-direction-pixel-character-sprite-pack/PNG/Zombie2/Hurt/Zombie2_Hurt_full.png",
		"res://tilesets/enemys/zombie-4-direction-pixel-character-sprite-pack/PNG/Zombie3/Hurt/Zombie3_Hurt_full.png",
	],
	"ghost": [
		"res://tilesets/enemys/ghost-character-sprite-pack/PNG/Ghost1/Hurt/Ghost1_Hurt_full.png",
		"res://tilesets/enemys/ghost-character-sprite-pack/PNG/Ghost2/Hurt/Ghost2_Hurt_full.png",
		"res://tilesets/enemys/ghost-character-sprite-pack/PNG/Ghost3/Hurt/Ghost3_Hurt_full.png",
	],
	"vampire": [
		"res://tilesets/enemys/vampire-4-direction-pixel-character-sprite-pack/PNG/Vampires1/Hurt/Vampires1_Hurt_full.png",
		"res://tilesets/enemys/vampire-4-direction-pixel-character-sprite-pack/PNG/Vampires2/Hurt/Vampires2_Hurt_full.png",
		"res://tilesets/enemys/vampire-4-direction-pixel-character-sprite-pack/PNG/Vampires3/Hurt/Vampires3_Hurt_full.png",
	],
	"vampire_head": [
		"res://tilesets/enemys/vampire-4-direction-pixel-character-sprite-pack/PNG/Vampires1/Hurt/Vampires1_Hurt_full.png",
		"res://tilesets/enemys/vampire-4-direction-pixel-character-sprite-pack/PNG/Vampires2/Hurt/Vampires2_Hurt_full.png",
		"res://tilesets/enemys/vampire-4-direction-pixel-character-sprite-pack/PNG/Vampires3/Hurt/Vampires3_Hurt_full.png",
	],
	"vampire_body": [
		"res://tilesets/enemys/vampire-4-direction-pixel-character-sprite-pack/PNG/Vampires1/Hurt/Vampires1_Hurt_full.png",
		"res://tilesets/enemys/vampire-4-direction-pixel-character-sprite-pack/PNG/Vampires2/Hurt/Vampires2_Hurt_full.png",
		"res://tilesets/enemys/vampire-4-direction-pixel-character-sprite-pack/PNG/Vampires3/Hurt/Vampires3_Hurt_full.png",
	],
	"lich": [
		"res://tilesets/enemys/lich-character-sprites/PNG/Lich1/Hurt/Lich1_Hurt_full.png",
		"res://tilesets/enemys/lich-character-sprites/PNG/Lich2/Hurt/Lich2_Hurt_full.png",
		"res://tilesets/enemys/lich-character-sprites/PNG/Lich3/Hurt/Lich3_Hurt_full.png",
	],
	"ent": [
		"res://tilesets/enemys/ent-character-sprites/PNG/Ent1/Hurt/Ent1_Hurt_full.png",
		"res://tilesets/enemys/ent-character-sprites/PNG/Ent2/Hurt/Ent2_Hurt_full.png",
		"res://tilesets/enemys/ent-character-sprites/PNG/Ent3/Hurt/Ent3_Hurt_full.png",
	],
	"lizardman": [
		"res://tilesets/enemys/lizardmen-pixel-art-character-sprite-pack/PNG/Lizardman1/Hurt/Lizardman1_Hurt_full.png",
		"res://tilesets/enemys/lizardmen-pixel-art-character-sprite-pack/PNG/Lizardman2/Hurt/Lizardman2_Hurt_full.png",
		"res://tilesets/enemys/lizardmen-pixel-art-character-sprite-pack/PNG/Lizardman3/Hurt/Lizardman3_Hurt_full.png",
	],
	"plant": [
		"res://tilesets/enemys/predator-plant-mobs-pixel-art-pack/PNG/Plant1/Hurt/Plant1_Hurt_full.png",
		"res://tilesets/enemys/predator-plant-mobs-pixel-art-pack/PNG/Plant2/Hurt/Plant2_Hurt_full.png",
		"res://tilesets/enemys/predator-plant-mobs-pixel-art-pack/PNG/Plant3/Hurt/Plant3_Hurt_full.png",
	],
	"mushroom": [
		"res://tilesets/enemys/mushroom-sprite-pack/PNG/Mushroom1/Hurt/Mushroom1_Hurt_full.png",
		"res://tilesets/enemys/mushroom-sprite-pack/PNG/Mushroom2/Hurt/Mushroom2_Hurt_full.png",
		"res://tilesets/enemys/mushroom-sprite-pack/PNG/Mushroom3/Hurt/Mushroom3_Hurt_full.png",
	],
	"demon": [
		"res://tilesets/enemys/demons-4-direction-pixel-character-sprite-pack/PNG/Demon1/Hurt/Demon1_Hurt.png",
		"res://tilesets/enemys/demons-4-direction-pixel-character-sprite-pack/PNG/Demon2/Hurt/Demon2_Hurt.png",
		"res://tilesets/enemys/demons-4-direction-pixel-character-sprite-pack/PNG/Demon3/Hurt/Demon3_Hurt.png",
	],
	"imp": [
		"res://tilesets/enemys/imp-mobs-pixel-art-character-sprite-pack/PNG/Imp1/Hurt/Imp1_Hurt_full.png",
		"res://tilesets/enemys/imp-mobs-pixel-art-character-sprite-pack/PNG/Imp2/Hurt/Imp2_Hurt__full.png",
		"res://tilesets/enemys/imp-mobs-pixel-art-character-sprite-pack/PNG/Imp3/Hurt/Imp3_Hurt_full.png",
	],
	"slime_padrao": [
		"res://tilesets/enemys/slime-padrao/PNG/Slime1/Hurt/Slime1_Hurt_full.png",
		"res://tilesets/enemys/slime-padrao/PNG/Slime2/Hurt/Slime2_Hurt_full.png",
		"res://tilesets/enemys/slime-padrao/PNG/Slime3/Hurt/Slime3_Hurt_full.png",
	],
	# A Cria usa um pacote próprio que não inclui hurt; a cena registra nomes
	# equivalentes usando idle até existir arte específica.
	"slime_cria": [],
	"slime_melee_elite": [
		"res://tilesets/enemys/slime-melee-elite/PNG/Slime1/Hurt/Slime1_Hurt_full.png",
		"res://tilesets/enemys/slime-melee-elite/PNG/Slime2/Hurt/Slime2_Hurt_full.png",
		"res://tilesets/enemys/slime-melee-elite/PNG/Slime3/Hurt/Slime3_Hurt_full.png",
	],
	"slime_ranged": [
		"res://tilesets/enemys/slime-ranged/PNG/Slime1/Hurt/Slime1_Hurt_full.png",
		"res://tilesets/enemys/slime-ranged/PNG/Slime2/Hurt/Slime2_Hurt_full.png",
		"res://tilesets/enemys/slime-ranged/PNG/Slime3/Hurt/Slime3_Hurt_full.png",
	],
	"slime_boss": [
		"res://tilesets/enemys/slime-boss_especial/PNG/Slime_boss1/Hurt/Slime_boss1_Hurt_full.png",
		"res://tilesets/enemys/slime-boss_especial/PNG/Slime_boss2/Hurt/Slime_boss2_Hurt_full.png",
		"res://tilesets/enemys/slime-boss_especial/PNG/Slime_boss3/Hurt/Slime_boss3_Hurt_full.png",
	],
	"rat": [
		"res://tilesets/enemys/giant-rat-4-direction-pixel-character-sprite-pack/PNG/Rat1/Hurt/Rat1_Hurt_full.png",
		"res://tilesets/enemys/giant-rat-4-direction-pixel-character-sprite-pack/PNG/Rat2/Hurt/Rat2_Hurt_full.png",
		"res://tilesets/enemys/giant-rat-4-direction-pixel-character-sprite-pack/PNG/Rat3/Hurt/Rat3_Hurt_full.png",
	],
	"swordsman": [
		"res://tilesets/chars/swordsman-1-3-level-pixel-top-down-sprite-character/PNG/Swordsman_lvl1/With_shadow/Swordsman_lvl1_Hurt_with_shadow.png",
		"res://tilesets/chars/swordsman-1-3-level-pixel-top-down-sprite-character/PNG/Swordsman_lvl2/With_shadow/Swordsman_lvl2_Hurt_with_shadow.png",
		"res://tilesets/chars/swordsman-1-3-level-pixel-top-down-sprite-character/PNG/Swordsman_lvl3/With_shadow/Swordsman_lvl3_Hurt_with_shadow.png",
	],
	"swordsman_1_3": [
		"res://tilesets/enemys/swordsman-1-3-level-pixel-top-down-sprite-character/PNG/Swordsman_lvl1/With_shadow/Swordsman_lvl1_Hurt_with_shadow.png",
		"res://tilesets/enemys/swordsman-1-3-level-pixel-top-down-sprite-character/PNG/Swordsman_lvl2/With_shadow/Swordsman_lvl2_Hurt_with_shadow.png",
		"res://tilesets/enemys/swordsman-1-3-level-pixel-top-down-sprite-character/PNG/Swordsman_lvl3/With_shadow/Swordsman_lvl3_Hurt_with_shadow.png",
	],
	"swordsman_4_6": [
		"res://tilesets/enemys/swordsman-level-4-6-pixel-character-top-down-sprite-pack/PNG/Swordsman_lvl4/With_shadow/lvl4_Hurt_with_shadow.png",
		"res://tilesets/enemys/swordsman-level-4-6-pixel-character-top-down-sprite-pack/PNG/Swordsman_lvl5/With_shadow/lvl5_Hurt_with_shadow.png",
		"res://tilesets/enemys/swordsman-level-4-6-pixel-character-top-down-sprite-pack/PNG/Swordsman_lvl6/With_shadow/lvl6_Hurt_with_shadow.png",
	],
	"swordsman_7_9": [
		"res://tilesets/enemys/swordsman-7-9-level-pixel-top-down-sprite-character-pack/PNG/Swordsman_lvl7/With_shadow/lvl7_Hurt_with_shadow.png",
		"res://tilesets/enemys/swordsman-7-9-level-pixel-top-down-sprite-character-pack/PNG/Swordsman_lvl8/With_shadow/lvl8_Hurt_with_shadow.png",
		"res://tilesets/enemys/swordsman-7-9-level-pixel-top-down-sprite-character-pack/PNG/Swordsman_lvl9/With_shadow/lvl9_Hurt_with_shadow.png",
	],
}

const _FACING_ROWS := {"down": 0, "up": 1, "side": 2}
const LazyArt := preload("res://scripts/data/lazy_art.gd")
const ENSURED_TYPES_META := "_troop_hurt_art_ensured_types"


static func ensure(sprite_frames: SpriteFrames, troop_type: String) -> void:
	if sprite_frames == null:
		return
	var ensured_types: Dictionary = sprite_frames.get_meta(ENSURED_TYPES_META, {})
	if bool(ensured_types.get(troop_type, false)):
		return
	var probe: bool = MemProbe.is_enabled()
	var started_us: int = Time.get_ticks_usec() if probe else 0
	var added_animations := 0
	var added_frames := 0
	var paths: Array = HURT_SHEETS.get(troop_type, [])
	var frame_size := _scene_frame_size(sprite_frames)
	for level_index in mini(paths.size(), 3):
		var texture := LazyArt.texture(str(paths[level_index]))
		if texture == null:
			continue
		var frame_count := maxi(int(texture.get_width()) / frame_size, 1)
		for facing in _FACING_ROWS:
			var animation := "hurt_%s_lvl%d" % [facing, level_index + 1]
			if sprite_frames.has_animation(animation):
				continue
			sprite_frames.add_animation(animation)
			added_animations += 1
			sprite_frames.set_animation_speed(animation, FRAME_SPEED)
			sprite_frames.set_animation_loop(animation, false)
			var row := int(_FACING_ROWS[facing])
			for frame_index in frame_count:
				var atlas := AtlasTexture.new()
				atlas.atlas = texture
				atlas.region = Rect2(frame_index * frame_size, row * frame_size, frame_size, frame_size)
				sprite_frames.add_frame(animation, atlas)
				added_frames += 1
	# Toda tropa precisa ter um nome de animação hurt válido, inclusive cenas
	# sem sheet próprio (hoje, a Cria de Slime). Copiar o idle é um fallback
	# visual neutro e evita que o resolver escolha attack por ordem de cadastro.
	_ensure_fallback_hurt(sprite_frames)
	ensured_types[troop_type] = true
	sprite_frames.set_meta(ENSURED_TYPES_META, ensured_types)
	if probe and (added_animations > 0 or added_frames > 0):
		var finished_us: int = Time.get_ticks_usec()
		print("[TroopArtPerf] tipo=%s hurt_animations+%d frames+%d frame_size=%d total=%.2fms" % [
			troop_type, added_animations, added_frames, frame_size,
			float(finished_us - started_us) / 1000.0,
		])


static func _scene_frame_size(sprite_frames: SpriteFrames) -> int:
	# As cenas 128px (Gnoll de Pedra, Ent, Rato, Slime Chefe e equivalentes)
	# já declaram regiões AtlasTexture com o tamanho correto. Usar essa fonte
	# também mantém o suporte a novas tropas sem outra tabela manual.
	for animation in ["idle_down_lvl1", "idle_side_lvl1", "idle_down", "idle_side"]:
		if not sprite_frames.has_animation(animation) or sprite_frames.get_frame_count(animation) <= 0:
			continue
		var frame := sprite_frames.get_frame_texture(animation, 0)
		if frame is AtlasTexture:
			var region_size := (frame as AtlasTexture).region.size
			if region_size.x > 0.0 and is_equal_approx(region_size.x, region_size.y):
				return int(region_size.x)
	return 64


static func _ensure_fallback_hurt(sprite_frames: SpriteFrames) -> void:
	for level in range(1, 4):
		for facing in _FACING_ROWS:
			var hurt_name := "hurt_%s_lvl%d" % [facing, level]
			if sprite_frames.has_animation(hurt_name):
				continue
			var source := ""
			for candidate in ["idle_%s_lvl%d" % [facing, level], "idle_%s" % facing, "idle_down_lvl%d" % level, "idle_down"]:
				if sprite_frames.has_animation(candidate) and sprite_frames.get_frame_count(candidate) > 0:
					source = candidate
					break
			if source.is_empty():
				continue
			sprite_frames.add_animation(hurt_name)
			sprite_frames.set_animation_speed(hurt_name, FRAME_SPEED)
			sprite_frames.set_animation_loop(hurt_name, false)
			for frame_index in sprite_frames.get_frame_count(source):
				sprite_frames.add_frame(hurt_name, sprite_frames.get_frame_texture(source, frame_index))

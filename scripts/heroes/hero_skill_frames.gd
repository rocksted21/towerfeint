extends RefCounted
## hero_skill_frames.gd — as poses de SKILL do herói em campo (2026-09-28). A cena do herói
## não tem pose de skill; quando o corpo nasce na lane elas entram no SpriteFrames dele:
## "skill_in_side" (entrada, toca 1x) e "skill_side" (laço depois da entrada; sem entrada,
## toca 1x e para no último quadro). Só existe o LADO. Preload, não class_name.
## ver docs/notas/heroes__hero_skill_frames.md#cabecalho
const FPS := 12.0
## alias de arte -> folha (1 linha), lado da célula, total de quadros e quantos são de entrada.
const ART := {
	"orc": {"sheet": "res://scenes/herois/Orc/spritesnovos/orc_skill.png", "cell": 68, "count": 13, "intro": 5},
	"vampire": {"sheet": "res://scenes/herois/Vampire/sprites/vampire_skill.png", "cell": 64, "count": 8, "intro": 0},
	"infernal": {"sheet": "res://scenes/herois/Infernal/sprites/infernal_skill.png", "cell": 68, "count": 12, "intro": 0},
	"slime": {"sheet": "res://scenes/herois/slime/sprites/slime_skill.png", "cell": 56, "count": 12, "intro": 0},
}


## Põe as poses no SpriteFrames do corpo (uma vez: o recurso é o mesmo pra toda cena do herói).
static func install(sprite: AnimatedSprite2D, alias: String) -> void:
	var art: Dictionary = ART.get(alias, {})
	if sprite == null or sprite.sprite_frames == null or art.is_empty():
		return
	var frames: SpriteFrames = sprite.sprite_frames
	if frames.has_animation("skill_side") or not ResourceLoader.exists(str(art.sheet)):
		return
	var tex: Texture2D = load(str(art.sheet))
	var cell := int(art.cell)
	var intro := int(art.intro)
	if intro > 0:
		_add(frames, "skill_in_side", tex, cell, 0, intro, false)
	_add(frames, "skill_side", tex, cell, intro, int(art.count), intro > 0)


static func _add(frames: SpriteFrames, anim: String, tex: Texture2D, cell: int, from: int, to: int, loop: bool) -> void:
	frames.add_animation(anim)
	frames.set_animation_loop(anim, loop)
	frames.set_animation_speed(anim, FPS)
	for i in range(from, to):
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(i * cell, 0, cell, cell)
		frames.add_frame(anim, atlas)


static func has(sprite: AnimatedSprite2D) -> bool:
	return sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation("skill_side")


## Toca a skill: entrada 1x e depois a pose/laço; a de toque único fica no último quadro.
static func drive(sprite: AnimatedSprite2D) -> void:
	var current := String(sprite.animation)
	if current == "skill_side":
		return
	if current == "skill_in_side":
		if not sprite.is_playing():
			sprite.play("skill_side")
		return
	sprite.speed_scale = 1.0
	sprite.play("skill_in_side" if sprite.sprite_frames.has_animation("skill_in_side") else "skill_side")

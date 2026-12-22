extends RefCounted
class_name HeroLaneBody
## hero_lane_body.gd — O CORPO DO HERÓI EM CAMPO É A CENA DELE (2026-09-18,
## pedido do usuário: "os movimentos dele estão bem travados... se for por
## código pode parar, vamos usar a cena que já tem montada dele").
##
## O QUE ERA: enquanto o ultimate o coloca na faixa (ver hero_lane_unit.gd), o
## herói continuava sendo desenhado na unha por RenderHeroes._draw_hero —
## recorte de folha quadro a quadro, com o índice saindo de
## (animation_clock - started). Todo troca de pose (andar -> briga -> andar)
## reancorava `started` e a caminhada recomeçava no quadro 0: o "travado".
##
## O QUE É AGORA: um nó de verdade, instanciado da cena do próprio herói
## (scenes/herois/<Herói>/<herói>_hero.tscn — as mesmas que a bancada usa),
## com o AnimatedSprite2D tocando a direção real: walk_up/down durante a
## descida e walk_side/idle_side/attack_side na lane. O motor avança a animação
## sozinho, junto de Engine.time_scale (então o 3x e a pausa continuam valendo
## de graça) e sem reiniciar quando a pose se repete.
##
## Só vale ENQUANTO ele está na faixa. Fora disso nada muda: o herói do
## tabuleiro continua desenhado como sempre.
## ver docs/notas/heroes__hero_lane_body.md#cabecalho

## A cena pronta de cada herói (chave = alias de arte, o mesmo que
## RenderPrimitives._character_texture usa).
const SCENES := {
	"orc": "res://scenes/herois/Orc/orc_hero.tscn",
	"infernal": "res://scenes/herois/Infernal/infernal_hero.tscn",
	"vampire": "res://scenes/herois/Vampire/vampire_hero.tscn",
	"slime": "res://scenes/herois/slime/slime_hero.tscn",
	"religiosos": "res://scenes/herois/Religiosos/religiosos_hero.tscn",
	"natureza": "res://scenes/herois/Natureza/natureza_hero.tscn",
	"reino_humano": "res://scenes/herois/ReinoHumano/reino_humano_hero.tscn",
}

const SkillFrames = preload("res://scripts/heroes/hero_skill_frames.gd")
const UltEntry = preload("res://scripts/heroes/hero_ult_entry.gd")

var game: Node2D
var tuning: HeroLaneUnitTuning
## time -> Node2D (raiz da cena do herói)
var _bodies: Dictionary = {}


func _init(match_node: Node2D, body_tuning: HeroLaneUnitTuning) -> void:
	game = match_node
	tuning = body_tuning


## Este time está com o corpo-cena em campo? RenderHeroes pergunta isto pra
## NÃO desenhar o herói na unha por cima do nó.
func active(team: String) -> bool:
	return _bodies.has(team)


## Ele entrou na faixa: a cena nasce dentro da HeroLayer (mesmo z do herói).
func spawn(team: String) -> void:
	if not tuning.body_scene_enabled or _bodies.has(team):
		return
	if game.hero_layer == null:
		return
	var path := str(SCENES.get(_hero_alias(team), ""))
	if path == "" or not ResourceLoader.exists(path):
		return
	var scene: PackedScene = load(path)
	if scene == null:
		return
	var body := scene.instantiate() as Node2D
	if body == null:
		return
	body.name = "HeroLaneBody_%s" % team.capitalize()
	# A cena é bancada: o sprite vem em escala 4 pra caber na tela do editor.
	# Em campo quem manda é o tamanho de desenho do herói (HERO_DRAW_SIZE).
	var sprite := body.get_node_or_null(^"Sprite") as AnimatedSprite2D
	if sprite != null:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.scale = _body_scale(team, sprite)
		sprite.set_meta("base_scale", sprite.scale)
		sprite.set_meta("base_pos", sprite.position)
		SkillFrames.install(sprite, _hero_alias(team))
		UltEntry.install(sprite, _hero_alias(team))
	game.hero_layer.add_child(body)
	_bodies[team] = body
	# Primeiro quadro já na pose certa, senão ele pisca na "attack_side" que a
	# cena traz de autoplay.
	sync(team, "idle", "side", team == "blue")


## Ele saiu de campo: a cena morre com ele.
func despawn(team: String) -> void:
	var body: Variant = _bodies.get(team)
	_bodies.erase(team)
	if body is Node and is_instance_valid(body):
		(body as Node).queue_free()


## O QUADRO. Chamado por HeroLaneUnit a cada tick: posição contínua da tropa e
## a pose escolhida por ela. `play()` só troca quando a animação MUDA — é isso
## que acaba com o reinício a cada pisca de estado.
## ver docs/notas/heroes__hero_lane_body.md#sync
func sync(team: String, mode: String, facing: String, flip_h: bool) -> void:
	var body: Variant = _bodies.get(team)
	if not (body is Node2D) or not is_instance_valid(body):
		return
	var node: Node2D = body
	node.position = HeroMotion.draw_pos(game, team) + Vector2(0.0, tuning.lane_body_lift_px)
	# A entrada do ULT pode ter deixado o corpo sumido/amassado (sync_entry): volta ao normal.
	node.visible = true
	var sprite := node.get_node_or_null(^"Sprite") as AnimatedSprite2D
	if sprite == null:
		return
	if sprite.has_meta("base_scale") and sprite.scale != sprite.get_meta("base_scale"):
		_squash(sprite, Vector2.ONE)
	sprite.flip_h = flip_h
	# SKILL: entrada 1x + pose própria (ver hero_skill_frames.gd); só existe de lado.
	if mode == "skill" and SkillFrames.has(sprite):
		SkillFrames.drive(sprite)
		return
	var anim := "%s_%s" % [mode, facing]
	var frames := sprite.sprite_frames
	if frames == null or not frames.has_animation(anim):
		anim = "%s_side" % mode
		if frames == null or not frames.has_animation(anim):
			anim = "idle_side"
		if frames == null or not frames.has_animation(anim):
			return
	# Só a caminhada acelera, igual ao desenho na unha (HERO_WALK_ANIM_SPEED).
	sprite.speed_scale = game.HERO_WALK_ANIM_SPEED if mode == "walk" else 1.0
	if sprite.animation != anim or not sprite.is_playing():
		sprite.play(anim)


## A ENTRADA TRIUNFAL do ULT (hero_ult_entry.gd): pose de 1 toque + arco do salto por cima
## da posição de sempre. A animação só recomeça quando muda. `shown` false = sumido (REVOADA);
## `squash` = amassa-e-estica com o pé no chão (DIVISÃO).
func sync_entry(team: String, anim: String, flip_h: bool, lift_px: float, shown: bool = true, squash: Vector2 = Vector2.ONE) -> void:
	var body: Variant = _bodies.get(team)
	if not (body is Node2D) or not is_instance_valid(body):
		return
	var node: Node2D = body
	node.position = HeroMotion.draw_pos(game, team) + Vector2(0.0, tuning.lane_body_lift_px - lift_px)
	node.visible = shown
	var sprite := node.get_node_or_null(^"Sprite") as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(anim):
		return
	sprite.flip_h = flip_h
	sprite.speed_scale = 1.0
	_squash(sprite, squash)
	if sprite.animation != anim:
		sprite.play(anim)


## Escala do corpo x `squash`, descendo o sprite pra o pé continuar no chão. Vector2.ONE
## devolve o tamanho de nascença (guardado no spawn).
func _squash(sprite: AnimatedSprite2D, squash: Vector2) -> void:
	if not sprite.has_meta("base_scale"):
		return
	var base: Vector2 = sprite.get_meta("base_scale")
	var base_pos: Vector2 = sprite.get_meta("base_pos")
	sprite.scale = base * squash
	# O pé fica ~0,3 do quadro abaixo do centro: achatar sobe o pé, então desce o sprite junto.
	var frame := sprite.sprite_frames.get_frame_texture(sprite.animation, 0)
	var half_h := frame.get_height() * base.y * 0.3 if frame != null else 0.0
	sprite.position = base_pos + Vector2(0.0, (1.0 - squash.y) * half_h)


## O sprite da cena vem de uma folha de 64px; o herói em campo é desenhado com
## HERO_DRAW_SIZE (48px hoje). A conta é feita uma vez, no nascimento.
## O corpo em campo deste time tem pose de SKILL? (sem ela a skill usa o "attack")
func has_skill(team: String) -> bool:
	var body: Variant = _bodies.get(team)
	if not (body is Node2D) or not is_instance_valid(body):
		return false
	return SkillFrames.has((body as Node2D).get_node_or_null(^"Sprite") as AnimatedSprite2D)


func _body_scale(team: String, sprite: AnimatedSprite2D) -> Vector2:
	var draw_size: Vector2 = MatchRenderer.HERO_DRAW_SIZE.get(_hero_alias(team), MatchRenderer.HERO_DRAW_SIZE_DEFAULT)
	draw_size *= tuning.body_scene_scale
	var frames := sprite.sprite_frames
	if frames == null:
		return Vector2.ONE
	var anim := "idle_side"
	if not frames.has_animation(anim):
		var names := frames.get_animation_names()
		if names.size() == 0:
			return Vector2.ONE
		anim = str(names[0])
	var texture := frames.get_frame_texture(anim, 0)
	if texture == null:
		return Vector2.ONE
	var size := texture.get_size()
	if size.x <= 0.0 or size.y <= 0.0:
		return Vector2.ONE
	return draw_size / size


func _hero_alias(team: String) -> String:
	# No online, prefira a identidade que veio na própria unidade. O
	# MatchConfig é um fallback para o modo local e para partidas antigas que
	# ainda não carregam KEY_HERO.
	if game.hero_lane_unit != null:
		var troop: Variant = game.hero_lane_unit.unit(team)
		if troop is Dictionary:
			var network_hero := str((troop as Dictionary).get(HeroLaneUnit.KEY_HERO, ""))
			if network_hero != "":
				return str(game.troop_system._troop_render_alias(network_hero))
	var character_type := str(MatchConfig.player_hero if team == "blue" else MatchConfig.ai_hero)
	return str(game.troop_system._troop_render_alias(character_type))

extends Node2D
class_name MarchBandGhost
## march_band_ghost.gd — O CORPO DA TROPA no aviso de faixa (2026-09-14): a
## MESMA cena que nasce em campo (game.troop_body_scene), instanciada uma vez e
## reaproveitada, marchando na casa do aviso.
##
## Por que não desenhar direto como o resto da dica fazia: RenderPrimitives usa
## folha de sprite (TroopArt.sheet), e as tropas modernas são CENA, não folha —
## quem não tem folha cai no `skeleton` do dicionário, então a dica mostrava um
## ESQUELETO no lugar da tropa da torre.
## ver docs/notas/troops__march_band.md#aviso
const NODE_NAME := "MarchBandGhost"

var _type := ""
var _body: Node2D = null
var _sprite: AnimatedSprite2D = null
var _last_frame := -1


## Mostra (criando na primeira vez) o corpo de `troop_type` na posição pedida.
## `flip_h` vai no SPRITE, igual à tropa viva (TroopVisuals: sprite.flip_h com
## _should_flip_side_sprite) — virar o nó inteiro pela escala fazia moonwalk.
## `body_scale` é a escala do nó (a da tropa nível 1 em campo, ver o chamador).
static func show_at(game: Node2D, troop_type: String, pos: Vector2, flip_h: bool, alpha := 1.0, body_scale := -1.0) -> void:
	var ghost := game.get_node_or_null(NODE_NAME) as MarchBandGhost
	if ghost == null:
		ghost = MarchBandGhost.new()
		ghost.name = NODE_NAME
		# Mesmo degrau da prévia da torre: passa na frente do chão do tabuleiro.
		ghost.z_as_relative = false
		ghost.z_index = 2
		game.add_child(ghost)
	ghost._show(game, troop_type, pos, flip_h, alpha, body_scale)


func _show(game: Node2D, troop_type: String, pos: Vector2, flip_h: bool, alpha: float, body_scale: float) -> void:
	if troop_type != _type or _body == null:
		_rebuild(game, troop_type)
	_last_frame = int(Engine.get_process_frames())
	position = pos
	visible = _body != null
	if _body == null:
		return
	if body_scale > 0.0:
		_body.scale = Vector2(body_scale, body_scale)
	if _sprite != null:
		_sprite.flip_h = flip_h
	modulate.a = alpha
	_advance_walk(game)


## O aviso é desenhado por quem está com o menu/mira aberto; quando esse dono
## para de pedir, o corpo some sozinho no quadro seguinte — assim nenhum dos
## caminhos de saída da dica precisa lembrar de esconder.
func _process(_delta: float) -> void:
	if visible and int(Engine.get_process_frames()) > _last_frame + 1:
		visible = false


func _rebuild(game: Node2D, troop_type: String) -> void:
	if _body != null:
		_body.queue_free()
	_body = null
	_sprite = null
	_type = troop_type
	var scene: PackedScene = game.troop_body_scene(troop_type)
	if scene == null:
		return
	var node := scene.instantiate() as Node2D
	if node == null:
		return
	node.scale = Vector2(game.TROOP_VISUAL_SCALE, game.TROOP_VISUAL_SCALE)
	# DISABLED como a prévia da torre: é um retrato, não uma tropa viva.
	node.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(node)
	_body = node
	_sprite = node.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D


## MARCHA em relógio de PAREDE, quadro a quadro na mão: a fase de decisão
## congela o Engine.time_scale (e com ele qualquer play() da cena), e é
## justamente nela que o aviso fica aberto.
func _advance_walk(game: Node2D) -> void:
	if _sprite == null or _sprite.sprite_frames == null:
		return
	var frames: SpriteFrames = _sprite.sprite_frames
	var wanted := ""
	for candidate in ["walk_side_lvl1", "walk_side", "idle_side_lvl1", "idle_side"]:
		if frames.has_animation(candidate):
			wanted = candidate
			break
	if wanted.is_empty():
		var names := frames.get_animation_names()
		if names.is_empty():
			return
		wanted = str(names[0])
	if _sprite.animation != wanted:
		_sprite.animation = wanted
	var count: int = maxi(frames.get_frame_count(wanted), 1)
	var elapsed: float = float(Time.get_ticks_msec()) / 1000.0 * float(game.SPRITE_FPS)
	_sprite.frame = int(elapsed) % count

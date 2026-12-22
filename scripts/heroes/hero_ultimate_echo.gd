extends RefCounted
class_name HeroUltimateEcho
## hero_ultimate_echo.gd — o RASTRO do herói durante o ultimate: cópias
## congeladas do quadro que ele está mostrando, apagando pra trás enquanto ele
## avança pela lane. Pedido do usuário 2026-08-31 (2ª rodada de ajustes):
## "deixar uns clones atrás, tipo o efeito que o orc tem quando começa a ficar
## com pouca vida".
## ver docs/notas/heroes__hero_ultimate_echo.md#cabecalho
const ECHO_SCRIPT := preload("res://scenes/effects/fury_echo.gd")

## Opacidade de nascimento. Mais baixa que a do eco de tropa (0.45): o herói é
## desenhado bem maior que uma tropa, e a mesma opacidade numa silhueta desse
## tamanho vira uma mancha que esconde o próprio herói.
const START_ALPHA := 0.34
## Atrás do herói (hero_layer é z 5) e à frente das tropas (z 2): o rastro é
## passado, tem que ficar por baixo do presente.
const Z_INDEX := 4

## `center`/`size`/`flip_h` são exatamente os que o renderer usou pra desenhar o herói…
## ver docs/notas/heroes__hero_ultimate_echo.md#spawn
static func spawn(game: Node2D, character_type: String, animation: String, facing: String, started: float, center: Vector2, size: Vector2, flip_h: bool, tint: Color) -> void:
	var renderer = game.renderer
	if renderer == null:
		return
	var texture: Texture2D = renderer._character_texture(character_type, animation)
	if texture == null:
		return
	var frame_size: Vector2 = renderer._character_frame_size(character_type)
	if frame_size.x <= 0.0 or frame_size.y <= 0.0:
		return
	var frame_count: int = game.troop_system._animation_frame_count(character_type, animation)
	# Mesma conta do ramo "animação em loop" de _draw_character_frame — o
	# ultimate desenha o herói sempre em ataque repetido, então é só este ramo
	# que interessa reproduzir.
	var elapsed_frames: float = floor((game.animation_clock - started) * game.SPRITE_FPS)
	var frame: int = int(posmod(elapsed_frames, float(maxi(frame_count, 1))))
	var row: int = renderer._direction_row(facing, character_type)
	var echo := Sprite2D.new()
	echo.set_script(ECHO_SCRIPT)
	echo.texture = texture
	echo.region_enabled = true
	echo.region_rect = Rect2(float(frame) * frame_size.x, float(row) * frame_size.y, frame_size.x, frame_size.y)
	# flip_h só vale no perfil, igual em _draw_character_frame (a arte base
	# olha pra ESQUERDA sem flip).
	echo.flip_h = flip_h and facing == "side"
	echo.position = center
	# O Sprite2D desenha no tamanho do RECORTE; o renderer desenha o herói numa
	# caixa própria (HERO_DRAW_SIZE x HERO_SCALE). A escala é a razão entre as
	# duas, senão o eco nasce do tamanho cru da folha de sprites.
	echo.scale = Vector2(size.x / frame_size.x, size.y / frame_size.y)
	echo.z_index = Z_INDEX
	# TUDO adiado: quem chama é o _draw() do herói (é lá que os números exatos do quadro…
	# ver docs/notas/heroes__hero_ultimate_echo.md#bloco-3
	game.add_child.call_deferred(echo)
	# start() liga o tween de apagar/derivar/inchar (script do eco de fúria).
	# -1.0: o rastro fica pra TRÁS do herói azul, que avança pro +x.
	echo.call_deferred("start", -1.0)
	# Depois do start(): ele grava o laranja da fúria no modulate, e a cor do herói tem…
	# ver docs/notas/heroes__hero_ultimate_echo.md#bloco-4
	echo.set_deferred("modulate", Color(tint.r, tint.g, tint.b, START_ALPHA))

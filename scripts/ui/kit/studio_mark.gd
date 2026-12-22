extends RefCounted
class_name StudioMark
## studio_mark.gd — a assinatura do ESTÚDIO (BAIT GAMES). Irmã de GameLogo, que
## é a marca do JOGO: as duas convivem na tela de título, o jogo grande no meio
## e o estúdio pequeno no rodapé.
## Desenho, paleta e regras de uso: docs/GAMEDESIGN_marca.md
## ver docs/notas/ui__kit__studio_mark.md#cabecalho

const LOCKUP_PATH := "res://ui/logo/bait_games_lockup.png"

## Tamanho do bitmap oficial. O PNG sai de tools/marca/gerar_marca.py.
const LOCKUP_SIZE := Vector2(110.0, 16.0)

## Monta o selo deitado (mordida + BAIT GAMES) já dimensionado.
## `scale` é INTEIRA de propósito: meio pixel borra a marca.
## ver docs/notas/ui__kit__studio_mark.md#build
static func build(scale: int = 2) -> Control:
	var holder := CenterContainer.new()
	holder.name = "StudioMark"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var mark := TextureRect.new()
	mark.texture = load(LOCKUP_PATH) as Texture2D
	mark.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mark.custom_minimum_size = LOCKUP_SIZE * float(maxi(1, scale))
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(mark)
	return holder

## Altura ocupada pelo selo numa dada escala — pra quem precisa ancorar.
static func height(scale: int = 2) -> float:
	return LOCKUP_SIZE.y * float(maxi(1, scale))

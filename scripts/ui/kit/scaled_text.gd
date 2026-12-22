extends RefCounted
class_name ScaledText
## scaled_text.gd — texto que MUDA DE TAMANHO sem rasterizar uma fonte nova
## a cada quadro (2026-09-11).
## ver docs/notas/ui__kit__scaled_text.md#cabecalho

const BASE_ZOOM_EPSILON := 0.001


## Abre o bloco: tudo que for desenhado a seguir sai deslocado pra `origin` e
## multiplicado por `zoom`. Fechar SEMPRE com pop() — a transformada vale para
## o resto do _draw deste nó, não só pra próxima chamada.
static func push(canvas: CanvasItem, origin: Vector2, zoom: float) -> void:
	canvas.draw_set_transform(origin, 0.0, Vector2(zoom, zoom))


static func pop(canvas: CanvasItem) -> void:
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Uma passada de texto, com o canto superior esquerdo em `origin` e o corpo
## em `base_px * zoom`. `ring_px` é o contorno em pixel de TELA: ele é dividido
## pelo zoom aqui dentro pra não engordar/afinar junto com a letra.
static func draw(canvas: CanvasItem, text: String, base_px: int, origin: Vector2, zoom: float, color: Color, ring_px: float = 0.0) -> void:
	if zoom <= BASE_ZOOM_EPSILON:
		return
	push(canvas, origin, zoom)
	NameplateText.draw(canvas, text, base_px, Vector2.ZERO, color, 0.0, 0.0, 0.0, 0.0, ring_px / zoom)
	pop(canvas)


## Largura em pixel de tela. Mede UMA vez no corpo base e escala a conta — é o
## mesmo número que o desenho produz, e não acrescenta tamanho nenhum ao cache.
static func width(text: String, base_px: int, zoom: float) -> float:
	return NameplateText.measure(text, base_px) * zoom


static func height(base_px: int, zoom: float) -> float:
	return NameplateText.font().get_height(base_px) * zoom

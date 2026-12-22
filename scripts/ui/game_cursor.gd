extends Node
## Autoload global: troca o cursor do sistema pelo cursor de jogo assim que o
## jogo abre — pedido do usuário 2026-08-28: com a tela cheia de tropas o
## mouse padrão do SO se perde no meio da arte. Vale pra qualquer tela
## (Título, menus, partida), não só pra dentro da partida.
## ver docs/notas/ui__game_cursor.md#cabecalho

const CURSOR_NORMAL := preload("res://ui/Cursors/Cursor_Normal.png")
## Ponta do ponteiro no PNG (32x32) fica perto do canto superior-esquerdo —
## sem hotspot certo o clique "erra" o que parece estar sob a seta.
const CURSOR_HOTSPOT := Vector2(4, 2)
## Pedido do usuário 2026-08-28: "tá pequeno, vamos aumentar 3x"…
## ver docs/notas/ui__game_cursor.md#cursor-scale
const CURSOR_SCALE := 3.0

func _ready() -> void:
	var image: Image = CURSOR_NORMAL.get_image()
	var scaled_size := Vector2i(image.get_size()) * int(CURSOR_SCALE)
	image.resize(scaled_size.x, scaled_size.y, Image.INTERPOLATE_NEAREST)
	var scaled_texture := ImageTexture.create_from_image(image)
	Input.set_custom_mouse_cursor(scaled_texture, Input.CURSOR_ARROW, CURSOR_HOTSPOT * CURSOR_SCALE)
